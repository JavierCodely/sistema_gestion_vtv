-- =====================================================================
-- Migración 71: conteo del QR/Móvil al cerrar el turno (decisión del usuario, 2026-12-21).
--
-- Igual que el efectivo (migraciones 57 y 58): al cerrar, el admin anota cuánto entró por QR/Móvil
-- (lo que ve en la app del banco o de la billetera). Es **obligatorio** (0 si no hubo cobros por QR).
-- La transferencia bancaria no se cuenta: se controla por cliente y por depósito (migraciones 64–68).
--
-- * `turnos.qr_contado` (NULL en los cierres anteriores: "Sin conteo") y `turnos.diferencia_qr`
--   (generada: `qr_contado − total_qr`; negativa = faltante). Lo esperado es la foto `total_qr`.
--   CHECK: sin NaN, ≥ 0 y solo en un turno cerrado.
-- * `cerrar_turno(p_turno_id, p_efectivo_contado, p_qr_contado, p_observaciones = null)`: se borra la
--   firma anterior (sin QR). `p_qr_contado` NULL → 22023 "Anotá cuánto entró por QR/Móvil (0 si no
--   hubo cobros por QR)"; negativo → 22023 "El QR/Móvil contado no puede ser negativo"; el resto, como
--   todo monto (`_validar_monto`, "El QR/Móvil contado"). El efectivo no cambia.
-- * Fondos › Transferencia: el "Cierre de QR/Móvil" sigue por lo esperado (`total_qr`) y, si no cuadró,
--   una fila aparte por la diferencia (clave `diferencia_qr:<turno>`, origen `faltante_cierre` —egreso,
--   negativa— o `sobrante_cierre` —ingreso—, "Faltante de QR/Móvil · caja X (turno #N)"). Juntas suman
--   lo contado. `resumen_fondos` y `detalle_movimiento_fondos` la toman de la vista sin cambios (el
--   detalle trae el turno, con `total_qr`).
-- * `v_turnos` suma al final `qr_contado` y `diferencia_qr`.
-- =====================================================================

alter table public.turnos
  add column qr_contado    numeric(12,2),
  add column diferencia_qr numeric(12,2)
    generated always as (qr_contado - total_qr) stored;

alter table public.turnos
  add constraint turnos_qr_contado_valido
    check (qr_contado <> 'NaN'::numeric and qr_contado >= 0),
  add constraint turnos_qr_contado_cerrado
    check (qr_contado is null or cerrado_en is not null);

comment on column public.turnos.qr_contado is
  'Lo que el admin anotó que entró por QR/Móvil al cerrar (migración 71). NULL en los cierres anteriores.';
comment on column public.turnos.diferencia_qr is
  'qr_contado − total_qr: negativa = faltante de QR, positiva = sobrante (migración 71).';

drop function public.cerrar_turno(bigint, numeric, text);

