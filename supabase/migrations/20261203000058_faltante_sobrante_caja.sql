-- Faltante y sobrante de caja como movimientos propios en Fondos (decisión del negocio, 2026-12-03).
--
-- Con la 57, al cerrar un turno entraba a la caja de cambio un solo movimiento `cierre_turno` por lo
-- contado: el faltante o sobrante quedaba solo en el turno y en la nota. Ahora el libro lo muestra
-- separado:
--
-- * `cierre_turno` = lo que **esperaba** el sistema (como antes de la 57).
-- * `faltante_cierre` (egreso, monto negativo) o `sobrante_cierre` (ingreso) = contado − esperado.
--   La nota dice cuánto se esperaba y cuánto se contó.
-- * Entre los dos suman lo contado: el saldo de la caja de cambio queda igual que con la 57 y
--   `turnos.efectivo_cierre` sigue siendo lo contado (lo que quedó de verdad en la caja de cambio).
-- * El faltante se registra después del cierre, así la caja de cambio nunca pasa por un saldo
--   negativo (lo contado es >= 0).
-- * `v_movimientos_fondos`: origen `faltante_cierre` / `sobrante_cierre`, descripción "Faltante de
--   caja" / "Sobrante de caja", sentido egreso / ingreso. `resumen_fondos` los suma solo (lee la vista).
-- * Los cierres hechos con la 57 (un solo movimiento por lo contado) no se reescriben: el libro de la
--   caja de cambio encadena saldos y no se toca su historia.

alter type public.tipo_mov_efectivo add value if not exists 'faltante_cierre';
alter type public.tipo_mov_efectivo add value if not exists 'sobrante_cierre';

create or replace function public.cerrar_turno(
  p_turno_id         bigint,
  p_efectivo_contado numeric,
  p_observaciones    text default null
)
returns public.turnos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno      public.turnos;
  v_esperado   numeric(12,2);
  v_cierre     numeric(12,2);
  v_diferencia numeric(12,2);
  v_detalle    text;
begin
  perform public._exigir_admin();

  if p_turno_id is null then
    raise exception 'Elegí el turno que vas a cerrar' using errcode = '22023';
  end if;
  if p_efectivo_contado is null then
    raise exception 'Contá el efectivo de la caja e ingresá cuánto hay' using errcode = '22023';
  end if;
  -- 0 es válido (cajón vacío); cualquier otro monto pasa por las reglas de siempre (NaN incluido:
  -- Postgres lo ordena por encima de todo, así que llega a _validar_monto).
  if p_efectivo_contado < 0 then
    raise exception 'El efectivo contado no puede ser negativo' using errcode = '22023';
  end if;
  if p_efectivo_contado <> 0 then
    perform public._validar_monto(p_efectivo_contado, 'El efectivo contado');
  end if;

  -- for update: espera a las ventas y gastos en curso (toman el turno con for share / for update).
  select * into v_turno from public.turnos where id = p_turno_id for update;
  if v_turno.id is null then
    raise exception 'El turno no existe' using errcode = '22023';
  end if;
  if v_turno.cerrado_en is not null then
    raise exception 'El turno ya estaba cerrado' using errcode = 'P0001';
  end if;

  v_esperado := public._efectivo_en_caja(v_turno.id);

  update public.turnos t
  -- clock_timestamp(): la hora real del cierre, posterior a toda venta o gasto que se esperó con el
  -- for update (now() es el inicio de la transacción y podría quedar antes de la última venta).
  set cerrado_en          = clock_timestamp(),
      observaciones       = nullif(btrim(p_observaciones), ''),
      cantidad_ventas     = r.cantidad,
      total_efectivo      = r.efectivo,
      total_transferencia = r.transferencia,
      total_gastos        = r.gastos,
      efectivo_esperado   = v_esperado,
      efectivo_contado    = p_efectivo_contado,
      efectivo_cierre     = p_efectivo_contado
  from (
    select
      (select count(*) from public.ventas v
        where v.turno_id = v_turno.id and not v.anulada)                         as cantidad,
      coalesce(sum(p.monto) filter (where p.medio = 'efectivo'), 0)               as efectivo,
      coalesce(sum(p.monto) filter (where p.medio = 'transferencia'), 0)          as transferencia,
      (select coalesce(sum(g.monto), 0) from public.gastos g
        where g.turno_id = v_turno.id and not g.anulado)                         as gastos
    from public.ventas v
    join public.venta_pagos p on p.venta_id = v.id
    where v.turno_id = v_turno.id and not v.anulada
  ) r
  where t.id = v_turno.id
  returning t.* into v_turno;

  -- 1. Vuelve lo que esperaba el sistema (nunca negativo: un cajón no devuelve menos que nada).
  v_cierre := greatest(v_esperado, 0);
  if v_cierre > 0 then
    perform public._mover_efectivo('cierre_turno', v_cierre,
      format('Cierre del turno #%s', v_turno.id), v_turno.id);
  end if;

  -- 2. Lo que no cuadró al contar, como movimiento propio. Juntos suman lo contado.
  v_diferencia := p_efectivo_contado - v_cierre;
  v_detalle := format('Turno #%s: se esperaban $ %s y se contaron $ %s', v_turno.id,
    public._pesos(v_esperado), public._pesos(p_efectivo_contado));
  if v_diferencia < 0 then
    perform public._mover_efectivo('faltante_cierre', v_diferencia, v_detalle, v_turno.id);
  elsif v_diferencia > 0 then
    perform public._mover_efectivo('sobrante_cierre', v_diferencia, v_detalle, v_turno.id);
  end if;

  return v_turno;
