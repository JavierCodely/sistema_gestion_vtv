# Facturación electrónica ARCA — prompt adaptado al Sistema VTV

Este archivo es la **especificación que ejecutan los agentes**. Parte de `factura.md` (el pedido
original, que no se toca) y lo adapta al proyecto VTV: misma base Supabase, mismas reglas de
`CLAUDE.md`, mismos agentes. El orden de trabajo está en `EJECUCION.md`.

## 0. Decisiones del negocio (2026-12-09)

1. **Se elimina la integración ARCA anterior** (migraciones 23 a 25: tabla `comprobantes`,
   `arca_*`, `preparar_factura`, Edge Function `arca`, módulo `src/modulos/facturacion`, simulador,
   `/comprobantes/:id`, `/admin/facturacion`, configuración ARCA del admin). No hay ninguna factura
   emitida (ni de homologación ni de producción): la migración borra las tablas sin pasar datos.
2. **La facturación vive solo en la app nueva `Facturacion/`** (Node 18+ + Express + HTML/JS plano),
   con el SDK **`@arcasdk/core`**. La app principal ya no factura: solo muestra si una venta está
   facturada ("Factura B 00003-00000012") o tiene la **nota de crédito pendiente**.
3. **Notas de crédito**: si se anula una venta facturada (en la app principal), queda con la NC
   pendiente (anulada + `factura_cae` + sin `nc_cae`). La app nueva la lista y la emite (A → NC A
   código 3, B → NC B código 8), asociada a la factura (`CbtesAsoc`), por el importe de **esa** venta.
4. Todo empieza en **HOMOLOGACIÓN**. Producción se activa solo desde la app, con doble confirmación.

## 1. Adaptaciones de `factura.md` al proyecto (no son opcionales)

