-- Facturación: correcciones de la revisión y la auditoría de seguridad (2026-12-10) sobre la migración 60
-- (que puede estar aplicada en la nube: no se edita).
--
-- 1. Solo un ADMIN configura (emitir facturas y NC sigue siendo de cualquier facturador habilitado y
--    activo): `_facturacion_guardar_config` y `_facturacion_cambiar_ambiente` exigen rol admin del
--    p_usuario_id (42501 "Solo un administrador puede cambiar la configuración de facturación").
--    `_facturacion_exigir_admin(p_usuario_id)` (service_role) para que el servidor lo pida antes de
--    generar/subir certificados y descargar la clave. Tabla de auditoría `facturacion_auditoria`
--    (RLS, sin grants) que escribe `_facturacion_auditar(p_usuario_id, p_accion, p_ambiente)`
--    (service_role; exige admin). `_facturacion_cambiar_ambiente` se audita sola.
-- 2. Nunca dos CAE tras descartar un número: `facturacion_emisiones.numero_registrado_en` (lo llena
--    `_facturacion_registrar_numero`); `_facturacion_descartar_numero` rechaza si pasaron menos de
--    5 minutos (ARCA puede estar procesando todavía ese número). `_facturacion_rechazar` no cambia de
--    regla (solo limpia también `numero_registrado_en`): una emisión rechazada después de descartar un
--    número la resuelve el servidor volviendo a consultar ARCA.
-- 3. Cambiar CUIT o punto de venta cancela las emisiones 'preparada' (como cambiar el ambiente).
-- 4. Orden de bloqueo único en las RPC que escriben emisiones: 1) configuración, 2) ventas (por id),
--    3) emisiones. `_facturacion_tomar` lo cumple ahora (antes bloqueaba la emisión y después la
--    configuración y las ventas: abrazo mortal con `_facturacion_cambiar_ambiente` y con
--    `_facturacion_preparar`).
-- 5. `_facturacion_emisiones` devuelve también `enviando_desde` y `numero_registrado_en` (al final);
--    EmisionJSON (`_facturacion_emision`) también los trae.
-- 6. Sin caracteres de control en los textos de `facturacion_clientes` y `facturacion_configuracion`:
--    `_facturacion_texto` los cambia por un espacio (y después junta los espacios como siempre), así
--    un salto de línea pegado en la razón social no rompe el ticket ni el XML de ARCA; los CHECK
--    `*_sin_control` son la garantía en la tabla. El email se rechaza con el mensaje de siempre.
--    Las filas existentes se normalizan antes de agregar los CHECK.
-- 7. `agente_url` solo `http://localhost:<puerto>` o `http://127.0.0.1:<puerto>` (1–65535; la barra
--    final se quita). Una dirección guardada que no cumpla se borra (hay que volver a cargarla).
-- 8. service_role sin TRUNCATE, REFERENCES ni TRIGGER sobre las tablas facturacion_*.
--
-- =====================================================================================================
-- CONTRATO (cambios respecto de la migración 60)
--   _facturacion_exigir_admin(p_usuario_id uuid) → void
--       42501 "Tu usuario no existe o está desactivado…" (de _facturacion_usuario) o
--       42501 "Solo un administrador puede cambiar la configuración de facturación".
--   _facturacion_auditar(p_usuario_id uuid, p_accion text, p_ambiente text) → facturacion_auditoria
--       (id, usuario_id, accion, ambiente, creado_en). Exige admin. p_accion: 'descargar_clave' |
--       'generar_clave' | 'subir_certificado' (22023 si no; 'cambiar_ambiente' lo registra
--       _facturacion_cambiar_ambiente). p_ambiente: 'homologacion' | 'produccion' (22023 si no).
--   _facturacion_guardar_config(p_datos jsonb, p_usuario_id uuid) → jsonb   (misma firma)
--       Exige admin. Si cambia CUIT o punto de venta, cancela las 'preparada' (mensaje "Se canceló
--       porque cambió el CUIT o el punto de venta"). agente_url: http://localhost:<puerto> o
--       http://127.0.0.1:<puerto> (22023 si no).
--   _facturacion_cambiar_ambiente(p_ambiente text, p_confirmacion text, p_usuario_id uuid) → jsonb
--       (misma firma) Exige admin. Si cambia el ambiente, deja una fila 'cambiar_ambiente' en la
--       auditoría (con el ambiente nuevo).
--   _facturacion_registrar_numero(p_id, p_numero, p_fecha) → jsonb   (misma firma) guarda
--       numero_registrado_en = now().
--   _facturacion_descartar_numero(p_id bigint) → jsonb   (misma firma)
--       P0001 "ARCA puede estar procesando todavía el comprobante N° 00003-00000012: reintentá en unos
--       minutos" si pasaron menos de 5 minutos desde numero_registrado_en. La emisión no cambia (el
--       servidor la deja a confirmar con _facturacion_sin_respuesta y la reconcilia más tarde).
--   _facturacion_emisiones(p_estado, p_cursor, p_limite) → setof (… las de la 60 …, enviando_desde
--       timestamptz, numero_registrado_en timestamptz)
--   EmisionJSON: + enviando_desde, numero_registrado_en.
--   _facturacion_guardar_cliente (misma firma): un email con caracteres de control → 22023 "El email del
--       cliente no es válido"; nombre y domicilio se limpian con _facturacion_texto.
--   _facturacion_tomar (misma firma): mismo comportamiento; solo cambia el orden de bloqueo.
-- =====================================================================================================