end;
$$;

create or replace view public.v_movimientos_fondos
with (security_invoker = true) as
with libro as (
  -- Ventas por transferencia (también la parte de un pago mixto y las ventas pasadas).
  select
    'transferencia'::public.cuenta_fondos              as cuenta,
    format('venta:%s:%s', lpad(v.id::text, 19, '0'), p.medio) as clave,
    v.creado_en                                        as fecha,
    'venta'::text                                      as origen,
    'venta'::text                                      as tipo,
    'ingreso'::text                                    as sentido,
    v.servicio_nombre || coalesce(' — ' || v.patente, '') as descripcion,
    null::text                                         as nota,
    p.monto                                            as monto,
    v.usuario_id                                       as usuario_id,
    v.id                                               as venta_id,
    null::bigint                                       as gasto_id,
    null::bigint                                       as compra_id,
    null::bigint                                       as movimiento_id,
    v.turno_id                                         as turno_id,
    v.caja_id                                          as caja_id,
    (v.medio_pago is null)                             as pago_mixto,
    (v.turno_id is null)                               as venta_pasada
  from public.venta_pagos p
  join public.ventas v on v.id = p.venta_id
  where p.medio = 'transferencia' and p.monto > 0

  union all
  -- Reverso de una venta anulada, en la fecha de la anulación.
  select
    'transferencia'::public.cuenta_fondos,
    format('venta_anulada:%s:%s', lpad(v.id::text, 19, '0'), p.medio),
    v.anulada_en,
    'venta_anulada', 'venta_anulada', 'ingreso',
    'Anulación de venta #' || v.id || ': ' || v.servicio_nombre || coalesce(' — ' || v.patente, ''),
    v.anulada_motivo,
    -p.monto,
    v.anulada_por,
    v.id, null, null, null,
    v.turno_id, v.caja_id,
    (v.medio_pago is null), (v.turno_id is null)
  from public.venta_pagos p
  join public.ventas v on v.id = p.venta_id
  where p.medio = 'transferencia' and p.monto > 0 and v.anulada

  union all
  -- Gastos por transferencia (las compras de certificados, por su gasto automático).
  select
    'transferencia'::public.cuenta_fondos,
    format('gasto:%s', lpad(g.id::text, 19, '0')),
    g.creado_en,
    case when c.id is null then 'gasto' else 'compra' end,
    case when c.id is null then 'gasto' else 'compra' end,
    'egreso',
    case when c.id is null then coalesce(rubro.nombre || ' › ', '') || sub.nombre
         else 'Compra de certificados: ' || cert.nombre end,
    g.nota,
    -g.monto,
    g.usuario_id,
    null, g.id, c.id, null,
    g.turno_id, g.caja_id,
    false, false
  from public.gastos g
  join public.categorias_gasto sub on sub.id = g.categoria_id
  left join public.categorias_gasto rubro on rubro.id = sub.padre_id
  left join public.compras_certificado c on c.gasto_id = g.id
  left join public.certificados cert on cert.id = c.certificado_id
  where g.fuente = 'transferencia'

  union all
  -- Reverso de un gasto anulado (o de la compra corregida), en la fecha de la anulación.
  select
    'transferencia'::public.cuenta_fondos,
    format('gasto_anulado:%s', lpad(g.id::text, 19, '0')),
    g.anulado_en,
    case when c.id is null then 'gasto_anulado' else 'compra_anulada' end,
    case when c.id is null then 'gasto_anulado' else 'compra_anulada' end,
    'egreso',
    case when c.id is null then 'Anulación de gasto: ' || coalesce(rubro.nombre || ' › ', '') || sub.nombre
         else 'Corrección de compra de certificados: ' || cert.nombre end,
    g.anulado_motivo,
    g.monto,
    g.anulado_por,
    null, g.id, c.id, null,
    g.turno_id, g.caja_id,
    false, false
  from public.gastos g
  join public.categorias_gasto sub on sub.id = g.categoria_id
  left join public.categorias_gasto rubro on rubro.id = sub.padre_id
  left join public.compras_certificado c on c.gasto_id = g.id
  left join public.certificados cert on cert.id = c.certificado_id
  where g.fuente = 'transferencia' and g.anulado

  union all
  -- Movimientos manuales de transferencia.
  select
    m.cuenta,
    format('manual:%s', lpad(m.id::text, 19, '0')),
    m.creado_en,
    'manual', m.tipo::text,
    case when m.tipo = 'retiro' then 'egreso' else 'ingreso' end,
    case m.tipo when 'fondo_inicial' then 'Saldo inicial' when 'ingreso' then 'Ingreso' else 'Retiro' end,
    m.nota,
    m.monto,
    m.usuario_id,
    null, null, null, m.id,
    null, null,
    false, false
  from public.movimientos_fondos m

  union all
  -- Efectivo: el libro de la caja de cambio, tal cual.
  select
    'efectivo'::public.cuenta_fondos,
    format('efectivo:%s', lpad(e.id::text, 19, '0')),
    e.creado_en,
    case e.tipo
      when 'fondo_inicial' then 'manual'
      when 'ingreso' then 'manual'
      when 'retiro' then 'manual'
      when 'venta' then 'venta'
      when 'anulacion_venta' then 'venta_anulada'
      when 'gasto' then case when c.id is null then 'gasto' else 'compra' end
      when 'anulacion_gasto' then case when c.id is null then 'gasto_anulado' else 'compra_anulada' end
      else e.tipo::text
    end,
    e.tipo::text,
    -- Los tipos nuevos se comparan como texto: un valor de enum agregado en esta misma transacción
    -- (sql:produccion corre todo junto) no se puede usar como constante.
    case when e.tipo::text in ('fondo_inicial', 'ingreso', 'venta', 'anulacion_venta', 'cierre_turno',
                               'sobrante_cierre')
         then 'ingreso' else 'egreso' end,
    case
      when e.tipo = 'fondo_inicial' then 'Fondo inicial'
      when e.tipo = 'ingreso' then 'Ingreso'
      when e.tipo = 'retiro' then 'Retiro'
      when e.tipo = 'venta' then v.servicio_nombre || coalesce(' — ' || v.patente, '')
      when e.tipo = 'anulacion_venta' then
        'Anulación de venta #' || v.id || ': ' || v.servicio_nombre || coalesce(' — ' || v.patente, '')
      when e.tipo = 'gasto' then
        case when c.id is null then coalesce(rubro.nombre || ' › ', '') || sub.nombre
             else 'Compra de certificados: ' || cert.nombre end
      when e.tipo = 'anulacion_gasto' then
        case when c.id is null then 'Anulación de gasto: ' || coalesce(rubro.nombre || ' › ', '') || sub.nombre
             else 'Corrección de compra de certificados: ' || cert.nombre end
      when e.tipo = 'apertura_turno' then 'Apertura de turno'
      when e.tipo = 'cierre_turno' then 'Cierre de turno'
      when e.tipo::text = 'faltante_cierre' then 'Faltante de caja'
      when e.tipo::text = 'sobrante_cierre' then 'Sobrante de caja'
      else e.tipo::text
    end,
    e.nota,
    e.monto,
    e.usuario_id,
    e.venta_id, e.gasto_id, c.id, e.id,
    coalesce(e.turno_id, v.turno_id, g.turno_id),
    coalesce(t.caja_id, v.caja_id, g.caja_id),
    coalesce(v.id is not null and v.medio_pago is null, false), coalesce(v.id is not null and v.turno_id is null, false)
  from public.movimientos_efectivo e
  left join public.ventas v on v.id = e.venta_id
  left join public.gastos g on g.id = e.gasto_id
  left join public.categorias_gasto sub on sub.id = g.categoria_id
  left join public.categorias_gasto rubro on rubro.id = sub.padre_id
  left join public.compras_certificado c on c.gasto_id = g.id
  left join public.certificados cert on cert.id = c.certificado_id
  left join public.turnos t on t.id = e.turno_id
)
select
  l.cuenta,
  l.clave,
  l.fecha,
  public.fecha_local(l.fecha) as fecha_local,
  l.origen,
  l.tipo,
  l.sentido,
  l.descripcion,
  l.nota,
  l.monto::numeric(12,2)     as monto,
  l.usuario_id,
  u.nombre_completo           as usuario_nombre,
  l.venta_id,
  l.gasto_id,
  l.compra_id,
  l.movimiento_id,
  l.turno_id,
  l.caja_id,
  cj.nombre                   as caja_nombre,
  l.pago_mixto,
  l.venta_pasada
from libro l
left join public.perfiles u on u.id = l.usuario_id
left join public.cajas cj on cj.id = l.caja_id
where (select public.es_admin());

grant select on public.v_movimientos_fondos to authenticated;