create function public.cerrar_turno(p_turno_id bigint, p_efectivo_contado numeric, p_qr_contado numeric,
                                    p_observaciones text default null)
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
  -- QR/Móvil (migración 71): mismas reglas; 0 si no hubo cobros por QR.
  if p_qr_contado is null then
    raise exception 'Anotá cuánto entró por QR/Móvil (0 si no hubo cobros por QR)' using errcode = '22023';
  end if;
  if p_qr_contado < 0 then
    raise exception 'El QR/Móvil contado no puede ser negativo' using errcode = '22023';
  end if;
  if p_qr_contado <> 0 then
    perform public._validar_monto(p_qr_contado, 'El QR/Móvil contado');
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
      cerrado_por         = auth.uid(),
      observaciones       = nullif(btrim(p_observaciones), ''),
      cantidad_ventas     = r.cantidad,
      total_efectivo      = r.efectivo,
      total_qr            = r.qr,
      total_transferencia = r.transferencia,
      total_transferencia_pendiente = r.transferencia_pendiente,
      total_gastos        = r.gastos,
      efectivo_esperado   = v_esperado,
      efectivo_contado    = p_efectivo_contado,
      efectivo_cierre     = p_efectivo_contado,
      qr_contado          = p_qr_contado
  from (
    select
      (select count(*) from public.ventas v
        where v.turno_id = v_turno.id and not v.anulada)                         as cantidad,
      coalesce(sum(p.monto) filter (where p.medio = 'efectivo'), 0)               as efectivo,
      coalesce(sum(p.monto) filter (where p.medio = 'qr'), 0)                     as qr,
      -- Transferencia: lo cobrado al cerrar; lo pendiente de empresas, aparte (migración 67).
      coalesce(sum(p.monto) filter (where p.medio = 'transferencia' and v.cobrada_en is not null), 0)
                                                                                  as transferencia,
      coalesce(sum(p.monto) filter (where p.medio = 'transferencia' and v.cobrada_en is null), 0)
                                                                                  as transferencia_pendiente,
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

  -- 3. El QR entra a la cuenta transferencia de Fondos con este cierre: lo calcula v_movimientos_fondos
  --    desde la foto (total_qr = lo esperado; diferencia_qr = el faltante o sobrante, migración 71).
  return v_turno;
end;
$$;

revoke execute on function public.cerrar_turno(bigint, numeric, numeric, text) from public, anon;
grant execute on function public.cerrar_turno(bigint, numeric, numeric, text) to authenticated;

-- v_turnos (la de la 67) + el conteo del QR al final.
create or replace view public.v_turnos
with (security_invoker = true) as
select
  t.id,
  t.caja_id,
  t.abierto_en,
  t.cerrado_en,
  t.observaciones,
  t.cantidad_ventas,
  t.total_efectivo,
  t.total_qr,
  t.total_transferencia,
  t.total_gastos,
  c.nombre                                                   as caja_nombre,
  (t.cerrado_en is null)                                     as abierto,
  coalesce(v.cantidad, 0)                                    as ventas_cantidad,
  coalesce(vp.efectivo, 0)::numeric(14,2)                    as ventas_efectivo,
  coalesce(vp.qr, 0)::numeric(14,2)                          as ventas_qr,
  -- Solo lo cobrado (migración 67): lo pendiente va en ventas_transferencia_pendiente.
  coalesce(vp.transferencia, 0)::numeric(14,2)               as ventas_transferencia,
  coalesce(v.transferencia_pendiente, 0)::numeric(14,2)      as ventas_transferencia_pendiente,
  coalesce(v.total, 0)::numeric(14,2)                        as ventas_total,
  coalesce(g.total, 0)::numeric(14,2)                        as gastos_total,
  -- Neto = lo cobrado − gastos (las transferencias pendientes no suman, migración 67).
  (coalesce(v.total, 0) - coalesce(v.transferencia_pendiente, 0) - coalesce(g.total, 0))::numeric(14,2) as neto,
  t.efectivo_inicial,
  coalesce(g.efectivo, 0)::numeric(14,2)                     as gastos_efectivo,
  (case when t.cerrado_en is null
        then coalesce(t.efectivo_inicial, 0) + coalesce(vp.efectivo, 0) - coalesce(g.efectivo, 0)
        else t.efectivo_cierre end)::numeric(14,2)           as efectivo_en_caja,
  t.efectivo_cierre,
  t.abierto_por,
  ap.nombre_completo                                         as abierto_por_nombre,
  coalesce(a.nombres, '{}'::text[])                          as atendido_por,
  public.fecha_local(t.abierto_en)                           as fecha_apertura,
  t.efectivo_esperado,
  t.efectivo_contado,
  t.diferencia_cierre,
  t.cerrado_por,
  cp.nombre_completo                                         as cerrado_por_nombre,
  t.total_transferencia_pendiente,
  t.qr_contado,
  t.diferencia_qr
from public.turnos t
join public.cajas c on c.id = t.caja_id
left join public.perfiles ap on ap.id = t.abierto_por
left join public.perfiles cp on cp.id = t.cerrado_por
left join lateral (
  select count(*) as cantidad, sum(ventas.precio) as total,
         sum(ventas.precio) filter (where ventas.medio_pago = 'transferencia' and ventas.cobrada_en is null)
           as transferencia_pendiente
  from public.ventas
  where ventas.turno_id = t.id and not ventas.anulada
) v on true
left join lateral (
  select sum(pg.monto) filter (where pg.medio = 'efectivo') as efectivo,
         sum(pg.monto) filter (where pg.medio = 'qr') as qr,
         sum(pg.monto) filter (where pg.medio = 'transferencia' and ventas.cobrada_en is not null) as transferencia
  from public.ventas
  join public.venta_pagos pg on pg.venta_id = ventas.id
  where ventas.turno_id = t.id and not ventas.anulada
) vp on true
left join lateral (
  select sum(gastos.monto) as total,
         sum(gastos.monto) filter (where gastos.fuente = 'efectivo') as efectivo
  from public.gastos
  where gastos.turno_id = t.id and not gastos.anulado
) g on true
left join lateral (
  select array_agg(pp.nombre_completo order by pp.nombre_completo) as nombres
  from public.perfiles pp
  where pp.id = t.usuario_id
     or exists (select 1 from public.ventas vv where vv.turno_id = t.id and vv.usuario_id = pp.id)
     or exists (select 1 from public.gastos gg where gg.turno_id = t.id and gg.usuario_id = pp.id)
) a on true;

grant select on public.v_turnos to authenticated;

-- v_movimientos_fondos (la de la 67) + la diferencia del conteo del QR (rama `diferencia_qr`).
create or replace view public.v_movimientos_fondos
with (security_invoker = true) as
with libro as (
  -- QR: el cierre de cada turno, por el total en QR de la foto (como el efectivo, que entra al cerrar).
  select
    'transferencia'::public.cuenta_fondos                         as cuenta,
    format('cierre_qr:%s', lpad(t.id::text, 19, '0'))  as clave,
    t.cerrado_en                                       as fecha,
    'cierre_turno'::text                               as origen,
    'cierre_turno'::text                               as tipo,
    'ingreso'::text                                    as sentido,
    format('Cierre de caja %s (turno #%s) · QR/Móvil', c.nombre, t.id) as descripcion,
    null::text                                         as nota,
    t.total_qr                                         as monto,
    t.cerrado_por                                      as usuario_id,
    null::bigint                                       as venta_id,
    null::bigint                                       as gasto_id,
    null::bigint                                       as compra_id,
    null::bigint                                       as movimiento_id,
    t.id                                               as turno_id,
    t.caja_id                                          as caja_id,
    false                                              as pago_mixto,
    false                                              as venta_pasada,
    null::bigint                                       as factura_a_id,
    null::bigint                                       as empresa_id
  from public.turnos t
  join public.cajas c on c.id = t.caja_id
  where t.cerrado_en is not null and t.total_qr > 0

  union all
  -- QR: lo que no cuadró al contar el QR/Móvil del cierre (migración 71), aparte del cierre por lo
  -- esperado (como el faltante y el sobrante del efectivo). Juntos suman lo contado.
  select
    'transferencia'::public.cuenta_fondos,
    format('diferencia_qr:%s', lpad(t.id::text, 19, '0')),
    t.cerrado_en,
    case when t.diferencia_qr < 0 then 'faltante_cierre' else 'sobrante_cierre' end,
    case when t.diferencia_qr < 0 then 'faltante_cierre' else 'sobrante_cierre' end,
    case when t.diferencia_qr < 0 then 'egreso' else 'ingreso' end,
    format('%s de QR/Móvil · caja %s (turno #%s)',
           case when t.diferencia_qr < 0 then 'Faltante' else 'Sobrante' end, c.nombre, t.id),
    null::text,
    t.diferencia_qr,
    t.cerrado_por,
    null::bigint, null::bigint, null::bigint, null::bigint,
    t.id, t.caja_id,
    false, false,
    null::bigint, null::bigint
  from public.turnos t
  join public.cajas c on c.id = t.caja_id
  where t.cerrado_en is not null and t.diferencia_qr <> 0

  union all
  -- QR: ventas con fecha pasada (sin turno), una por venta en su fecha.
  select
    'transferencia'::public.cuenta_fondos,
    format('venta:%s:qr', lpad(v.id::text, 19, '0')),
    v.creado_en,
    'venta', 'venta', 'ingreso',
    'QR/Móvil · ' || v.servicio_nombre || coalesce(' — ' || v.patente, ''),
    null::text,
    p.monto,
    v.usuario_id,
    v.id, null, null, null,
    null, v.caja_id,
    false, true,
    null, null
  from public.venta_pagos p
  join public.ventas v on v.id = p.venta_id
  where p.medio = 'qr' and p.monto > 0 and v.turno_id is null

  union all
  -- QR: reverso de una venta que ya estaba en el libro (fecha pasada, o anulada después del cierre).
  select
    'transferencia'::public.cuenta_fondos,
    format('venta_anulada:%s:qr', lpad(v.id::text, 19, '0')),
    v.anulada_en,
    'venta_anulada', 'venta_anulada', 'ingreso',
    'Anulación de venta #' || v.id || ' · QR/Móvil: ' || v.servicio_nombre || coalesce(' — ' || v.patente, ''),
    v.anulada_motivo,
    -p.monto,
    v.anulada_por,
    v.id, null, null, null,
    v.turno_id, v.caja_id,
    (v.medio_pago is null), (v.turno_id is null),
    null, null
  from public.venta_pagos p
  join public.ventas v on v.id = p.venta_id
  left join public.turnos t on t.id = v.turno_id
  where p.medio = 'qr' and p.monto > 0 and v.anulada
    and (v.turno_id is null or v.anulada_tras_cierre)

  union all
  -- Transferencia: ventas cobradas al vender (consumidor final o empresa que pagó en el momento).
  select
    'transferencia'::public.cuenta_fondos,
    format('venta:%s:transferencia', lpad(v.id::text, 19, '0')),
    v.creado_en,
    'venta', 'venta', 'ingreso',
    format('Venta #%s · %s · %s', v.id,
           case when v.cliente_transferencia = 'empresa' then 'Empresa ' || e.razon_social
                else 'Consumidor final' end,
           v.servicio_nombre) || coalesce(' — ' || v.patente, ''),
    null::text,
    v.precio,
    v.usuario_id,
    v.id, null, null, null,
    v.turno_id, v.caja_id,
    false, false,
    v.factura_a_id, v.empresa_id
  from public.ventas v
  left join public.empresas e on e.id = v.empresa_id
  where v.medio_pago = 'transferencia' and v.cobrada_en is not null and v.cobro_factura_a_id is null

  union all
  -- Transferencia: el depósito de una factura A, por el total de las ventas que cobró.
  select
    'transferencia'::public.cuenta_fondos,
    format('deposito:%s', lpad(f.id::text, 19, '0')),
    f.depositada_en,
    'deposito', 'deposito', 'ingreso',
    format('Depósito %s · Factura %s · %s', e.razon_social, coalesce(f.numero, '#' || f.id),
           case when d.cantidad = 1 then '1 venta' else d.cantidad || ' ventas' end),
    f.deposito_nota,
    d.total,
    f.depositada_por,
    null, null, null, null,
    null, null,
    false, false,
    f.id, f.empresa_id
  from public.facturas_a f
  join public.empresas e on e.id = f.empresa_id
  join lateral (
    select count(*) as cantidad, sum(v.precio) as total
    from public.ventas v
    where v.cobro_factura_a_id = f.id
  ) d on true
  where f.depositada_en is not null and d.total > 0

  union all
  -- Transferencia: reverso de una venta cobrada que se anuló, en la fecha de la anulación.
  select
    'transferencia'::public.cuenta_fondos,
    format('venta_anulada:%s:transferencia', lpad(v.id::text, 19, '0')),
    v.anulada_en,
    'venta_anulada', 'venta_anulada', 'ingreso',
    format('Anulación de venta #%s · %s · %s', v.id,
           case when v.cliente_transferencia = 'empresa' then 'Empresa ' || e.razon_social
                else 'Consumidor final' end,
           v.servicio_nombre) || coalesce(' — ' || v.patente, ''),
    v.anulada_motivo,
    -v.precio,
    v.anulada_por,
    v.id, null, null, null,
    v.turno_id, v.caja_id,
    false, false,
    v.factura_a_id, v.empresa_id
  from public.ventas v
  left join public.empresas e on e.id = v.empresa_id
  where v.medio_pago = 'transferencia' and v.anulada and v.cobrada_en is not null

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
    false, false,
    null, null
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
    false, false,
    null, null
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
    false, false,
    null, null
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
    case when e.tipo::text in ('fondo_inicial', 'ingreso', 'venta', 'anulacion_venta', 'cierre_turno',
                               'sobrante_cierre')
         then 'ingreso' else 'egreso' end,
    case
      when e.tipo = 'fondo_inicial' then 'Fondo inicial'
      when e.tipo = 'ingreso' then 'Ingreso'
      when e.tipo = 'retiro' then 'Retiro'
      when e.tipo = 'venta' then v.servicio_nombre || coalesce(' — ' || v.patente, '')
      when e.tipo = 'anulacion_venta'
        then 'Anulación de venta #' || v.id || ': ' || v.servicio_nombre || coalesce(' — ' || v.patente, '')
      when e.tipo = 'gasto' then
        case when c.id is null then coalesce(rubro.nombre || ' › ', '') || sub.nombre
             else 'Compra de certificados: ' || cert.nombre end
      when e.tipo = 'anulacion_gasto' then
        case when c.id is null then 'Anulación de gasto: ' || coalesce(rubro.nombre || ' › ', '') || sub.nombre
             else 'Corrección de compra de certificados: ' || cert.nombre end
      when e.tipo = 'apertura_turno' then 'Apertura de turno'
      when e.tipo = 'cierre_turno' then 'Cierre de turno'
      when e.tipo = 'faltante_cierre' then 'Faltante de caja'
      when e.tipo = 'sobrante_cierre' then 'Sobrante de caja'
      else e.tipo::text
    end,
    e.nota,
    e.monto,
    e.usuario_id,
    e.venta_id, e.gasto_id, c.id, e.id,
    coalesce(e.turno_id, v.turno_id, g.turno_id),
    coalesce(t.caja_id, v.caja_id, g.caja_id),
    coalesce(v.id is not null and v.medio_pago is null, false),
    coalesce(v.id is not null and v.turno_id is null, false),
    null, null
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
  public.fecha_local(l.fecha)                        as fecha_local,
  l.origen,
  l.tipo,
  l.sentido,
  l.descripcion,
  l.nota,
  l.monto::numeric(12,2)                             as monto,
  l.usuario_id,
  u.nombre_completo                                  as usuario_nombre,
  l.venta_id,
  l.gasto_id,
  l.compra_id,
  l.movimiento_id,
  l.turno_id,
  l.caja_id,
  cj.nombre                                          as caja_nombre,
  l.pago_mixto,
  l.venta_pasada,
  l.factura_a_id,
  l.empresa_id
from libro l
left join public.perfiles u on u.id = l.usuario_id
left join public.cajas cj on cj.id = l.caja_id
where (select public.es_admin());

grant select on public.v_movimientos_fondos to authenticated;
