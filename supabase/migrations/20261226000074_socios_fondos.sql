-- =====================================================================
-- Migración 74: socios y fondos por socio (decisión del usuario, 2026-12-26).
--
-- El negocio tiene socios y la plata de cada caja va a uno de ellos. Fondos pasa a tener un **fondo
-- general** (lo de siempre: la caja de cambio y la cuenta transferencia) y un fondo por socio, cada
-- uno con su efectivo y su transferencia.
--
-- * `socios` (nombre ≤ 100 normalizado y único sin mayúsculas, `activo`, `saldo_efectivo` ≥ 0 que
--   solo mueven las RPC). CRUD del admin con grants por columna (nombre, activo); no se borran: se
--   desactivan. El cajero no los lee.
-- * `abrir_turno(p_caja_id, p_socio_id, p_efectivo_inicial)`: el socio es obligatorio (22023 "Elegí
--   el socio al que va la plata de esta caja") y activo (22023 "El socio no existe o está
--   desactivado"); `turnos.socio_id` (NULL en los turnos anteriores: van al fondo general). El efectivo
--   inicial **sale del efectivo del socio** (P0001 "No alcanza el efectivo de X: …"). Se borra la firma
--   anterior.
-- * Todo lo del turno va al socio: el cierre (efectivo contado —lo esperado + faltante/sobrante—, el QR
--   anotado y su diferencia), las transferencias cobradas al vender y los gastos del turno (del cajón o
--   por transferencia). Lo que se mueve después del cierre (anular una venta en efectivo, anular o
--   corregir un gasto) sale del socio o vuelve a él. Para eso `_mover_efectivo` (misma firma) busca el
--   socio del turno del movimiento (`p_turno_id`, el de la venta o el del gasto) y llama a la interna
--   nueva `_mover_efectivo_en(p_socio_id, …)` (NULL = fondo general: bloquea `caja_efectivo`; un socio:
--   bloquea su fila). `cerrar_turno`, `anular_venta`, `anular_gasto` y `corregir_gasto` no cambian.
-- * Fondo general: los gastos y compras del admin sin turno, las ventas con fecha pasada, los depósitos
--   de facturas A (las transferencias de empresas pendientes) y los turnos anteriores.
-- * `movimientos_efectivo` y `movimientos_fondos` con `socio_id` (NULL = general) y `traspaso_id`.
--   Tabla `traspasos_fondos` (cuenta, socio de origen o de destino —uno de los dos es el general—,
--   monto > 0, nota). RPC `traspaso_fondos(p_cuenta, p_monto, p_nota, p_desde_socio_id,
--   p_hacia_socio_id)`: socio → general o general → socio, en efectivo o transferencia; el origen no
--   queda en negativo.
-- * `movimiento_fondos(p_cuenta, p_tipo, p_monto, p_nota, p_socio_id = null)`: saldo inicial, ingreso
--   y retiro también en el fondo de un socio (se borra la firma anterior).
-- * `v_movimientos_fondos`: cada fila dice de qué fondo es (`socio_id`, `socio_nombre`, al final con
--   `traspaso_id`; origen `traspaso`). `v_movimientos_efectivo`, `v_turnos` y `v_movimientos_caja`
--   suman el socio al final.
-- * `resumen_fondos` devuelve una fila por fondo y cuenta (`socio_id` NULL = general, `socio_nombre`,
--   `socio_activo`): se borra la anterior.
-- * `resumen_gastos_socios(p_desde, p_hasta)`: gastos sin anular por socio (el general aparte).
-- =====================================================================

-- 1. Socios ----------------------------------------------------------------------------------------
create table public.socios (
  id             bigint generated always as identity primary key,
  nombre         text not null
    constraint socios_nombre_valido check (btrim(nombre) <> '' and char_length(nombre) <= 100),
  activo         boolean not null default true,
  saldo_efectivo numeric(12,2) not null default 0
    constraint socios_saldo_efectivo_valido check (saldo_efectivo <> 'NaN'::numeric and saldo_efectivo >= 0),
  creado_en      timestamptz not null default now()
);

comment on table public.socios is
  'Socios del negocio (migración 74): cada caja abierta es de un socio y su plata va al fondo del socio.';
comment on column public.socios.saldo_efectivo is
  'Efectivo del fondo del socio. Lo mueve solo _mover_efectivo_en (como caja_efectivo para el general).';

create unique index socios_nombre_unico on public.socios (lower(nombre));

create trigger socios_normalizar_nombre
  before insert or update of nombre on public.socios
  for each row execute function public.tg_normalizar_nombre();

alter table public.socios enable row level security;
create policy "admin lee socios" on public.socios
  for select to authenticated using ((select public.es_admin()));
create policy "admin crea socios" on public.socios
  for insert to authenticated with check ((select public.es_admin()));
create policy "admin edita socios" on public.socios
  for update to authenticated using ((select public.es_admin())) with check ((select public.es_admin()));
grant select on public.socios to authenticated;
grant insert (nombre), update (nombre, activo) on public.socios to authenticated;

-- 2. De qué socio es cada turno y cada movimiento ----------------------------------------------------
alter table public.turnos add column socio_id bigint references public.socios (id);
create index turnos_socio on public.turnos (socio_id);
comment on column public.turnos.socio_id is
  'Socio al que va la plata del turno (migración 74). NULL en los turnos anteriores: fondo general.';

create table public.traspasos_fondos (
  id             bigint generated always as identity primary key,
  cuenta         public.cuenta_fondos not null,
  desde_socio_id bigint references public.socios (id),
  hacia_socio_id bigint references public.socios (id),
  monto          numeric(12,2) not null
    constraint traspasos_fondos_monto_valido check (monto <> 'NaN'::numeric and monto > 0),
  nota           text not null
    constraint traspasos_fondos_nota_largo check (char_length(btrim(nota)) between 1 and 500),
  usuario_id     uuid not null references public.perfiles (id),
  creado_en      timestamptz not null default now(),
  -- Entre un socio y el fondo general (NULL), en cualquier sentido.
  constraint traspasos_fondos_un_socio check ((desde_socio_id is null) <> (hacia_socio_id is null))
);

comment on table public.traspasos_fondos is
  'Traspasos entre el fondo de un socio y el fondo general (migración 74). Cada uno deja dos filas en el libro.';

alter table public.traspasos_fondos enable row level security;
create policy "admin lee traspasos de fondos" on public.traspasos_fondos
  for select to authenticated using ((select public.es_admin()));
grant select on public.traspasos_fondos to authenticated;

alter table public.movimientos_efectivo
  add column socio_id    bigint references public.socios (id),
  add column traspaso_id bigint references public.traspasos_fondos (id);
alter table public.movimientos_fondos
  add column socio_id    bigint references public.socios (id),
  add column traspaso_id bigint references public.traspasos_fondos (id);

create index movimientos_efectivo_socio on public.movimientos_efectivo (socio_id, id);
create index movimientos_fondos_socio on public.movimientos_fondos (socio_id, cuenta);

comment on column public.movimientos_efectivo.socio_id is
  'Fondo del movimiento: NULL = general (la caja de cambio), si no el socio (migración 74). saldo_resultante es el de ese fondo.';

-- 3. Mover efectivo de un fondo ------------------------------------------------------------------------
create function public._mover_efectivo_en(
  p_socio_id    bigint,
  p_tipo        public.tipo_mov_efectivo,
  p_monto       numeric,
  p_nota        text default null,
  p_turno_id    bigint default null,
  p_venta_id    bigint default null,
  p_gasto_id    bigint default null,
  p_traspaso_id bigint default null
)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_saldo  numeric(12,2);
  v_nombre text;
  v_id     bigint;
begin
  perform public._validar_monto(abs(p_monto), 'El monto');

  if p_socio_id is null then
    -- Fondo general: la caja de cambio de siempre (mismos mensajes).
    select saldo into v_saldo from public.caja_efectivo where id = 1 for update;

    if v_saldo + p_monto < 0 then
      if public.es_admin() then
        raise exception 'No hay suficiente efectivo en la caja de cambio (disponible: $%, necesario: $%)',
          translate(to_char(v_saldo, 'FM9,999,999,990.00'), ',.', '.,'),
          translate(to_char(-p_monto, 'FM9,999,999,990.00'), ',.', '.,')
          using errcode = 'P0001';
      end if;
      raise exception 'No hay suficiente efectivo en la caja de cambio para este gasto. Avisale al administrador'
        using errcode = 'P0001';
    end if;

    v_saldo := v_saldo + p_monto;
    update public.caja_efectivo set saldo = v_saldo, actualizado_en = now() where id = 1;
  else
    select s.saldo_efectivo, s.nombre into v_saldo, v_nombre
    from public.socios s where s.id = p_socio_id for update;
    if v_nombre is null then
      raise exception 'El socio no existe' using errcode = '22023';
    end if;

    if v_saldo + p_monto < 0 then
      if public.es_admin() then
        raise exception 'No alcanza el efectivo de %: tiene $ % y se necesitan $ %',
          v_nombre, public._pesos(v_saldo), public._pesos(-p_monto)
          using errcode = 'P0001';
      end if;
      raise exception 'No hay suficiente efectivo para esta operación. Avisale al administrador'
        using errcode = 'P0001';
    end if;

    v_saldo := v_saldo + p_monto;
    update public.socios set saldo_efectivo = v_saldo where id = p_socio_id;
  end if;

  insert into public.movimientos_efectivo
    (tipo, monto, saldo_resultante, nota, usuario_id, turno_id, venta_id, gasto_id, socio_id, traspaso_id)
  values
    (p_tipo, p_monto, v_saldo, p_nota, auth.uid(), p_turno_id, p_venta_id, p_gasto_id, p_socio_id, p_traspaso_id)
  returning id into v_id;

  return v_id;
end;
$$;

revoke execute on function public._mover_efectivo_en(bigint, public.tipo_mov_efectivo, numeric, text, bigint,
  bigint, bigint, bigint) from public, anon, authenticated;

-- Misma firma de siempre: el fondo es el socio del turno del movimiento (el turno dado, el de la venta
-- o el del gasto); sin turno, o de un turno anterior a esta migración, el general.
create or replace function public._mover_efectivo(
  p_tipo     public.tipo_mov_efectivo,
  p_monto    numeric,
  p_nota     text default null,
  p_turno_id bigint default null,
  p_venta_id bigint default null,
  p_gasto_id bigint default null
)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno_id bigint;
  v_socio_id bigint;
begin
  v_turno_id := coalesce(
    p_turno_id,
    (select v.turno_id from public.ventas v where v.id = p_venta_id),
    (select g.turno_id from public.gastos g where g.id = p_gasto_id));
  if v_turno_id is not null then
    select t.socio_id into v_socio_id from public.turnos t where t.id = v_turno_id;
  end if;
  return public._mover_efectivo_en(v_socio_id, p_tipo, p_monto, p_nota, p_turno_id, p_venta_id, p_gasto_id);
end;
$$;

revoke execute on function public._mover_efectivo(public.tipo_mov_efectivo, numeric, text, bigint, bigint, bigint)
  from public, anon, authenticated;

-- 4. Abrir turno con socio ---------------------------------------------------------------------------
drop function public.abrir_turno(bigint, numeric);

create function public.abrir_turno(
  p_caja_id          bigint,
  p_socio_id         bigint,
  p_efectivo_inicial numeric
)
returns public.turnos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_caja  public.cajas;
  v_socio public.socios;
  v_turno public.turnos;
begin
  perform public._exigir_admin();
  perform public._validar_monto(p_efectivo_inicial, 'El efectivo inicial');

  if p_caja_id is null then
    raise exception 'Elegí la caja que vas a abrir' using errcode = '22023';
  end if;
  if p_socio_id is null then
    raise exception 'Elegí el socio al que va la plata de esta caja' using errcode = '22023';
  end if;
  select * into v_caja from public.cajas where id = p_caja_id;
  if v_caja.id is null or not v_caja.activa then
    raise exception 'La caja no existe o está desactivada' using errcode = '22023';
  end if;
  select * into v_socio from public.socios where id = p_socio_id;
  if v_socio.id is null or not v_socio.activo then
    raise exception 'El socio no existe o está desactivado' using errcode = '22023';
  end if;
  if exists (select 1 from public.turnos where caja_id = p_caja_id and cerrado_en is null) then
    raise exception 'La caja "%" ya tiene un turno abierto', v_caja.nombre using errcode = 'P0001';
  end if;

  begin
    insert into public.turnos (caja_id, efectivo_inicial, abierto_por, socio_id)
    values (p_caja_id, p_efectivo_inicial, auth.uid(), p_socio_id)
    returning * into v_turno;
  exception when unique_violation then
    raise exception 'La caja "%" se acaba de abrir en otro turno', v_caja.nombre using errcode = 'P0001';
  end;

  -- Sale del efectivo del socio (si no alcanza, se rechaza y no se abre nada).
  perform public._mover_efectivo('apertura_turno', -p_efectivo_inicial,
    format('Efectivo inicial del turno #%s (%s)', v_turno.id, v_caja.nombre), v_turno.id);

  return v_turno;
end;
$$;

revoke execute on function public.abrir_turno(bigint, bigint, numeric) from public, anon;
grant execute on function public.abrir_turno(bigint, bigint, numeric) to authenticated;

-- 5. Vistas ----------------------------------------------------------------------------------------
create or replace view public.v_movimientos_efectivo
with (security_invoker = true) as
select
  m.id,
  m.creado_en,
  m.tipo,
  m.monto,
  m.saldo_resultante,
  m.nota,
  m.usuario_id,
  p.nombre_completo as usuario_nombre,
  m.turno_id,
  m.venta_id,
  m.gasto_id,
  m.socio_id,
  s.nombre          as socio_nombre,
  m.traspaso_id
from public.movimientos_efectivo m
left join public.perfiles p on p.id = m.usuario_id
left join public.socios s on s.id = m.socio_id;

grant select on public.v_movimientos_efectivo to authenticated;

-- v_turnos (la de la 71) + el socio al final.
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
  coalesce(vp.transferencia, 0)::numeric(14,2)               as ventas_transferencia,
  coalesce(v.transferencia_pendiente, 0)::numeric(14,2)      as ventas_transferencia_pendiente,
  coalesce(v.total, 0)::numeric(14,2)                        as ventas_total,
  coalesce(g.total, 0)::numeric(14,2)                        as gastos_total,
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
  t.diferencia_qr,
  t.socio_id,
  so.nombre                                                  as socio_nombre
from public.turnos t
join public.cajas c on c.id = t.caja_id
left join public.perfiles ap on ap.id = t.abierto_por
left join public.perfiles cp on cp.id = t.cerrado_por
left join public.socios so on so.id = t.socio_id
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

-- v_movimientos_caja (la de la 66) + el socio del turno al final (al cajero le llega NULL: no lee
-- turnos ni socios).
create or replace view public.v_movimientos_caja
with (security_invoker = true) as
 select 'venta'::text as tipo,
    v.id,
    v.creado_en as fecha,
    public.fecha_local(v.creado_en) as fecha_local,
    v.turno_id,
    v.caja_id,
    c.nombre as caja_nombre,
    v.usuario_id,
    coalesce(p.nombre_completo, public.nombre_usuario(v.usuario_id)) as usuario_nombre,
    v.servicio_nombre as concepto,
    cs.nombre as detalle,
    coalesce(v.medio_pago::text, 'mixto'::text) as medio,
    v.precio as monto,
    v.patente,
    v.sin_stock,
    v.anulada,
    v.anulada_motivo as motivo_anulacion,
    null::text as nota,
    v.servicio_id,
    null::bigint as categoria_gasto_id,
    (select jsonb_agg(jsonb_build_object('medio', vp.medio, 'monto', vp.monto) order by vp.medio)
       from public.venta_pagos vp
      where vp.venta_id = v.id) as pagos,
    v.descuento_nombre,
    v.monto_descuento,
    v.precio_lista,
    null::bigint as reemplazado_por,
    null::bigint as corrige_a,
    v.cliente_transferencia::text as cliente_transferencia,
    v.empresa_id,
    v.cobrada_en,
    case when v.empresa_id is not null
         then coalesce(e.razon_social, public.nombre_empresa(v.empresa_id)) end as empresa_razon_social,
    t.socio_id,
    so.nombre as socio_nombre
   from public.ventas v
     join public.cajas c on c.id = v.caja_id
     left join public.perfiles p on p.id = v.usuario_id
     left join public.categorias_servicio cs on cs.id = v.categoria_id
     left join public.empresas e on e.id = v.empresa_id
     left join public.turnos t on t.id = v.turno_id
     left join public.socios so on so.id = t.socio_id
union all
 select 'gasto'::text as tipo,
    g.id,
    g.creado_en as fecha,
    public.fecha_local(g.creado_en) as fecha_local,
    g.turno_id,
    g.caja_id,
    c.nombre as caja_nombre,
    g.usuario_id,
    coalesce(p.nombre_completo, public.nombre_usuario(g.usuario_id)) as usuario_nombre,
    sub.nombre as concepto,
    rubro.nombre as detalle,
    g.fuente::text as medio,
    - g.monto as monto,
    null::text as patente,
    false as sin_stock,
    g.anulado as anulada,
    g.anulado_motivo as motivo_anulacion,
    g.nota,
    null::bigint as servicio_id,
    g.categoria_id as categoria_gasto_id,
    null::jsonb as pagos,
    null::text as descuento_nombre,
    null::numeric(12,2) as monto_descuento,
    null::numeric(12,2) as precio_lista,
    g.reemplazado_por,
    g.corrige_a,
    null::text as cliente_transferencia,
    null::bigint as empresa_id,
    null::timestamp with time zone as cobrada_en,
    null::text as empresa_razon_social,
    t.socio_id,
    so.nombre as socio_nombre
   from public.gastos g
     left join public.cajas c on c.id = g.caja_id
     left join public.perfiles p on p.id = g.usuario_id
     join public.categorias_gasto sub on sub.id = g.categoria_id
     left join public.categorias_gasto rubro on rubro.id = sub.padre_id
     left join public.turnos t on t.id = g.turno_id
     left join public.socios so on so.id = t.socio_id;

grant select on public.v_movimientos_caja to authenticated;

-- v_movimientos_fondos (la de la 71) + de qué fondo es cada fila y los traspasos. movimiento_fondos
-- devuelve su tipo de fila: se borra antes y se vuelve a crear con el socio.
drop function public.movimiento_fondos(public.cuenta_fondos, public.tipo_mov_fondos, numeric, text);

create or replace view public.v_movimientos_fondos
with (security_invoker = true) as
with libro as (
  -- QR: el cierre de cada turno, por el total en QR de la foto. Al socio del turno.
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
    null::bigint                                       as empresa_id,
    t.socio_id                                         as socio_id,
    null::bigint                                       as traspaso_id
  from public.turnos t
  join public.cajas c on c.id = t.caja_id
  where t.cerrado_en is not null and t.total_qr > 0

  union all
  -- QR: lo que no cuadró al contar el QR/Móvil del cierre (migración 71).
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
    null::bigint, null::bigint,
    t.socio_id, null::bigint
  from public.turnos t
  join public.cajas c on c.id = t.caja_id
  where t.cerrado_en is not null and t.diferencia_qr <> 0

  union all
  -- QR: ventas con fecha pasada (sin turno), una por venta en su fecha. Fondo general.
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
    null, null,
    null, null
  from public.venta_pagos p
  join public.ventas v on v.id = p.venta_id
  where p.medio = 'qr' and p.monto > 0 and v.turno_id is null

  union all
  -- QR: reverso de una venta que ya estaba en el libro (fecha pasada, o anulada después del cierre).
  -- Del mismo fondo donde entró: el socio del turno (o el general).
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
    null, null,
    t.socio_id, null
  from public.venta_pagos p
  join public.ventas v on v.id = p.venta_id
  left join public.turnos t on t.id = v.turno_id
  where p.medio = 'qr' and p.monto > 0 and v.anulada
    and (v.turno_id is null or v.anulada_tras_cierre)

  union all
  -- Transferencia: ventas cobradas al vender (consumidor final o empresa que pagó en el momento).
  -- Al socio del turno.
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
    v.factura_a_id, v.empresa_id,
    t.socio_id, null
  from public.ventas v
  left join public.empresas e on e.id = v.empresa_id
  left join public.turnos t on t.id = v.turno_id
  where v.medio_pago = 'transferencia' and v.cobrada_en is not null and v.cobro_factura_a_id is null

  union all
  -- Transferencia: el depósito de una factura A, por el total de las ventas que cobró. Fondo general
  -- (las transferencias de empresas pendientes van siempre al general).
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
    f.id, f.empresa_id,
    null, null
  from public.facturas_a f
  join public.empresas e on e.id = f.empresa_id
  join lateral (
    select count(*) as cantidad, sum(v.precio) as total
    from public.ventas v
    where v.cobro_factura_a_id = f.id
  ) d on true
  where f.depositada_en is not null and d.total > 0

  union all
  -- Transferencia: reverso de una venta cobrada que se anuló, en la fecha de la anulación. Del fondo
  -- donde entró: el general si la cobró un depósito, si no el socio del turno.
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
    v.factura_a_id, v.empresa_id,
    case when v.cobro_factura_a_id is null then t.socio_id end, null
  from public.ventas v
  left join public.empresas e on e.id = v.empresa_id
  left join public.turnos t on t.id = v.turno_id
  where v.medio_pago = 'transferencia' and v.anulada and v.cobrada_en is not null

  union all
  -- Gastos por transferencia (las compras de certificados, por su gasto automático). Del socio del
  -- turno; sin turno, del general.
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
    null, null,
    t.socio_id, null
  from public.gastos g
  join public.categorias_gasto sub on sub.id = g.categoria_id
  left join public.categorias_gasto rubro on rubro.id = sub.padre_id
  left join public.compras_certificado c on c.gasto_id = g.id
  left join public.certificados cert on cert.id = c.certificado_id
  left join public.turnos t on t.id = g.turno_id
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
    null, null,
    t.socio_id, null
  from public.gastos g
  join public.categorias_gasto sub on sub.id = g.categoria_id
  left join public.categorias_gasto rubro on rubro.id = sub.padre_id
  left join public.compras_certificado c on c.gasto_id = g.id
  left join public.certificados cert on cert.id = c.certificado_id
  left join public.turnos t on t.id = g.turno_id
  where g.fuente = 'transferencia' and g.anulado

  union all
  -- Movimientos manuales de transferencia y traspasos (migración 74), del fondo de la fila.
  select
    m.cuenta,
    format('manual:%s', lpad(m.id::text, 19, '0')),
    m.creado_en,
    case when m.traspaso_id is null then 'manual' else 'traspaso' end,
    m.tipo::text,
    case when m.tipo = 'retiro' then 'egreso' else 'ingreso' end,
    case
      when m.traspaso_id is not null and m.socio_id is null and m.monto < 0 then 'Pasado a ' || hs.nombre
      when m.traspaso_id is not null and m.socio_id is null then 'Recibido de ' || ds.nombre
      when m.traspaso_id is not null and m.monto < 0 then 'Pasado al fondo general'
      when m.traspaso_id is not null then 'Recibido del fondo general'
      when m.tipo = 'fondo_inicial' then 'Saldo inicial'
      when m.tipo = 'ingreso' then 'Ingreso'
      else 'Retiro'
    end,
    m.nota,
    m.monto,
    m.usuario_id,
    null, null, null, m.id,
    null, null,
    false, false,
    null, null,
    m.socio_id, m.traspaso_id
  from public.movimientos_fondos m
  left join public.traspasos_fondos tr on tr.id = m.traspaso_id
  left join public.socios ds on ds.id = tr.desde_socio_id
  left join public.socios hs on hs.id = tr.hacia_socio_id

  union all
  -- Efectivo: el libro de cada fondo (la caja de cambio es el del general), tal cual.
  select
    'efectivo'::public.cuenta_fondos,
    format('efectivo:%s', lpad(e.id::text, 19, '0')),
    e.creado_en,
    case
      when e.traspaso_id is not null then 'traspaso'
      when e.tipo in ('fondo_inicial', 'ingreso', 'retiro') then 'manual'
      when e.tipo = 'venta' then 'venta'
      when e.tipo = 'anulacion_venta' then 'venta_anulada'
      when e.tipo = 'gasto' then case when c.id is null then 'gasto' else 'compra' end
      when e.tipo = 'anulacion_gasto' then case when c.id is null then 'gasto_anulado' else 'compra_anulada' end
      else e.tipo::text
    end,
    e.tipo::text,
    case when e.tipo::text in ('fondo_inicial', 'ingreso', 'venta', 'anulacion_venta', 'cierre_turno',
                               'sobrante_cierre')
         then 'ingreso' else 'egreso' end,
    case
      when e.traspaso_id is not null and e.socio_id is null and e.monto < 0 then 'Pasado a ' || hs.nombre
      when e.traspaso_id is not null and e.socio_id is null then 'Recibido de ' || ds.nombre
      when e.traspaso_id is not null and e.monto < 0 then 'Pasado al fondo general'
      when e.traspaso_id is not null then 'Recibido del fondo general'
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
    coalesce(v.id is not null and v.medio_pago is null, false),
    coalesce(v.id is not null and v.turno_id is null, false),
    null, null,
    e.socio_id, e.traspaso_id
  from public.movimientos_efectivo e
  left join public.ventas v on v.id = e.venta_id
  left join public.gastos g on g.id = e.gasto_id
  left join public.categorias_gasto sub on sub.id = g.categoria_id
  left join public.categorias_gasto rubro on rubro.id = sub.padre_id
  left join public.compras_certificado c on c.gasto_id = g.id
  left join public.certificados cert on cert.id = c.certificado_id
  left join public.turnos t on t.id = e.turno_id
  left join public.traspasos_fondos tr on tr.id = e.traspaso_id
  left join public.socios ds on ds.id = tr.desde_socio_id
  left join public.socios hs on hs.id = tr.hacia_socio_id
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
  l.empresa_id,
  l.socio_id,
  so.nombre                                          as socio_nombre,
  l.traspaso_id
from libro l
left join public.perfiles u on u.id = l.usuario_id
left join public.cajas cj on cj.id = l.caja_id
left join public.socios so on so.id = l.socio_id
where (select public.es_admin());

grant select on public.v_movimientos_fondos to authenticated;

-- 6. Movimientos manuales y traspasos ---------------------------------------------------------------
create function public.movimiento_fondos(p_cuenta public.cuenta_fondos, p_tipo public.tipo_mov_fondos,
                                         p_monto numeric, p_nota text, p_socio_id bigint default null)
returns public.v_movimientos_fondos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nota   text;
  v_saldo  numeric;
  v_nombre text;
  v_id     bigint;
  v_clave  text;
  v_fila   public.v_movimientos_fondos;
begin
  perform public._exigir_admin();

  if p_cuenta is null then
    raise exception 'Elegí la cuenta (efectivo o transferencia)' using errcode = '22023';
  end if;
  if p_tipo is null then
    raise exception 'Elegí el tipo de movimiento' using errcode = '22023';
  end if;
  perform public._validar_monto(p_monto, 'El monto');
  v_nota := public._texto_obligatorio(p_nota, 'La nota es obligatoria');
  if char_length(v_nota) > 500 then
    raise exception 'La nota no puede superar los 500 caracteres' using errcode = '22023';
  end if;
  if p_socio_id is not null and not exists (select 1 from public.socios where id = p_socio_id) then
    raise exception 'El socio no existe' using errcode = '22023';
  end if;

  if p_cuenta = 'efectivo' and p_socio_id is null then
    -- La caja de cambio de siempre: misma regla (sin saldo negativo) y mismo libro.
    v_id := (public.movimiento_efectivo(p_tipo::text::public.tipo_mov_efectivo, p_monto, v_nota)).id;
    v_clave := format('efectivo:%s', lpad(v_id::text, 19, '0'));
  elsif p_cuenta = 'efectivo' then
    -- El efectivo del socio: misma regla, bloquea su fila.
    v_id := public._mover_efectivo_en(p_socio_id, p_tipo::text::public.tipo_mov_efectivo,
      case when p_tipo = 'retiro' then -p_monto else p_monto end, v_nota);
    v_clave := format('efectivo:%s', lpad(v_id::text, 19, '0'));
  else
    -- Serializa los movimientos manuales de la cuenta del fondo: el segundo retiro ve el primero.
    if p_socio_id is null then
      perform 1 from public.cuentas_fondos where cuenta = p_cuenta for update;
    else
      select nombre into v_nombre from public.socios where id = p_socio_id for update;
    end if;

    if p_tipo = 'retiro' then
      select coalesce(sum(f.monto), 0) into v_saldo
      from public.v_movimientos_fondos f
      where f.cuenta = p_cuenta and f.socio_id is not distinct from p_socio_id;

      if v_saldo - p_monto < 0 then
        if p_socio_id is null then
          raise exception 'No alcanza el saldo de transferencias: hay $ % y el retiro es de $ %',
            public._pesos(v_saldo), public._pesos(p_monto)
            using errcode = 'P0001';
        end if;
        raise exception 'No alcanza el saldo de transferencias de %: hay $ % y el retiro es de $ %',
          v_nombre, public._pesos(v_saldo), public._pesos(p_monto)
          using errcode = 'P0001';
      end if;
    end if;

    insert into public.movimientos_fondos (cuenta, tipo, monto, nota, usuario_id, socio_id)
    values (p_cuenta, p_tipo, case when p_tipo = 'retiro' then -p_monto else p_monto end, v_nota, auth.uid(),
            p_socio_id)
    returning id into v_id;
    v_clave := format('manual:%s', lpad(v_id::text, 19, '0'));
  end if;

  select * into v_fila from public.v_movimientos_fondos f where f.clave = v_clave;
  return v_fila;
end;
$$;

revoke execute on function public.movimiento_fondos(public.cuenta_fondos, public.tipo_mov_fondos, numeric, text,
  bigint) from public, anon;
grant execute on function public.movimiento_fondos(public.cuenta_fondos, public.tipo_mov_fondos, numeric, text,
  bigint) to authenticated;

create function public.traspaso_fondos(p_cuenta public.cuenta_fondos, p_monto numeric, p_nota text,
                                       p_desde_socio_id bigint default null,
                                       p_hacia_socio_id bigint default null)
returns public.traspasos_fondos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nota     text;
  v_socio_id bigint := coalesce(p_desde_socio_id, p_hacia_socio_id);
  v_nombre   text;
  v_saldo    numeric;
  v_traspaso public.traspasos_fondos;
begin
  perform public._exigir_admin();

  if p_cuenta is null then
    raise exception 'Elegí la cuenta (efectivo o transferencia)' using errcode = '22023';
  end if;
  if (p_desde_socio_id is null) = (p_hacia_socio_id is null) then
    raise exception 'Un traspaso es entre un socio y el fondo general: elegí el socio' using errcode = '22023';
  end if;
  perform public._validar_monto(p_monto, 'El monto');
  v_nota := public._texto_obligatorio(p_nota, 'La nota es obligatoria');
  if char_length(v_nota) > 500 then
    raise exception 'La nota no puede superar los 500 caracteres' using errcode = '22023';
  end if;

  -- Siempre el mismo orden de bloqueo: primero el general, después el socio.
  if p_cuenta = 'efectivo' then
    perform 1 from public.caja_efectivo where id = 1 for update;
  else
    perform 1 from public.cuentas_fondos where cuenta = p_cuenta for update;
  end if;
  select nombre into v_nombre from public.socios where id = v_socio_id for update;
  if v_nombre is null then
    raise exception 'El socio no existe' using errcode = '22023';
  end if;

  insert into public.traspasos_fondos (cuenta, desde_socio_id, hacia_socio_id, monto, nota, usuario_id)
  values (p_cuenta, p_desde_socio_id, p_hacia_socio_id, p_monto, v_nota, auth.uid())
  returning * into v_traspaso;

  if p_cuenta = 'efectivo' then
    -- Sale del origen (si no alcanza, se rechaza todo) y entra al destino.
    perform public._mover_efectivo_en(p_desde_socio_id, 'retiro', -p_monto, v_nota,
      null, null, null, v_traspaso.id);
    perform public._mover_efectivo_en(p_hacia_socio_id, 'ingreso', p_monto, v_nota,
      null, null, null, v_traspaso.id);
  else
    select coalesce(sum(f.monto), 0) into v_saldo
    from public.v_movimientos_fondos f
    where f.cuenta = p_cuenta and f.socio_id is not distinct from p_desde_socio_id;

    if v_saldo - p_monto < 0 then
      raise exception 'No alcanza el saldo de transferencias %: hay $ % y el traspaso es de $ %',
        case when p_desde_socio_id is null then 'del fondo general' else 'de ' || v_nombre end,
        public._pesos(v_saldo), public._pesos(p_monto)
        using errcode = 'P0001';
    end if;

    insert into public.movimientos_fondos (cuenta, tipo, monto, nota, usuario_id, socio_id, traspaso_id)
    values (p_cuenta, 'retiro', -p_monto, v_nota, auth.uid(), p_desde_socio_id, v_traspaso.id),
           (p_cuenta, 'ingreso', p_monto, v_nota, auth.uid(), p_hacia_socio_id, v_traspaso.id);
  end if;

  return v_traspaso;
end;
$$;

revoke execute on function public.traspaso_fondos(public.cuenta_fondos, numeric, text, bigint, bigint)
  from public, anon;
grant execute on function public.traspaso_fondos(public.cuenta_fondos, numeric, text, bigint, bigint)
  to authenticated;

-- 7. Resúmenes ----------------------------------------------------------------------------------------
drop function public.resumen_fondos(date, date);

create function public.resumen_fondos(p_desde date default null, p_hasta date default null)
returns table (
  socio_id             bigint,
  socio_nombre         text,
  socio_activo         boolean,
  cuenta               public.cuenta_fondos,
  saldo                numeric(14,2),
  ingresos             numeric(14,2),
  egresos              numeric(14,2),
  neto                 numeric(14,2),
  cantidad_movimientos bigint
)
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
  with fondos as (
    select null::bigint as id, 'Fondo general'::text as nombre, true as activo, 0 as orden
    union all
    select s.id, s.nombre, s.activo, 1 from public.socios s
  ),
  totales as (
    select f.socio_id, f.cuenta,
      sum(f.monto) as saldo,
      sum(f.monto) filter (where en_rango and f.sentido = 'ingreso') as ingresos,
      -sum(f.monto) filter (where en_rango and f.sentido = 'egreso') as egresos,
      sum(f.monto) filter (where en_rango) as neto,
      count(*) filter (where en_rango) as cantidad
    from public.v_movimientos_fondos f
    cross join lateral (
      select (p_desde is null or f.fecha_local >= p_desde)
         and (p_hasta is null or f.fecha_local <= p_hasta) as en_rango
    ) r
    group by f.socio_id, f.cuenta
  )
  select
    fo.id,
    fo.nombre,
    fo.activo,
    c.c,
    coalesce(t.saldo, 0)::numeric(14,2),
    coalesce(t.ingresos, 0)::numeric(14,2),
    coalesce(t.egresos, 0)::numeric(14,2),
    coalesce(t.neto, 0)::numeric(14,2),
    coalesce(t.cantidad, 0)
  from fondos fo
  cross join unnest(enum_range(null::public.cuenta_fondos)) as c(c)
  left join totales t on t.socio_id is not distinct from fo.id and t.cuenta = c.c
  order by fo.orden, not fo.activo, lower(fo.nombre), c.c;
end;
$$;

revoke execute on function public.resumen_fondos(date, date) from public, anon;
grant execute on function public.resumen_fondos(date, date) to authenticated;

-- Gastos sin anular por socio (el del turno del gasto) en el rango (día de negocio del gasto). El
-- general: gastos y compras del admin sin turno y los de turnos anteriores a esta migración.
create function public.resumen_gastos_socios(p_desde date default null, p_hasta date default null)
returns table (
  socio_id            bigint,
  socio_nombre        text,
  cantidad            bigint,
  total               numeric(14,2),
  total_efectivo      numeric(14,2),
  total_transferencia numeric(14,2)
)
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
  with fondos as (
    select null::bigint as id, 'Fondo general'::text as nombre, true as activo, 0 as orden
    union all
    select s.id, s.nombre, s.activo, 1 from public.socios s
  ),
  gastos as (
    select t.socio_id, g.monto, g.fuente
    from public.gastos g
    left join public.turnos t on t.id = g.turno_id
    where not g.anulado
      and (p_desde is null or public.fecha_local(g.creado_en) >= p_desde)
      and (p_hasta is null or public.fecha_local(g.creado_en) <= p_hasta)
  )
  select
    fo.id,
    fo.nombre,
    count(g.monto),
    coalesce(sum(g.monto), 0)::numeric(14,2),
    coalesce(sum(g.monto) filter (where g.fuente = 'efectivo'), 0)::numeric(14,2),
    coalesce(sum(g.monto) filter (where g.fuente = 'transferencia'), 0)::numeric(14,2)
  from fondos fo
  left join gastos g on g.socio_id is not distinct from fo.id
  -- Los socios desactivados solo si tienen gastos en el rango.
  group by fo.id, fo.nombre, fo.activo, fo.orden
  having fo.activo or count(g.monto) > 0
  order by fo.orden, lower(fo.nombre);
end;
$$;

revoke execute on function public.resumen_gastos_socios(date, date) from public, anon;
grant execute on function public.resumen_gastos_socios(date, date) to authenticated;