| `factura.md` dice | En el proyecto VTV |
|---|---|
| Tabla y columnas de ventas configurables en `.env` | Fijas: `public.ventas` (`id`, `precio` = total con IVA, `creado_en`, `usuario_id`, `servicio_nombre`, `patente`). No van al `.env` |
| `alter table ... add column if not exists` | Migración nueva en `supabase/migrations/` (nunca se edita una aplicada) + copia para el SQL Editor en `Facturacion/sql/` |
| El backend usa la service_role | **No** (migración 62, auditoría 2026-12-13): el servidor se conecta directo a Postgres con el rol propio **`facturacion_app`** (`FACTURACION_DB_URL`; en la nube, por el pooler), que **solo ejecuta las 25 RPC `_facturacion_*`** (`security definer`): ninguna tabla, ninguna otra función, sin BYPASSRLS ni herencia. La clave publicable se usa solo para el login (`signInWithPassword`, `getUser`). Ni la contraseña de la base ni ninguna clave llegan al navegador |
| Solo entran los emails de `FACTURADOR_EMAILS` | **No** (migración 62): factura quien `_facturacion_usuario` acepta: usuario **activo** y **admin** o con `perfiles.puede_facturar` (lo prende el admin en Usuarios, Edge Function `admin-usuarios`). El mensaje de rechazo es el de la BD (42501) |
| Neto = total / 1,21, IVA = total − neto | Lo calcula **la BD** (al preparar), nunca el frontend. Incluso el "total seleccionado" lo devuelve una RPC |
| Concepto 1 = Productos | La VTV es un **servicio**: `Concepto = 2` con `FchServDesde` (fecha de la venta más vieja), `FchServHasta` (la más nueva) y `FchVtoPago` (= fecha del comprobante) |
| Factura A: condición 1, 6, 13 o 16 | La clase **sale de la condición del cliente** (la decide la BD): A ⇔ CUIT + condición 1, 6, 13 o 16; B ⇔ consumidor final (5), exento (4) o IVA no alcanzado (15). Pedir A para un cliente B (o al revés) se rechaza con un mensaje claro |
| Ventas sin facturar = `factura_cae` null | Y además: no anulada, precio > 0 y **con turno** (las ventas cargadas con fecha pasada no se facturan, decisión 2026-11-21) |
| Config del emisor en el `.env` | En la tabla `facturacion_configuracion` (fila única), editable desde la app. El `.env` tiene solo conexión, puerto y carpetas, y vive **fuera del proyecto** (`%LOCALAPPDATA%\FacturacionVTV\.env` o `FACTURACION_ENV`; un `Facturacion/.env` no se lee) |
| Progreso del tutorial en la base o localStorage | En la base (`facturacion_tutorial`, por usuario); localStorage solo como respaldo si la API no responde |
| Certificado y clave solo en el servidor | En `%LOCALAPPDATA%\FacturacionVTV\certs\<ambiente>\` (Linux/Mac `~/.facturacion-vtv/certs/`) o `FACTURACION_DIR_CERTS`: fuera del proyecto y de OneDrive, permisos solo del usuario. Nunca se mandan al navegador; la base no los guarda |
| Mutex para la numeración | Cola en el proceso **y** reserva en la BD: el número se registra antes de pedir el CAE (`_facturacion_registrar_numero`); si la respuesta no llega, la emisión queda `a_confirmar` y el próximo intento la **reconcilia** con `getVoucherInfo` antes de pedir otro número. Nunca dos CAE para una venta |

## 2. Base de datos (agente `db-supabase`)

### Migración 59 — `quitar_arca_antigua`
- Borra: vista `v_comprobantes`; tablas `comprobantes`, `arca_intentos`, `arca_tokens`,
  `arca_configuracion`, `arca_condiciones_iva`; funciones `preparar_factura`,
  `puede_emitir_comprobante`, `_neto_iva`, todas las `_arca_*`; trigger y función
  `comprobantes_sin_venta_pasada`; enums `ambiente_arca`, `tipo_comprobante`, `estado_comprobante`;
  los secretos de Vault `arca_certificado` / `arca_clave` (con `where`).
- **Se conserva** `cuit_valido()` (la usa la migración 60).
- Quita a `service_role` el `select` por columna de `ventas` (migración 32): ya nadie lo usa.
- Recrea `anular_venta` igual que en la migración 47 **sin** el bloque de comprobantes (la NC
  pendiente pasa a ser un estado derivado de las columnas nuevas).
- Se aplica con o sin datos; no exige nada.

### Migración 60 — `facturacion_ventas`
**Columnas en `ventas`** (las de `factura.md` + las de la NC + el vínculo con la emisión):
`factura_tipo smallint` (1 | 6), `factura_pto_vta integer`, `factura_numero bigint`,
`factura_cae text` (14 dígitos), `factura_cae_vto date`, `factura_fecha date`,
`factura_cliente_id bigint` → `facturacion_clientes`, `factura_neto numeric(12,2)`,
`factura_iva numeric(12,2)`, `facturado_at timestamptz`, `factura_emision_id bigint`;
`nc_tipo` (3 | 8), `nc_pto_vta`, `nc_numero`, `nc_cae`, `nc_cae_vto`, `nc_fecha`, `nc_neto`,
`nc_iva`, `nc_at`, `nc_emision_id`. CHECK de coherencia (todas las `factura_*` juntas; NC solo con
factura; anti-NaN). `grant select` por columna a `authenticated` (la app principal las muestra);
**nadie** las escribe salvo `_facturacion_autorizar`.
En una factura que agrupa varias ventas, cada venta guarda los mismos tipo/punto/número/CAE y **su
parte** de neto e IVA (la última absorbe el redondeo: la suma da exacto el total de la factura).

**Tablas** (RLS habilitada, sin grants a `authenticated`/`anon`; solo las RPC internas):
- `facturacion_configuracion` (fila única): `cuit` (`cuit_valido`), `razon_social` ≤ 200,
  `domicilio` ≤ 300, `iibb` ≤ 50, `inicio_actividades`, `condicion_iva` (texto, por defecto
  "IVA Responsable Inscripto"), `punto_venta` 1–99998, `ambiente` ('homologacion' | 'produccion',
  por defecto homologación), `papel_mm` (58 | 80), `logo` (data URL ≤ 300.000), `impresora_modo`
  ('navegador' | 'agente'), `agente_url` ≤ 200, `impresora_nombre` ≤ 200,
  `tope_identificacion numeric(14,2)` (10.000.000, RG 5700/2025), `actualizado_en`, `actualizado_por`.
- `facturacion_clientes`: `nombre` ≤ 200 (normalizado), `doc_tipo` (80 | 96), `doc_nro`
  (CUIT con `cuit_valido`; DNI 1.000.000–99.999.999), `condicion_iva_id` (1, 4, 5, 6, 13, 15, 16),
  `domicilio` ≤ 300, `email` ≤ 200, `activo`, `creado_en`, `actualizado_en`; único (doc_tipo, doc_nro).
- `facturacion_emisiones` (cada factura/NC y su log): `tipo` ('factura' | 'nota_credito'),
  `cbte_tipo` (1, 3, 6, 8), `ambiente`, `cuit_emisor`, `pto_vta`, `numero`, `estado`
  ('preparada' | 'enviando' | 'a_confirmar' | 'autorizada' | 'rechazada' | 'cancelada'),
  `venta_ids bigint[]`, `cliente_id`, `doc_tipo` (80 | 96 | 99), `doc_nro`, `receptor_nombre`,
  `receptor_domicilio`, `condicion_iva_id`, `neto`, `iva`, `total`, `fecha`, `fecha_serv_desde`,
  `fecha_serv_hasta`, `cae`, `cae_vto`, `asociada_id` (NC → factura), `prueba` (solo homologación,
  sin ventas), `errores jsonb`, `observaciones jsonb`, `mensaje`, `intentos`, `usuario_id`,
  `creado_en`, `actualizado_en`, `emisor_*` (foto del emisor al enviar, para reimprimir).
  Índices únicos: numeración (ambiente, cuit, pto_vta, cbte_tipo, numero) y **una sola emisión en
  curso** (`enviando` o `a_confirmar`) por ambiente/cuit/pto_vta/cbte_tipo.
- `facturacion_tutorial` (por usuario): `paso`, `hechos jsonb` (checklists), `terminado`, `actualizado_en`.

**RPC internas** (`security definer`, `set search_path = ''`, `execute` solo al rol `facturacion_app` desde la migración 62 —antes `service_role`—,
nunca a `authenticated`/`anon`; reciben `p_usuario_id` para auditar; errores en español con los
SQLSTATE de siempre):

| RPC | Qué hace |
|---|---|
| `_facturacion_usuario(p_usuario_id)` | id, email, nombre_completo, rol, activo, puede_facturar (rechaza 42501 si no existe, está desactivado o no está habilitado para facturar; migración 62) |
| `_facturacion_config()` / `_facturacion_guardar_config(p_datos jsonb, p_usuario_id)` | Leer / guardar los datos del emisor, papel, logo e impresora (no cambia el ambiente) |
| `_facturacion_cambiar_ambiente(p_ambiente, p_confirmacion, p_usuario_id)` | Pasar a producción exige `p_confirmacion = 'Las facturas tendrán validez fiscal'`; no se cambia con emisiones en curso |
| `_facturacion_vendedores()` | Usuarios con ventas (id, nombre) para el filtro |
| `_facturacion_ventas(p_estado, p_desde, p_hasta, p_vendedor, p_cursor, p_limite)` | `p_estado` = 'sin_facturar' \| 'facturadas' \| 'nc_pendiente'; cursor por `id desc`; fecha = día de negocio (`fecha_local`); trae vendedor, caja, servicio, patente, medio y las columnas de factura/NC |
| `_facturacion_total_seleccion(p_venta_ids)` | Cantidad, total, neto e IVA de las ventas elegidas (el "total seleccionado") |
| `_facturacion_clientes(p_buscar, p_cursor, p_limite)` / `_facturacion_guardar_cliente(p_id, p_datos, p_usuario_id)` | Búsqueda por nombre o documento; alta/edición |
| `_facturacion_preparar(p_venta_ids, p_cliente_id, p_clase, p_usuario_id)` | Arma la factura (una o varias ventas, `≤ 50`): bloquea las ventas, valida (sin factura, sin anular, con turno, precio > 0, no están en otra emisión en curso), decide la clase, documento y condición (sin cliente = consumidor final 99/0/5; desde el tope hay que identificarlo), calcula neto/IVA y cancela las `preparada` viejas de esas ventas |
| `_facturacion_preparar_nc(p_venta_id, p_usuario_id)` | NC de una venta anulada con factura y sin NC: importes de esa venta, asociada a su factura |
| `_facturacion_preparar_prueba(p_clase, p_cliente, p_usuario_id)` | Solo en homologación: Factura B de $ 121 a consumidor final, o A a un CUIT de prueba; `prueba = true`, sin ventas |
| `_facturacion_tomar(p_emision_id, p_usuario_id)` | Pasa a `enviando` (con la config vigente y la foto del emisor). Si hay otra `a_confirmar` del mismo punto y tipo, rechaza nombrándola (la app la reconcilia primero) |
| `_facturacion_registrar_numero(p_id, p_numero, p_fecha)` | Antes de `createVoucher` |
| `_facturacion_autorizar(p_id, p_numero, p_fecha, p_cae, p_cae_vto, p_observaciones)` | `autorizada` y escribe las columnas de cada venta (o las `nc_*`) |
| `_facturacion_rechazar(p_id, p_errores, p_observaciones, p_mensaje)` | `rechazada` (el número no se consumió; se puede volver a preparar) |
| `_facturacion_sin_respuesta(p_id, p_mensaje)` | Error de red: con número registrado → `a_confirmar`; sin número → `preparada` |
| `_facturacion_descartar_numero(p_id)` | Reconciliación: el número no figura en ARCA → vuelve a `enviando` sin número |
| `_facturacion_emisiones(p_estado, p_cursor, p_limite)` / `_facturacion_emision(p_id)` | Historial y detalle para el ticket (ítems: servicio, patente, fecha y precio de cada venta; QR armado por la BD) |
| `_facturacion_tutorial_leer(p_usuario_id)` / `_facturacion_tutorial_guardar(p_usuario_id, p_paso, p_hechos, p_terminado)` | Progreso del asistente |
| `_facturacion_estado_base()` | Para "Verificar todo": cantidad de ventas sin facturar y configuración completa sí/no |

Tests pgTAP nuevos (`supabase/tests/database/45_facturacion.sql`) y actualizar los que nombraban
lo viejo (08 seguridad, 16 y 17 se borran, 20, 22, 23, etc.). `npm run sql:produccion` y
`npm run db:types` después de las migraciones.

## 3. App principal (agente `frontend-react`)
- Borrar `src/modulos/facturacion`, sus rutas (`/admin/facturacion`, configuración ARCA,
  `/comprobantes/:id`), el ítem del menú, `FacturaDeVenta`/`DialogoFacturar` en la caja y en el
  detalle de turnos, la invalidación `["facturacion", …]` de `useVentasEnVivo` y `comprobantes` del
  canal en vivo, los estilos de impresión del ticket en `index.css`, `tests/unit/modulos/facturacion`,
  `tests/e2e/facturacion.spec.ts`, `tests/arca/simulador.mjs`, `supabase/functions/arca`,
  `supabase/tests/functions/arca.test.mjs`, `ARCA_*` de `supabase/config.toml`, el script
  `arca:simulador` y `docs/arca/`.
- `COLUMNAS_VENTA` suma `factura_tipo, factura_pto_vta, factura_numero, nc_cae`: `TablaVentas`
  muestra en "Factura" → "Factura B 00003-00000012", "NC pendiente" (anulada facturada sin NC),
  "NC emitida" o "—". Nada más: sin botones de facturar.
- Actualizar `CLAUDE.md` (§1, §2, §4 migraciones 59–60, §5, §6, §8 fase 4b, §9 reescrita) y los
  agentes que nombraban la Edge Function `arca`.

## 4. App `Facturacion/` (agentes `arca` y `facturador-ui`)

```
Facturacion/
  factura.md            pedido original (no se toca)
  PROMPT.md · EJECUCION.md · README.md
  .env.example · .gitignore · package.json   (el .env real va fuera del proyecto: server/archivo-env.js)
  sql/                  01_quitar_arca_antigua.sql, 02_facturacion_ventas.sql, 03_facturacion_correcciones.sql (= migraciones 59, 60 y 61) + LEEME.md
  server/               index.js (arranque), app.js (crearApp(deps), para tests), config.js,
                        archivo-env.js (.env fuera del proyecto), dir-certs.js (carpeta privada)
    base-datos.js       Auth con la clave publicable (login) + pool `pg` con el rol facturacion_app
                        (solo rpc _facturacion_*, argumentos con nombre, resultado como PostgREST)
    auth.js             token Bearer → getUser → _facturacion_usuario (activo + admin o puede_facturar)
    arca/               cliente.js (Arca del SDK por ambiente, ticketPath en <carpeta de certificados>/tickets),
                        emisor.js (protocolo de emisión + cola), errores.js (tabla de errores
                        comunes en español simple), padron.js, certificados.js (forge: generar
                        clave+CSR, validar par, CUIT y vencimiento), verificacion.js
    rutas/              sesion, configuracion, certificados, clientes, ventas, facturas, verificacion, tutorial
  public/               index.html, app.js, estilos.css, ticket.js/.css, tutorial/ (pasos.js,
                        ilustraciones.js — SVG que imitan ARCA —, capturas/ con LEEME.md)
  print-agent/          agente ESC/POS en :9100 (node-thermal-printer) + script de inicio con Windows
  scripts/              configurar.js (crea el .env afuera), prueba-homologacion.js (Factura B de $ 121 → CAE)
  tests/                node:test con un ARCA falso (nunca ARCA real) contra Supabase local
