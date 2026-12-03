-- Conteo del efectivo al cerrar un turno (decisión del negocio, 2026-12-02).
--
-- Hasta acá `cerrar_turno` devolvía a la caja de cambio exactamente el efectivo que el sistema esperaba
-- en el cajón (`_efectivo_en_caja`): nadie cargaba cuánta plata había de verdad, así que nunca se veía
-- un faltante ni un sobrante. Ahora el conteo es **obligatorio**:
--
-- * `cerrar_turno(p_turno_id, p_efectivo_contado, p_observaciones)`: el admin carga el efectivo que
--   contó en el cajón (>= 0, dos decimales, sin NaN; NULL → 22023 "Contá el efectivo de la caja…").
--   La firma vieja se borra: un cierre sin conteo ya no es posible.
-- * A la caja de cambio vuelve **lo contado** (es la plata que existe); si es 0 no se mueve nada.
-- * Foto del cierre en `turnos`: `efectivo_esperado` (lo que calculaba el sistema), `efectivo_contado`
--   y `diferencia_cierre` = contado − esperado (generada: negativa = faltante, positiva = sobrante).
--   `efectivo_cierre` sigue siendo lo que volvió a la caja de cambio (= contado en los cierres nuevos).
-- * Los turnos cerrados antes de esta migración quedan con `efectivo_esperado` = lo devuelto y
--   `efectivo_contado` NULL: no se contaron, así que no tienen diferencia (no se inventa que cuadraron).
-- * `v_turnos` suma al final `efectivo_esperado`, `efectivo_contado`, `diferencia_cierre`.
-- * El movimiento `cierre_turno` de la caja de cambio anota el faltante o sobrante en la nota.

alter table public.turnos
  add column efectivo_esperado numeric(12,2),
  add column efectivo_contado  numeric(12,2),
  add column diferencia_cierre numeric(12,2)
    generated always as (efectivo_contado - efectivo_esperado) stored;

alter table public.turnos
  add constraint turnos_efectivo_esperado_no_nan check (efectivo_esperado <> 'NaN'::numeric),
  add constraint turnos_efectivo_contado_valido
    check (efectivo_contado <> 'NaN'::numeric and efectivo_contado >= 0),
  -- Un conteo solo existe en un turno cerrado, con lo esperado al lado y devolviendo lo contado.
  add constraint turnos_conteo_coherente
    check (efectivo_contado is null
           or (cerrado_en is not null
               and efectivo_esperado is not null
               and efectivo_cierre = efectivo_contado));

-- Cierres anteriores: lo esperado es lo que se devolvió (no hubo conteo).
update public.turnos
set efectivo_esperado = efectivo_cierre
where cerrado_en is not null and efectivo_cierre is not null;

drop function public.cerrar_turno(bigint, text);

create function public.cerrar_turno(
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
  v_diferencia numeric(12,2);
  v_nota       text;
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

  if p_efectivo_contado > 0 then
    v_diferencia := v_turno.diferencia_cierre;
    v_nota := format('Cierre del turno #%s', v_turno.id)
      || case
           when v_diferencia < 0 then format(' (faltante de $ %s)', public._pesos(-v_diferencia))
           when v_diferencia > 0 then format(' (sobrante de $ %s)', public._pesos(v_diferencia))
           else ''
         end;
    perform public._mover_efectivo('cierre_turno', p_efectivo_contado, v_nota, v_turno.id);
  end if;

  return v_turno;
end;
$$;

revoke execute on function public.cerrar_turno(bigint, numeric, text) from public, anon;
grant execute on function public.cerrar_turno(bigint, numeric, text) to authenticated;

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
  t.total_transferencia,
  t.total_gastos,
  c.nombre                                                   as caja_nombre,
  (t.cerrado_en is null)                                     as abierto,
  coalesce(v.cantidad, 0)                                    as ventas_cantidad,
  coalesce(vp.efectivo, 0)::numeric(14,2)                    as ventas_efectivo,
  coalesce(vp.transferencia, 0)::numeric(14,2)               as ventas_transferencia,
  coalesce(v.total, 0)::numeric(14,2)                        as ventas_total,
  coalesce(g.total, 0)::numeric(14,2)                        as gastos_total,
  (coalesce(v.total, 0) - coalesce(g.total, 0))::numeric(14,2) as neto,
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
  t.diferencia_cierre
from public.turnos t
join public.cajas c on c.id = t.caja_id
left join public.perfiles ap on ap.id = t.abierto_por
left join lateral (
  select count(*) as cantidad, sum(ventas.precio) as total
  from public.ventas
  where ventas.turno_id = t.id and not ventas.anulada
) v on true
left join lateral (
  select sum(pg.monto) filter (where pg.medio = 'efectivo') as efectivo,
         sum(pg.monto) filter (where pg.medio = 'transferencia') as transferencia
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