-- -----------------------------------------------------------------------------------------------------
-- 6. Textos sin caracteres de control
-- -----------------------------------------------------------------------------------------------------
-- Texto libre: caracteres de control → espacio; sin espacios de más; vacío = NULL.
create or replace function public._facturacion_texto(p_valor text)
returns text
language sql
immutable
set search_path = ''
as $$
  select nullif(btrim(regexp_replace(regexp_replace(p_valor, '[[:cntrl:]]', ' ', 'g'), '\s+', ' ', 'g')), '')
$$;

-- Filas existentes (antes de los CHECK).
update public.facturacion_clientes set
  nombre = coalesce(public._facturacion_texto(nombre), 'Sin nombre'),
  domicilio = public._facturacion_texto(domicilio),
  email = case
    when regexp_replace(email, '[[:cntrl:]]', '', 'g') ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'
      then regexp_replace(email, '[[:cntrl:]]', '', 'g')
  end
where coalesce(nombre, '') || coalesce(domicilio, '') || coalesce(email, '') ~ '[[:cntrl:]]';

update public.facturacion_configuracion set
  razon_social = public._facturacion_texto(razon_social),
  domicilio = public._facturacion_texto(domicilio),
  iibb = public._facturacion_texto(iibb),
  condicion_iva = coalesce(public._facturacion_texto(condicion_iva), 'IVA Responsable Inscripto'),
  impresora_nombre = public._facturacion_texto(impresora_nombre),
  logo = regexp_replace(logo, '[[:cntrl:]]', '', 'g'),
  -- 7. Solo el agente de esta misma PC; lo que no cumpla se borra.
  agente_url = case
    when lower(agente_url) ~ '^http://(localhost|127\.0\.0\.1):[1-9][0-9]{0,4}/?$'
         and substring(lower(agente_url) from ':([0-9]+)/?$')::numeric <= 65535
      then rtrim(lower(agente_url), '/')
  end
where id;

alter table public.facturacion_clientes
  add constraint facturacion_clientes_sin_control check (
    coalesce(nombre, '') || coalesce(domicilio, '') || coalesce(email, '') !~ '[[:cntrl:]]');

alter table public.facturacion_configuracion
  add constraint facturacion_configuracion_sin_control check (
    coalesce(cuit, '') || coalesce(razon_social, '') || coalesce(domicilio, '') || coalesce(iibb, '')
    || coalesce(condicion_iva, '') || coalesce(logo, '') || coalesce(agente_url, '')
    || coalesce(impresora_nombre, '') !~ '[[:cntrl:]]'),
  drop constraint facturacion_configuracion_agente_url_check,
  add constraint facturacion_configuracion_agente_url_check check (
    agente_url ~ '^http://(localhost|127\.0\.0\.1):[1-9][0-9]{0,4}$'
    and substring(agente_url from ':([0-9]+)$')::numeric <= 65535);

-- Clientes: el email con caracteres de control se rechaza con el mensaje de siempre (el resto de los
-- textos pasa por _facturacion_texto).
create or replace function public._facturacion_guardar_cliente(p_id bigint, p_datos jsonb, p_usuario_id uuid)
returns public.facturacion_clientes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_c     public.facturacion_clientes;
  v_clave text;
  v_otro  public.facturacion_clientes;
  v_nro   text;
  v_num   bigint;
