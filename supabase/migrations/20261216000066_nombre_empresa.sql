-- =====================================================================
-- 66 · nombre_empresa(): razón social de la empresa de una venta para quien no lee `empresas`
-- (decisión 2026-12-16). La tabla `empresas` es solo del admin (RLS), así que el cajero veía "Empresa"
-- a secas en las listas de ventas, también en su propio historial. Como `nombre_usuario`:
--   · el admin, de cualquier empresa;
--   · los demás, solo de una empresa que figura en una venta de un turno ABIERTO (las ventas que ya
--     leen por RLS). De un turno cerrado, NULL: el cajero no ve nada de los turnos cerrados.
-- Devuelve solo la razón social (ni CUIT, ni contacto, ni nota).
-- `v_movimientos_caja` la suma al final como `empresa_razon_social`.
-- =====================================================================

create function public.nombre_empresa(p_empresa_id bigint)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_usuario();

  return (
    select e.razon_social
    from public.empresas e
    where e.id = p_empresa_id
      and (public.es_admin()
           or exists (select 1 from public.ventas v join public.turnos t on t.id = v.turno_id
                      where v.empresa_id = e.id and t.cerrado_en is null))
  -- security definer: lee `empresas` y `turnos` sin su RLS (solo admin); devuelve un nombre, nunca
  -- datos de la empresa ni del turno.
  );
end;
$$;

revoke all on function public.nombre_empresa(bigint) from public;
grant execute on function public.nombre_empresa(bigint) to authenticated;

-- v_movimientos_caja: la misma de la 64 con `empresa_razon_social` al final (NULL en gastos y en ventas
-- sin empresa). Para el admin sale del join; para los demás, de nombre_empresa.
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
         then coalesce(e.razon_social, public.nombre_empresa(v.empresa_id)) end as empresa_razon_social
   from public.ventas v
     join public.cajas c on c.id = v.caja_id
     left join public.perfiles p on p.id = v.usuario_id
     left join public.categorias_servicio cs on cs.id = v.categoria_id
     left join public.empresas e on e.id = v.empresa_id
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
    null::text as empresa_razon_social
   from public.gastos g
     left join public.cajas c on c.id = g.caja_id
     left join public.perfiles p on p.id = g.usuario_id
     join public.categorias_gasto sub on sub.id = g.categoria_id
     left join public.categorias_gasto rubro on rubro.id = sub.padre_id;

grant select on public.v_movimientos_caja to authenticated;
