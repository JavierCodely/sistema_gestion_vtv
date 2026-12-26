-- =====================================================================================================
-- 73 · La factura de ARCA de una empresa queda en "Facturas A" (decisión 2026-12-24)
--
-- La app `Facturacion/` ya factura a la empresa de la venta (migración 72). Ahora, cuando ARCA autoriza
-- una factura de ventas por transferencia de UNA empresa, la base la guarda sola en `facturas_a` (la
-- sección "Facturas A" del admin, migración 65): número de ARCA ("A 00003-00000012"; las pantallas y
-- el libro de Fondos le anteponen "Factura"), fecha, la empresa y sus ventas, sin depositar. El admin
-- marca el depósito ("Depositado") como siempre.
--
-- * `facturas_a.emision_id` (única, la emisión de ARCA), `emision_cae` y `emision_ambiente`
--   (homologación = de prueba): las tres juntas; NULL en las que carga el admin a mano. Al final de
--   `v_facturas_a`.
-- * `_facturacion_autorizar` (misma firma): después de escribir la factura en las ventas, llama a la
--   interna `_facturacion_factura_a_de_emision`: si ninguna venta está en una factura A, la crea; si
--   todas están en la MISMA factura A cargada a mano (sin emisión) y la emisión tiene todas sus ventas
--   sin anular, la completa (número de ARCA, CAE). Nunca falla por esto (ARCA ya autorizó).
-- * `_facturacion_preparar` (misma firma): una factura con ventas de empresa lleva solo ventas de esa
--   empresa, va a un cliente con su CUIT (doc 80) y no parte una factura A (todas sus ventas sin anular
--   juntas, o ninguna en factura A). Antes lo controlaba solo la pantalla.
-- * Una factura A emitida en ARCA no cambia sus ventas ni se elimina (`fijar_ventas_factura_a`,
--   `eliminar_factura_a`: P0001) y su número y fecha no se editan (`actualizar_factura_a`; la nota sí).
-- * `_facturacion_cambiar_ambiente`: al pasar a producción, las facturas A de homologación sin depositar
--   se borran (sus ventas quedan libres) y las depositadas quedan como cargadas a mano, sin número.
-- * `_facturacion_ventas(…, p_empresa_id bigint = null)`: filtra por empresa y devuelve al final
--   `factura_a_id`, `factura_a_numero`, `factura_a_depositada`.
-- * RPC nueva del contrato (son 26): `_facturacion_empresas(p_buscar text = null, p_empresa_id bigint =
--   null)` → (id, razon_social, cuit, activa, cliente_id, sin_facturar_cantidad, sin_facturar_total,
--   pendientes_cantidad, pendientes_total, facturas_cantidad, ultima_venta, facturas jsonb): el estado
--   de cada empresa para la pantalla "Empresas" de la app. Sin p_empresa_id: las activas y las que
--   tienen algo sin facturar o sin cobrar, hasta 200, primero las que tienen ventas sin facturar;
--   `facturas` NULL. Con p_empresa_id: esa empresa y `facturas` = sus últimas 50 facturas A
--   [{id, numero, fecha, total, pendiente, cantidad_ventas, estado ('pendiente'|'pagada'|'sin_ventas'),
--   depositada_en, emision_id, emision_ambiente}].
-- * Relleno: las facturas autorizadas antes de esta migración se pasan a `facturas_a` con la misma regla.
-- Orden de bloqueo: configuración → facturas_a → ventas → emisiones.
-- Copia para el SQL Editor: Facturacion/sql/07_facturacion_facturas_a.sql
-- =====================================================================================================

-- 1. facturas_a: la emisión de ARCA ------------------------------------------------------------------
alter table public.facturas_a
  add column emision_id       bigint references public.facturacion_emisiones (id),
  add column emision_cae      text,
  add column emision_ambiente text,
  add constraint facturas_a_emision_unica unique (emision_id),
  add constraint facturas_a_emision_coherente check (
    (emision_id is null) = (emision_cae is null) and (emision_id is null) = (emision_ambiente is null)
    and (emision_cae is null or emision_cae ~ '^\d{14}$')
    and (emision_ambiente is null or emision_ambiente in ('homologacion', 'produccion')));

comment on column public.facturas_a.emision_id is
  'La factura de ARCA que emitió la app Facturacion/ (migración 73); NULL si la cargó el admin a mano.';

