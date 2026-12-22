-- Facturación: rol propio para la app Facturacion/ y arreglos de la auditoría de seguridad (2026-12-13)
-- sobre las migraciones 60 y 61 (que pueden estar aplicadas en la nube: no se editan).
--
-- 1. Rol propio `facturacion_app` en vez de la service_role. La app `Facturacion/` (Node) se conecta
--    directo a Postgres con este rol (pooler de Supabase) y SOLO puede ejecutar las 25 RPC
--    `_facturacion_*` del contrato: sin BYPASSRLS, sin herencia, sin pertenecer a ningún rol, sin
--    privilegios sobre tablas (las RPC son security definer y corren como su dueño). Se crea NOLOGIN:
--    la contraseña y el LOGIN los pone el admin a mano (`supabase/produccion/61_rol_facturacion.sql`);
--    en local, `supabase/seed.sql`. La service_role pierde el EXECUTE de esas RPC (ya no las usa nadie
--    con ella): la service_role queda solo para la Edge Function `admin-usuarios`.
-- 2. Permiso para facturar por usuario: `perfiles.puede_facturar` (los admin facturan siempre). Lo
--    escribe solo la Edge Function `admin-usuarios` (grant select/update por columna a service_role).
--    `_facturacion_usuario` devuelve además `puede_facturar` y rechaza (42501) a quien no puede, así
--    todas las RPC que reciben p_usuario_id lo exigen.
-- 3. `_facturacion_autorizar` respeta el orden de bloqueo único de la 61 (1. configuración, 2. ventas
--    por id, 3. emisiones): bloquea las ventas ANTES que la emisión (antes bloqueaba la emisión y
--    después las ventas). `_facturacion_cambiar_ambiente` también: al pasar a producción bloquea las
--    ventas facturadas en homologación antes de las emisiones (antes las actualizaba al final). Las
--    demás ya lo cumplen: `_facturacion_tomar`, `_preparar`, `_preparar_nc` (configuración → ventas →
--    emisiones), `_guardar_config`, `_preparar_prueba` (configuración → emisiones) y
--    `_registrar_numero`, `_rechazar`, `_sin_respuesta`, `_descartar_numero` (solo la emisión).
-- 4. `_facturacion_vendedores` cumple el contrato: usuarios con ventas facturables (sin CAE, sin anular,
--    con turno y precio > 0, el mismo criterio que `_facturacion_ventas('sin_facturar')`) o facturadas
--    (con CAE, anuladas o no). Antes contaba también anuladas sin factura.
-- 5. Logo sin SVG (un SVG puede llevar scripts y se imprime dentro del ticket): solo PNG, JPG, GIF o
--    WEBP. Un logo SVG ya guardado se borra (el admin carga otro en Configuración).
-- 6. `facturacion_en_homologacion()` (todos los usuarios activos): true si la facturación está en
--    homologación, así la app principal avisa que las facturas que muestran las ventas son de prueba.
--
-- =====================================================================================================
-- CONTRATO (cambios respecto de las migraciones 60 y 61)
--   Rol: `facturacion_app` (conexión directa a Postgres; en local
--       postgresql://facturacion_app:facturacion_local@127.0.0.1:54322/postgres). Llama las RPC con
--       nombres calificados y argumentos con nombre: `select * from public._facturacion_x(p_a => $1)`.
--   _facturacion_usuario(p_usuario_id uuid)
--       → setof (id uuid, email text, nombre_completo text, rol rol_usuario, activo boolean,
--                puede_facturar boolean) — 1 fila; puede_facturar siempre true (si no, no devuelve).
--       42501 "Tu usuario no existe o está desactivado…" (igual que antes) o
--       42501 "Tu usuario no está habilitado para facturar: pedile al administrador que lo habilite en Usuarios".
--   _facturacion_vendedores() → (misma firma) usuarios con ventas facturables o facturadas.
--   _facturacion_guardar_config (misma firma): logo solo data:image/(png|jpeg|gif|webp);base64,…
--       (22023 "El logo tiene que ser una imagen PNG, JPG, GIF o WEBP").
--   _facturacion_autorizar, _facturacion_cambiar_ambiente (mismas firmas): solo cambia el orden de bloqueo.
--   facturacion_en_homologacion() → boolean (authenticated; 42501 si el usuario está desactivado).
-- =====================================================================================================

-- -----------------------------------------------------------------------------------------------------
-- 1. Rol de la app Facturacion/
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  r record;
begin
  if not exists (select 1 from pg_roles where rolname = 'facturacion_app') then
    create role facturacion_app nologin noinherit nosuperuser nocreatedb nocreaterole noreplication
      nobypassrls;
  else
    -- Ya existe (en local sobrevive a `db reset`; en la nube, si se aplica de nuevo): se le quitan
    -- los atributos que no debe tener, sin tocar el LOGIN ni la contraseña que puso el admin.
    alter role facturacion_app noinherit nocreatedb nocreaterole;
    if exists (select 1 from pg_roles
               where rolname = 'facturacion_app' and (rolsuper or rolreplication or rolbypassrls)) then
      raise exception 'El rol facturacion_app ya existe con SUPERUSER, REPLICATION o BYPASSRLS: quitáselos (o borralo) antes de aplicar esta migración';
    end if;
    for r in
      select g.rolname from pg_auth_members m
      join pg_roles g on g.oid = m.roleid
      where m.member = (select oid from pg_roles where rolname = 'facturacion_app')
    loop
      execute format('revoke %I from facturacion_app', r.rolname);
    end loop;
  end if;
end;
$$;

grant usage on schema public to facturacion_app;

-- -----------------------------------------------------------------------------------------------------
-- 2. Permiso para facturar
-- -----------------------------------------------------------------------------------------------------
alter table public.perfiles add column puede_facturar boolean not null default false;
-- authenticated ya lee la tabla entera (migración 13, con la RLS de siempre: el propio perfil o admin).
-- La Edge Function admin-usuarios la lee y la escribe (migración 28: grants por columna).
grant select (puede_facturar), update (puede_facturar) on public.perfiles to service_role;

drop function public._facturacion_usuario(uuid);
create function public._facturacion_usuario(p_usuario_id uuid)
returns table (
  id uuid, email text, nombre_completo text, rol public.rol_usuario, activo boolean, puede_facturar boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_perfil public.perfiles;
begin
  select * into v_perfil from public.perfiles p where p.id = p_usuario_id;
  if v_perfil.id is null or not v_perfil.activo then
    raise exception 'Tu usuario no existe o está desactivado en el sistema de ventas: pedile al administrador que lo active'
      using errcode = '42501';
  end if;
  if v_perfil.rol <> 'admin' and not v_perfil.puede_facturar then
    raise exception 'Tu usuario no está habilitado para facturar: pedile al administrador que lo habilite en Usuarios'
      using errcode = '42501';
  end if;
  return query
    select v_perfil.id, v_perfil.email, v_perfil.nombre_completo, v_perfil.rol, v_perfil.activo, true;
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- 4. Vendedores: con ventas facturables o facturadas
-- -----------------------------------------------------------------------------------------------------
create or replace function public._facturacion_vendedores()
returns table (id uuid, nombre text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, p.nombre_completo
  from public.perfiles p
  where exists (select 1 from public.ventas v
                where v.usuario_id = p.id
                  and (v.factura_cae is not null
                       or (v.factura_cae is null and not v.anulada and v.turno_id is not null
                           and v.precio > 0)))
  order by p.nombre_completo, p.id
$$;

-- -----------------------------------------------------------------------------------------------------
-- 5. Logo sin SVG
-- -----------------------------------------------------------------------------------------------------
update public.facturacion_configuracion set logo = null
where id and logo is not null and logo !~ '^data:image/(png|jpeg|gif|webp);base64,';

alter table public.facturacion_configuracion
  drop constraint facturacion_configuracion_logo_check,
  add constraint facturacion_configuracion_logo_check check (
    char_length(logo) <= 300000 and logo ~ '^data:image/(png|jpeg|gif|webp);base64,');

-- Configuración: logo sin SVG (el resto, igual que en la 61).
create or replace function public._facturacion_guardar_config(p_datos jsonb, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_c        public.facturacion_configuracion;
  v_antes    public.facturacion_configuracion;
  v_clave    text;
  v_texto    text;
  v_numero   numeric;
  v_en_curso bigint;
begin
  perform public._facturacion_exigir_admin(p_usuario_id);
  if p_datos is null or jsonb_typeof(p_datos) <> 'object' then
    raise exception 'Faltan los datos de la configuración' using errcode = '22023';
  end if;
  if p_datos ? 'ambiente' then
    raise exception 'El ambiente no se cambia desde acá: usá «Pasar a producción» o «Volver a homologación»'
      using errcode = '22023';
  end if;
  select k into v_clave from jsonb_object_keys(p_datos) k
  where k not in ('cuit', 'razon_social', 'domicilio', 'iibb', 'inicio_actividades', 'condicion_iva',
                  'punto_venta', 'papel_mm', 'logo', 'impresora_modo', 'agente_url',
                  'impresora_nombre', 'tope_identificacion')
  limit 1;
  if v_clave is not null then
    raise exception 'Dato de configuración desconocido: %', v_clave using errcode = '22023';
  end if;

  -- Orden de bloqueo: primero la configuración, después las emisiones.
  select * into v_c from public.facturacion_configuracion where id for update;
  v_antes := v_c;

  if p_datos ? 'cuit' then
    v_c.cuit := nullif(regexp_replace(coalesce(p_datos ->> 'cuit', ''), '\D', '', 'g'), '');
    if v_c.cuit is not null and not public.cuit_valido(v_c.cuit) then
      raise exception 'El CUIT del emisor no es válido: revisá los 11 números' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'razon_social' then
    v_c.razon_social := public._facturacion_texto(p_datos ->> 'razon_social');
    if char_length(v_c.razon_social) > 200 then
      raise exception 'La razón social no puede superar los 200 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'domicilio' then
    v_c.domicilio := public._facturacion_texto(p_datos ->> 'domicilio');
    if char_length(v_c.domicilio) > 300 then
      raise exception 'El domicilio no puede superar los 300 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'iibb' then
    v_c.iibb := public._facturacion_texto(p_datos ->> 'iibb');
    if char_length(v_c.iibb) > 50 then
      raise exception 'Ingresos Brutos no puede superar los 50 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'inicio_actividades' then
    v_c.inicio_actividades := public._facturacion_fecha(p_datos ->> 'inicio_actividades',
      'La fecha de inicio de actividades no es válida');
    if v_c.inicio_actividades > public.fecha_local(now()) then
      raise exception 'La fecha de inicio de actividades no puede ser futura' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'condicion_iva' then
    v_c.condicion_iva := public._facturacion_texto(p_datos ->> 'condicion_iva');
    if v_c.condicion_iva is null then
      raise exception 'Ingresá la condición frente al IVA del emisor' using errcode = '22023';
    end if;
    if char_length(v_c.condicion_iva) > 100 then
      raise exception 'La condición frente al IVA no puede superar los 100 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'punto_venta' then
    v_numero := public._facturacion_entero(p_datos ->> 'punto_venta',
      'El punto de venta tiene que ser un número entre 1 y 99998');
    if v_numero is not null and v_numero not between 1 and 99998 then
      raise exception 'El punto de venta tiene que ser un número entre 1 y 99998' using errcode = '22023';
    end if;
    v_c.punto_venta := v_numero;
  end if;
  if p_datos ? 'papel_mm' then
    v_numero := public._facturacion_entero(p_datos ->> 'papel_mm', 'El papel tiene que ser de 58 u 80 mm');
    if v_numero is null or v_numero not in (58, 80) then
      raise exception 'El papel tiene que ser de 58 u 80 mm' using errcode = '22023';
    end if;
    v_c.papel_mm := v_numero;
  end if;
  if p_datos ? 'logo' then
    v_texto := nullif(btrim(coalesce(p_datos ->> 'logo', '')), '');
    if v_texto is not null then
      if char_length(v_texto) > 300000 then
        raise exception 'El logo es demasiado grande: usá una imagen más chica (hasta unos 200 KB)'
          using errcode = '22023';
      end if;
      -- Sin SVG: puede llevar scripts y el logo se imprime dentro del ticket.
      if v_texto !~ '^data:image/(png|jpeg|gif|webp);base64,[A-Za-z0-9+/=]+$' then
        raise exception 'El logo tiene que ser una imagen PNG, JPG, GIF o WEBP' using errcode = '22023';
      end if;
    end if;
    v_c.logo := v_texto;
  end if;
  if p_datos ? 'impresora_modo' then
    v_texto := p_datos ->> 'impresora_modo';
    if v_texto is null or v_texto not in ('navegador', 'agente') then
      raise exception 'Elegí cómo se imprime: desde el navegador o con el agente de impresión'
        using errcode = '22023';
    end if;
    v_c.impresora_modo := v_texto;
  end if;
  if p_datos ? 'agente_url' then
    -- Solo el agente de esta misma PC (nunca una dirección de la red ni de internet).
    v_texto := lower(nullif(btrim(coalesce(p_datos ->> 'agente_url', '')), ''));
    if v_texto is not null then
      if v_texto !~ '^http://(localhost|127\.0\.0\.1):[1-9][0-9]{0,4}/?$'
         or substring(v_texto from ':([0-9]+)/?$')::numeric > 65535 then
        raise exception 'La dirección del agente de impresión tiene que ser http://localhost:<puerto> o http://127.0.0.1:<puerto> (por ejemplo http://localhost:9100)'
          using errcode = '22023';
      end if;
      v_texto := rtrim(v_texto, '/');
    end if;
    v_c.agente_url := v_texto;
  end if;
  if p_datos ? 'impresora_nombre' then
    v_c.impresora_nombre := public._facturacion_texto(p_datos ->> 'impresora_nombre');
    if char_length(v_c.impresora_nombre) > 200 then
      raise exception 'El nombre de la impresora no puede superar los 200 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'tope_identificacion' then
    begin
      v_numero := (p_datos ->> 'tope_identificacion')::numeric;
    exception when others then
      raise exception 'El tope para identificar al consumidor final no es válido' using errcode = '22023';
    end;
    perform public._validar_monto(v_numero, 'El tope para identificar al consumidor final');
    v_c.tope_identificacion := v_numero;
  end if;

  -- CUIT y punto de venta fijan la numeración: no cambian con una emisión en curso, y lo preparado
  -- con los datos viejos se cancela (se prepara de nuevo).
  if (v_c.cuit, v_c.punto_venta) is distinct from (v_antes.cuit, v_antes.punto_venta) then
    select e.id into v_en_curso from public.facturacion_emisiones e
    where e.estado in ('enviando', 'a_confirmar') order by e.id limit 1 for update;
    if v_en_curso is not null then
      raise exception 'No se puede cambiar el CUIT ni el punto de venta mientras la emisión N° % está en curso: terminala o reconciliala primero',
        v_en_curso using errcode = 'P0001';
    end if;
    update public.facturacion_emisiones
    set estado = 'cancelada', mensaje = 'Se canceló porque cambió el CUIT o el punto de venta',
        actualizado_en = now(), actualizado_por = p_usuario_id
    where estado = 'preparada';
  end if;

  update public.facturacion_configuracion set
    cuit = v_c.cuit, razon_social = v_c.razon_social, domicilio = v_c.domicilio, iibb = v_c.iibb,
    inicio_actividades = v_c.inicio_actividades, condicion_iva = v_c.condicion_iva,
    punto_venta = v_c.punto_venta, papel_mm = v_c.papel_mm, logo = v_c.logo,
    impresora_modo = v_c.impresora_modo, agente_url = v_c.agente_url,
    impresora_nombre = v_c.impresora_nombre, tope_identificacion = v_c.tope_identificacion,
    actualizado_en = now(), actualizado_por = p_usuario_id
  where id;
  return public._facturacion_config();
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- 3. Orden de bloqueo: configuración → ventas → emisiones
-- -----------------------------------------------------------------------------------------------------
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
  return public._facturacion_emision(e.id);
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- 6. Ambiente visible en la app principal
-- -----------------------------------------------------------------------------------------------------
create function public.facturacion_en_homologacion()
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_usuario();
  return coalesce(
    (select c.ambiente = 'homologacion' from public.facturacion_configuracion c where c.id), true);
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Privilegios
-- -----------------------------------------------------------------------------------------------------
revoke all on function public.facturacion_en_homologacion() from public, anon;
grant execute on function public.facturacion_en_homologacion() to authenticated;

revoke all on function public._facturacion_usuario(uuid) from public, anon, authenticated, service_role;

-- Las 25 RPC del contrato: solo el rol de la app (la service_role ya no).
revoke execute on function
  public._facturacion_exigir_admin(uuid),
  public._facturacion_auditar(uuid, text, text),
  public._facturacion_config(),
  public._facturacion_guardar_config(jsonb, uuid),
  public._facturacion_cambiar_ambiente(text, text, uuid),
  public._facturacion_vendedores(),
  public._facturacion_ventas(text, date, date, uuid, bigint, integer),
  public._facturacion_total_seleccion(bigint[]),
  public._facturacion_clientes(text, bigint, integer),
  public._facturacion_guardar_cliente(bigint, jsonb, uuid),
  public._facturacion_emision(bigint),
  public._facturacion_emisiones(text, bigint, integer),
  public._facturacion_preparar(bigint[], bigint, text, uuid),
  public._facturacion_preparar_nc(bigint, uuid),
  public._facturacion_preparar_prueba(text, jsonb, uuid),
  public._facturacion_tomar(bigint, uuid),
  public._facturacion_registrar_numero(bigint, bigint, date),
  public._facturacion_autorizar(bigint, bigint, date, text, date, jsonb),
  public._facturacion_rechazar(bigint, jsonb, jsonb, text),
  public._facturacion_sin_respuesta(bigint, text),
  public._facturacion_descartar_numero(bigint),
  public._facturacion_tutorial_leer(uuid),
  public._facturacion_tutorial_guardar(uuid, integer, jsonb, boolean),
  public._facturacion_estado_base()
from service_role;

grant execute on function
  public._facturacion_usuario(uuid),
  public._facturacion_exigir_admin(uuid),
  public._facturacion_auditar(uuid, text, text),
  public._facturacion_config(),
  public._facturacion_guardar_config(jsonb, uuid),
  public._facturacion_cambiar_ambiente(text, text, uuid),
  public._facturacion_vendedores(),
  public._facturacion_ventas(text, date, date, uuid, bigint, integer),
  public._facturacion_total_seleccion(bigint[]),
  public._facturacion_clientes(text, bigint, integer),
  public._facturacion_guardar_cliente(bigint, jsonb, uuid),
  public._facturacion_emision(bigint),
  public._facturacion_emisiones(text, bigint, integer),
  public._facturacion_preparar(bigint[], bigint, text, uuid),
  public._facturacion_preparar_nc(bigint, uuid),
  public._facturacion_preparar_prueba(text, jsonb, uuid),
  public._facturacion_tomar(bigint, uuid),
  public._facturacion_registrar_numero(bigint, bigint, date),
  public._facturacion_autorizar(bigint, bigint, date, text, date, jsonb),
  public._facturacion_rechazar(bigint, jsonb, jsonb, text),
  public._facturacion_sin_respuesta(bigint, text),
  public._facturacion_descartar_numero(bigint),
  public._facturacion_tutorial_leer(uuid),
  public._facturacion_tutorial_guardar(uuid, integer, jsonb, boolean),
  public._facturacion_estado_base()
to facturacion_app;