begin
  perform public._facturacion_usuario(p_usuario_id);
  if p_datos is null or jsonb_typeof(p_datos) <> 'object' then
    raise exception 'Faltan los datos del cliente' using errcode = '22023';
  end if;
  select k into v_clave from jsonb_object_keys(p_datos) k
  where k not in ('nombre', 'doc_tipo', 'doc_nro', 'condicion_iva_id', 'domicilio', 'email', 'activo')
  limit 1;
  if v_clave is not null then
    raise exception 'Dato del cliente desconocido: %', v_clave using errcode = '22023';
  end if;

  if p_id is not null then
    select * into v_c from public.facturacion_clientes where id = p_id for update;
    if v_c.id is null then
      raise exception 'El cliente no existe' using errcode = '22023';
    end if;
  else
    v_c.activo := true;
  end if;

  if p_id is null or p_datos ? 'nombre' then
    v_c.nombre := public._facturacion_texto(p_datos ->> 'nombre');
    if v_c.nombre is null then
      raise exception 'Ingresá el nombre o la razón social del cliente' using errcode = '22023';
    end if;
    if char_length(v_c.nombre) > 200 then
      raise exception 'El nombre del cliente no puede superar los 200 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_id is null or p_datos ? 'doc_tipo' then
    v_num := public._facturacion_entero(p_datos ->> 'doc_tipo',
      'Elegí el tipo de documento del cliente: CUIT o DNI');
    if v_num is null or v_num not in (80, 96) then
      raise exception 'Elegí el tipo de documento del cliente: CUIT o DNI' using errcode = '22023';
    end if;
    v_c.doc_tipo := v_num;
  end if;
  if p_id is null or p_datos ? 'doc_nro' then
    v_nro := nullif(regexp_replace(coalesce(p_datos ->> 'doc_nro', ''), '[\s.\-/]', '', 'g'), '');
    if v_nro is null then
      raise exception 'Ingresá el número de documento del cliente' using errcode = '22023';
    end if;
    if v_nro !~ '^\d{1,11}$' then
      raise exception 'El número de documento solo lleva números' using errcode = '22023';
    end if;
    v_c.doc_nro := v_nro::bigint;
  end if;
  if v_c.doc_tipo = 80 and not public.cuit_valido(lpad(v_c.doc_nro::text, 11, '0')) then
    raise exception 'El CUIT del cliente no es válido: revisá los 11 números' using errcode = '22023';
  end if;
  if v_c.doc_tipo = 96 and v_c.doc_nro not between 1000000 and 99999999 then
    raise exception 'El DNI del cliente no es válido: tiene que tener 7 u 8 números' using errcode = '22023';
  end if;
  if p_id is null or p_datos ? 'condicion_iva_id' then
    v_num := public._facturacion_entero(p_datos ->> 'condicion_iva_id',
      'Elegí la condición frente al IVA del cliente');
    if v_num is null or v_num not in (1, 4, 5, 6, 13, 15, 16) then
      raise exception 'Elegí la condición frente al IVA del cliente' using errcode = '22023';
    end if;
    v_c.condicion_iva_id := v_num;
  end if;
  if v_c.doc_tipo = 96 and v_c.condicion_iva_id <> 5 then
    raise exception 'Con DNI solo se carga un consumidor final: para otra condición frente al IVA ingresá el CUIT'
      using errcode = '22023';
  end if;
  if p_datos ? 'domicilio' then
    v_c.domicilio := public._facturacion_texto(p_datos ->> 'domicilio');
    if char_length(v_c.domicilio) > 300 then
      raise exception 'El domicilio no puede superar los 300 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'email' then
    v_c.email := lower(nullif(btrim(coalesce(p_datos ->> 'email', '')), ''));
    if v_c.email is not null
       and (char_length(v_c.email) > 200 or v_c.email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'
            or v_c.email ~ '[[:cntrl:]]') then
      raise exception 'El email del cliente no es válido' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'activo' then
    if jsonb_typeof(p_datos -> 'activo') <> 'boolean' then
      raise exception 'Indicá si el cliente está activo (sí o no)' using errcode = '22023';
    end if;
    v_c.activo := (p_datos ->> 'activo')::boolean;
  end if;

  select * into v_otro from public.facturacion_clientes
  where doc_tipo = v_c.doc_tipo and doc_nro = v_c.doc_nro and id is distinct from v_c.id;
  if v_otro.id is not null then
    raise exception 'Ya hay un cliente con ese % : «%»',
      case v_c.doc_tipo when 80 then 'CUIT' else 'DNI' end, v_otro.nombre using errcode = 'P0001';
  end if;

  if p_id is null then
    insert into public.facturacion_clientes (nombre, doc_tipo, doc_nro, condicion_iva_id, domicilio,
      email, activo, actualizado_por)
    values (v_c.nombre, v_c.doc_tipo, v_c.doc_nro, v_c.condicion_iva_id, v_c.domicilio, v_c.email,
      v_c.activo, p_usuario_id)
    returning * into v_c;
  else
    update public.facturacion_clientes set
      nombre = v_c.nombre, doc_tipo = v_c.doc_tipo, doc_nro = v_c.doc_nro,
      condicion_iva_id = v_c.condicion_iva_id, domicilio = v_c.domicilio, email = v_c.email,
      activo = v_c.activo, actualizado_en = now(), actualizado_por = p_usuario_id
    where id = p_id
    returning * into v_c;
  end if;
  return v_c;