-- CUIT con guiones, para los mensajes. Uso interno.
create function public._facturacion_cuit_texto(p_cuit text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case when p_cuit ~ '^\d{11}$'
              then substr(p_cuit, 1, 2) || '-' || substr(p_cuit, 3, 8) || '-' || substr(p_cuit, 11, 1)
              else p_cuit end
$$;

revoke all on function public._facturacion_cuit_texto(text) from public, anon, authenticated, service_role;

-- 2. La factura A de una emisión autorizada. Uso interno (lo llama _facturacion_autorizar con las
-- ventas y sus facturas A ya bloqueadas). Devuelve la factura A, o NULL si no corresponde.
create function public._facturacion_factura_a_de_emision(p_emision_id bigint)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  e            public.facturacion_emisiones;
  v_empresas   integer;
  v_sin        integer;
  v_empresa_id bigint;
  v_con_esta   integer;
  v_fas        integer;
  v_sin_fa     integer;
  v_fa_id      bigint;
  v_fa         public.facturas_a;
  v_numero     text;
begin
  select * into e from public.facturacion_emisiones where id = p_emision_id;
  if e.id is null or e.estado <> 'autorizada' or e.tipo <> 'factura' or e.prueba then
    return null;
  end if;
  select f.id into v_fa_id from public.facturas_a f where f.emision_id = e.id;
  if v_fa_id is not null then
    return v_fa_id;
  end if;

  select count(distinct v.empresa_id) filter (where v.cliente_transferencia = 'empresa'),
         count(*) filter (where v.cliente_transferencia is distinct from 'empresa'),
         min(v.empresa_id) filter (where v.cliente_transferencia = 'empresa'),
         count(*) filter (where v.factura_emision_id = e.id),
         count(distinct v.factura_a_id), count(*) filter (where v.factura_a_id is null),
         min(v.factura_a_id)
  into v_empresas, v_sin, v_empresa_id, v_con_esta, v_fas, v_sin_fa, v_fa_id
  from public.ventas v where v.id = any (e.venta_ids);
  -- Solo ventas de una empresa que todavía tienen esta factura.
  if v_empresas <> 1 or v_sin > 0 or v_con_esta <> cardinality(e.venta_ids) then
    return null;
  end if;

  v_numero := public._facturacion_clase(e.cbte_tipo) || ' '
              || public._facturacion_numero_texto(e.pto_vta, e.numero);

  if v_fas = 0 then
    insert into public.facturas_a (empresa_id, numero, fecha, creada_por, emision_id, emision_cae,
                                   emision_ambiente)
    values (v_empresa_id, v_numero, e.fecha, e.usuario_id, e.id, e.cae, e.ambiente)
    returning id into v_fa_id;
    update public.ventas set factura_a_id = v_fa_id where id = any (e.venta_ids);
    return v_fa_id;
  end if;

  -- Todas en la misma factura A cargada a mano, sin otras ventas sin anular: se completa.
  if v_fas = 1 and v_sin_fa = 0 then
    select * into v_fa from public.facturas_a where id = v_fa_id;
    if v_fa.emision_id is null and v_fa.empresa_id = v_empresa_id
       and not exists (select 1 from public.ventas v
                       where v.factura_a_id = v_fa.id and not v.anulada and v.id <> all (e.venta_ids)) then
      update public.facturas_a
      set emision_id = e.id, emision_cae = e.cae, emision_ambiente = e.ambiente, numero = v_numero
      where id = v_fa.id;
      return v_fa.id;
    end if;
  end if;
  return null;
end;
$$;

revoke all on function public._facturacion_factura_a_de_emision(bigint)
  from public, anon, authenticated, service_role;

-- 3. _facturacion_preparar (misma firma): ventas de empresa --------------------------------------------
create or replace function public._facturacion_preparar(
  p_venta_ids bigint[], p_cliente_id bigint, p_clase text, p_usuario_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_config    public.facturacion_configuracion;
  v_ids       bigint[];
  v_venta     public.ventas;
  v_cliente   public.facturacion_clientes;
  v_clase     text;
  v_cbte      smallint;
  v_total     numeric(12,2) := 0;
  v_neto      numeric(12,2);
  v_mayor     numeric(12,2);
  v_suma_neto numeric(12,2);
  v_desde     date;
  v_hasta     date;
  v_en_curso  bigint;
  v_id        bigint;
  v_empresas    integer;
  v_sin_empresa integer;
  v_empresa     public.empresas;
  v_facturas_a  integer;
  v_sin_fa      integer;
  v_factura_a   public.facturas_a;
begin
  perform public._facturacion_usuario(p_usuario_id);
  v_config := public._facturacion_config_lista();

  v_ids := array(select distinct x from unnest(coalesce(p_venta_ids, '{}')) x where x is not null order by x);
  if cardinality(v_ids) = 0 then
    raise exception 'Elegí al menos una venta para facturar' using errcode = '22023';
  end if;
  if cardinality(v_ids) > 50 then
    raise exception 'Una factura agrupa hasta 50 ventas: elegiste %', cardinality(v_ids)
      using errcode = '22023';
  end if;
  if p_clase is not null and upper(btrim(p_clase)) not in ('A', 'B') then
    raise exception 'La factura tiene que ser A o B' using errcode = '22023';
  end if;

  -- Ventas bloqueadas (en orden de id: sin abrazos mortales con otra preparación).
  for v_id in select x from unnest(v_ids) x order by x loop
    select * into v_venta from public.ventas where id = v_id for update;
    if v_venta.id is null then
      raise exception 'La venta N° % no existe', v_id using errcode = '22023';
    end if;
    if v_venta.factura_cae is not null then
      raise exception 'La venta N° % ya está facturada (Factura % %)', v_venta.id,
        public._facturacion_clase(v_venta.factura_tipo),
        public._facturacion_numero_texto(v_venta.factura_pto_vta, v_venta.factura_numero)
        using errcode = 'P0001';
    end if;
    if v_venta.anulada then
      raise exception 'La venta N° % está anulada: no se factura', v_venta.id using errcode = 'P0001';
    end if;
    if v_venta.turno_id is null then
      raise exception 'La venta N° % se cargó con fecha pasada: esas ventas no se facturan', v_venta.id
        using errcode = 'P0001';
    end if;
    if v_venta.precio <= 0 then
      raise exception 'La venta N° % es de $ 0: no se factura', v_venta.id using errcode = 'P0001';
    end if;
    v_en_curso := public._facturacion_en_curso_de_venta(v_venta.id, 'factura', null);
    if v_en_curso is not null then
      raise exception 'La venta N° % ya se está facturando en la emisión N° %: esperá que termine o reconciliala',
        v_venta.id, v_en_curso using errcode = 'P0001';
    end if;
    v_total := v_total + v_venta.precio;
    v_desde := least(v_desde, public.fecha_local(v_venta.creado_en));
    v_hasta := greatest(v_hasta, public.fecha_local(v_venta.creado_en));
  end loop;

  -- Clase según el cliente.
  if p_cliente_id is null then
    if upper(btrim(p_clase)) = 'A' then
      raise exception 'La Factura A necesita un cliente con CUIT que sea Responsable Inscripto o Monotributista: elegí el cliente'
        using errcode = 'P0001';
    end if;
    if v_total >= v_config.tope_identificacion then
      raise exception 'Desde $ % hay que identificar al consumidor final: elegí un cliente con CUIT o DNI',
        public._pesos(v_config.tope_identificacion) using errcode = 'P0001';
    end if;
    v_clase := 'B';
  else
    select * into v_cliente from public.facturacion_clientes where id = p_cliente_id;
    if v_cliente.id is null then
      raise exception 'El cliente no existe' using errcode = '22023';
    end if;
    if not v_cliente.activo then
      raise exception 'El cliente «%» está desactivado: activalo para facturarle', v_cliente.nombre
        using errcode = 'P0001';
    end if;
    v_clase := case when v_cliente.condicion_iva_id in (1, 6, 13, 16) then 'A' else 'B' end;
    if p_clase is not null and upper(btrim(p_clase)) <> v_clase then
      if v_clase = 'A' then
        raise exception '«%» es %: le corresponde Factura A, no B', v_cliente.nombre,
          public._facturacion_condicion_nombre(v_cliente.condicion_iva_id) using errcode = 'P0001';
      else
        raise exception '«%» es %: le corresponde Factura B. La Factura A es solo para clientes con CUIT que sean Responsables Inscriptos o Monotributistas',
          v_cliente.nombre, public._facturacion_condicion_nombre(v_cliente.condicion_iva_id)
          using errcode = 'P0001';
      end if;
    end if;
  end if;
  -- Ventas de una empresa (migración 73): una sola empresa por factura, a su CUIT, y sin partir una
  -- factura A que ya cargó el administrador (al autorizarse, la factura queda en "Facturas A").
  select count(distinct v.empresa_id) filter (where v.cliente_transferencia = 'empresa'),
         count(*) filter (where v.cliente_transferencia is distinct from 'empresa'),
         min(v.empresa_id) filter (where v.cliente_transferencia = 'empresa'),
         count(distinct v.factura_a_id), count(*) filter (where v.factura_a_id is null),
         min(v.factura_a_id)
  into v_empresas, v_sin_empresa, v_empresa.id, v_facturas_a, v_sin_fa, v_factura_a.id
  from public.ventas v where v.id = any (v_ids);
  if v_empresas > 0 then
    if v_empresas > 1 or v_sin_empresa > 0 then
      raise exception 'Elegiste ventas de distintas empresas (o mezcladas con ventas sin empresa): cada factura va a un solo cliente, facturá una empresa por vez'
        using errcode = 'P0001';
    end if;
    select * into v_empresa from public.empresas where id = v_empresa.id;
    if v_cliente.id is null or v_cliente.doc_tipo <> 80
       or lpad(v_cliente.doc_nro::text, 11, '0') <> v_empresa.cuit then
      raise exception 'Estas ventas son de % (CUIT %): facturalas a esa empresa, con su CUIT',
        v_empresa.razon_social, public._facturacion_cuit_texto(v_empresa.cuit) using errcode = 'P0001';
    end if;
    if v_facturas_a > 0 then
      select * into v_factura_a from public.facturas_a where id = v_factura_a.id;
      if v_facturas_a > 1 or v_sin_fa > 0 then
        raise exception 'Algunas de estas ventas ya están en una factura A del administrador y otras no: facturá juntas las ventas de cada factura A'
          using errcode = 'P0001';
      end if;
      if v_factura_a.emision_id is not null then
        raise exception 'Estas ventas ya están en la factura % de %', v_factura_a.numero, v_empresa.razon_social
          using errcode = 'P0001';
      end if;
      if exists (select 1 from public.ventas v
                 where v.factura_a_id = v_factura_a.id and not v.anulada and v.id <> all (v_ids)) then
        raise exception 'La factura A N° % de % (cargada por el administrador) tiene más ventas: elegilas todas y facturalas en una sola factura',
          v_factura_a.id, v_empresa.razon_social using errcode = 'P0001';
      end if;
    end if;
  end if;

  v_cbte := case v_clase when 'A' then 1 else 6 end;

  v_neto := round(v_total / 1.21, 2);

  -- Agrupada: cada venta su parte; la de mayor precio absorbe el redondeo y tiene que quedar con
  -- neto > 0 e IVA ≥ 0 (solo puede fallar con importes de centavos).
  if cardinality(v_ids) > 1 then
    select sum(round(v.precio / 1.21, 2)) filter (where rn < cardinality(v_ids)),
           max(v.precio) filter (where rn = cardinality(v_ids))
    into v_suma_neto, v_mayor
    from (select v.*, row_number() over (order by v.precio, v.id) as rn
          from public.ventas v where v.id = any (v_ids)) v;
    if v_neto - v_suma_neto <= 0 or v_neto - v_suma_neto > v_mayor then
      raise exception 'Estas ventas no se pueden agrupar en una factura (importes demasiado chicos): facturalas por separado'
        using errcode = 'P0001';
    end if;
  end if;

  -- Las preparadas viejas de estas ventas quedan reemplazadas.
  update public.facturacion_emisiones
  set estado = 'cancelada', mensaje = 'Reemplazada por una factura preparada después',
      actualizado_en = now(), actualizado_por = p_usuario_id
  where estado = 'preparada' and tipo = 'factura' and venta_ids && v_ids;

  insert into public.facturacion_emisiones (
    tipo, cbte_tipo, ambiente, cuit_emisor, pto_vta, venta_ids, cliente_id, doc_tipo, doc_nro,
    receptor_nombre, receptor_domicilio, condicion_iva_id, neto, iva, total, fecha_serv_desde,
    fecha_serv_hasta, usuario_id)
  values (
    'factura', v_cbte, v_config.ambiente, v_config.cuit, v_config.punto_venta, v_ids, v_cliente.id,
    coalesce(v_cliente.doc_tipo, 99), coalesce(v_cliente.doc_nro, 0), v_cliente.nombre,
    v_cliente.domicilio, coalesce(v_cliente.condicion_iva_id, 5), v_neto, v_total - v_neto, v_total,
    v_desde, v_hasta, p_usuario_id)
  returning id into v_id;
  return public._facturacion_emision(v_id);
end;
$$;

-- 4. _facturacion_autorizar (misma firma): la factura A de la empresa -----------------------------------
create or replace function public._facturacion_autorizar(
  p_id bigint, p_numero bigint, p_fecha date, p_cae text, p_cae_vto date,
  p_observaciones jsonb default '[]'
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e           public.facturacion_emisiones;
  v_venta_ids bigint[];
  v_venta     public.ventas;
  v_n         integer;
  v_i         integer := 0;
  v_acum      numeric(12,2) := 0;
  v_neto      numeric(12,2);
begin
  -- Orden de bloqueo (el de _facturacion_tomar): 2) ventas por id, 3) la emisión. Las ventas de una
  -- emisión no cambian después de prepararla, así que se pueden leer antes de bloquearla.
  select x.venta_ids into v_venta_ids from public.facturacion_emisiones x where x.id = p_id;
  -- Migración 73: las facturas A de esas ventas se bloquean antes que las ventas (orden de
  -- fijar_ventas_factura_a: factura → ventas).
  perform 1 from public.facturas_a f
  where f.id in (select v.factura_a_id from public.ventas v where v.id = any (coalesce(v_venta_ids, '{}')))
  order by f.id for update;
  perform 1 from public.ventas where id = any (coalesce(v_venta_ids, '{}')) order by id for update;
  e := public._facturacion_enviando(p_id);

  if e.numero is null then
    raise exception 'Registrá el número de la emisión N° % antes de autorizarla', e.id using errcode = 'P0001';
  end if;
  if p_numero is distinct from e.numero then
    raise exception 'El número autorizado (%) no es el registrado (%) para la emisión N° %',
      p_numero, e.numero, e.id using errcode = 'P0001';
  end if;
  if p_fecha is null then
    raise exception 'Falta la fecha del comprobante' using errcode = '22023';
  end if;
  if p_cae is null or p_cae !~ '^\d{14}$' then
    raise exception 'El CAE tiene que tener 14 números' using errcode = '22023';
  end if;
  if p_cae_vto is null then
    raise exception 'Falta el vencimiento del CAE' using errcode = '22023';
  end if;
  if p_observaciones is not null and jsonb_typeof(p_observaciones) <> 'array' then
    raise exception 'Las observaciones de ARCA tienen que ser una lista' using errcode = '22023';
  end if;

  if e.tipo = 'factura' and not e.prueba then
    -- Cada venta guarda su parte; la última (mayor precio, a igual precio mayor número) absorbe el
    -- redondeo: las partes suman exacto el neto y el IVA de la factura. Una venta anulada mientras
    -- se enviaba queda facturada igual (ARCA ya la autorizó) y pasa a "NC pendiente".
    v_n := cardinality(e.venta_ids);
    for v_venta in
      select * from public.ventas where id = any (e.venta_ids) order by precio, id for update
    loop
      v_i := v_i + 1;
      if v_venta.factura_cae is not null then
        raise exception 'La venta N° % ya tiene otra factura (CAE %)', v_venta.id, v_venta.factura_cae
          using errcode = 'P0001';
      end if;
      v_neto := case when v_i = v_n then e.neto - v_acum else round(v_venta.precio / 1.21, 2) end;
      v_acum := v_acum + v_neto;
      update public.ventas set
        factura_tipo = e.cbte_tipo, factura_pto_vta = e.pto_vta, factura_numero = p_numero,
        factura_cae = p_cae, factura_cae_vto = p_cae_vto, factura_fecha = p_fecha,
        factura_cliente_id = e.cliente_id, factura_neto = v_neto, factura_iva = v_venta.precio - v_neto,
        facturado_at = now(), factura_emision_id = e.id
      where id = v_venta.id;
    end loop;
    if v_i <> v_n then
      raise exception 'Faltan ventas de la emisión N° %', e.id using errcode = 'P0001';
    end if;
  elsif e.tipo = 'nota_credito' then
    select * into v_venta from public.ventas where id = e.venta_ids[1] for update;
    if v_venta.nc_cae is not null then
      raise exception 'La venta N° % ya tiene otra nota de crédito (CAE %)', v_venta.id, v_venta.nc_cae
        using errcode = 'P0001';
    end if;
    update public.ventas set
      nc_tipo = e.cbte_tipo, nc_pto_vta = e.pto_vta, nc_numero = p_numero, nc_cae = p_cae,
      nc_cae_vto = p_cae_vto, nc_fecha = p_fecha, nc_neto = e.neto, nc_iva = e.iva, nc_at = now(),
      nc_emision_id = e.id
    where id = v_venta.id;
  end if;

  update public.facturacion_emisiones set
    estado = 'autorizada', fecha = p_fecha, cae = p_cae, cae_vto = p_cae_vto,
    observaciones = coalesce(p_observaciones, '[]'), errores = '[]', mensaje = null,
    enviando_desde = null, actualizado_en = now()
  where id = e.id;

  -- Migración 73: la factura de ventas de una empresa queda en "Facturas A" (sin depositar).
  perform public._facturacion_factura_a_de_emision(e.id);
  return public._facturacion_emision(e.id);
end;
$$;

-- 5. _facturacion_cambiar_ambiente (misma firma): las facturas A de homologación ---------------------
create or replace function public._facturacion_cambiar_ambiente(p_ambiente text, p_confirmacion text, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_c        public.facturacion_configuracion;
  v_en_curso bigint;
begin
  perform public._facturacion_exigir_admin(p_usuario_id);
  if p_ambiente is null or p_ambiente not in ('homologacion', 'produccion') then
    raise exception 'Elegí el ambiente: homologación (pruebas) o producción' using errcode = '22023';
  end if;
  -- Orden de bloqueo: 1) configuración, 2) ventas por id, 3) emisiones (el de _facturacion_tomar).
  select * into v_c from public.facturacion_configuracion where id for update;
  if v_c.ambiente = p_ambiente then
    return public._facturacion_config();
  end if;

  if p_ambiente = 'produccion' then
    if p_confirmacion is distinct from 'Las facturas tendrán validez fiscal' then
      raise exception 'Para pasar a producción confirmá escribiendo exactamente: Las facturas tendrán validez fiscal'
        using errcode = 'P0001';
    end if;
    if cardinality(public._facturacion_config_faltan(v_c)) > 0 then
      raise exception 'Completá la configuración del emisor antes de pasar a producción: falta %',
        array_to_string(public._facturacion_config_faltan(v_c), ', ') using errcode = 'P0001';
    end if;
    -- Migración 73: las facturas A de homologación, antes que las ventas.
    perform 1 from public.facturas_a f where f.emision_ambiente = 'homologacion' order by f.id for update;
    -- Las ventas facturadas en homologación (se limpian abajo), antes que las emisiones.
    perform 1 from public.ventas v
    where v.factura_emision_id in (
      select e.id from public.facturacion_emisiones e where e.ambiente = 'homologacion')
    order by v.id
    for update of v;
  end if;

  select e.id into v_en_curso from public.facturacion_emisiones e
  where e.estado in ('enviando', 'a_confirmar') order by e.id limit 1 for update;
  if v_en_curso is not null then
    raise exception 'La emisión N° % está en curso: terminala o reconciliala antes de cambiar de ambiente',
      v_en_curso using errcode = 'P0001';
  end if;

  -- Lo preparado se arma de nuevo en el ambiente nuevo.
  update public.facturacion_emisiones
  set estado = 'cancelada', mensaje = 'Se cambió el ambiente de facturación: prepará la factura de nuevo',
      actualizado_en = now(), actualizado_por = p_usuario_id
  where estado = 'preparada';

  -- Al pasar a producción, lo facturado en homologación (sin validez fiscal) vuelve a quedar sin
  -- facturar. Las emisiones de homologación quedan en el historial.
  if p_ambiente = 'produccion' then
    -- Migración 73: las facturas A de homologación sin depositar se borran (sus ventas quedan libres
    -- para facturarlas de verdad); las depositadas quedan como cargadas a mano, sin número.
    update public.ventas v set factura_a_id = null
    where v.factura_a_id in (select f.id from public.facturas_a f
                             where f.emision_ambiente = 'homologacion' and f.depositada_en is null);
    delete from public.facturas_a f where f.emision_ambiente = 'homologacion' and f.depositada_en is null;
    update public.facturas_a f
    set emision_id = null, emision_cae = null, emision_ambiente = null, numero = null
    where f.emision_ambiente = 'homologacion';
    update public.ventas v set
      factura_tipo = null, factura_pto_vta = null, factura_numero = null, factura_cae = null,
      factura_cae_vto = null, factura_fecha = null, factura_cliente_id = null, factura_neto = null,
      factura_iva = null, facturado_at = null, factura_emision_id = null,
      nc_tipo = null, nc_pto_vta = null, nc_numero = null, nc_cae = null, nc_cae_vto = null,
      nc_fecha = null, nc_neto = null, nc_iva = null, nc_at = null, nc_emision_id = null
    where v.factura_emision_id in (
      select e.id from public.facturacion_emisiones e where e.ambiente = 'homologacion');
  end if;

  update public.facturacion_configuracion
  set ambiente = p_ambiente, actualizado_en = now(), actualizado_por = p_usuario_id
  where id;

  insert into public.facturacion_auditoria (usuario_id, accion, ambiente)
  values (p_usuario_id, 'cambiar_ambiente', p_ambiente);
  return public._facturacion_config();
