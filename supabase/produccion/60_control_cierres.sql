    -- =====================================================================
    -- Control de cierres de turno y de la caja de cambio (SOLO LECTURA)
    --
    -- Pegalo entero en el SQL Editor y ejecutalo: no modifica nada.
    -- Devuelve una fila por control, con los que fallan primero (ok = false):
    --   · Cada turno cerrado: lo que guardó el cierre (cantidad de ventas, efectivo, QR, transferencia,
    --     gastos y efectivo esperado en el cajón) contra lo recalculado desde las ventas, sus pagos y
    --     los gastos que no estaban anulados al cerrar; y lo que salió y volvió de la caja de cambio
    --     (queda lo contado al cerrar: el cierre por lo esperado más el faltante o sobrante de caja;
    --     un faltante o sobrante del conteo no es un error del sistema).
    --     El QR/Móvil anotado al cerrar (migración 71) tampoco: su diferencia va aparte en Fondos.
    --   · Cada venta: sus pagos suman el precio.
    --   · Caja de cambio: el saldo es la suma de su libro, ningún saldo negativo y cada movimiento parte
    --     del saldo del anterior.
    -- Si todo está bien, todas las filas dicen ok = true.
    -- Requiere la migración 67 (medios efectivo, QR y transferencia; anuladas después del cierre por
    -- marca: ventas.anulada_tras_cierre y gastos.anulado_tras_cierre; transferencia cobrada y pendiente).
    -- =====================================================================
    with turnos_cerrados as (
      select * from public.turnos where cerrado_en is not null
    ),
    -- Ventas que contaban al cerrar (las anuladas después del cierre siguen en la foto).
    ventas_al_cierre as (
      select v.turno_id, v.id
      from public.ventas v
      join turnos_cerrados t on t.id = v.turno_id
      where not v.anulada or v.anulada_tras_cierre
    ),
    pagos as (
      select va.turno_id,
            count(distinct va.id) as cantidad,
            coalesce(sum(p.monto) filter (where p.medio = 'efectivo'), 0) as efectivo,
            coalesce(sum(p.monto) filter (where p.medio = 'qr'), 0) as qr,
            coalesce(sum(p.monto) filter (where p.medio = 'transferencia'), 0) as transferencia
      from ventas_al_cierre va
      join public.venta_pagos p on p.venta_id = va.id
      group by va.turno_id
    ),
    gastos as (
      select g.turno_id,
            sum(g.monto) as total,
            coalesce(sum(g.monto) filter (where g.fuente = 'efectivo'), 0) as efectivo
      from public.gastos g
      join turnos_cerrados t on t.id = g.turno_id
      where not g.anulado or g.anulado_tras_cierre
      group by g.turno_id
    ),
    caja_de_cambio as (
      select turno_id,
            -sum(monto) filter (where tipo = 'apertura_turno') as salio,
            -- Desde la 58 el cierre entra por lo esperado y el faltante/sobrante va aparte: juntos son
            -- lo contado. Como texto, así el script corre también en una base sin la 58.
            sum(monto) filter (where tipo::text in ('cierre_turno', 'faltante_cierre', 'sobrante_cierre')) as volvio
      from public.movimientos_efectivo
      where turno_id is not null
      group by turno_id
    ),
    -- Una fila por turno cerrado: las diferencias "control: guardado X, calculado Y".
    controles_turnos as (
      select 'Turno ' || t.id || ' (' || c.nombre || ', cerró '
              || to_char(t.cerrado_en at time zone 'America/Argentina/Buenos_Aires', 'DD/MM/YYYY HH24:MI')
              || ')' as control,
            coalesce(string_agg(d.nombre || ': guardado ' || coalesce(d.guardado::text, 'vacío')
                                || ', calculado ' || d.calculado::text, ' · ')
                        filter (where d.guardado is distinct from d.calculado),
                      'Todo coincide') as detalle,
            bool_and(d.guardado is not distinct from d.calculado) as ok,
            t.id as orden
      from turnos_cerrados t
      join public.cajas c on c.id = t.caja_id
      left join pagos p on p.turno_id = t.id
      left join gastos g on g.turno_id = t.id
      left join caja_de_cambio cc on cc.turno_id = t.id
      cross join lateral (values
        ('ventas', t.cantidad_ventas::numeric, coalesce(p.cantidad, 0)::numeric),
        ('efectivo', t.total_efectivo, coalesce(p.efectivo, 0)),
        ('QR', t.total_qr, coalesce(p.qr, 0)),
        -- Cobrada + pendiente al cerrar = toda la transferencia de la foto (un depósito posterior no
        -- cambia la foto: se compara la suma, no el reparto).
        ('transferencia (cobrada + pendiente)',
          t.total_transferencia + coalesce(t.total_transferencia_pendiente, 0), coalesce(p.transferencia, 0)),
        ('gastos', t.total_gastos, coalesce(g.total, 0)),
        ('efectivo esperado', t.efectivo_esperado,
          t.efectivo_inicial + coalesce(p.efectivo, 0) - coalesce(g.efectivo, 0)),
        -- Los turnos anteriores a la migración 27 no sacaban ni devolvían efectivo de la caja de cambio
        -- (efectivo_inicial y efectivo_cierre vacíos): no hay nada que comparar. Desde la 57 vuelve lo
        -- contado (efectivo_cierre = efectivo_contado); antes, lo esperado.
        ('salió del efectivo del fondo (socio o caja de cambio)', t.efectivo_inicial,
          case when t.efectivo_inicial is not null then coalesce(cc.salio, 0) end),
        ('volvió al efectivo del fondo (socio o caja de cambio)', t.efectivo_cierre,
          case when t.efectivo_inicial is not null then coalesce(cc.volvio, 0) end)
      ) as d (nombre, guardado, calculado)
      group by t.id, c.nombre, t.cerrado_en
    ),
    ventas_descuadradas as (
      select v.id, v.precio, coalesce(sum(p.monto), 0) as pagos
      from public.ventas v
      left join public.venta_pagos p on p.venta_id = v.id
      group by v.id, v.precio
      having v.precio is distinct from coalesce(sum(p.monto), 0)
    ),
    -- Cada fondo tiene su libro de efectivo (migración 74): la caja de cambio (socio_id NULL) y el de
    -- cada socio. El saldo resultante es el del fondo del movimiento.
    libro as (
      select monto, saldo_resultante,
            lag(saldo_resultante) over (partition by socio_id order by id) as saldo_anterior
      from public.movimientos_efectivo
    ),
    socios_descuadrados as (
      select s.nombre, s.saldo_efectivo,
             coalesce((select sum(m.monto) from public.movimientos_efectivo m where m.socio_id = s.id), 0) as libro
      from public.socios s
    )
    select control, detalle, ok
    from (
      select control, detalle, ok, 2 as grupo, orden from controles_turnos
      union all
      select 'Ventas: los pagos suman el precio',
            case when count(*) = 0 then 'Todas cuadran (' || (select count(*) from public.ventas) || ' ventas)'
                  else count(*) || ' ventas no cuadran, ej. ' || string_agg('venta ' || id || ': precio ' || precio
                      || ', pagos ' || pagos, ' · ' order by id) end,
            count(*) = 0, 1, 1
      from ventas_descuadradas
      union all
      select 'Caja de cambio: saldo = suma del libro',
            'Saldo ' || ce.saldo || ', suma del libro '
              || coalesce((select sum(monto) from public.movimientos_efectivo where socio_id is null), 0),
            ce.saldo = coalesce((select sum(monto) from public.movimientos_efectivo where socio_id is null), 0), 1, 2
      from public.caja_efectivo ce
      union all
      select 'Socios: efectivo = suma de su libro',
            case when count(*) filter (where saldo_efectivo <> libro) = 0
                 then 'Todos cuadran (' || count(*) || ' socios)'
                 else string_agg(nombre || ': saldo ' || saldo_efectivo || ', libro ' || libro, ' · ' order by nombre)
                        filter (where saldo_efectivo <> libro) end,
            count(*) filter (where saldo_efectivo <> libro) = 0, 1, 4
      from socios_descuadrados
      union all
      select 'Efectivo de cada fondo: cada movimiento parte del saldo anterior',
            count(*) filter (where saldo_anterior is not null and saldo_anterior + monto <> saldo_resultante)
              || ' saltos · ' || count(*) filter (where saldo_resultante < 0) || ' saldos negativos',
            count(*) filter (where (saldo_anterior is not null and saldo_anterior + monto <> saldo_resultante)
                                    or saldo_resultante < 0) = 0, 1, 3
      from libro
    ) r
    order by ok, grupo, orden;
