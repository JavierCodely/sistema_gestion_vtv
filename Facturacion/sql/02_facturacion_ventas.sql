-- Facturación electrónica nueva (decisión del negocio, 2026-12-09; Facturacion/PROMPT.md §1 y §2).
--
-- La factura vive en la propia venta (columnas `factura_*` y `nc_*`, como pide Facturacion/factura.md)
-- y la emite la app `Facturacion/` (Node + @arcasdk/core) con la service_role. La service_role no tiene
-- DML ni SELECT de tablas (migración 28): lee y escribe SOLO con las RPC internas `_facturacion_*` de
-- esta migración (security definer, EXECUTE solo para service_role; nunca authenticated ni anon).
-- La app principal solo LEE las columnas nuevas de `ventas` (grant select por columna) para mostrar
-- "Factura B 00003-00000012" o "NC pendiente" (= anulada + factura_cae + sin nc_cae).
--
-- Tablas nuevas (RLS habilitada, sin grants a authenticated/anon): `facturacion_configuracion` (fila
-- única), `facturacion_clientes`, `facturacion_emisiones` (cada factura/NC y su log),
-- `facturacion_tutorial` (progreso del asistente por usuario). Sin enums: los valores van con CHECK
-- (sql:produccion corre todo en una transacción y un enum nuevo no se usa en la misma).
--
-- =====================================================================================================
-- CONTRATO DE LAS RPC (para la app Node). Todas: `supabase.rpc(nombre, {parámetros})` con service_role.
-- OJO: `_facturacion_clientes`, `_facturacion_emisiones`, `_facturacion_tutorial` y
-- `_facturacion_configuracion` son también los nombres de los tipos array de las tablas. Con UN solo
-- argumento literal sin tipo, `select _facturacion_clientes('x')` en SQL es un cast a ese array, no la
-- RPC: llamar siempre con argumentos con nombre (`p_buscar => 'x'`, como hace supabase.rpc) o tipados.
-- Errores: `raise exception` con mensaje en español listo para mostrar; SQLSTATE 42501 (permiso),
-- 22023 (dato inválido), P0001 (regla). Fechas `date` = 'AAAA-MM-DD'; día de negocio = hora AR.
-- "EmisionJSON" = el jsonb que devuelve `_facturacion_emision` (ver más abajo).
--
-- Usuario y configuración
--   _facturacion_usuario(p_usuario_id uuid)
--       → setof (id uuid, email text, nombre_completo text, rol rol_usuario, activo boolean) — 1 fila.
--       42501 "Tu usuario no existe o está desactivado…" si no existe o está desactivado.
--       Todas las RPC que reciben p_usuario_id la llaman primero.
--   _facturacion_config() → jsonb
--       {cuit, razon_social, domicilio, iibb, inicio_actividades, condicion_iva, punto_venta, ambiente
--        ('homologacion'|'produccion'), papel_mm (58|80), logo (data URL o null), impresora_modo
--        ('navegador'|'agente'), agente_url, impresora_nombre, tope_identificacion, actualizado_en,
--        actualizado_por, actualizado_por_nombre, completa boolean, faltan text[] (nombres legibles)}
--   _facturacion_guardar_config(p_datos jsonb, p_usuario_id uuid) → jsonb (igual que _facturacion_config)
--       Actualiza SOLO las claves presentes en p_datos (las de arriba salvo ambiente/actualizado_*;
--       una clave con null o "" borra el dato opcional). `ambiente` → 22023 (se cambia aparte).
--       No cambia CUIT ni punto de venta con emisiones en curso (P0001).
--   _facturacion_cambiar_ambiente(p_ambiente text, p_confirmacion text, p_usuario_id uuid) → jsonb (config)
--       A 'produccion' exige p_confirmacion = 'Las facturas tendrán validez fiscal' (P0001 si no) y la
--       configuración completa. Nunca con emisiones en curso (enviando / a_confirmar) (P0001).
--       Al cambiar: cancela las emisiones 'preparada'. Al pasar a producción, además, las ventas
--       facturadas en homologación (CAE sin validez fiscal) vuelven a quedar sin facturar (se borran sus
--       columnas factura_*/nc_*; las emisiones quedan en el historial).
--
-- Ventas
--   _facturacion_vendedores() → setof (id uuid, nombre text): usuarios con ventas facturables o facturadas.
--   _facturacion_ventas(p_estado text, p_desde date = null, p_hasta date = null, p_vendedor uuid = null,
--                       p_cursor bigint = null, p_limite integer = 50)
--       → setof (id, creado_en, fecha, usuario_id, vendedor, caja_id, caja_nombre, servicio_nombre,
--                patente, medio ('efectivo'|'transferencia'|'mixto'), precio, anulada, anulada_en,
--                anulada_motivo, factura_tipo, factura_clase, factura_pto_vta, factura_numero,
--                factura_numero_texto ('00003-00000012'), factura_cae, factura_cae_vto, factura_fecha,
--                factura_cliente_id, factura_neto, factura_iva, facturado_at, factura_emision_id, nc_tipo,
--                nc_pto_vta, nc_numero, nc_numero_texto, nc_cae, nc_cae_vto, nc_fecha, nc_neto, nc_iva,
--                nc_at, nc_emision_id, emision_en_curso_id, emision_en_curso_estado)
--       p_estado: 'sin_facturar' (sin CAE, sin anular, con turno, precio > 0) | 'facturadas' (con CAE)
--       | 'nc_pendiente' (anulada + CAE + sin NC). Orden id desc; página siguiente: p_cursor = último id.
--       p_limite 1–500. emision_en_curso_*: emisión 'enviando'/'a_confirmar' que ya la incluye.
--   _facturacion_total_seleccion(p_venta_ids bigint[])
--       → setof (cantidad integer, total numeric, neto numeric, iva numeric, no_facturables bigint[]) — 1
--       fila. Suma solo las facturables; neto/IVA como una factura que las agrupe.
--
-- Clientes
--   _facturacion_clientes(p_buscar text = null, p_cursor bigint = null, p_limite integer = 50)
--       → setof facturacion_clientes (id, nombre, doc_tipo, doc_nro, condicion_iva_id, domicilio, email,
--         activo, creado_en, actualizado_en, actualizado_por). Busca por nombre (contiene) o documento
--         (empieza con los números escritos). Orden id desc, cursor = último id.
--   _facturacion_guardar_cliente(p_id bigint, p_datos jsonb, p_usuario_id uuid) → facturacion_clientes
--       p_id null = alta (exige nombre, doc_tipo 80|96, doc_nro, condicion_iva_id 1|4|5|6|13|15|16);
--       con p_id, cambia solo las claves presentes. Claves: nombre, doc_tipo, doc_nro (número o texto,
--       se quitan guiones), condicion_iva_id, domicilio, email, activo. DNI solo con condición 5.
--
-- Preparar (no habla con ARCA: arma la emisión en estado 'preparada' y devuelve EmisionJSON)
--   _facturacion_preparar(p_venta_ids bigint[], p_cliente_id bigint, p_clase text, p_usuario_id uuid) → jsonb
--       1–50 ventas (repetidas se ignoran). p_cliente_id null = consumidor final sin identificar (doc 99,
--       nro 0, condición 5; solo por debajo de `tope_identificacion`). p_clase 'A' | 'B' | null (null =
--       la que corresponde al cliente). A ⇔ CUIT + condición 1/6/13/16; B ⇔ 4/5/15 o sin cliente.
--       Neto = round(total / 1,21, 2), IVA = total − neto. Cancela las 'preparada' viejas de esas ventas.
--   _facturacion_preparar_nc(p_venta_id bigint, p_usuario_id uuid) → jsonb
--       Venta anulada, con factura y sin NC. Importe = el de esa venta (su parte de neto/IVA), asociada a
--       la emisión de su factura; A → 3, B → 8; mismo receptor que la factura.
--   _facturacion_preparar_prueba(p_clase text, p_cliente jsonb, p_usuario_id uuid) → jsonb
--       Solo en homologación. 'B': $ 121 (neto 100, IVA 21) a consumidor final. 'A': $ 121 al CUIT de
--       p_cliente = {"cuit": "20…", "nombre"?: "…", "condicion_iva_id"?: 1|6|13|16 (por defecto 1)}.
--       prueba = true, sin ventas.
--
-- Emitir (protocolo; la app serializa por punto de venta y tipo)
--   1. Reconciliar primero: _facturacion_emisiones('en_curso'): cada 'a_confirmar' (o 'enviando' de hace
--      más de 10 minutos) se retoma con _facturacion_tomar y, si tiene `numero`, se consulta en ARCA
--      (getVoucherInfo): si existe → _facturacion_autorizar; si no → _facturacion_descartar_numero.
--   2. _facturacion_tomar(p_emision_id bigint, p_usuario_id uuid) → jsonb
--       'preparada' → 'enviando' con la configuración vigente (ambiente, CUIT, punto de venta) y la foto
--       del emisor; vuelve a validar las ventas. Retoma 'a_confirmar' / 'enviando' vencida conservando
--       su número (si `numero` no es null hay que reconciliar antes de seguir). Rechaza (P0001,
--       nombrándola) si hay otra emisión en curso del mismo ambiente/CUIT/punto de venta/tipo.
--   3. _facturacion_registrar_numero(p_id bigint, p_numero bigint, p_fecha date) → jsonb
--       Antes de createVoucher (número = getLastVoucher + 1; fecha a ±10 días de hoy).
--   4a. _facturacion_autorizar(p_id bigint, p_numero bigint, p_fecha date, p_cae text, p_cae_vto date,
--                              p_observaciones jsonb = '[]') → jsonb
--       'autorizada'; escribe factura_* en cada venta (agrupada: cada una su parte de neto/IVA; la de
--       mayor precio —a igual precio, la de mayor número— absorbe el redondeo) o nc_* en la venta.
--   4b. _facturacion_rechazar(p_id bigint, p_errores jsonb, p_observaciones jsonb, p_mensaje text) → jsonb
--       'rechazada' (el número no se consumió; se prepara de nuevo).
--   4c. _facturacion_sin_respuesta(p_id bigint, p_mensaje text) → jsonb
--       Con número registrado → 'a_confirmar'; sin número → 'preparada'.
--   _facturacion_descartar_numero(p_id bigint) → jsonb
--       Reconciliación: el número no figura en ARCA → 'enviando' sin número (pedir uno nuevo).
--
-- Historial y ticket
--   _facturacion_emisiones(p_estado text = null, p_cursor bigint = null, p_limite integer = 50)
--       → setof (id, tipo, clase, cbte_tipo, ambiente, cuit_emisor, pto_vta, numero, numero_texto,
--                estado, prueba, venta_ids, cantidad_ventas, cliente_id, doc_tipo, doc_nro,
--                receptor_nombre, neto, iva, total, fecha, cae, cae_vto, asociada_id, mensaje, intentos,
--                usuario_id, usuario_nombre, creado_en, actualizado_en)
--       p_estado null = todas; 'preparada' | 'enviando' | 'a_confirmar' | 'autorizada' | 'rechazada' |
--       'cancelada' | 'en_curso' (enviando + a_confirmar). Orden id desc, cursor = último id.
--   _facturacion_emision(p_id bigint) → jsonb = EmisionJSON:
--       {id, tipo ('factura'|'nota_credito'), clase ('A'|'B'), cbte_tipo (1|3|6|8), ambiente, cuit_emisor,
--        pto_vta, numero, numero_texto, estado, prueba, venta_ids, cliente_id, doc_tipo (80|96|99), doc_nro,
--        receptor_nombre, receptor_domicilio, condicion_iva_id, condicion_iva (texto), neto, iva, total,
--        fecha, fecha_serv_desde, fecha_serv_hasta, fecha_vto_pago (= fecha), cae, cae_vto, errores,
--        observaciones, mensaje, intentos, usuario_id, usuario_nombre, creado_en, actualizado_en,
--        asociada: {id, cbte_tipo, pto_vta, numero, numero_texto, fecha, cuit} | null,
--        emisor: {cuit, razon_social, domicilio, iibb, inicio_actividades, condicion_iva} (foto al enviar;
--                 null en una 'preparada'),
--        items: [{venta_id, servicio, patente, fecha, precio}],
--        qr_url: 'https://www.arca.gob.ar/fe/qr/?p=' + base64 del JSON de la RG 4892 (solo autorizada)}
--
-- Tutorial y verificación
--   _facturacion_tutorial_leer(p_usuario_id uuid)
--       → setof (paso integer, hechos jsonb, terminado boolean, actualizado_en timestamptz) — 1 fila
--       (paso 0, {} y false si nunca guardó).
--   _facturacion_tutorial_guardar(p_usuario_id uuid, p_paso integer, p_hechos jsonb, p_terminado boolean)
--       → igual que _facturacion_tutorial_leer.
--   _facturacion_estado_base()
--       → setof (ventas_sin_facturar bigint, total_sin_facturar numeric, nc_pendientes bigint,
--                emisiones_en_curso bigint, configuracion_completa boolean, faltan text[], ambiente text)
-- =====================================================================================================

