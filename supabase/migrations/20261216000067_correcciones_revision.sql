-- =====================================================================
-- 67 · Correcciones de la revisión de código de las migraciones 64 a 66 (2026-12-16)
--
-- 1. Anulada después del cierre, por marca y no por horas. `anular_venta`/`anular_gasto` guardaban
--    `now()` (inicio de la transacción) y `cerrar_turno` `clock_timestamp()`: si la anulación esperaba
--    el `for update` del cierre, quedaba dentro de la foto (total_qr, total_gastos) con una hora ANTERIOR
--    al cierre y Fondos no hacía el reverso del QR. Ahora un trigger (después del bloqueo del turno, que
--    toman las RPC antes de anular) guarda `ventas.anulada_tras_cierre` / `gastos.anulado_tras_cierre`
--    y la hora real (`clock_timestamp()`). `v_movimientos_fondos` y `detalle_movimiento_fondos` usan la
--    marca. Relleno de las existentes con la regla de antes (hora de anulación > hora de cierre).
-- 2. Las transferencias de empresa PENDIENTES no suman a "Transferencia" ni al neto (decisión del
--    usuario): `v_turnos` (en vivo y foto: `turnos.total_transferencia` = cobrado al cerrar y
--    `total_transferencia_pendiente` aparte), `resumen_turnos`, `resumen_diario` y
--    `certificados_servicios_de_turno` (columnas de pendientes al final). `ventas_total`/`total_ventas`
--    siguen siendo lo vendido (incluye lo pendiente): efectivo + qr + transferencia + pendiente = total.
-- 3. Los impuestos con `qr` (la transferencia de antes) alcanzan también la transferencia bancaria. Rige
--    para las ventas nuevas: las fotos de `venta_impuestos` no cambian.
-- 4. Relleno de `turnos.cerrado_por` también desde `faltante_cierre`/`sobrante_cierre`.
-- 5. `_archivo_factura_a(path, empresa, factura, es_comprobante)`: carpeta de la empresa, sin repetir
--    el archivo de otra factura ni usar el mismo como factura y comprobante.
-- 6. `archivos_facturas_a_sin_uso()`: archivos sueltos del bucket (más de 1 día) para borrarlos.
-- 7. `detalle_movimiento_fondos`: en una fila de efectivo, el monto de cada venta es su parte en efectivo.
-- =====================================================================

-- 1. Anulada después del cierre ------------------------------------------------------------------------
alter table public.ventas
  add column anulada_tras_cierre boolean not null default false,
  add constraint ventas_anulada_tras_cierre check (not anulada_tras_cierre or (anulada and turno_id is not null));
alter table public.gastos
  add column anulado_tras_cierre boolean not null default false,
  add constraint gastos_anulado_tras_cierre check (not anulado_tras_cierre or (anulado and turno_id is not null));

comment on column public.ventas.anulada_tras_cierre is
  'Se anuló con el turno ya cerrado: sigue en la foto del cierre y Fondos hace el reverso (migración 67).';
comment on column public.gastos.anulado_tras_cierre is
  'Se anuló con el turno ya cerrado: sigue en la foto del cierre (migración 67).';

-- Relleno con la regla de antes (la única información que hay).
update public.ventas v set anulada_tras_cierre = true
from public.turnos t
where t.id = v.turno_id and v.anulada and t.cerrado_en is not null and v.anulada_en > t.cerrado_en;
update public.gastos g set anulado_tras_cierre = true
from public.turnos t
where t.id = g.turno_id and g.anulado and t.cerrado_en is not null and g.anulado_en > t.cerrado_en;

grant select (anulada_tras_cierre) on public.ventas to authenticated;

-- Al anular: el turno se lee bloqueado (las RPC ya lo tomaron `for update` antes; si no, espera al cierre
-- en curso) y se guarda la hora real.
create function public._ventas_anulada_tras_cierre()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.anulada_en := clock_timestamp();
  new.anulada_tras_cierre := new.turno_id is not null
    and (select t.cerrado_en is not null from public.turnos t where t.id = new.turno_id for share);
  return new;
end;
$$;

