-- =====================================================================
-- Migración 65: empresas, facturas A, Storage, detalle de Fondos y transferencias del turno —
-- decisiones del negocio, 2026-12-15 (el esquema está en la 64).
--
-- * Empresas (todos): `buscar_empresas(texto)` y `empresa_de_patente(patente)` (la empresa de la última
--   venta por transferencia de esa patente, para proponerla en la caja). La tabla es solo del admin.
-- * Facturas A (solo admin; documento que sube el admin, no es ARCA): una factura junta varias ventas
--   por transferencia de la misma empresa (sin anular, sin otra factura; cobradas o pendientes).
--   `crear_factura_a`, `fijar_ventas_factura_a` (mientras no esté depositada), `actualizar_factura_a`,
--   `adjuntar_archivo_factura_a`, `marcar_factura_a_depositada` (cobra todas sus ventas pendientes sin
--   anular; si ya estaban todas cobradas se marca igual, sin movimiento de dinero),
--   `adjuntar_comprobante_factura_a` y `eliminar_factura_a` (solo sin depositar; libera sus ventas).
--   Vistas `v_facturas_a` (con total, cobrado, pendiente y estado) y `v_ventas_empresas`;
--   `resumen_empresas()` (primero las que deben, de mayor deuda).
-- * Alerta de cobro: venta de empresa pendiente, sin anular, con 7 días o más desde la venta (día de
--   negocio): `ventas_empresa_vencidas()` y `cantidad_ventas_empresa_vencidas()` (badge del menú). Se
--   calcula al consultar: no hay cron que escriba en `alertas`.
-- * Storage: bucket privado `facturas-a` (10 MB; PDF, JPEG, PNG, WEBP). Solo un admin activo lee, sube,
--   reemplaza y borra. Las RPC que guardan un path exigen que el archivo exista en el bucket.
-- * Fondos: `detalle_movimiento_fondos(clave)` (de qué es una fila del libro).
-- * Turno: `transferencias_de_turno(turno)` (consumidor final / cada empresa, cobradas y pendientes;
--   el cajero ve solo cantidades, como en "Certificados y servicios").
-- =====================================================================