-- -----------------------------------------------------------------------------------------------------
-- Configuración (fila única)
-- -----------------------------------------------------------------------------------------------------
create table public.facturacion_configuracion (
  id                  boolean primary key default true check (id),
  cuit                text check (cuit is null or public.cuit_valido(cuit)),
  razon_social        text check (char_length(razon_social) between 1 and 200),
  domicilio           text check (char_length(domicilio) between 1 and 300),
  iibb                text check (char_length(iibb) between 1 and 50),
  inicio_actividades  date,
  condicion_iva       text not null default 'IVA Responsable Inscripto'
                        check (char_length(condicion_iva) between 1 and 100),
  punto_venta         integer check (punto_venta between 1 and 99998),
  ambiente            text not null default 'homologacion'
                        check (ambiente in ('homologacion', 'produccion')),
  papel_mm            smallint not null default 80 check (papel_mm in (58, 80)),
  logo                text check (char_length(logo) <= 300000
                        and logo ~ '^data:image/(png|jpeg|gif|webp|svg\+xml);base64,'),
  impresora_modo      text not null default 'navegador' check (impresora_modo in ('navegador', 'agente')),
  agente_url          text check (char_length(agente_url) <= 200 and agente_url ~ '^https?://'),
  impresora_nombre    text check (char_length(impresora_nombre) between 1 and 200),
  -- Desde este total el consumidor final se identifica (RG 5700/2025: $ 10.000.000).
  tope_identificacion numeric(14,2) not null default 10000000
                        check (tope_identificacion > 0 and tope_identificacion <> 'NaN'::numeric),
  actualizado_en      timestamptz not null default now(),
  actualizado_por     uuid references public.perfiles (id)
);
insert into public.facturacion_configuracion (id) values (true);