exception when unique_violation then
  raise exception 'Ya hay un cliente con ese documento' using errcode = 'P0001';
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- 1. Auditoría y administración
-- -----------------------------------------------------------------------------------------------------
create table public.facturacion_auditoria (
  id         bigint generated always as identity primary key,
  usuario_id uuid not null references public.perfiles (id),
  accion     text not null
               check (accion in ('descargar_clave', 'generar_clave', 'subir_certificado', 'cambiar_ambiente')),
  ambiente   text not null check (ambiente in ('homologacion', 'produccion')),
  creado_en  timestamptz not null default now()
);
alter table public.facturacion_auditoria enable row level security;
-- Sin políticas ni grants: solo la escriben _facturacion_auditar y _facturacion_cambiar_ambiente.
revoke all on table public.facturacion_auditoria from public, anon, authenticated, service_role;

create function public._facturacion_exigir_admin(p_usuario_id uuid)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if (select u.rol from public._facturacion_usuario(p_usuario_id) u) is distinct from 'admin' then
    raise exception 'Solo un administrador puede cambiar la configuración de facturación'
      using errcode = '42501';
  end if;
end;
$$;

create function public._facturacion_auditar(p_usuario_id uuid, p_accion text, p_ambiente text)
returns public.facturacion_auditoria
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_fila public.facturacion_auditoria;
begin
  perform public._facturacion_exigir_admin(p_usuario_id);
  if p_accion = 'cambiar_ambiente' then
    raise exception 'El cambio de ambiente lo registra solo «Pasar a producción» / «Volver a homologación»'
      using errcode = '22023';
  end if;
  if p_accion is null or p_accion not in ('descargar_clave', 'generar_clave', 'subir_certificado') then
    raise exception 'Acción de auditoría desconocida: %', coalesce(p_accion, '(vacía)') using errcode = '22023';
  end if;
  if p_ambiente is null or p_ambiente not in ('homologacion', 'produccion') then
    raise exception 'Elegí el ambiente: homologación (pruebas) o producción' using errcode = '22023';
  end if;
  insert into public.facturacion_auditoria (usuario_id, accion, ambiente)
  values (p_usuario_id, p_accion, p_ambiente)
  returning * into v_fila;
  return v_fila;
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- 2. Momento en que se registró el número
-- -----------------------------------------------------------------------------------------------------
alter table public.facturacion_emisiones add column numero_registrado_en timestamptz;
update public.facturacion_emisiones set numero_registrado_en = actualizado_en where numero is not null;
alter table public.facturacion_emisiones
  add constraint facturacion_emisiones_numero_registrado check ((numero is null) = (numero_registrado_en is null));

-- -----------------------------------------------------------------------------------------------------
-- Configuración (1, 3, 4, 7)
-- -----------------------------------------------------------------------------------------------------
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
      if v_texto !~ '^data:image/(png|jpeg|gif|webp|svg\+xml);base64,[A-Za-z0-9+/=]+$' then
        raise exception 'El logo tiene que ser una imagen PNG, JPG, GIF, WEBP o SVG' using errcode = '22023';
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
  -- Orden de bloqueo: 1) configuración, 2) emisiones (el mismo que _facturacion_tomar).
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