```

### Backend (agente `arca`)
- Express en `http://localhost:3000` (`PUERTO`, escucha solo en 127.0.0.1 y responde 403 a todo
  `Host` que no sea `localhost:<PUERTO>` / `127.0.0.1:<PUERTO>`, contra DNS rebinding), JSON, `helmet`-style headers básicos, límite de
  cuerpo 1 MB (el logo). Errores `{ error }` en español: 400 dato, 401 sesión, 403 permiso, 409 regla.
- Login: `POST /api/sesion` (email + contraseña con la clave publicable) devuelve los tokens; el
  front los guarda en `sessionStorage` y renueva con `POST /api/sesion/renovar`. Todo `/api/*` exige
  `Authorization: Bearer`.
- SDK `@arcasdk/core@2.0.2`: `new Arca({ cuit, cert, key, production, ticketPath })`;
  `electronicBillingService.getServerStatus / getSalesPoints / getLastVoucher / createVoucher /
  getVoucherInfo`; `registerInscriptionProofService.getTaxpayerDetails` ("Buscar en ARCA", si falla
  se carga a mano). Payload: `CantReg 1, Concepto 2, MonId "PES", MonCotiz 1, ImpTotConc 0, ImpOpEx 0,
  ImpTrib 0, Iva [{Id 5, BaseImp, Importe}], CondicionIVAReceptorId` (obligatorio), `CbtesAsoc` en NC.
  ImpTotal = neto + IVA exacto (lo garantiza la BD).