create function public._gastos_anulado_tras_cierre()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.anulado_en := clock_timestamp();
  new.anulado_tras_cierre := new.turno_id is not null
    and (select t.cerrado_en is not null from public.turnos t where t.id = new.turno_id for share);
  return new;
end;
$$;

revoke all on function public._ventas_anulada_tras_cierre() from public, anon, authenticated;
revoke all on function public._gastos_anulado_tras_cierre() from public, anon, authenticated;

create trigger ventas_anulada_tras_cierre
  before update of anulada on public.ventas
  for each row when (new.anulada and not old.anulada)
  execute function public._ventas_anulada_tras_cierre();
create trigger gastos_anulado_tras_cierre
  before update of anulado on public.gastos
  for each row when (new.anulado and not old.anulado)
  execute function public._gastos_anulado_tras_cierre();

-- 2. Pendiente de cobro aparte -----------------------------------------------------------------------
alter table public.turnos
  add column total_transferencia_pendiente numeric(12,2),
  add constraint turnos_total_transferencia_pendiente_no_nan check (total_transferencia_pendiente <> 'NaN'::numeric);

comment on column public.turnos.total_transferencia is
  'Foto del cierre: transferencias bancarias COBRADAS al cerrar (migración 67; las pendientes van en total_transferencia_pendiente).';
comment on column public.turnos.total_transferencia_pendiente is
  'Foto del cierre: transferencias de empresas pendientes de cobro al cerrar (migración 67).';

-- Cierres hechos con la 64: lo que no estaba cobrado al cerrar sale de total_transferencia.
update public.turnos t
set total_transferencia_pendiente = r.pendiente,
    total_transferencia = t.total_transferencia - r.pendiente
from (
  select t2.id,
         coalesce(sum(v.precio) filter (
           where v.medio_pago = 'transferencia'
             and (not v.anulada or v.anulada_tras_cierre)
             and (v.cobrada_en is null or v.cobrada_en > t2.cerrado_en)), 0) as pendiente
  from public.turnos t2
  left join public.ventas v on v.turno_id = t2.id
  where t2.cerrado_en is not null
  group by t2.id
) r
where r.id = t.id;

-- 4. cerrado_por de los cierres sin `cierre_turno` (esperado $ 0): del faltante o sobrante. Un cierre sin
--    ningún movimiento (esperado $ 0 y contado $ 0) queda en NULL.
update public.turnos t
set cerrado_por = m.usuario_id
from (
  select distinct on (me.turno_id) me.turno_id, me.usuario_id
  from public.movimientos_efectivo me
  where me.tipo::text in ('cierre_turno', 'faltante_cierre', 'sobrante_cierre') and me.turno_id is not null
  order by me.turno_id, me.id
) m
where m.turno_id = t.id and t.cerrado_en is not null and t.cerrado_por is null;


-- v_turnos: "Transferencia" y "Neto" solo con lo cobrado; la foto del pendiente al final.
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
  t.total_transferencia_pendiente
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

-- v_movimientos_fondos (la de la 64): el reverso del QR usa la marca, no la comparación de horas.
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