-- -----------------------------------------------------------------------------------------------------
-- Emitir (2, 4)
-- -----------------------------------------------------------------------------------------------------
create or replace function public._facturacion_tomar(p_emision_id bigint, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e           public.facturacion_emisiones;
  o           public.facturacion_emisiones;
  f           public.facturacion_emisiones;
  v_config    public.facturacion_configuracion;
  v_venta     public.ventas;
  v_venta_ids bigint[];
  v_en_curso  bigint;
begin
  perform public._facturacion_usuario(p_usuario_id);

  -- Orden de bloqueo (el de _facturacion_cambiar_ambiente, _facturacion_guardar_config y
  -- _facturacion_preparar): 1) configuración, 2) ventas por id, 3) emisiones. Las ventas de una
  -- emisión no cambian después de prepararla, así que se pueden leer antes de bloquearla.
  perform 1 from public.facturacion_configuracion where id for share;
  select x.venta_ids into v_venta_ids from public.facturacion_emisiones x where x.id = p_emision_id;
  perform 1 from public.ventas where id = any (coalesce(v_venta_ids, '{}')) order by id for update;
  select * into e from public.facturacion_emisiones where id = p_emision_id for update;

  if e.id is null then
    raise exception 'La emisión N° % no existe', p_emision_id using errcode = '22023';
  end if;
  if e.estado = 'autorizada' then
    raise exception 'La emisión N° % ya está autorizada (CAE %)', e.id, e.cae using errcode = 'P0001';
  end if;
  if e.estado = 'cancelada' then
    raise exception 'La emisión N° % está cancelada: prepará la factura de nuevo', e.id
      using errcode = 'P0001';
  end if;
  if e.estado = 'rechazada' then
    raise exception 'ARCA rechazó la emisión N° %: revisá el motivo y prepará la factura de nuevo', e.id
      using errcode = 'P0001';
  end if;
  if e.estado = 'enviando' and e.enviando_desde > now() - interval '10 minutes' then
    raise exception 'La emisión N° % se está enviando en este momento: esperá unos segundos', e.id
      using errcode = 'P0001';
  end if;

  v_config := public._facturacion_config_lista();

  if e.estado = 'preparada' then
    if e.prueba and v_config.ambiente <> 'homologacion' then
      raise exception 'Las facturas de prueba se emiten solo en homologación' using errcode = 'P0001';
    end if;
    if e.tipo = 'nota_credito' then
      select * into f from public.facturacion_emisiones where id = e.asociada_id;
      if (f.ambiente, f.cuit_emisor) is distinct from (v_config.ambiente, v_config.cuit) then
        raise exception 'La factura de esta nota de crédito se emitió en % con el CUIT %: la nota de crédito se emite con esa misma configuración',
          f.ambiente, f.cuit_emisor using errcode = 'P0001';
      end if;
    end if;
    -- Configuración vigente y foto del emisor.
    e.ambiente := v_config.ambiente;
    e.cuit_emisor := v_config.cuit;
    e.pto_vta := v_config.punto_venta;
    e.emisor_razon_social := v_config.razon_social;
    e.emisor_domicilio := v_config.domicilio;
    e.emisor_iibb := v_config.iibb;
    e.emisor_inicio_actividades := v_config.inicio_actividades;
    e.emisor_condicion_iva := v_config.condicion_iva;

    -- Las ventas siguen como cuando se preparó (ya están bloqueadas).
    for v_venta in
      select * from public.ventas where id = any (e.venta_ids) order by id for update
    loop
      if e.tipo = 'factura' then
        if v_venta.factura_cae is not null then
          raise exception 'La venta N° % ya está facturada: prepará la factura de nuevo sin ella', v_venta.id
            using errcode = 'P0001';
        end if;
        if v_venta.anulada then
          raise exception 'La venta N° % se anuló: prepará la factura de nuevo sin ella', v_venta.id
            using errcode = 'P0001';
        end if;
      elsif v_venta.nc_cae is not null then
        raise exception 'La venta N° % ya tiene su nota de crédito', v_venta.id using errcode = 'P0001';
      end if;
      v_en_curso := public._facturacion_en_curso_de_venta(v_venta.id, e.tipo, e.id);
      if v_en_curso is not null then
        raise exception 'La venta N° % ya se está facturando en la emisión N° %', v_venta.id, v_en_curso
          using errcode = 'P0001';
      end if;
    end loop;
  elsif (e.ambiente, e.cuit_emisor) is distinct from (v_config.ambiente, v_config.cuit) then
    -- A confirmar (o envío cortado): se reconcilia con la configuración con la que se mandó.
    raise exception 'La emisión N° % quedó a confirmar en % con el CUIT %: volvé a esa configuración para reconciliarla',
      e.id, e.ambiente, e.cuit_emisor using errcode = 'P0001';
  end if;

  -- Otra emisión en curso del mismo punto de venta y tipo.
  for o in
    select * from public.facturacion_emisiones
    where id <> e.id and ambiente = e.ambiente and cuit_emisor = e.cuit_emisor and pto_vta = e.pto_vta
      and cbte_tipo = e.cbte_tipo and estado in ('enviando', 'a_confirmar')
    for update
  loop
    if o.estado = 'enviando' and o.numero is null and o.enviando_desde <= now() - interval '10 minutes' then
      -- Envío cortado antes de pedir número: no llegó nada a ARCA, vuelve a preparada.
      update public.facturacion_emisiones
      set estado = 'preparada', enviando_desde = null,
          mensaje = 'El envío se cortó antes de pedir el número: quedó preparada de nuevo',
          actualizado_en = now()
      where id = o.id;
    elsif o.estado = 'a_confirmar' or o.numero is not null then
      raise exception 'La emisión N° % (% %) quedó a confirmar con ARCA: reconciliala primero (hasta confirmarla no se puede emitir otra del mismo tipo)',
        o.id, case o.tipo when 'factura' then 'Factura' else 'Nota de crédito' end
          || ' ' || public._facturacion_clase(o.cbte_tipo),
        public._facturacion_numero_texto(o.pto_vta, o.numero) using errcode = 'P0001';
    else
      raise exception 'Hay otra emisión del mismo tipo enviándose (N° %): probá de nuevo en unos segundos', o.id
        using errcode = 'P0001';
    end if;
  end loop;

  begin
    update public.facturacion_emisiones set
      ambiente = e.ambiente, cuit_emisor = e.cuit_emisor, pto_vta = e.pto_vta,
      emisor_razon_social = e.emisor_razon_social, emisor_domicilio = e.emisor_domicilio,
      emisor_iibb = e.emisor_iibb, emisor_inicio_actividades = e.emisor_inicio_actividades,
      emisor_condicion_iva = e.emisor_condicion_iva,
      estado = 'enviando', enviando_desde = now(), intentos = intentos + 1, mensaje = null,
      actualizado_en = now(), actualizado_por = p_usuario_id
    where id = e.id;
  exception when unique_violation then
    raise exception 'Hay otra emisión del mismo tipo enviándose: probá de nuevo en unos segundos'
      using errcode = 'P0001';
  end;
  return public._facturacion_emision(e.id);