- El SDK se usa detrás de una interfaz (`crearArca(config)`) para inyectar un **ARCA falso** en los
  tests. Endpoints del SDK fijos: en local no hay simulador.
- Emisión (cola por punto de venta y tipo): reconciliar las `a_confirmar` → `_facturacion_tomar` →
  `getLastVoucher` + 1 → `_facturacion_registrar_numero` → `createVoucher` → autorizar / rechazar /
  sin respuesta. Si `Resultado ≠ "A"` o no hay CAE: errores y observaciones de ARCA tal cual + la
  explicación de `errores.js`.
- "Una factura por venta" = una emisión por venta, en serie. "Agrupar" = una emisión con todas.
- Certificados: `POST /api/certificados/generar` (forge, RSA 2048, CSR con
  `/C=AR/O=<razón social>/CN=<alias>/serialNumber=CUIT <cuit>`, guarda en `<carpeta de certificados>/<ambiente>/`),
  descarga del CSR y de la clave (para la copia de seguridad), `POST /api/certificados/subir` (.crt
  y, si no se generó acá, la .key): valida que se correspondan, CUIT y vencimiento.
- `POST /api/verificacion` corre los chequeos del servidor (certificado y clave, vencimiento,
  `getServerStatus`, WSAA, punto de venta + `getLastVoucher`, Supabase); la impresora la verifica el
  navegador.