end;
$$;

-- 6. _facturacion_ventas: filtro por empresa y la factura A de cada venta ------------------------------
drop function public._facturacion_ventas(text, date, date, uuid, bigint, integer);

create function public._facturacion_ventas(
  p_estado text,
  p_desde date default null,
  p_hasta date default null,
  p_vendedor uuid default null,
  p_cursor bigint default null,
  p_limite integer default 50,
  p_empresa_id bigint default null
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
  empresa_cliente_id bigint,
  factura_a_id bigint, factura_a_numero text, factura_a_depositada boolean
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
      v.cliente_transferencia::text, em.id, em.razon_social, em.cuit, fc.id,
      fa.id, fa.numero, fa.depositada_en is not null
    from public.ventas v
    left join public.perfiles pf on pf.id = v.usuario_id
    left join public.cajas c on c.id = v.caja_id
    left join public.empresas em on em.id = v.empresa_id
    left join public.facturacion_clientes fc
      on em.id is not null and fc.doc_tipo = 80 and fc.doc_nro = em.cuit::bigint and fc.activo
    left join public.facturas_a fa on fa.id = v.factura_a_id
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
      and (p_empresa_id is null or (v.cliente_transferencia = 'empresa' and v.empresa_id = p_empresa_id))
      and (p_cursor is null or v.id < p_cursor)
    order by v.id desc
    limit p_limite;
end;
$$;

-- 7. _facturacion_empresas: estado de facturación y cobro de cada empresa ------------------------------
create function public._facturacion_empresas(p_buscar text default null, p_empresa_id bigint default null)
returns table (
  id bigint, razon_social text, cuit text, activa boolean, cliente_id bigint,
  sin_facturar_cantidad integer, sin_facturar_total numeric, pendientes_cantidad integer,
  pendientes_total numeric, facturas_cantidad integer, ultima_venta timestamptz, facturas jsonb
)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_texto   text := public._texto_busqueda(btrim(coalesce(p_buscar, '')));
  v_digitos text := regexp_replace(coalesce(p_buscar, ''), '[^0-9]', '', 'g');
begin
  if char_length(btrim(coalesce(p_buscar, ''))) > 200 then
    raise exception 'La búsqueda no puede superar los 200 caracteres' using errcode = '22023';
  end if;

  return query
    select e.id, e.razon_social, e.cuit, e.activa, fc.id,
           coalesce(s.sin_facturar, 0)::integer, coalesce(s.sin_facturar_total, 0)::numeric(14,2),
           coalesce(s.pendientes, 0)::integer, coalesce(s.pendientes_total, 0)::numeric(14,2),
           (select count(*)::integer from public.facturas_a f where f.empresa_id = e.id),
           s.ultima_venta,
           case when p_empresa_id is null then null else (
             select coalesce(jsonb_agg(jsonb_build_object(
                      'id', f.id, 'numero', f.numero, 'fecha', f.fecha, 'total', coalesce(t.total, 0),
                      'pendiente', coalesce(t.pendiente, 0), 'cantidad_ventas', coalesce(t.cantidad, 0),
                      'estado', case
                                  when coalesce(t.pendientes, 0) > 0 then 'pendiente'
                                  when f.depositada_en is not null or coalesce(t.cantidad, 0) > 0
                                    then 'pagada'
                                  else 'sin_ventas' end,
                      'depositada_en', f.depositada_en, 'emision_id', f.emision_id,
                      'emision_ambiente', f.emision_ambiente)
                    order by f.depositada_en is not null, f.fecha desc, f.id desc), '[]'::jsonb)
             from (select * from public.facturas_a f0 where f0.empresa_id = e.id
                   order by f0.depositada_en is not null, f0.fecha desc, f0.id desc limit 50) f
             left join lateral (
               select count(*) filter (where not v.anulada)                                  as cantidad,
                      sum(v.precio) filter (where not v.anulada)                             as total,
                      sum(v.precio) filter (where not v.anulada and v.cobrada_en is null)    as pendiente,
                      count(*) filter (where not v.anulada and v.cobrada_en is null)         as pendientes
               from public.ventas v where v.factura_a_id = f.id
             ) t on true) end
    from public.empresas e
    left join public.facturacion_clientes fc
      on fc.doc_tipo = 80 and fc.doc_nro = e.cuit::bigint and fc.activo
    left join lateral (
      select count(*) filter (where v.factura_cae is null and not v.anulada and v.turno_id is not null
                                    and v.precio > 0)                                 as sin_facturar,
             sum(v.precio) filter (where v.factura_cae is null and not v.anulada and v.turno_id is not null
                                         and v.precio > 0)                            as sin_facturar_total,
             count(*) filter (where not v.anulada and v.cobrada_en is null)          as pendientes,
             sum(v.precio) filter (where not v.anulada and v.cobrada_en is null)     as pendientes_total,
             max(v.creado_en) filter (where not v.anulada)                           as ultima_venta
      from public.ventas v
      where v.cliente_transferencia = 'empresa' and v.empresa_id = e.id
    ) s on true
    where (p_empresa_id is null or e.id = p_empresa_id)
      and (v_texto = '' or strpos(public._texto_busqueda(e.razon_social), v_texto) > 0
           or (char_length(v_digitos) >= 2 and strpos(e.cuit, v_digitos) > 0))
      and (p_empresa_id is not null or e.activa or coalesce(s.sin_facturar, 0) > 0
           or coalesce(s.pendientes, 0) > 0)
    order by (coalesce(s.sin_facturar, 0) > 0) desc, (coalesce(s.pendientes, 0) > 0) desc,
             lower(e.razon_social), e.id
    limit 200;
end;
$$;

-- 8. Facturas A emitidas en ARCA: ventas, número y fecha fijos -----------------------------------------
create or replace function public.fijar_ventas_factura_a(p_factura_id bigint, p_venta_ids bigint[])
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
  if v_factura.emision_id is not null then
    raise exception 'La factura % se emitió en ARCA desde la facturación: sus ventas no se cambian', v_factura.numero
      using errcode = 'P0001';
  end if;
  v_ids := public._ventas_para_factura_a(v_factura.empresa_id, p_venta_ids, v_factura.id);

  update public.ventas set factura_a_id = null
  where factura_a_id = v_factura.id and id <> all (v_ids);
  update public.ventas set factura_a_id = v_factura.id
  where id = any (v_ids) and factura_a_id is null;

  return v_factura;
end;
$$;

create or replace function public.eliminar_factura_a(p_factura_id bigint)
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
  if v_factura.emision_id is not null then
    raise exception 'La factura % se emitió en ARCA desde la facturación: no se elimina (para anularla, la nota de crédito se emite desde la facturación)',
      v_factura.numero using errcode = 'P0001';
  end if;

  update public.ventas set factura_a_id = null where factura_a_id = v_factura.id;
  delete from public.facturas_a where id = v_factura.id;
  return v_factura;
end;
$$;

create or replace function public.actualizar_factura_a(p_factura_id bigint, p_fecha date, p_numero text DEFAULT NULL::text, p_nota text DEFAULT NULL::text)
 RETURNS facturas_a
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_factura public.facturas_a;
  v_numero  text;
  v_nota    text;
  v_fecha   date;
begin
  perform public._exigir_admin();
  v_numero := public._texto_libre(p_numero, 50, 'El número de la factura', false);
  v_nota := public._texto_libre(p_nota, 500, 'La nota', true);
  v_factura := public._factura_a_para_cambiar(p_factura_id, false);
  if v_factura.emision_id is not null then
    -- Emitida en ARCA: el número y la fecha son los de ARCA (la fecha puede ser posterior a hoy).
    if v_numero is distinct from v_factura.numero or p_fecha is distinct from v_factura.fecha then
      raise exception 'La factura % se emitió en ARCA desde la facturación: el número y la fecha no se cambian (la nota sí)',
        v_factura.numero using errcode = 'P0001';
    end if;
    v_fecha := v_factura.fecha;
  else
    v_fecha := public._fecha_factura_a(p_fecha);
  end if;

  update public.facturas_a set numero = v_numero, fecha = v_fecha, nota = v_nota
  where id = v_factura.id
  returning * into v_factura;
  return v_factura;
end;
$function$;

-- 9. v_facturas_a: la emisión al final -------------------------------------------------------------------
create or replace view public.v_facturas_a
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
  case
    when coalesce(t.pendientes, 0) > 0 then 'pendiente'
    when f.depositada_en is not null or coalesce(t.cantidad, 0) > 0 then 'pagada'
    else 'sin_ventas'
  end                                                  as estado,
  f.emision_id,
  f.emision_cae,
  f.emision_ambiente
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
) t on true
where (select public.es_admin());