-- 1. Storage -----------------------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('facturas-a', 'facturas-a', false, 10485760,
        array['application/pdf', 'image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy "facturas-a: el admin lee" on storage.objects
  for select to authenticated
  using (bucket_id = 'facturas-a' and (select public.es_admin()));
create policy "facturas-a: el admin sube" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'facturas-a' and (select public.es_admin()));
create policy "facturas-a: el admin reemplaza" on storage.objects
  for update to authenticated
  using (bucket_id = 'facturas-a' and (select public.es_admin()))
  with check (bucket_id = 'facturas-a' and (select public.es_admin()));
create policy "facturas-a: el admin borra" on storage.objects
  for delete to authenticated
  using (bucket_id = 'facturas-a' and (select public.es_admin()));

-- Path de un archivo del bucket: NULL = sin archivo; si viene, tiene que estar subido. Uso interno.
create function public._archivo_factura_a(p_path text)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_path text := nullif(btrim(p_path), '');
begin
  if v_path is null then
    return null;
  end if;
  if char_length(v_path) > 500 then
    raise exception 'El nombre del archivo es demasiado largo' using errcode = '22023';
  end if;
  if not exists (select 1 from storage.objects o where o.bucket_id = 'facturas-a' and o.name = v_path) then
    raise exception 'El archivo no está subido: volvé a subirlo' using errcode = '22023';
  end if;
  return v_path;
end;
$$;

revoke execute on function public._archivo_factura_a(text) from public, anon, authenticated;

-- 2. Empresas para la caja -------------------------------------------------------------------------
-- Minúsculas y sin acentos, para buscar.
create function public._texto_busqueda(p_texto text)
returns text
language sql
immutable
set search_path = ''
as $$
  select translate(lower(coalesce(p_texto, '')), 'áàäâãéèëêíìïîóòöôõúùüûñç', 'aaaaaeeeeiiiiooooouuuunc')
$$;

revoke execute on function public._texto_busqueda(text) from public, anon, authenticated;

create function public.buscar_empresas(p_texto text)
returns table (id bigint, razon_social text, cuit text)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_texto  text := public._texto_busqueda(btrim(p_texto));
  v_digitos text := regexp_replace(coalesce(p_texto, ''), '[^0-9]', '', 'g');
begin
  perform public._exigir_usuario();
  if char_length(v_texto) < 2 then
    raise exception 'Escribí al menos 2 letras o números de la razón social o el CUIT' using errcode = '22023';
  end if;
  return query
    select e.id, e.razon_social, e.cuit
    from public.empresas e
    where e.activa
      and (strpos(public._texto_busqueda(e.razon_social), v_texto) > 0
           or (char_length(v_digitos) >= 2 and strpos(e.cuit, v_digitos) > 0))
    order by lower(e.razon_social), e.id
    limit 20;
end;
$$;

grant execute on function public.buscar_empresas(text) to authenticated;

create function public.empresa_de_patente(p_patente text)
returns table (id bigint, razon_social text, cuit text)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_patente text := public._normalizar_patente(p_patente);
begin
  perform public._exigir_usuario();
  if v_patente is null then
    raise exception 'Ingresá la patente del vehículo' using errcode = '22023';
  end if;
  return query
    select e.id, e.razon_social, e.cuit
    from public.ventas v
    join public.empresas e on e.id = v.empresa_id
    where v.patente = v_patente and v.cliente_transferencia = 'empresa' and not v.anulada and e.activa
    order by v.creado_en desc, v.id desc
    limit 1;
end;
$$;

grant execute on function public.empresa_de_patente(text) to authenticated;

-- 3. Facturas A ----------------------------------------------------------------------------------------
-- Ventas que puede llevar una factura (bloqueadas, en orden de id). Uso interno.
create function public._ventas_para_factura_a(p_empresa_id bigint, p_venta_ids bigint[], p_factura_id bigint)
returns bigint[]
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ids   bigint[];
  v_venta public.ventas;
  v_empresa text;
begin
  if p_venta_ids is null or cardinality(p_venta_ids) = 0 then
    raise exception 'Elegí al menos una venta para la factura' using errcode = '22023';
  end if;
  if array_position(p_venta_ids, null) is not null then
    raise exception 'Hay una venta inválida en la lista' using errcode = '22023';
  end if;
  select array_agg(distinct x order by x) into v_ids from unnest(p_venta_ids) x;
  select razon_social into v_empresa from public.empresas where id = p_empresa_id;

  if (select count(*) from public.ventas v where v.id = any (v_ids)) <> cardinality(v_ids) then
    raise exception 'Hay una venta que no existe en la lista' using errcode = '22023';
  end if;

  for v_venta in
    select v.* from public.ventas v where v.id = any (v_ids) order by v.id for update
  loop
    if v_venta.cliente_transferencia is distinct from 'empresa' or v_venta.empresa_id <> p_empresa_id then
      raise exception 'La venta #% no es una transferencia de %', v_venta.id, v_empresa using errcode = '22023';
    end if;
    if v_venta.factura_a_id is not null and v_venta.factura_a_id is distinct from p_factura_id then
      raise exception 'La venta #% ya está en otra factura', v_venta.id using errcode = 'P0001';
    end if;
    -- Una anulada solo puede seguir en la factura que ya la tenía (nunca entra a una nueva).
    if v_venta.anulada and (p_factura_id is null or v_venta.factura_a_id is distinct from p_factura_id) then
      raise exception 'La venta #% está anulada: no se puede facturar', v_venta.id using errcode = 'P0001';
    end if;
  end loop;

  return v_ids;
end;
$$;

revoke execute on function public._ventas_para_factura_a(bigint, bigint[], bigint) from public, anon, authenticated;

-- Fecha de una factura: obligatoria, desde 2000 y no futura. Uso interno.
create function public._fecha_factura_a(p_fecha date)
returns date
language plpgsql
stable
set search_path = ''
as $$
begin
  if p_fecha is null then
    raise exception 'Ingresá la fecha de la factura' using errcode = '22023';
  end if;
  if p_fecha < date '2000-01-01' or p_fecha > public.fecha_local(now()) then
    raise exception 'La fecha de la factura tiene que estar entre el 01/01/2000 y hoy' using errcode = '22023';
  end if;
  return p_fecha;
end;
$$;

revoke execute on function public._fecha_factura_a(date) from public, anon, authenticated;

-- Texto opcional con largo máximo: vacío = NULL. Uso interno.
create function public._texto_opcional(p_texto text, p_maximo int, p_nombre text)
returns text
language plpgsql
immutable
set search_path = ''
as $$
declare
  v text := nullif(btrim(p_texto), '');
begin
  if char_length(v) > p_maximo then
    raise exception '% no puede superar los % caracteres', p_nombre, p_maximo using errcode = '22023';
  end if;
  return v;
end;
$$;

revoke execute on function public._texto_opcional(text, int, text) from public, anon, authenticated;

-- Factura bloqueada para cambiarla. Uso interno.
create function public._factura_a_para_cambiar(p_factura_id bigint, p_sin_depositar boolean)
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_factura public.facturas_a;
begin
  select * into v_factura from public.facturas_a where id = p_factura_id for update;
  if v_factura.id is null then
    raise exception 'La factura no existe' using errcode = '22023';
  end if;
  if p_sin_depositar and v_factura.depositada_en is not null then
    raise exception 'La factura ya está depositada: no se pueden cambiar sus ventas ni quitarla'
      using errcode = 'P0001';
  end if;
  return v_factura;
end;
$$;

revoke execute on function public._factura_a_para_cambiar(bigint, boolean) from public, anon, authenticated;

create function public.crear_factura_a(
  p_empresa_id   bigint,
  p_venta_ids    bigint[],
  p_fecha        date,
  p_numero       text default null,
  p_nota         text default null,
  p_archivo_path text default null
)
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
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
  v_archivo := public._archivo_factura_a(p_archivo_path);

  v_ids := public._ventas_para_factura_a(v_empresa.id, p_venta_ids, null);

  insert into public.facturas_a (empresa_id, numero, fecha, nota, archivo_path, creada_por)
  values (v_empresa.id, v_numero, v_fecha, v_nota, v_archivo, auth.uid())
  returning * into v_factura;

  update public.ventas set factura_a_id = v_factura.id where id = any (v_ids);

  return v_factura;
end;
$$;

grant execute on function public.crear_factura_a(bigint, bigint[], date, text, text, text) to authenticated;

-- Reemplaza de una vez las ventas de la factura (agregar y quitar), mientras no esté depositada.
create function public.fijar_ventas_factura_a(p_factura_id bigint, p_venta_ids bigint[])
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_factura public.facturas_a;
  v_ids     bigint[];
begin
  perform public._exigir_admin();
  v_factura := public._factura_a_para_cambiar(p_factura_id, true);
  v_ids := public._ventas_para_factura_a(v_factura.empresa_id, p_venta_ids, v_factura.id);

  update public.ventas set factura_a_id = null
  where factura_a_id = v_factura.id and id <> all (v_ids);
  update public.ventas set factura_a_id = v_factura.id
  where id = any (v_ids) and factura_a_id is null;

  return v_factura;
end;
$$;

grant execute on function public.fijar_ventas_factura_a(bigint, bigint[]) to authenticated;

-- Número, fecha y nota (también de una depositada: no mueve dinero).
create function public.actualizar_factura_a(p_factura_id bigint, p_fecha date, p_numero text default null,
                                            p_nota text default null)
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_factura public.facturas_a;
  v_numero  text := public._texto_opcional(p_numero, 50, 'El número de la factura');
  v_nota    text := public._texto_opcional(p_nota, 500, 'La nota');
  v_fecha   date;
begin
  perform public._exigir_admin();
  v_fecha := public._fecha_factura_a(p_fecha);
  v_factura := public._factura_a_para_cambiar(p_factura_id, false);

  update public.facturas_a set numero = v_numero, fecha = v_fecha, nota = v_nota
  where id = v_factura.id
  returning * into v_factura;
  return v_factura;
end;
$$;

grant execute on function public.actualizar_factura_a(bigint, date, text, text) to authenticated;

-- Adjunta o reemplaza el archivo de la factura (NULL lo quita). El archivo viejo lo borra la UI.
create function public.adjuntar_archivo_factura_a(p_factura_id bigint, p_archivo_path text)
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_factura public.facturas_a;
  v_archivo text;
begin
  perform public._exigir_admin();
  v_archivo := public._archivo_factura_a(p_archivo_path);
  v_factura := public._factura_a_para_cambiar(p_factura_id, false);

  update public.facturas_a set archivo_path = v_archivo
  where id = v_factura.id
  returning * into v_factura;
  return v_factura;
end;
$$;

grant execute on function public.adjuntar_archivo_factura_a(bigint, text) to authenticated;

-- La empresa depositó: cobra todas las ventas pendientes sin anular de la factura (una fila en el libro
-- de transferencia por el total que cobró). Si ya estaban todas cobradas, se marca igual (sin dinero).
create function public.marcar_factura_a_depositada(p_factura_id bigint, p_comprobante_path text default null,
                                                   p_nota text default null)
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_factura     public.facturas_a;
  v_comprobante text;
  v_nota        text := public._texto_opcional(p_nota, 500, 'La nota del depósito');
begin
  perform public._exigir_admin();
  v_comprobante := public._archivo_factura_a(p_comprobante_path);

  select * into v_factura from public.facturas_a where id = p_factura_id for update;
  if v_factura.id is null then
    raise exception 'La factura no existe' using errcode = '22023';
  end if;
  if v_factura.depositada_en is not null then
    raise exception 'La factura ya estaba marcada como depositada' using errcode = 'P0001';
  end if;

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
$$;

grant execute on function public.marcar_factura_a_depositada(bigint, text, text) to authenticated;

-- Adjunta o reemplaza el comprobante del depósito (NULL lo quita). Solo de una factura depositada.
create function public.adjuntar_comprobante_factura_a(p_factura_id bigint, p_comprobante_path text)
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_factura     public.facturas_a;
  v_comprobante text;
begin
  perform public._exigir_admin();
  v_comprobante := public._archivo_factura_a(p_comprobante_path);
  v_factura := public._factura_a_para_cambiar(p_factura_id, false);
  if v_factura.depositada_en is null then
    raise exception 'El comprobante es del depósito: primero marcá la factura como depositada'
      using errcode = 'P0001';
  end if;

  update public.facturas_a set comprobante_path = v_comprobante
  where id = v_factura.id
  returning * into v_factura;
  return v_factura;
end;
$$;

grant execute on function public.adjuntar_comprobante_factura_a(bigint, text) to authenticated;

-- Quita una factura sin depositar: sus ventas quedan sin factura. Devuelve la fila borrada (la UI borra
-- su archivo del bucket con archivo_path).
create function public.eliminar_factura_a(p_factura_id bigint)
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_factura public.facturas_a;
begin
  perform public._exigir_admin();
  v_factura := public._factura_a_para_cambiar(p_factura_id, true);

  update public.ventas set factura_a_id = null where factura_a_id = v_factura.id;
  delete from public.facturas_a where id = v_factura.id;
  return v_factura;
end;
$$;

grant execute on function public.eliminar_factura_a(bigint) to authenticated;

-- 4. Vistas y reportes de la pantalla de empresas (solo admin) ---------------------------------------
create view public.v_ventas_empresas
with (security_invoker = true) as
select
  v.id,
  v.creado_en,
  public.fecha_local(v.creado_en)                                   as fecha_local,
  v.empresa_id,
  e.razon_social                                                    as empresa_razon_social,
  e.cuit                                                            as empresa_cuit,
  v.patente,
  v.servicio_id,
  v.servicio_nombre,
  cs.nombre                                                         as categoria_nombre,
  cert.nombre                                                       as certificado_nombre,
  (v.condicional_servicio_id is not null)                           as condicional,
  v.precio,
  v.turno_id,
  v.caja_id,
  cj.nombre                                                         as caja_nombre,
  v.usuario_id,
  u.nombre_completo                                                 as usuario_nombre,
  v.anulada,
  v.anulada_en,
  v.cobrada_en,
  v.cobrada_por,
  cp.nombre_completo                                                as cobrada_por_nombre,
  (v.cobrada_en is null and not v.anulada)                          as pendiente,
  (v.cobrada_en is not null and v.cobro_factura_a_id is null)       as cobrada_al_vender,
  v.factura_a_id,
  f.numero                                                          as factura_numero,
  v.cobro_factura_a_id,
  case when v.cobrada_en is null and not v.anulada
       then public.fecha_local(now()) - public.fecha_local(v.creado_en) end as dias_sin_cobrar,
  coalesce(v.cobrada_en is null and not v.anulada
           and public.fecha_local(now()) - public.fecha_local(v.creado_en) >= 7, false) as vencida
from public.ventas v
join public.empresas e on e.id = v.empresa_id
left join public.categorias_servicio cs on cs.id = v.categoria_id
left join public.certificados cert on cert.id = v.certificado_id
left join public.cajas cj on cj.id = v.caja_id
left join public.perfiles u on u.id = v.usuario_id
left join public.perfiles cp on cp.id = v.cobrada_por
left join public.facturas_a f on f.id = v.factura_a_id
where v.cliente_transferencia = 'empresa' and (select public.es_admin());

comment on view public.v_ventas_empresas is
  'Ventas por transferencia de empresas (solo admin, migración 65): cobradas/pendientes, factura A y días sin cobrar (vencida = 7 días o más). Paginar por id.';

grant select on public.v_ventas_empresas to authenticated;

create view public.v_facturas_a
with (security_invoker = true) as
select
  f.id,
  f.empresa_id,
  e.razon_social                                       as empresa_razon_social,
  e.cuit                                               as empresa_cuit,
  f.numero,
  f.fecha,
  f.nota,
  f.archivo_path,
  f.creada_por,
  cp.nombre_completo                                   as creada_por_nombre,
  f.creada_en,
  f.depositada_en,
  f.depositada_por,
  dp.nombre_completo                                   as depositada_por_nombre,
  f.comprobante_path,
  f.deposito_nota,
  (f.depositada_en is not null)                        as depositada,
  coalesce(t.cantidad, 0)::integer                     as cantidad_ventas,
  coalesce(t.anuladas, 0)::integer                     as cantidad_anuladas,
  coalesce(t.total, 0)::numeric(14,2)                  as total,
  coalesce(t.cobrado, 0)::numeric(14,2)                as cobrado,
  coalesce(t.pendiente, 0)::numeric(14,2)              as pendiente,
  coalesce(t.pendientes, 0)::integer                   as cantidad_pendientes,
  case when coalesce(t.pendientes, 0) > 0 then 'pendiente' else 'pagada' end as estado
from public.facturas_a f
join public.empresas e on e.id = f.empresa_id
left join public.perfiles cp on cp.id = f.creada_por
left join public.perfiles dp on dp.id = f.depositada_por
left join lateral (
  select count(*) filter (where not v.anulada)                              as cantidad,
         count(*) filter (where v.anulada)                                  as anuladas,
         sum(v.precio) filter (where not v.anulada)                         as total,
         sum(v.precio) filter (where not v.anulada and v.cobrada_en is not null) as cobrado,
         sum(v.precio) filter (where not v.anulada and v.cobrada_en is null)     as pendiente,
         count(*) filter (where not v.anulada and v.cobrada_en is null)          as pendientes
  from public.ventas v
  where v.factura_a_id = f.id
) t on true;

comment on view public.v_facturas_a is
  'Facturas A con total (ventas sin anular), cobrado, pendiente y estado (pendiente si alguna venta sin anular no está cobrada; pagada si no). Solo admin.';

grant select on public.v_facturas_a to authenticated;

create function public.resumen_empresas()
returns table (empresa_id bigint, razon_social text, cuit text, activa boolean,
               pendientes_cantidad integer, pendientes_total numeric,
               cobradas_cantidad integer, cobradas_total numeric,
               sin_factura_cantidad integer, vencidas_cantidad integer, ultima_venta timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  return query
  select e.id, e.razon_social, e.cuit, e.activa,
         coalesce(r.pend_cant, 0)::integer, coalesce(r.pend_total, 0)::numeric(14,2),
         coalesce(r.cob_cant, 0)::integer, coalesce(r.cob_total, 0)::numeric(14,2),
         coalesce(r.sin_factura, 0)::integer, coalesce(r.vencidas, 0)::integer,
         r.ultima
  from public.empresas e
  left join lateral (
    select count(*) filter (where v.cobrada_en is null)                     as pend_cant,
           sum(v.precio) filter (where v.cobrada_en is null)                as pend_total,
           count(*) filter (where v.cobrada_en is not null)                 as cob_cant,
           sum(v.precio) filter (where v.cobrada_en is not null)            as cob_total,
           count(*) filter (where v.factura_a_id is null)                   as sin_factura,
           count(*) filter (where v.cobrada_en is null
                              and public.fecha_local(now()) - public.fecha_local(v.creado_en) >= 7) as vencidas,
           max(v.creado_en)                                                 as ultima
    from public.ventas v
    where v.empresa_id = e.id and not v.anulada
  ) r on true
  order by (coalesce(r.pend_total, 0) > 0) desc, coalesce(r.pend_total, 0) desc, lower(e.razon_social), e.id;
end;
$$;

grant execute on function public.resumen_empresas() to authenticated;

-- 5. Alerta de cobro: 7 días o más desde la venta ----------------------------------------------------
create function public.ventas_empresa_vencidas()
returns table (venta_id bigint, creado_en timestamptz, fecha date, dias integer, empresa_id bigint,
               empresa_razon_social text, patente text, servicio_nombre text, precio numeric,
               factura_a_id bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  return query
  select v.id, v.creado_en, public.fecha_local(v.creado_en),
         (public.fecha_local(now()) - public.fecha_local(v.creado_en))::integer,
         v.empresa_id, e.razon_social, v.patente, v.servicio_nombre, v.precio, v.factura_a_id
  from public.ventas v
  join public.empresas e on e.id = v.empresa_id
  where v.cliente_transferencia = 'empresa' and v.cobrada_en is null and not v.anulada
    and public.fecha_local(now()) - public.fecha_local(v.creado_en) >= 7
  order by v.creado_en, v.id;
end;
$$;

grant execute on function public.ventas_empresa_vencidas() to authenticated;

create function public.cantidad_ventas_empresa_vencidas()
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  return (select count(*)::integer
          from public.ventas v
          where v.cliente_transferencia = 'empresa' and v.cobrada_en is null and not v.anulada
            and public.fecha_local(now()) - public.fecha_local(v.creado_en) >= 7);
end;
$$;

grant execute on function public.cantidad_ventas_empresa_vencidas() to authenticated;

-- 6. Transferencias del turno (resumen del cierre) ---------------------------------------------------
-- Una fila para consumidor final y una por empresa, con cobradas y pendientes (sin anuladas). El cajero
-- (turno abierto) ve las cantidades; los montos, solo el admin (NULL para el cajero). volatile:
-- _turno_para_trabajar bloquea el turno.
create function public.transferencias_de_turno(p_turno_id bigint)
returns table (cliente public.cliente_transferencia, empresa_id bigint, empresa_razon_social text,
               cobradas_cantidad integer, cobradas_total numeric,
               pendientes_cantidad integer, pendientes_total numeric)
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
  select v.cliente_transferencia, v.empresa_id, e.razon_social,
         (count(*) filter (where v.cobrada_en is not null))::integer,
         case when v_admin then coalesce(sum(v.precio) filter (where v.cobrada_en is not null), 0) end::numeric(14,2),
         (count(*) filter (where v.cobrada_en is null))::integer,
         case when v_admin then coalesce(sum(v.precio) filter (where v.cobrada_en is null), 0) end::numeric(14,2)
  from public.ventas v
  left join public.empresas e on e.id = v.empresa_id
  where v.turno_id = v_turno.id and v.medio_pago = 'transferencia' and not v.anulada
  group by v.cliente_transferencia, v.empresa_id, e.razon_social
  order by v.cliente_transferencia, lower(e.razon_social) nulls first, v.empresa_id;
end;
$$;

grant execute on function public.transferencias_de_turno(bigint) to authenticated;

-- 7. Detalle de una fila del libro de Fondos (solo admin) -------------------------------------------
-- jsonb: { clave, cuenta, origen, tipo, sentido, fecha, descripcion, nota, monto, usuario_nombre,
--          turno: {id, caja_id, caja_nombre, abierto_en, cerrado_en, total_qr} | null,
--          factura: {id, empresa_id, empresa_razon_social, empresa_cuit, numero, fecha, nota,
--                    archivo_path, depositada_en, depositada_por_nombre, comprobante_path,
--                    deposito_nota} | null,
--          ventas: [{id, creado_en, patente, servicio_nombre, categoria_nombre, certificado_nombre,
--                    condicional, precio, monto, medio, anulada, anulada_en, caja_nombre,
--                    usuario_nombre, cliente_transferencia, empresa_razon_social, cobrada_en,
--                    cobrada_en_este_deposito}] }
-- Cierre de QR: las ventas QR del turno que contó el cierre (monto = la parte en QR; las anuladas después
-- del cierre vienen con anulada = true). Depósito: todas las ventas de la factura
-- (cobrada_en_este_deposito = las que cobró ese depósito). Venta o su reverso: esa venta. Resto: [].
create function public.detalle_movimiento_fondos(p_clave text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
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
      into v_turno, v_cierre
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
           case when p_clave like 'cierre_qr:%' or p_clave like '%:qr'
                then (select p.monto from public.venta_pagos p where p.venta_id = v.id and p.medio = 'qr')
                else v.precio end as monto,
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
              and (not v.anulada or v.anulada_en > v_cierre)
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
$$;

grant execute on function public.detalle_movimiento_fondos(text) to authenticated;