- `npm run prueba:homologacion` pide email y contraseña de un usuario habilitado y emite la Factura B de $ 121 y muestra el CAE.
- **Base de datos** (migración 62): `FACTURACION_DB_URL` con el rol `facturacion_app`. Local:
  `postgresql://facturacion_app:facturacion_local@127.0.0.1:54322/postgres` (lo deja el seed). Nube:
  el admin le pone contraseña y LOGIN con `supabase/produccion/61_rol_facturacion.sql` y la cadena es
  la del pooler `postgresql://facturacion_app.<project_ref>:<contraseña>@<pooler>:6543/postgres`, con
  SSL verificado (certificado de Supabase en `FACTURACION_DB_CA` o `supabase-ca.crt` junto al `.env`).
  El servidor rechaza cualquier otro usuario (`postgres`, etc.). Las RPC se llaman calificadas y con
  argumentos con nombre (`select … from public._facturacion_x(p_a => $1::tipo)`); los errores
  42501/22023/P0001 se mapean a 403/400/409 con el mensaje de la BD.
- **Log en vivo**: la conexión se cierra al vencer el `exp` del token y se revalida cada 60 s
  (`getUser` + `_facturacion_exigir_admin`); antes de cerrar manda `{ tipo: "fin" }` y el navegador se
  reconecta con la sesión renovada. Máximo 5 pantallas de Log abiertas (429).