end;
$$;

create or replace function public._facturacion_registrar_numero(p_id bigint, p_numero bigint, p_fecha date)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e public.facturacion_emisiones := public._facturacion_enviando(p_id);
begin
  if e.numero is not null then
    raise exception 'La emisión N° % ya tiene registrado el número %: reconciliala con ARCA antes de pedir otro',
      e.id, public._facturacion_numero_texto(e.pto_vta, e.numero) using errcode = 'P0001';
  end if;
  if p_numero is null or p_numero not between 1 and 99999999 then
    raise exception 'El número de comprobante no es válido' using errcode = '22023';
  end if;
  if p_fecha is null then
    raise exception 'Falta la fecha del comprobante' using errcode = '22023';
  end if;
  if abs(p_fecha - public.fecha_local(now())) > 10 then
    raise exception 'La fecha del comprobante tiene que estar dentro de los 10 días de hoy' using errcode = '22023';
  end if;
  begin
    update public.facturacion_emisiones
    set numero = p_numero, fecha = p_fecha, numero_registrado_en = now(), actualizado_en = now()
    where id = e.id;
  exception when unique_violation then
    raise exception 'El número % ya es de otra emisión de este punto de venta y tipo: revisá el historial',
      public._facturacion_numero_texto(e.pto_vta, p_numero) using errcode = 'P0001';
  end;
  return public._facturacion_emision(e.id);
end;
$$;