comment on view public.v_facturas_a is
  'Facturas A con total (ventas sin anular), cobrado, pendiente y estado: pendiente (alguna venta sin anular sin cobrar), pagada (depositada, o con ventas sin anular todas cobradas) o sin_ventas (sin depositar y sin ventas sin anular). emision_* = la factura de ARCA que emitió la app Facturacion/ (migración 73). Solo admin.';

-- 10. Relleno: las facturas de empresas autorizadas antes de esta migración --------------------------
do $$
declare
  v_id bigint;
begin
  for v_id in
    select e.id from public.facturacion_emisiones e
    where e.estado = 'autorizada' and e.tipo = 'factura' and not e.prueba
    order by e.id
  loop
    perform public._facturacion_factura_a_de_emision(v_id);
  end loop;
end;
$$;

-- 11. Privilegios: las dos RPC del contrato, solo el rol de la app ---------------------------------
revoke all on function public._facturacion_ventas(text, date, date, uuid, bigint, integer, bigint)
  from public, anon, authenticated, service_role;
grant execute on function public._facturacion_ventas(text, date, date, uuid, bigint, integer, bigint)
  to facturacion_app;
revoke all on function public._facturacion_empresas(text, bigint)
  from public, anon, authenticated, service_role;
grant execute on function public._facturacion_empresas(text, bigint) to facturacion_app;