-- -----------------------------------------------------------------------------------------------------
-- Clientes
-- -----------------------------------------------------------------------------------------------------
create table public.facturacion_clientes (
  id               bigint generated always as identity primary key,
  nombre           text not null check (char_length(nombre) between 1 and 200),
  doc_tipo         smallint not null check (doc_tipo in (80, 96)),
  doc_nro          bigint not null,
  condicion_iva_id smallint not null check (condicion_iva_id in (1, 4, 5, 6, 13, 15, 16)),
  domicilio        text check (char_length(domicilio) between 1 and 300),
  email            text check (char_length(email) <= 200 and email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  activo           boolean not null default true,
  creado_en        timestamptz not null default now(),
  actualizado_en   timestamptz not null default now(),
  actualizado_por  uuid references public.perfiles (id),
  constraint facturacion_clientes_documento check (
    (doc_tipo = 80 and public.cuit_valido(lpad(doc_nro::text, 11, '0')))
    or (doc_tipo = 96 and doc_nro between 1000000 and 99999999)),
  -- Con DNI solo un consumidor final (las demás condiciones tienen CUIT).
  constraint facturacion_clientes_dni_consumidor check (doc_tipo = 80 or condicion_iva_id = 5),
  constraint facturacion_clientes_documento_unico unique (doc_tipo, doc_nro)
);

-- -----------------------------------------------------------------------------------------------------
-- Emisiones (cada factura / NC y su log)
-- -----------------------------------------------------------------------------------------------------
create table public.facturacion_emisiones (
  id                  bigint generated always as identity primary key,
  tipo                text not null check (tipo in ('factura', 'nota_credito')),
  cbte_tipo           smallint not null check (cbte_tipo in (1, 3, 6, 8)),
  ambiente            text not null check (ambiente in ('homologacion', 'produccion')),
  cuit_emisor         text not null check (public.cuit_valido(cuit_emisor)),
  pto_vta             integer not null check (pto_vta between 1 and 99998),
  numero              bigint check (numero between 1 and 99999999),
  estado              text not null default 'preparada' check (estado in
                        ('preparada', 'enviando', 'a_confirmar', 'autorizada', 'rechazada', 'cancelada')),
  venta_ids           bigint[] not null default '{}',
  cliente_id          bigint references public.facturacion_clientes (id),
  doc_tipo            smallint not null check (doc_tipo in (80, 96, 99)),
  doc_nro             bigint not null check (doc_nro >= 0),
  receptor_nombre     text check (char_length(receptor_nombre) <= 200),
  receptor_domicilio  text check (char_length(receptor_domicilio) <= 300),
  condicion_iva_id    smallint not null check (condicion_iva_id in (1, 4, 5, 6, 13, 15, 16)),
  neto                numeric(12,2) not null check (neto > 0 and neto <> 'NaN'::numeric),
  iva                 numeric(12,2) not null check (iva >= 0 and iva <> 'NaN'::numeric),
  total               numeric(12,2) not null check (total > 0 and total <> 'NaN'::numeric),
  fecha               date,
  fecha_serv_desde    date not null,
  fecha_serv_hasta    date not null,
  cae                 text check (cae ~ '^\d{14}$'),
  cae_vto             date,
  asociada_id         bigint references public.facturacion_emisiones (id),
  prueba              boolean not null default false,
  errores             jsonb not null default '[]' check (jsonb_typeof(errores) = 'array'),
  observaciones       jsonb not null default '[]' check (jsonb_typeof(observaciones) = 'array'),
  mensaje             text check (char_length(mensaje) <= 2000),
  intentos            integer not null default 0 check (intentos >= 0),
  enviando_desde      timestamptz,
  usuario_id          uuid not null references public.perfiles (id),
  actualizado_por     uuid references public.perfiles (id),
  creado_en           timestamptz not null default now(),
  actualizado_en      timestamptz not null default now(),
  -- Foto del emisor al enviar (para reimprimir lo que se autorizó aunque cambie la configuración).
  emisor_razon_social       text check (char_length(emisor_razon_social) <= 200),
  emisor_domicilio          text check (char_length(emisor_domicilio) <= 300),
  emisor_iibb               text check (char_length(emisor_iibb) <= 50),
  emisor_inicio_actividades date,
  emisor_condicion_iva      text check (char_length(emisor_condicion_iva) <= 100),
  constraint facturacion_emisiones_importes check (neto + iva = total),
  constraint facturacion_emisiones_tipo check ((tipo = 'factura') = (cbte_tipo in (1, 6))),
  constraint facturacion_emisiones_asociada check ((tipo = 'nota_credito') = (asociada_id is not null)),
  constraint facturacion_emisiones_clase_a check (
    cbte_tipo not in (1, 3) or (doc_tipo = 80 and condicion_iva_id in (1, 6, 13, 16))),
  constraint facturacion_emisiones_clase_b check (cbte_tipo not in (6, 8) or condicion_iva_id in (4, 5, 15)),
  constraint facturacion_emisiones_consumidor_final check (
    doc_tipo <> 99 or (doc_nro = 0 and condicion_iva_id = 5)),
  constraint facturacion_emisiones_autorizada check (
    (estado = 'autorizada') = (cae is not null)
    and (estado <> 'autorizada' or (numero is not null and fecha is not null and cae_vto is not null))),
  constraint facturacion_emisiones_numero check (
    estado not in ('preparada', 'rechazada', 'cancelada') or numero is null),
  constraint facturacion_emisiones_a_confirmar check (estado <> 'a_confirmar' or numero is not null),
  constraint facturacion_emisiones_enviando check ((estado = 'enviando') = (enviando_desde is not null)),
  constraint facturacion_emisiones_prueba check (
    not prueba or (ambiente = 'homologacion' and tipo = 'factura' and venta_ids = '{}')),
  constraint facturacion_emisiones_ventas check (
    prueba or (tipo = 'factura' and cardinality(venta_ids) between 1 and 50)
    or (tipo = 'nota_credito' and cardinality(venta_ids) = 1)),
  constraint facturacion_emisiones_fechas_servicio check (fecha_serv_desde <= fecha_serv_hasta)
);
-- Numeración única por ambiente, emisor, punto de venta y tipo.
create unique index facturacion_emisiones_numeracion on public.facturacion_emisiones
  (ambiente, cuit_emisor, pto_vta, cbte_tipo, numero) where numero is not null;
-- Una sola emisión en curso por ambiente, emisor, punto de venta y tipo (la numeración es correlativa
-- y un número a confirmar queda reservado hasta reconciliarlo).
create unique index facturacion_emisiones_una_en_curso on public.facturacion_emisiones
  (ambiente, cuit_emisor, pto_vta, cbte_tipo) where estado in ('enviando', 'a_confirmar');
create index facturacion_emisiones_ventas on public.facturacion_emisiones using gin (venta_ids)
  where estado in ('preparada', 'enviando', 'a_confirmar');
create index facturacion_emisiones_estado on public.facturacion_emisiones (estado, id desc);

-- -----------------------------------------------------------------------------------------------------
-- Tutorial (progreso por usuario)
-- -----------------------------------------------------------------------------------------------------
create table public.facturacion_tutorial (
  usuario_id     uuid primary key references public.perfiles (id) on delete cascade,
  paso           integer not null default 0 check (paso between 0 and 1000),
  hechos         jsonb not null default '{}'
                   check (jsonb_typeof(hechos) = 'object' and octet_length(hechos::text) <= 20000),
  terminado      boolean not null default false,
  actualizado_en timestamptz not null default now()
);

alter table public.facturacion_configuracion enable row level security;
alter table public.facturacion_clientes      enable row level security;
alter table public.facturacion_emisiones     enable row level security;
alter table public.facturacion_tutorial      enable row level security;
-- Sin políticas ni grants: nadie las lee ni escribe directo (solo las RPC _facturacion_*).

-- -----------------------------------------------------------------------------------------------------
-- Columnas de factura y nota de crédito en ventas
-- -----------------------------------------------------------------------------------------------------
alter table public.ventas
  add column factura_tipo       smallint check (factura_tipo in (1, 6)),
  add column factura_pto_vta    integer check (factura_pto_vta between 1 and 99998),
  add column factura_numero     bigint check (factura_numero between 1 and 99999999),
  add column factura_cae        text check (factura_cae ~ '^\d{14}$'),
  add column factura_cae_vto    date,
  add column factura_fecha      date,
  add column factura_cliente_id bigint references public.facturacion_clientes (id),
  add column factura_neto       numeric(12,2)
    check (factura_neto > 0 and factura_neto <> 'NaN'::numeric),
  add column factura_iva        numeric(12,2)
    check (factura_iva >= 0 and factura_iva <> 'NaN'::numeric),
  add column facturado_at       timestamptz,
  add column factura_emision_id bigint references public.facturacion_emisiones (id),
  add column nc_tipo            smallint check (nc_tipo in (3, 8)),
  add column nc_pto_vta         integer check (nc_pto_vta between 1 and 99998),
  add column nc_numero          bigint check (nc_numero between 1 and 99999999),
  add column nc_cae             text check (nc_cae ~ '^\d{14}$'),
  add column nc_cae_vto         date,
  add column nc_fecha           date,
  add column nc_neto            numeric(12,2) check (nc_neto > 0 and nc_neto <> 'NaN'::numeric),
  add column nc_iva             numeric(12,2) check (nc_iva >= 0 and nc_iva <> 'NaN'::numeric),
  add column nc_at              timestamptz,
  add column nc_emision_id      bigint references public.facturacion_emisiones (id);

alter table public.ventas
  -- Todas las factura_* juntas (el cliente es opcional: consumidor final sin identificar).
  add constraint ventas_factura_completa check (
    num_nonnulls(factura_tipo, factura_pto_vta, factura_numero, factura_cae, factura_cae_vto,
                 factura_fecha, factura_neto, factura_iva, facturado_at, factura_emision_id) in (0, 10)
    and (factura_cliente_id is null or factura_tipo is not null)),
  -- Su parte de neto + IVA es exactamente lo cobrado; solo ventas con turno y precio > 0.
  add constraint ventas_factura_importes check (
    factura_tipo is null or (factura_neto + factura_iva = precio and precio > 0 and turno_id is not null)),
  add constraint ventas_nc_completa check (
    num_nonnulls(nc_tipo, nc_pto_vta, nc_numero, nc_cae, nc_cae_vto, nc_fecha, nc_neto, nc_iva,
                 nc_at, nc_emision_id) in (0, 10)),
  -- La NC solo de una venta anulada y facturada, de la misma clase y por el mismo importe.
  add constraint ventas_nc_de_factura check (
    nc_tipo is null or (anulada and factura_tipo is not null
                        and nc_tipo = case factura_tipo when 1 then 3 else 8 end
                        and nc_neto = factura_neto and nc_iva = factura_iva));

create index ventas_sin_facturar on public.ventas (id desc)
  where factura_cae is null and not anulada and turno_id is not null and precio > 0;
create index ventas_facturadas on public.ventas (id desc) where factura_cae is not null;
create index ventas_nc_pendiente on public.ventas (id desc)
  where anulada and factura_cae is not null and nc_cae is null;

-- La app principal las muestra; nadie las escribe (solo _facturacion_autorizar y, al pasar a
-- producción, _facturacion_cambiar_ambiente). Realtime de ventas las manda a quien las puede leer.
grant select (factura_tipo, factura_pto_vta, factura_numero, factura_cae, factura_cae_vto, factura_fecha,
  factura_cliente_id, factura_neto, factura_iva, facturado_at, factura_emision_id, nc_tipo, nc_pto_vta,
  nc_numero, nc_cae, nc_cae_vto, nc_fecha, nc_neto, nc_iva, nc_at, nc_emision_id)
  on public.ventas to authenticated;

-- -----------------------------------------------------------------------------------------------------
-- Auxiliares internas
-- -----------------------------------------------------------------------------------------------------

-- Texto libre: sin espacios de más; vacío = NULL.
create function public._facturacion_texto(p_valor text)
returns text
language sql
immutable
set search_path = ''
as $$
  select nullif(regexp_replace(btrim(p_valor), '\s+', ' ', 'g'), '')
$$;

-- "00003-00000012"
create function public._facturacion_numero_texto(p_pto_vta integer, p_numero bigint)
returns text
language sql
immutable
set search_path = ''
as $$
  select lpad(p_pto_vta::text, 5, '0') || '-' || lpad(p_numero::text, 8, '0')
$$;

create function public._facturacion_clase(p_cbte_tipo smallint)
returns text
language sql
immutable
set search_path = ''
as $$
  select case when p_cbte_tipo in (1, 3) then 'A' when p_cbte_tipo in (6, 8) then 'B' end
$$;

-- Condición frente al IVA del receptor (tabla de ARCA, CondicionIVAReceptorId).
create function public._facturacion_condicion_nombre(p_id smallint)
returns text
language sql
immutable
set search_path = ''
as $$
  select case p_id
    when 1 then 'IVA Responsable Inscripto'
    when 4 then 'IVA Sujeto Exento'
    when 5 then 'Consumidor Final'
    when 6 then 'Responsable Monotributo'
    when 13 then 'Monotributista Social'
    when 15 then 'IVA No Alcanzado'
    when 16 then 'Monotributo Trabajador Independiente Promovido'
  end
$$;

-- Número entero escrito por el usuario (texto o número JSON); vacío = NULL.
create function public._facturacion_entero(p_valor text, p_mensaje text)
returns bigint
language plpgsql
immutable
set search_path = ''
as $$
begin
  if p_valor is null or btrim(p_valor) = '' then
    return null;
  end if;
  if btrim(p_valor) !~ '^\d{1,15}$' then
    raise exception '%', p_mensaje using errcode = '22023';
  end if;
  return btrim(p_valor)::bigint;
end;
$$;

-- Fecha 'AAAA-MM-DD'; vacío = NULL.
create function public._facturacion_fecha(p_valor text, p_mensaje text)
returns date
language plpgsql
stable
set search_path = ''
as $$
begin
  if p_valor is null or btrim(p_valor) = '' then
    return null;
  end if;
  if btrim(p_valor) !~ '^\d{4}-\d{2}-\d{2}$' then
    raise exception '%', p_mensaje using errcode = '22023';
  end if;
  begin
    return to_date(btrim(p_valor), 'YYYY-MM-DD');
  exception when others then
    raise exception '%', p_mensaje using errcode = '22023';
  end;
end;
$$;

-- Qué falta para poder facturar (nombres para mostrar).
create function public._facturacion_config_faltan(p public.facturacion_configuracion)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array_remove(array[
    case when p.cuit is null then 'CUIT' end,
    case when p.razon_social is null then 'Razón social' end,
    case when p.domicilio is null then 'Domicilio' end,
    case when p.inicio_actividades is null then 'Inicio de actividades' end,
    case when p.punto_venta is null then 'Punto de venta' end
  ], null)
$$;

-- Configuración completa (bloqueada para compartir); si no, rechaza diciendo qué falta.
create function public._facturacion_config_lista()
returns public.facturacion_configuracion
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_config public.facturacion_configuracion;
  v_faltan text[];
begin
  select * into v_config from public.facturacion_configuracion where id for share;
  v_faltan := public._facturacion_config_faltan(v_config);
  if cardinality(v_faltan) > 0 then
    raise exception 'Completá la configuración del emisor antes de facturar: falta %',
      array_to_string(v_faltan, ', ') using errcode = 'P0001';
  end if;
  return v_config;
end;
$$;

-- Ventas que esa emisión en curso (enviando / a confirmar) ya incluye, salvo la propia.
create function public._facturacion_en_curso_de_venta(p_venta_id bigint, p_tipo text, p_excepto bigint)
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select e.id from public.facturacion_emisiones e
  where e.estado in ('enviando', 'a_confirmar') and e.tipo = p_tipo
    and e.venta_ids @> array[p_venta_id] and e.id is distinct from p_excepto
  order by e.id
  limit 1
$$;

-- -----------------------------------------------------------------------------------------------------
-- Usuario y configuración
-- -----------------------------------------------------------------------------------------------------
create function public._facturacion_usuario(p_usuario_id uuid)
returns table (id uuid, email text, nombre_completo text, rol public.rol_usuario, activo boolean)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  if p_usuario_id is null or not exists (
    select 1 from public.perfiles p where p.id = p_usuario_id and p.activo
  ) then
    raise exception 'Tu usuario no existe o está desactivado en el sistema de ventas: pedile al administrador que lo active'
      using errcode = '42501';
  end if;
  return query
    select p.id, p.email, p.nombre_completo, p.rol, p.activo
    from public.perfiles p where p.id = p_usuario_id;
end;
$$;

create function public._facturacion_config()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select (to_jsonb(c) - 'id')
    || jsonb_build_object(
         'actualizado_por_nombre', (select p.nombre_completo from public.perfiles p where p.id = c.actualizado_por),
         'completa', cardinality(public._facturacion_config_faltan(c)) = 0,
         'faltan', to_jsonb(public._facturacion_config_faltan(c)))
  from public.facturacion_configuracion c
  where c.id
$$;

create function public._facturacion_guardar_config(p_datos jsonb, p_usuario_id uuid)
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
  perform public._facturacion_usuario(p_usuario_id);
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
    v_texto := nullif(btrim(coalesce(p_datos ->> 'agente_url', '')), '');
    if v_texto is not null and (char_length(v_texto) > 200 or v_texto !~ '^https?://') then
      raise exception 'La dirección del agente de impresión tiene que empezar con http:// (hasta 200 caracteres)'
        using errcode = '22023';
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

  -- CUIT y punto de venta fijan la numeración: no cambian con una emisión en curso.
  if (v_c.cuit, v_c.punto_venta) is distinct from (v_antes.cuit, v_antes.punto_venta) then
    select e.id into v_en_curso from public.facturacion_emisiones e
    where e.estado in ('enviando', 'a_confirmar') order by e.id limit 1;
    if v_en_curso is not null then
      raise exception 'No se puede cambiar el CUIT ni el punto de venta mientras la emisión N° % está en curso: terminala o reconciliala primero',
        v_en_curso using errcode = 'P0001';
    end if;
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

create function public._facturacion_cambiar_ambiente(p_ambiente text, p_confirmacion text, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_c        public.facturacion_configuracion;
  v_en_curso bigint;
begin
  perform public._facturacion_usuario(p_usuario_id);
  if p_ambiente is null or p_ambiente not in ('homologacion', 'produccion') then
    raise exception 'Elegí el ambiente: homologación (pruebas) o producción' using errcode = '22023';
  end if;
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
  return public._facturacion_config();
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Ventas
-- -----------------------------------------------------------------------------------------------------
create function public._facturacion_vendedores()
returns table (id uuid, nombre text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, p.nombre_completo
  from public.perfiles p
  where exists (select 1 from public.ventas v
                where v.usuario_id = p.id and v.turno_id is not null and v.precio > 0)
  order by p.nombre_completo, p.id
$$;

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
  emision_en_curso_id bigint, emision_en_curso_estado text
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
      ec.id, ec.estado
    from public.ventas v
    left join public.perfiles pf on pf.id = v.usuario_id
    left join public.cajas c on c.id = v.caja_id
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

create function public._facturacion_total_seleccion(p_venta_ids bigint[])
returns table (cantidad integer, total numeric, neto numeric, iva numeric, no_facturables bigint[])
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_ids bigint[] := array(select distinct x from unnest(coalesce(p_venta_ids, '{}')) x where x is not null);
begin
  if cardinality(v_ids) > 500 then
    raise exception 'Elegiste demasiadas ventas: hasta 500' using errcode = '22023';
  end if;
  return query
    with f as (
      select v.id, v.precio from public.ventas v
      where v.id = any (v_ids)
        and v.factura_cae is null and not v.anulada and v.turno_id is not null and v.precio > 0
    ), s as (
      select count(*)::integer as cantidad, coalesce(sum(f.precio), 0)::numeric(12,2) as total from f
    )
    select s.cantidad, s.total, round(s.total / 1.21, 2)::numeric(12,2),
           (s.total - round(s.total / 1.21, 2))::numeric(12,2),
           array(select x from unnest(v_ids) x where x not in (select f.id from f) order by x)
    from s;
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Clientes
-- -----------------------------------------------------------------------------------------------------
create function public._facturacion_clientes(
  p_buscar text default null,
  p_cursor bigint default null,
  p_limite integer default 50
)
returns setof public.facturacion_clientes
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_texto   text := public._facturacion_texto(p_buscar);
  v_digitos text := regexp_replace(coalesce(p_buscar, ''), '\D', '', 'g');
  v_patron  text;
begin
  if p_limite is null or p_limite not between 1 and 500 then
    raise exception 'La cantidad por página tiene que estar entre 1 y 500' using errcode = '22023';
  end if;
  if char_length(v_texto) > 200 then
    raise exception 'La búsqueda no puede superar los 200 caracteres' using errcode = '22023';
  end if;
  v_patron := '%' || replace(replace(replace(v_texto, '\', '\\'), '%', '\%'), '_', '\_') || '%';
  return query
    select c.* from public.facturacion_clientes c
    where (v_texto is null
           or c.nombre ilike v_patron
           or (v_digitos <> '' and c.doc_nro::text like v_digitos || '%'))
      and (p_cursor is null or c.id < p_cursor)
    order by c.id desc
    limit p_limite;
end;
$$;

create function public._facturacion_guardar_cliente(p_id bigint, p_datos jsonb, p_usuario_id uuid)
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
       and (char_length(v_c.email) > 200 or v_c.email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$') then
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
-- Detalle de una emisión (EmisionJSON): lo devuelven todas las RPC que la cambian
-- -----------------------------------------------------------------------------------------------------
create function public._facturacion_emision(p_id bigint)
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
      'creado_en', e.creado_en, 'actualizado_en', e.actualizado_en)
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
  actualizado_en timestamptz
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
           e.mensaje, e.intentos, e.usuario_id, p.nombre_completo, e.creado_en, e.actualizado_en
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
-- Preparar
-- -----------------------------------------------------------------------------------------------------
create function public._facturacion_preparar(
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

create function public._facturacion_preparar_nc(p_venta_id bigint, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_config   public.facturacion_configuracion;
  v_venta    public.ventas;
  v_factura  public.facturacion_emisiones;
  v_en_curso bigint;
  v_id       bigint;
begin
  perform public._facturacion_usuario(p_usuario_id);
  v_config := public._facturacion_config_lista();

  select * into v_venta from public.ventas where id = p_venta_id for update;
  if v_venta.id is null then
    raise exception 'La venta N° % no existe', p_venta_id using errcode = '22023';
  end if;
  if v_venta.factura_cae is null then
    raise exception 'La venta N° % no está facturada: no lleva nota de crédito', v_venta.id
      using errcode = 'P0001';
  end if;
  if not v_venta.anulada then
    raise exception 'La venta N° % no está anulada: la nota de crédito se emite solo al anular una venta facturada',
      v_venta.id using errcode = 'P0001';
  end if;
  if v_venta.nc_cae is not null then
    raise exception 'La venta N° % ya tiene su nota de crédito (% %)', v_venta.id,
      public._facturacion_clase(v_venta.nc_tipo),
      public._facturacion_numero_texto(v_venta.nc_pto_vta, v_venta.nc_numero) using errcode = 'P0001';
  end if;
  v_en_curso := public._facturacion_en_curso_de_venta(v_venta.id, 'nota_credito', null);
  if v_en_curso is not null then
    raise exception 'La nota de crédito de la venta N° % ya se está emitiendo (emisión N° %)',
      v_venta.id, v_en_curso using errcode = 'P0001';
  end if;

  select * into v_factura from public.facturacion_emisiones where id = v_venta.factura_emision_id;
  if v_factura.ambiente <> v_config.ambiente then
    raise exception 'La factura de la venta N° % se emitió en %: la nota de crédito se emite en ese mismo ambiente',
      v_venta.id, v_factura.ambiente using errcode = 'P0001';
  end if;

  update public.facturacion_emisiones
  set estado = 'cancelada', mensaje = 'Reemplazada por una nota de crédito preparada después',
      actualizado_en = now(), actualizado_por = p_usuario_id
  where estado = 'preparada' and tipo = 'nota_credito' and venta_ids @> array[v_venta.id];

  insert into public.facturacion_emisiones (
    tipo, cbte_tipo, ambiente, cuit_emisor, pto_vta, venta_ids, cliente_id, doc_tipo, doc_nro,
    receptor_nombre, receptor_domicilio, condicion_iva_id, neto, iva, total, fecha_serv_desde,
    fecha_serv_hasta, asociada_id, usuario_id)
  values (
    'nota_credito', case v_venta.factura_tipo when 1 then 3 else 8 end, v_factura.ambiente,
    v_factura.cuit_emisor, v_config.punto_venta, array[v_venta.id], v_factura.cliente_id,
    v_factura.doc_tipo, v_factura.doc_nro, v_factura.receptor_nombre, v_factura.receptor_domicilio,
    v_factura.condicion_iva_id, v_venta.factura_neto, v_venta.factura_iva, v_venta.precio,
    public.fecha_local(v_venta.creado_en), public.fecha_local(v_venta.creado_en), v_factura.id,
    p_usuario_id)
  returning id into v_id;
  return public._facturacion_emision(v_id);
end;
$$;

create function public._facturacion_preparar_prueba(p_clase text, p_cliente jsonb, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_config    public.facturacion_configuracion;
  v_clase     text := upper(btrim(p_clase));
  v_cuit      text;
  v_nombre    text;
  v_condicion bigint;
  v_hoy       date := public.fecha_local(now());
  v_id        bigint;
begin
  perform public._facturacion_usuario(p_usuario_id);
  v_config := public._facturacion_config_lista();
  if v_config.ambiente <> 'homologacion' then
    raise exception 'Las facturas de prueba se emiten solo en homologación' using errcode = 'P0001';
  end if;
  if v_clase is null or v_clase not in ('A', 'B') then
    raise exception 'La factura de prueba tiene que ser A o B' using errcode = '22023';
  end if;

  if v_clase = 'A' then
    if p_cliente is null or jsonb_typeof(p_cliente) <> 'object' then
      raise exception 'Para la Factura A de prueba ingresá el CUIT del cliente' using errcode = '22023';
    end if;
    v_cuit := regexp_replace(coalesce(p_cliente ->> 'cuit', ''), '\D', '', 'g');
    if not public.cuit_valido(v_cuit) then
      raise exception 'El CUIT del cliente de prueba no es válido: revisá los 11 números' using errcode = '22023';
    end if;
    v_nombre := coalesce(public._facturacion_texto(p_cliente ->> 'nombre'), 'Cliente de prueba');
    if char_length(v_nombre) > 200 then
      raise exception 'El nombre del cliente no puede superar los 200 caracteres' using errcode = '22023';
    end if;
    v_condicion := coalesce(public._facturacion_entero(p_cliente ->> 'condicion_iva_id',
      'Elegí la condición frente al IVA del cliente'), 1);
    if v_condicion not in (1, 6, 13, 16) then
      raise exception 'La Factura A es solo para Responsables Inscriptos o Monotributistas'
        using errcode = 'P0001';
    end if;
  end if;

  update public.facturacion_emisiones
  set estado = 'cancelada', mensaje = 'Reemplazada por otra factura de prueba',
      actualizado_en = now(), actualizado_por = p_usuario_id
  where estado = 'preparada' and prueba;

  insert into public.facturacion_emisiones (
    tipo, cbte_tipo, ambiente, cuit_emisor, pto_vta, venta_ids, doc_tipo, doc_nro, receptor_nombre,
    condicion_iva_id, neto, iva, total, fecha_serv_desde, fecha_serv_hasta, prueba, usuario_id)
  values (
    'factura', case v_clase when 'A' then 1 else 6 end, 'homologacion', v_config.cuit,
    v_config.punto_venta, '{}', case v_clase when 'A' then 80 else 99 end,
    case v_clase when 'A' then v_cuit::bigint else 0 end, v_nombre,
    case v_clase when 'A' then v_condicion else 5 end, 100, 21, 121, v_hoy, v_hoy, true, p_usuario_id)
  returning id into v_id;
  return public._facturacion_emision(v_id);
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Emitir
-- -----------------------------------------------------------------------------------------------------
create function public._facturacion_tomar(p_emision_id bigint, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e          public.facturacion_emisiones;
  o          public.facturacion_emisiones;
  f          public.facturacion_emisiones;
  v_config   public.facturacion_configuracion;
  v_venta    public.ventas;
  v_en_curso bigint;
begin
  perform public._facturacion_usuario(p_usuario_id);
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

    -- Las ventas siguen como cuando se preparó.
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

-- Emisión 'enviando' bloqueada (interna).
create function public._facturacion_enviando(p_id bigint)
returns public.facturacion_emisiones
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
  if e.estado <> 'enviando' then
    raise exception 'La emisión N° % no se está enviando (está %)', e.id, replace(e.estado, '_', ' ')
      using errcode = 'P0001';
  end if;
  return e;
end;
$$;

create function public._facturacion_registrar_numero(p_id bigint, p_numero bigint, p_fecha date)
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
    set numero = p_numero, fecha = p_fecha, actualizado_en = now()
    where id = e.id;
  exception when unique_violation then
    raise exception 'El número % ya es de otra emisión de este punto de venta y tipo: revisá el historial',
      public._facturacion_numero_texto(e.pto_vta, p_numero) using errcode = 'P0001';
  end;
  return public._facturacion_emision(e.id);
end;
$$;

create function public._facturacion_autorizar(
  p_id bigint, p_numero bigint, p_fecha date, p_cae text, p_cae_vto date,
  p_observaciones jsonb default '[]'
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e        public.facturacion_emisiones := public._facturacion_enviando(p_id);
  v_venta  public.ventas;
  v_n      integer;
  v_i      integer := 0;
  v_acum   numeric(12,2) := 0;
  v_neto   numeric(12,2);
begin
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

create function public._facturacion_rechazar(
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
    estado = 'rechazada', numero = null, fecha = null, enviando_desde = null,
    errores = coalesce(p_errores, '[]'), observaciones = coalesce(p_observaciones, '[]'),
    mensaje = left(public._facturacion_texto(p_mensaje), 2000), actualizado_en = now()
  where id = e.id;
  return public._facturacion_emision(e.id);
end;
$$;

create function public._facturacion_sin_respuesta(p_id bigint, p_mensaje text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e public.facturacion_emisiones := public._facturacion_enviando(p_id);
begin
  update public.facturacion_emisiones set
    estado = case when numero is null then 'preparada' else 'a_confirmar' end,
    fecha = case when numero is null then null else fecha end,
    enviando_desde = null,
    mensaje = left(public._facturacion_texto(p_mensaje), 2000), actualizado_en = now()
  where id = e.id;
  return public._facturacion_emision(e.id);
end;
$$;

create function public._facturacion_descartar_numero(p_id bigint)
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
  update public.facturacion_emisiones set
    estado = 'enviando', numero = null, fecha = null,
    enviando_desde = coalesce(enviando_desde, now()), actualizado_en = now()
  where id = e.id;
  return public._facturacion_emision(e.id);
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Tutorial y verificación
-- -----------------------------------------------------------------------------------------------------
create function public._facturacion_tutorial_leer(p_usuario_id uuid)
returns table (paso integer, hechos jsonb, terminado boolean, actualizado_en timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  perform public._facturacion_usuario(p_usuario_id);
  return query
    select coalesce(t.paso, 0), coalesce(t.hechos, '{}'::jsonb), coalesce(t.terminado, false),
           t.actualizado_en
    from (select 1) uno
    left join public.facturacion_tutorial t on t.usuario_id = p_usuario_id;
end;
$$;

create function public._facturacion_tutorial_guardar(
  p_usuario_id uuid, p_paso integer, p_hechos jsonb, p_terminado boolean
)
returns table (paso integer, hechos jsonb, terminado boolean, actualizado_en timestamptz)
language plpgsql
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  perform public._facturacion_usuario(p_usuario_id);
  if p_paso is null or p_paso not between 0 and 1000 then
    raise exception 'El paso del tutorial no es válido' using errcode = '22023';
  end if;
  if p_hechos is null or jsonb_typeof(p_hechos) <> 'object' then
    raise exception 'La lista de verificación del tutorial no es válida' using errcode = '22023';
  end if;
  if octet_length(p_hechos::text) > 20000 then
    raise exception 'La lista de verificación del tutorial es demasiado grande' using errcode = '22023';
  end if;
  insert into public.facturacion_tutorial as t (usuario_id, paso, hechos, terminado, actualizado_en)
  values (p_usuario_id, p_paso, p_hechos, coalesce(p_terminado, false), now())
  on conflict (usuario_id) do update
    set paso = excluded.paso, hechos = excluded.hechos, terminado = excluded.terminado,
        actualizado_en = now();
  return query select * from public._facturacion_tutorial_leer(p_usuario_id);
end;
$$;

create function public._facturacion_estado_base()
returns table (
  ventas_sin_facturar bigint, total_sin_facturar numeric, nc_pendientes bigint,
  emisiones_en_curso bigint, configuracion_completa boolean, faltan text[], ambiente text
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    (select count(*) from public.ventas v
     where v.factura_cae is null and not v.anulada and v.turno_id is not null and v.precio > 0),
    (select coalesce(sum(v.precio), 0)::numeric(14,2) from public.ventas v
     where v.factura_cae is null and not v.anulada and v.turno_id is not null and v.precio > 0),
    (select count(*) from public.ventas v
     where v.anulada and v.factura_cae is not null and v.nc_cae is null),
    (select count(*) from public.facturacion_emisiones e where e.estado in ('enviando', 'a_confirmar')),
    cardinality(public._facturacion_config_faltan(c)) = 0,
    public._facturacion_config_faltan(c),
    c.ambiente
  from public.facturacion_configuracion c
  where c.id
$$;

-- -----------------------------------------------------------------------------------------------------
-- Privilegios: nada para los clientes; las RPC, solo para la service_role (app Facturacion/).
-- -----------------------------------------------------------------------------------------------------
revoke all on function
  public._facturacion_texto(text),
  public._facturacion_numero_texto(integer, bigint),
  public._facturacion_clase(smallint),
  public._facturacion_condicion_nombre(smallint),
  public._facturacion_entero(text, text),
  public._facturacion_fecha(text, text),
  public._facturacion_config_faltan(public.facturacion_configuracion),
  public._facturacion_config_lista(),
  public._facturacion_en_curso_de_venta(bigint, text, bigint),
  public._facturacion_enviando(bigint),
  public._facturacion_usuario(uuid),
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
from public, anon, authenticated;

-- Las auxiliares, ni siquiera la service_role (el local se la da por defecto; la nube no).
revoke all on function
  public._facturacion_texto(text),
  public._facturacion_numero_texto(integer, bigint),
  public._facturacion_clase(smallint),
  public._facturacion_condicion_nombre(smallint),
  public._facturacion_entero(text, text),
  public._facturacion_fecha(text, text),
  public._facturacion_config_faltan(public.facturacion_configuracion),
  public._facturacion_config_lista(),
  public._facturacion_en_curso_de_venta(bigint, text, bigint),
  public._facturacion_enviando(bigint)
from service_role;

grant execute on function
  public._facturacion_usuario(uuid),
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
to service_role;