- **CSP**: el `connect-src` lleva el `agente_url` de la base desde el arranque (se lee antes de
  atender el primer pedido) y se actualiza al leer o guardar la configuración.

### Frontend y tutorial (agente `facturador-ui`)
Todo lo de `factura.md` §Funciones 2–6, §Impresora (opción A navegador `window.print()` en iframe,
`@page { size: 80mm auto; margin: 0 }`, cuerpo 72 mm / 48 mm, monoespaciada 11–12 px, QR 35 mm;
opción B al agente con respaldo automático a A) y §Tutorial completo: asistente a pantalla completa
la primera vez o si falta configuración, barra de progreso, Anterior/Siguiente, retomar; botón
"📘 Tutorial" con índice; "?" en cada pantalla; indicador "🧪 HOMOLOGACIÓN (pruebas)" (amarillo) /
"✅ PRODUCCIÓN" (verde); cada paso con título, explicación simple, ilustración SVG que imita ARCA
(flechas, recuadros rojos numerados) reemplazable por `public/tutorial/capturas/NN-nombre.png`,
zoom al hacer clic, comandos con "Copiar" y CUIT/alias/razón social completados solos; las siete
partes del tutorial de `factura.md`; tabla de errores comunes de ARCA. Sin frameworks: módulos ES
nativos, sin build.

### Ticket térmico
Datos del emisor (foto de la emisión), "FACTURA A/B" o "NOTA DE CRÉDITO A/B" con código
(01/06/03/08), punto de venta y número `00001-00000001`, fecha, cliente, ítems (servicio + patente +
precio), en A neto + IVA 21 % + total, en B total + "Régimen de Transparencia Fiscal al Consumidor
(Ley 27.743) - IVA Contenido: $ X", CAE y vencimiento, QR oficial
(`https://www.arca.gob.ar/fe/qr/?p=` + base64 del JSON `{ver:1, fecha, cuit, ptoVta, tipoCmp,
nroCmp, importe, moneda:"PES", ctz:1, tipoDocRec, nroDocRec, tipoCodAut:"E", codAut}`) y, en
homologación, "Comprobante de prueba sin validez fiscal".

## 5. Calidad
- `npm run verificar` del proyecto en verde (incluye ahora `npm run facturacion:test`).
- Tests de la app: unitarios de importes, CUIT, QR, errores, ticket; integración del flujo completo
  contra Supabase local con ARCA falso (factura B, A, agrupada, rechazo, corte de red y
  reconciliación, NC); seguridad (sin token, email no habilitado, usuario desactivado).
- Revisión final: `qa-tester` → `revisor-codigo` → `ciberseguridad`.
