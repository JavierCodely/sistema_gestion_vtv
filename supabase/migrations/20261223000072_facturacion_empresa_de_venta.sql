-- =====================================================================================================
-- 72 · La empresa de la venta en la facturación (decisión 2026-12-23)
--
-- Una venta por transferencia de una EMPRESA (migración 64; la empresa la elige o la crea el cajero
-- con `crear_empresa`, migración 70) ya tiene la razón social y el CUIT. La app `Facturacion/` no los
-- veía: el facturador tenía que cargar a mano un cliente con los mismos datos para la Factura A.
--
-- Cambio de contrato de `_facturacion_ventas` (misma firma, columnas nuevas AL FINAL):
--   cliente_transferencia text   'consumidor_final' | 'empresa' | NULL (otro medio)
--   empresa_id            bigint  la empresa de la venta (NULL si no es transferencia de empresa)
--   empresa_razon_social  text    razón social actual de la empresa
--   empresa_cuit          text    CUIT (11 dígitos)
--   empresa_cliente_id    bigint  el cliente de facturación ACTIVO con ese CUIT (doc_tipo 80), si existe:
--                                  con él la app propone el cliente y la clase (A) sin cargar nada.
-- Si la empresa todavía no es cliente, la app lo da de alta con `_facturacion_guardar_cliente` (la
-- condición frente al IVA no está en `empresas`: la trae del padrón de ARCA o la elige el facturador).
--
-- El cliente y la empresa se relacionan por el CUIT (los dos son únicos por CUIT), sin FK: un cliente
-- de facturación también puede no ser una empresa del Sistema VTV y una empresa puede no facturarse.
-- Sigue siendo una de las 25 RPC del contrato, solo para el rol `facturacion_app`.
-- Copia para el SQL Editor: Facturacion/sql/06_facturacion_empresa_de_venta.sql
-- =====================================================================================================

drop function public._facturacion_ventas(text, date, date, uuid, bigint, integer);

create function public._facturacion_ventas(
  p_estado text,
  p_desde date default null,
  p_hasta date default null,
  p_vendedor uuid default null,
  p_cursor bigint default null,
  p_limite integer default 50
)
returns table (
  id bigint, creado_en timestamptz, fecha date, usuario_id uuid, vendedor text, caja_id bigint,
  caja_nombre text, servicio_nombre text, patente text, medio text, precio numeric, anulada boolean,
  anulada_en timestamptz, anulada_motivo text,
  factura_tipo smallint, factura_clase text, factura_pto_vta integer, factura_numero bigint,
  factura_numero_texto text, factura_cae text, factura_cae_vto date, factura_fecha date,
  factura_cliente_id bigint, factura_neto numeric, factura_iva numeric, facturado_at timestamptz,
  factura_emision_id bigint,
  nc_tipo smallint, nc_pto_vta integer, nc_numero bigint, nc_numero_texto text, nc_cae text,
  nc_cae_vto date, nc_fecha date, nc_neto numeric, nc_iva numeric, nc_at timestamptz,
  nc_emision_id bigint,
  emision_en_curso_id bigint, emision_en_curso_estado text,
  cliente_transferencia text, empresa_id bigint, empresa_razon_social text, empresa_cuit text,
  empresa_cliente_id bigint
)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  if p_estado is null or p_estado not in ('sin_facturar', 'facturadas', 'nc_pendiente') then
    raise exception 'Elegí qué ventas ver: sin facturar, facturadas o con nota de crédito pendiente'
      using errcode = '22023';
  end if;
  if p_desde is not null and p_hasta is not null and p_desde > p_hasta then
    raise exception 'La fecha "desde" no puede ser posterior a "hasta"' using errcode = '22023';
  end if;
  if p_limite is null or p_limite not between 1 and 500 then
    raise exception 'La cantidad por página tiene que estar entre 1 y 500' using errcode = '22023';
  end if;

  return query
    select
      v.id, v.creado_en, public.fecha_local(v.creado_en), v.usuario_id, pf.nombre_completo, v.caja_id,
      c.nombre, v.servicio_nombre, v.patente, coalesce(v.medio_pago::text, 'mixto'), v.precio,
      v.anulada, v.anulada_en, v.anulada_motivo,
      v.factura_tipo, public._facturacion_clase(v.factura_tipo), v.factura_pto_vta, v.factura_numero,
      public._facturacion_numero_texto(v.factura_pto_vta, v.factura_numero), v.factura_cae,
      v.factura_cae_vto, v.factura_fecha, v.factura_cliente_id, v.factura_neto, v.factura_iva,
      v.facturado_at, v.factura_emision_id,
      v.nc_tipo, v.nc_pto_vta, v.nc_numero, public._facturacion_numero_texto(v.nc_pto_vta, v.nc_numero),
      v.nc_cae, v.nc_cae_vto, v.nc_fecha, v.nc_neto, v.nc_iva, v.nc_at, v.nc_emision_id,
      ec.id, ec.estado,
      v.cliente_transferencia::text, em.id, em.razon_social, em.cuit, fc.id
    from public.ventas v
    left join public.perfiles pf on pf.id = v.usuario_id
    left join public.cajas c on c.id = v.caja_id
    left join public.empresas em on em.id = v.empresa_id
    left join public.facturacion_clientes fc
      on em.id is not null and fc.doc_tipo = 80 and fc.doc_nro = em.cuit::bigint and fc.activo
    left join lateral (
      select e.id, e.estado from public.facturacion_emisiones e
      where e.estado in ('enviando', 'a_confirmar') and e.venta_ids @> array[v.id]
        and e.tipo = case when p_estado = 'nc_pendiente' then 'nota_credito' else 'factura' end
      order by e.id limit 1
    ) ec on true
    where case p_estado
            when 'sin_facturar' then
              v.factura_cae is null and not v.anulada and v.turno_id is not null and v.precio > 0
            when 'facturadas' then v.factura_cae is not null
            else v.anulada and v.factura_cae is not null and v.nc_cae is null
          end
      and (p_desde is null or public.fecha_local(v.creado_en) >= p_desde)
      and (p_hasta is null or public.fecha_local(v.creado_en) <= p_hasta)
      and (p_vendedor is null or v.usuario_id = p_vendedor)
      and (p_cursor is null or v.id < p_cursor)
    order by v.id desc
    limit p_limite;
end;
$$;

-- Mismos permisos que antes (migración 62): solo el rol de la app.
revoke all on function public._facturacion_ventas(text, date, date, uuid, bigint, integer)
  from public, anon, authenticated, service_role;
grant execute on function public._facturacion_ventas(text, date, date, uuid, bigint, integer)
  to facturacion_app;