-- Misma regla que en la 60; limpia también numero_registrado_en (el número no se consumió).
create or replace function public._facturacion_rechazar(
  p_id bigint, p_errores jsonb, p_observaciones jsonb, p_mensaje text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e public.facturacion_emisiones := public._facturacion_enviando(p_id);
begin
  if (p_errores is not null and jsonb_typeof(p_errores) <> 'array')
     or (p_observaciones is not null and jsonb_typeof(p_observaciones) <> 'array') then
    raise exception 'Los errores y observaciones de ARCA tienen que ser listas' using errcode = '22023';
  end if;
  update public.facturacion_emisiones set
    estado = 'rechazada', numero = null, numero_registrado_en = null, fecha = null, enviando_desde = null,
    errores = coalesce(p_errores, '[]'), observaciones = coalesce(p_observaciones, '[]'),
    mensaje = left(public._facturacion_texto(p_mensaje), 2000), actualizado_en = now()
  where id = e.id;
  return public._facturacion_emision(e.id);
end;
$$;

create or replace function public._facturacion_descartar_numero(p_id bigint)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e public.facturacion_emisiones;
begin
  select * into e from public.facturacion_emisiones where id = p_id for update;
  if e.id is null then
    raise exception 'La emisión N° % no existe', p_id using errcode = '22023';
  end if;
  if e.estado not in ('enviando', 'a_confirmar') then
    raise exception 'La emisión N° % no está en curso (está %)', e.id, replace(e.estado, '_', ' ')
      using errcode = 'P0001';
  end if;
  if e.numero is null then
    raise exception 'La emisión N° % no tiene un número para descartar', e.id using errcode = 'P0001';
  end if;
  -- Un número recién pedido puede no figurar todavía en ARCA aunque lo esté autorizando: descartarlo
  -- y pedir otro podría dar dos CAE para las mismas ventas.
  if e.numero_registrado_en > now() - interval '5 minutes' then
    raise exception 'ARCA puede estar procesando todavía el comprobante N° %: reintentá en unos minutos',
      public._facturacion_numero_texto(e.pto_vta, e.numero) using errcode = 'P0001';
  end if;
  update public.facturacion_emisiones set
    estado = 'enviando', numero = null, numero_registrado_en = null, fecha = null,
    enviando_desde = coalesce(enviando_desde, now()), actualizado_en = now()
  where id = e.id;
  return public._facturacion_emision(e.id);
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Historial y detalle (5)
-- -----------------------------------------------------------------------------------------------------
create or replace function public._facturacion_emision(p_id bigint)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  e       public.facturacion_emisiones;
  a       public.facturacion_emisiones;
  v_items jsonb;
  v_qr    text;
begin
  select * into e from public.facturacion_emisiones where id = p_id;
  if e.id is null then
    raise exception 'La emisión N° % no existe', p_id using errcode = '22023';
  end if;
  if e.asociada_id is not null then
    select * into a from public.facturacion_emisiones where id = e.asociada_id;
  end if;

  if e.prueba then
    v_items := jsonb_build_array(jsonb_build_object('venta_id', null,
      'servicio', 'Servicio de prueba (homologación)', 'patente', null,
      'fecha', e.fecha_serv_desde, 'precio', e.total));
  else
    select coalesce(jsonb_agg(jsonb_build_object(
             'venta_id', v.id, 'servicio', v.servicio_nombre, 'patente', v.patente,
             'fecha', public.fecha_local(v.creado_en), 'precio', v.precio) order by v.id), '[]')
    into v_items
    from public.ventas v where v.id = any (e.venta_ids);
  end if;

  -- QR de ARCA (RG 4892): URL + base64 del JSON con los datos del comprobante.
  if e.estado = 'autorizada' then
    v_qr := 'https://www.arca.gob.ar/fe/qr/?p=' || replace(encode(convert_to(jsonb_build_object(
      'ver', 1,
      'fecha', to_char(e.fecha, 'YYYY-MM-DD'),
      'cuit', e.cuit_emisor::bigint,
      'ptoVta', e.pto_vta,
      'tipoCmp', e.cbte_tipo,
      'nroCmp', e.numero,
      'importe', e.total,
      'moneda', 'PES',
      'ctz', 1,
      'tipoDocRec', e.doc_tipo,
      'nroDocRec', e.doc_nro,
      'tipoCodAut', 'E',
      'codAut', e.cae::bigint
    )::text, 'UTF8'), 'base64'), E'\n', '');
  end if;

  return jsonb_build_object(
      'id', e.id, 'tipo', e.tipo, 'clase', public._facturacion_clase(e.cbte_tipo),
      'cbte_tipo', e.cbte_tipo, 'ambiente', e.ambiente, 'cuit_emisor', e.cuit_emisor,
      'pto_vta', e.pto_vta, 'numero', e.numero,
      'numero_texto', public._facturacion_numero_texto(e.pto_vta, e.numero),
      'estado', e.estado, 'prueba', e.prueba, 'venta_ids', to_jsonb(e.venta_ids),
      'cliente_id', e.cliente_id, 'doc_tipo', e.doc_tipo, 'doc_nro', e.doc_nro,
      'receptor_nombre', e.receptor_nombre, 'receptor_domicilio', e.receptor_domicilio,
      'condicion_iva_id', e.condicion_iva_id,
      'condicion_iva', public._facturacion_condicion_nombre(e.condicion_iva_id))
    || jsonb_build_object(
      'neto', e.neto, 'iva', e.iva, 'total', e.total, 'fecha', e.fecha,
      'fecha_serv_desde', e.fecha_serv_desde, 'fecha_serv_hasta', e.fecha_serv_hasta,
      'fecha_vto_pago', e.fecha, 'cae', e.cae, 'cae_vto', e.cae_vto,
      'errores', e.errores, 'observaciones', e.observaciones, 'mensaje', e.mensaje,
      'intentos', e.intentos, 'usuario_id', e.usuario_id,
      'usuario_nombre', (select p.nombre_completo from public.perfiles p where p.id = e.usuario_id),
      'creado_en', e.creado_en, 'actualizado_en', e.actualizado_en,
      'enviando_desde', e.enviando_desde, 'numero_registrado_en', e.numero_registrado_en)
    || jsonb_build_object(
      'asociada', case when a.id is null then null else jsonb_build_object(
        'id', a.id, 'cbte_tipo', a.cbte_tipo, 'pto_vta', a.pto_vta, 'numero', a.numero,
        'numero_texto', public._facturacion_numero_texto(a.pto_vta, a.numero),
        'fecha', a.fecha, 'cuit', a.cuit_emisor) end,
      'emisor', case when e.emisor_razon_social is null then null else jsonb_build_object(
        'cuit', e.cuit_emisor, 'razon_social', e.emisor_razon_social,
        'domicilio', e.emisor_domicilio, 'iibb', e.emisor_iibb,
        'inicio_actividades', e.emisor_inicio_actividades,
        'condicion_iva', e.emisor_condicion_iva) end,
      'items', v_items,
      'qr_url', v_qr);
end;
$$;

drop function public._facturacion_emisiones(text, bigint, integer);
create function public._facturacion_emisiones(
  p_estado text default null,
  p_cursor bigint default null,
  p_limite integer default 50
)
returns table (
  id bigint, tipo text, clase text, cbte_tipo smallint, ambiente text, cuit_emisor text,
  pto_vta integer, numero bigint, numero_texto text, estado text, prueba boolean, venta_ids bigint[],
  cantidad_ventas integer, cliente_id bigint, doc_tipo smallint, doc_nro bigint, receptor_nombre text,
  neto numeric, iva numeric, total numeric, fecha date, cae text, cae_vto date, asociada_id bigint,
  mensaje text, intentos integer, usuario_id uuid, usuario_nombre text, creado_en timestamptz,
  actualizado_en timestamptz, enviando_desde timestamptz, numero_registrado_en timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  if p_estado is not null and p_estado not in
     ('preparada', 'enviando', 'a_confirmar', 'autorizada', 'rechazada', 'cancelada', 'en_curso') then
    raise exception 'Estado de emisión desconocido: %', p_estado using errcode = '22023';
  end if;
  if p_limite is null or p_limite not between 1 and 500 then
    raise exception 'La cantidad por página tiene que estar entre 1 y 500' using errcode = '22023';
  end if;
  return query
    select e.id, e.tipo, public._facturacion_clase(e.cbte_tipo), e.cbte_tipo, e.ambiente, e.cuit_emisor,
           e.pto_vta, e.numero, public._facturacion_numero_texto(e.pto_vta, e.numero), e.estado,
           e.prueba, e.venta_ids, cardinality(e.venta_ids), e.cliente_id, e.doc_tipo, e.doc_nro,
           e.receptor_nombre, e.neto, e.iva, e.total, e.fecha, e.cae, e.cae_vto, e.asociada_id,
           e.mensaje, e.intentos, e.usuario_id, p.nombre_completo, e.creado_en, e.actualizado_en,
           e.enviando_desde, e.numero_registrado_en
    from public.facturacion_emisiones e
    left join public.perfiles p on p.id = e.usuario_id
    where (p_estado is null
           or (p_estado = 'en_curso' and e.estado in ('enviando', 'a_confirmar'))
           or e.estado = p_estado)
      and (p_cursor is null or e.id < p_cursor)
    order by e.id desc
    limit p_limite;
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Privilegios
-- -----------------------------------------------------------------------------------------------------
revoke all on function
  public._facturacion_emisiones(text, bigint, integer),
  public._facturacion_exigir_admin(uuid),
  public._facturacion_auditar(uuid, text, text)
from public, anon, authenticated;

grant execute on function
  public._facturacion_emisiones(text, bigint, integer),
  public._facturacion_exigir_admin(uuid),
  public._facturacion_auditar(uuid, text, text)
to service_role;

-- 8. La service_role solo usa las RPC: ni TRUNCATE, ni REFERENCES, ni TRIGGER sobre estas tablas.
revoke truncate, references, trigger on table
  public.facturacion_configuracion,
  public.facturacion_clientes,
  public.facturacion_emisiones,
  public.facturacion_tutorial,
  public.facturacion_auditoria
from service_role;