-- resumen_diario (misma firma): transferencia cobrada y flujo neto sin lo pendiente.
create or replace function public.resumen_diario(p_desde date default null, p_hasta date default null)
returns table (fecha date, cantidad_ventas bigint, total_ventas numeric, total_efectivo numeric, total_qr numeric,
               total_transferencia numeric, total_transferencia_pendiente numeric, total_gastos numeric,
               flujo_neto numeric, costo_certificados numeric, margen_bruto numeric, ventas_sin_stock bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  if p_desde is not null and p_hasta is not null and p_desde > p_hasta then
    raise exception 'La fecha "desde" no puede ser posterior a "hasta"' using errcode = '22023';
  end if;

  return query
  with vd as (
    select public.fecha_local(v.creado_en) as dia,
           count(*) as cantidad,
           sum(v.precio) as monto,
           -- Cada venta redondeada a 2 decimales, como la registra el kardex (migración 52).
           sum(round(v.costo_certificado, 2)) as costo,
           count(*) filter (where v.sin_stock) as sin_stock,
           sum(v.precio) filter (where v.medio_pago = 'transferencia' and v.cobrada_en is null) as pendiente
    from public.ventas v
    where not v.anulada
    group by 1
  ),
  pd as (
    select public.fecha_local(v.creado_en) as dia,
           sum(p.monto) filter (where p.medio = 'efectivo') as efectivo,
           sum(p.monto) filter (where p.medio = 'qr') as qr,
           -- Solo lo cobrado (migración 67): lo pendiente va en total_transferencia_pendiente.
           sum(p.monto) filter (where p.medio = 'transferencia' and v.cobrada_en is not null) as transferencia
    from public.ventas v
    join public.venta_pagos p on p.venta_id = v.id
    where not v.anulada
    group by 1
  ),
  gd as (
    select public.fecha_local(g.creado_en) as dia, sum(g.monto) as monto
    from public.gastos g
    where not g.anulado
    group by 1
  ),
  dias as (
    select vd.dia from vd union select gd.dia from gd
  )
  select
    d.dia,
    coalesce(vd.cantidad, 0)::bigint,
    coalesce(vd.monto, 0)::numeric(14,2),
    coalesce(pd.efectivo, 0)::numeric(14,2),
    coalesce(pd.qr, 0)::numeric(14,2),
    coalesce(pd.transferencia, 0)::numeric(14,2),
    coalesce(vd.pendiente, 0)::numeric(14,2),
    coalesce(gd.monto, 0)::numeric(14,2),
    -- Flujo neto = lo cobrado − gastos (las transferencias pendientes no suman, migración 67).
    (coalesce(vd.monto, 0) - coalesce(vd.pendiente, 0) - coalesce(gd.monto, 0))::numeric(14,2),
    coalesce(vd.costo, 0)::numeric(14,2),
    (coalesce(vd.monto, 0) - coalesce(vd.costo, 0))::numeric(14,2),
    coalesce(vd.sin_stock, 0)::bigint
  from dias d
  left join vd on vd.dia = d.dia
  left join pd on pd.dia = d.dia
  left join gd on gd.dia = d.dia
  where (p_desde is null or d.dia >= p_desde)
    and (p_hasta is null or d.dia <= p_hasta)
  order by d.dia;
end;
$$;

grant execute on function public.resumen_diario(date, date) to authenticated;

-- certificados_servicios_de_turno: transferencia solo cobradas y las pendientes aparte (columnas al final).
drop function public.certificados_servicios_de_turno(bigint);
create function public.certificados_servicios_de_turno(p_turno_id bigint)
returns table (agrupacion text, id bigint, nombre text, categoria_nombre text, condicional boolean,
               precio numeric, cantidad integer, anuladas integer, efectivo_cantidad integer,
               qr_cantidad integer, transferencia_cantidad integer, efectivo_total numeric,
               qr_total numeric, transferencia_total numeric,
               transferencia_pendiente_cantidad integer, transferencia_pendiente_total numeric)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno public.turnos;
  v_admin boolean;
begin
  perform public._exigir_usuario();
  v_admin := public.es_admin();
  if v_admin then
    if p_turno_id is null then
      raise exception 'Elegí el turno' using errcode = '22023';
    end if;
    select * into v_turno from public.turnos t where t.id = p_turno_id;
    if v_turno.id is null then
      raise exception 'El turno elegido no existe' using errcode = '22023';
    end if;
  else
    v_turno := public._turno_para_trabajar(p_turno_id, false);
  end if;

  return query
  with del_turno as (
    select v.id, v.servicio_id, v.certificado_id, v.sin_stock, v.anulada, v.medio_pago, v.precio,
           (v.medio_pago = 'transferencia' and v.cobrada_en is null) as pendiente
    from public.ventas v
    where v.turno_id = v_turno.id
  ),
  certificados as (
    select 'certificado'::text as agrupacion, c.id, c.nombre, null::text as categoria_nombre,
           c.condicional, null::numeric(12,2) as precio,
           (count(*) filter (where not d.anulada))::integer as cantidad,
           (count(*) filter (where d.anulada))::integer as anuladas,
           0 as efectivo_cantidad, 0 as qr_cantidad, 0 as transferencia_cantidad,
           null::numeric(14,2) as efectivo_total, null::numeric(14,2) as qr_total,
           null::numeric(14,2) as transferencia_total,
           0 as transferencia_pendiente_cantidad, null::numeric(14,2) as transferencia_pendiente_total,
           1 as grupo, null::text as orden_categoria
    from del_turno d
    join public.certificados c on c.id = d.certificado_id
    where not d.sin_stock
    group by c.id, c.nombre, c.condicional
  ),
  servicios as (
    select 'servicio'::text, s.id, s.nombre, cs.nombre, false, s.precio,
           (count(d.id) filter (where not d.anulada))::integer,
           (count(d.id) filter (where d.anulada))::integer,
           (count(d.id) filter (where not d.anulada and d.medio_pago = 'efectivo'))::integer,
           (count(d.id) filter (where not d.anulada and d.medio_pago = 'qr'))::integer,
           (count(d.id) filter (where not d.anulada and d.medio_pago = 'transferencia' and not d.pendiente))::integer,
           case when v_admin then coalesce(sum(d.precio) filter (
             where not d.anulada and d.medio_pago = 'efectivo'), 0) end::numeric(14,2),
           case when v_admin then coalesce(sum(d.precio) filter (
             where not d.anulada and d.medio_pago = 'qr'), 0) end::numeric(14,2),
           case when v_admin then coalesce(sum(d.precio) filter (
             where not d.anulada and d.medio_pago = 'transferencia' and not d.pendiente), 0) end::numeric(14,2),
           (count(d.id) filter (where not d.anulada and d.pendiente))::integer,
           case when v_admin then coalesce(sum(d.precio) filter (
             where not d.anulada and d.pendiente), 0) end::numeric(14,2),
           2, cs.nombre
    from public.servicios s
    join public.categorias_servicio cs on cs.id = s.categoria_id
    left join del_turno d on d.servicio_id = s.id
    group by s.id, s.nombre, s.precio, s.activo, cs.nombre, cs.activa
    having (s.activo and cs.activa) or count(d.id) > 0
  )
  select x.agrupacion, x.id, x.nombre, x.categoria_nombre, x.condicional, x.precio, x.cantidad,
         x.anuladas, x.efectivo_cantidad, x.qr_cantidad, x.transferencia_cantidad, x.efectivo_total,
         x.qr_total, x.transferencia_total, x.transferencia_pendiente_cantidad, x.transferencia_pendiente_total
  from (select * from certificados union all select * from servicios) x
  order by x.grupo, x.orden_categoria nulls first, x.nombre, x.id;
end;
$$;

grant execute on function public.certificados_servicios_de_turno(bigint) to authenticated;


-- cerrar_turno (misma firma): foto con la transferencia cobrada y la pendiente aparte; cerrado_por siempre.
create or replace function public.cerrar_turno(p_turno_id bigint, p_efectivo_contado numeric, p_observaciones text DEFAULT NULL::text)
 RETURNS turnos
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
      efectivo_cierre     = p_efectivo_contado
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

  -- 3. El total en QR entra a la cuenta transferencia de Fondos con este cierre: lo calcula v_movimientos_fondos
  --    desde la foto (total_qr), no hay nada que copiar.
  return v_turno;
end;
$function$;

-- 3. Impuestos: los que alcanzaban a `qr` (la transferencia de antes) alcanzan también la bancaria.
--    Solo las ventas nuevas: `venta_impuestos` es foto y no se recalcula.
update public.impuestos i
set medios = (select array_agg(m order by m) from unnest(i.medios || 'transferencia'::public.medio_pago) as u(m))
where 'qr' = any (i.medios) and not 'transferencia' = any (i.medios);

-- 5. Archivos de facturas A ---------------------------------------------------------------------------
-- Un archivo es de una sola factura y de un solo uso (factura o comprobante).
create unique index facturas_a_archivo_unico on public.facturas_a (archivo_path) where archivo_path is not null;
create unique index facturas_a_comprobante_unico on public.facturas_a (comprobante_path) where comprobante_path is not null;

drop function public._archivo_factura_a(text);

-- NULL o el path, validado: subido al bucket, en la carpeta de la empresa (`empresa/<id>/…`, la que usa
-- la pantalla), sin ser de otra factura y sin ser a la vez archivo y comprobante de la misma.
create function public._archivo_factura_a(p_path text, p_empresa_id bigint, p_factura_id bigint,
                                          p_es_comprobante boolean)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_path    text := nullif(btrim(p_path), '');
  v_carpeta text := format('empresa/%s/', p_empresa_id);
begin
  if v_path is null then
    return null;
  end if;
  if char_length(v_path) > 500 then
    raise exception 'El nombre del archivo es demasiado largo' using errcode = '22023';
  end if;
  if left(v_path, char_length(v_carpeta)) <> v_carpeta or char_length(v_path) = char_length(v_carpeta)
     or strpos(v_path, '..') > 0 then
    raise exception 'El archivo no es de la carpeta de esta empresa: subilo de nuevo desde la factura'
      using errcode = '22023';
  end if;
  if not exists (select 1 from storage.objects o where o.bucket_id = 'facturas-a' and o.name = v_path) then
    raise exception 'El archivo no está subido: volvé a subirlo' using errcode = '22023';
  end if;
  if exists (select 1 from public.facturas_a f
             where f.id is distinct from p_factura_id
               and (f.archivo_path = v_path or f.comprobante_path = v_path)) then
    raise exception 'Ese archivo ya está en otra factura: subí uno nuevo' using errcode = '22023';
  end if;
  if p_factura_id is not null and exists (
       select 1 from public.facturas_a f
       where f.id = p_factura_id
         and (case when p_es_comprobante then f.archivo_path else f.comprobante_path end) = v_path) then
    raise exception 'La factura y el comprobante del depósito tienen que ser archivos distintos'
      using errcode = '22023';
  end if;
  return v_path;
end;
$$;

revoke all on function public._archivo_factura_a(text, bigint, bigint, boolean) from public, anon, authenticated;

create or replace function public.crear_factura_a(p_empresa_id bigint, p_venta_ids bigint[], p_fecha date, p_numero text DEFAULT NULL::text, p_nota text DEFAULT NULL::text, p_archivo_path text DEFAULT NULL::text)
 RETURNS facturas_a
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_empresa public.empresas;
  v_factura public.facturas_a;
  v_ids     bigint[];
  v_numero  text := public._texto_opcional(p_numero, 50, 'El número de la factura');
  v_nota    text := public._texto_opcional(p_nota, 500, 'La nota');
  v_fecha   date;
  v_archivo text;
begin
  perform public._exigir_admin();
  v_fecha := public._fecha_factura_a(p_fecha);

  select * into v_empresa from public.empresas where id = p_empresa_id for share;
  if v_empresa.id is null then
    raise exception 'Elegí la empresa de la factura' using errcode = '22023';
  end if;
  v_archivo := public._archivo_factura_a(p_archivo_path, v_empresa.id, null, false);

  v_ids := public._ventas_para_factura_a(v_empresa.id, p_venta_ids, null);

  insert into public.facturas_a (empresa_id, numero, fecha, nota, archivo_path, creada_por)
  values (v_empresa.id, v_numero, v_fecha, v_nota, v_archivo, auth.uid())
  returning * into v_factura;

  update public.ventas set factura_a_id = v_factura.id where id = any (v_ids);

  return v_factura;
end;
$function$;

create or replace function public.adjuntar_archivo_factura_a(p_factura_id bigint, p_archivo_path text)
 RETURNS facturas_a
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_factura public.facturas_a;
  v_archivo text;
begin
  perform public._exigir_admin();
  v_factura := public._factura_a_para_cambiar(p_factura_id, false);
  v_archivo := public._archivo_factura_a(p_archivo_path, v_factura.empresa_id, v_factura.id, false);

  update public.facturas_a set archivo_path = v_archivo
  where id = v_factura.id
  returning * into v_factura;
  return v_factura;
end;
$function$;

create or replace function public.adjuntar_comprobante_factura_a(p_factura_id bigint, p_comprobante_path text)
 RETURNS facturas_a
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_factura     public.facturas_a;
  v_comprobante text;
begin
  perform public._exigir_admin();
  v_factura := public._factura_a_para_cambiar(p_factura_id, false);
  v_comprobante := public._archivo_factura_a(p_comprobante_path, v_factura.empresa_id, v_factura.id, true);
  if v_factura.depositada_en is null then
    raise exception 'El comprobante es del depósito: primero marcá la factura como depositada'
      using errcode = 'P0001';
  end if;

  update public.facturas_a set comprobante_path = v_comprobante
  where id = v_factura.id
  returning * into v_factura;
  return v_factura;
end;
$function$;

create or replace function public.marcar_factura_a_depositada(p_factura_id bigint, p_comprobante_path text DEFAULT NULL::text, p_nota text DEFAULT NULL::text)
 RETURNS facturas_a
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_factura     public.facturas_a;
  v_comprobante text;
  v_nota        text := public._texto_opcional(p_nota, 500, 'La nota del depósito');
begin
  perform public._exigir_admin();

  select * into v_factura from public.facturas_a where id = p_factura_id for update;
  if v_factura.id is null then
    raise exception 'La factura no existe' using errcode = '22023';
  end if;
  if v_factura.depositada_en is not null then
    raise exception 'La factura ya estaba marcada como depositada' using errcode = 'P0001';
  end if;
  v_comprobante := public._archivo_factura_a(p_comprobante_path, v_factura.empresa_id, v_factura.id, true);

  -- Bloquea sus ventas (mismo orden que el resto: factura → ventas) y mira las anuladas después.
  perform 1 from public.ventas v where v.factura_a_id = v_factura.id order by v.id for update;
  if not exists (select 1 from public.ventas v where v.factura_a_id = v_factura.id and not v.anulada) then
    raise exception 'La factura no tiene ventas sin anular: no hay nada que depositar' using errcode = 'P0001';
  end if;

  update public.ventas
  set cobrada_en = now(), cobrada_por = auth.uid(), cobro_factura_a_id = v_factura.id
  where factura_a_id = v_factura.id and not anulada and cobrada_en is null;

  update public.facturas_a
  set depositada_en = now(), depositada_por = auth.uid(), comprobante_path = v_comprobante,
      deposito_nota = v_nota
  where id = v_factura.id
  returning * into v_factura;

  return v_factura;
end;
$function$;

-- 6. Archivos sueltos del bucket (subidos y nunca guardados en una factura, o reemplazados): la pantalla
--    de Facturas A los borra por la API de Storage. Más de 1 día, así nunca toca una subida en curso.
create function public.archivos_facturas_a_sin_uso()
returns table (path text, subido_en timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  return query
  select o.name, o.created_at
  from storage.objects o
  where o.bucket_id = 'facturas-a'
    and o.name is not null
    and o.created_at < now() - interval '1 day'
    and not exists (select 1 from public.facturas_a f
                    where f.archivo_path = o.name or f.comprobante_path = o.name)
  order by o.created_at, o.name
  limit 1000;
end;
$$;

revoke all on function public.archivos_facturas_a_sin_uso() from public, anon;
grant execute on function public.archivos_facturas_a_sin_uso() to authenticated;

-- 7. detalle_movimiento_fondos (misma firma): monto por medio y la marca de anulada tras el cierre.
create or replace function public.detalle_movimiento_fondos(p_clave text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_fila    public.v_movimientos_fondos;
  v_turno   jsonb;
  v_factura jsonb;
  v_ventas  jsonb := '[]';
  v_cierre  timestamptz;
begin
  perform public._exigir_admin();
  if nullif(btrim(p_clave), '') is null then
    raise exception 'Elegí el movimiento' using errcode = '22023';
  end if;

  select * into v_fila from public.v_movimientos_fondos f where f.clave = p_clave;
  if v_fila.clave is null then
    raise exception 'El movimiento no existe' using errcode = '22023';
  end if;

  if v_fila.turno_id is not null then
    select jsonb_build_object('id', t.id, 'caja_id', t.caja_id, 'caja_nombre', c.nombre,
                              'abierto_en', t.abierto_en, 'cerrado_en', t.cerrado_en, 'total_qr', t.total_qr),
           t.cerrado_en
      into v_turno, v_cierre  -- v_cierre ya no decide nada (migración 67: anulada_tras_cierre)
    from public.turnos t join public.cajas c on c.id = t.caja_id
    where t.id = v_fila.turno_id;
  end if;

  if v_fila.factura_a_id is not null then
    select jsonb_build_object('id', f.id, 'empresa_id', f.empresa_id, 'empresa_razon_social', e.razon_social,
                              'empresa_cuit', e.cuit, 'numero', f.numero, 'fecha', f.fecha, 'nota', f.nota,
                              'archivo_path', f.archivo_path, 'depositada_en', f.depositada_en,
                              'depositada_por_nombre', dp.nombre_completo,
                              'comprobante_path', f.comprobante_path, 'deposito_nota', f.deposito_nota)
      into v_factura
    from public.facturas_a f
    join public.empresas e on e.id = f.empresa_id
    left join public.perfiles dp on dp.id = f.depositada_por
    where f.id = v_fila.factura_a_id;
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', x.id, 'creado_en', x.creado_en, 'patente', x.patente, 'servicio_nombre', x.servicio_nombre,
           'categoria_nombre', x.categoria_nombre, 'certificado_nombre', x.certificado_nombre,
           'condicional', x.condicional, 'precio', x.precio, 'monto', x.monto, 'medio', x.medio,
           'anulada', x.anulada, 'anulada_en', x.anulada_en, 'caja_nombre', x.caja_nombre,
           'usuario_nombre', x.usuario_nombre, 'cliente_transferencia', x.cliente_transferencia,
           'empresa_razon_social', x.empresa_razon_social, 'cobrada_en', x.cobrada_en,
           'cobrada_en_este_deposito', x.de_este_deposito) order by x.creado_en, x.id), '[]')
    into v_ventas
  from (
    select v.id, v.creado_en, v.patente, v.servicio_nombre, cs.nombre as categoria_nombre,
           cert.nombre as certificado_nombre, (v.condicional_servicio_id is not null) as condicional,
           v.precio,
           -- La parte de la venta en el medio de esta fila (en una mixta, no el precio entero).
           coalesce((select p.monto from public.venta_pagos p
                     where p.venta_id = v.id
                       and p.medio = case when p_clave like 'cierre_qr:%' or p_clave like '%:qr' then 'qr'
                                          when v_fila.cuenta = 'efectivo' then 'efectivo'
                                          else 'transferencia' end::public.medio_pago),
                    v.precio) as monto,
           coalesce(v.medio_pago::text, 'mixto') as medio,
           v.anulada, v.anulada_en, cj.nombre as caja_nombre, u.nombre_completo as usuario_nombre,
           v.cliente_transferencia::text as cliente_transferencia, e.razon_social as empresa_razon_social,
           v.cobrada_en,
           coalesce(v_fila.origen = 'deposito' and v.cobro_factura_a_id = v_fila.factura_a_id, false) as de_este_deposito
    from public.ventas v
    left join public.categorias_servicio cs on cs.id = v.categoria_id
    left join public.certificados cert on cert.id = v.certificado_id
    left join public.cajas cj on cj.id = v.caja_id
    left join public.perfiles u on u.id = v.usuario_id
    left join public.empresas e on e.id = v.empresa_id
    where case
            when p_clave like 'cierre_qr:%' then
              v.turno_id = v_fila.turno_id
              and exists (select 1 from public.venta_pagos p where p.venta_id = v.id and p.medio = 'qr')
              and (not v.anulada or v.anulada_tras_cierre)
            when v_fila.origen = 'deposito' then v.factura_a_id = v_fila.factura_a_id
            else v.id = v_fila.venta_id
          end
  ) x;

  return jsonb_build_object(
    'clave', v_fila.clave, 'cuenta', v_fila.cuenta, 'origen', v_fila.origen, 'tipo', v_fila.tipo,
    'sentido', v_fila.sentido, 'fecha', v_fila.fecha, 'descripcion', v_fila.descripcion,
    'nota', v_fila.nota, 'monto', v_fila.monto, 'usuario_nombre', v_fila.usuario_nombre,
    'turno', v_turno, 'factura', v_factura, 'ventas', v_ventas);
end;
$function$;
