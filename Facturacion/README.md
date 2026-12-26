# Facturación ARCA — Sistema VTV

Programa simple para emitir **Factura A, Factura B y notas de crédito** de ARCA (ex AFIP) sobre las
ventas que cargan los cajeros en el Sistema VTV. Usa la misma base de Supabase.

- Especificación para los agentes: `PROMPT.md` · orden de trabajo: `EJECUCION.md`.
- Scripts SQL para el SQL Editor de Supabase: `sql/` (ver `sql/LEEME.md`).

## Inicio rápido

```bash
cd Facturacion
npm install
npm run configurar          # crea el .env FUERA del proyecto (ver abajo) y dice dónde
                            #   local: npm run configurar -- --local  (ya queda completo)
npm start                   # abrir http://localhost:3000
npm test                    # no necesita .env: usa el Supabase local del proyecto
```

### El `.env` (fuera del proyecto)
La carpeta del proyecto puede estar sincronizada con OneDrive, así que el `.env` (tiene la contraseña
de la base) vive en una carpeta privada de la PC:

- Windows: `%LOCALAPPDATA%\FacturacionVTV\.env` · Linux/Mac: `~/.facturacion-vtv/.env`
- o el archivo que diga la variable del sistema `FACTURACION_ENV`.

`npm run configurar` crea la carpeta y el archivo (copia de `.env.example`) con permisos **solo para
tu usuario** (Windows: `icacls /inheritance:r`, igual que la carpeta de certificados) y nunca pisa uno
existente. **Un `Facturacion/.env` dentro del proyecto ya no se lee** (seguro por defecto): si existe,
la app avisa al arrancar con el comando para moverlo (`move "…\Facturacion\.env" "%LOCALAPPDATA%\FacturacionVTV\.env"`)
y hay que borrarlo también de la papelera de OneDrive. Si siguen `SUPABASE_SERVICE_ROLE_KEY` o
`FACTURADOR_EMAILS`, avisa que ya no se usan y que conviene borrarlas. Variables (ver `.env.example`):
`SUPABASE_URL`, `SUPABASE_ANON_KEY` (solo login), `FACTURACION_DB_URL`, `FACTURACION_DB_CA` (opcional),
`PUERTO`, `ARCA_TIMEOUT_MS`, `FACTURACION_DIR_CERTS`.

### Base de datos: rol `facturacion_app` (no la service_role)
El servidor entra a Postgres con el rol **`facturacion_app`** (migración 62), que **solo** puede
ejecutar las 25 RPC `_facturacion_*`: no lee ni escribe tablas, no ejecuta otras funciones, sin
BYPASSRLS ni herencia. La service_role no se usa (ni se guarda en esta PC). El servidor rechaza una
`FACTURACION_DB_URL` con otro usuario (`postgres`, etc.).

- **Local**: `postgresql://facturacion_app:facturacion_local@127.0.0.1:54322/postgres` (la contraseña
  la pone `supabase/seed.sql`; `npm run configurar -- --local` ya la escribe).
- **Nube**: aplicar `sql/04_facturacion_rol_propio.sql` (migración 62) y después, en el SQL Editor,
  `supabase/produccion/61_rol_facturacion.sql` con una contraseña nueva de 32+ letras y números (le da
  LOGIN; borrá la consulta del historial del SQL Editor). La cadena es la del **Transaction pooler**
  (Dashboard → Connect), con el ref del proyecto en el usuario:
  `postgresql://facturacion_app.<project_ref>:<contraseña>@<pooler>:6543/postgres`.
  La conexión va cifrada y verificando el certificado de Supabase, que no es de una autoridad pública:
  bajalo en Dashboard → Database → SSL Configuration → *Download certificate* y guardalo como
  `supabase-ca.crt` junto al `.env` (o poné su ruta en `FACTURACION_DB_CA`).
- **Quién factura**: los administradores siempre; el resto, si el admin lo habilita en Usuarios del
  Sistema VTV ("Puede facturar", `perfiles.puede_facturar`). Tienen que estar activos. Si no, la app
  responde 403 con el mensaje de la base ("Tu usuario no está habilitado para facturar: pedile al
  administrador que lo habilite en Usuarios"). Se revisa en cada pedido.

### Certificados
El certificado, la clave privada, el CSR y los tickets de WSAA quedan en
`%LOCALAPPDATA%\FacturacionVTV\certs\<homologacion|produccion>\` (Linux/Mac
`~/.facturacion-vtv/certs/`), o en `FACTURACION_DIR_CERTS`: fuera del proyecto y de OneDrive, con
permisos solo para tu usuario. Si quedaron en la carpeta vieja `Facturacion/certs/`, la app avisa al
arrancar cómo moverlos (no los mueve sola).

La primera vez la app abre sola **Conectar con ARCA** (ver abajo). Todo arranca en
**🧪 HOMOLOGACIÓN** (pruebas, sin validez fiscal). Producción se activa solo desde la app.

## Conectar con ARCA (asistente de 5 pasos)

Pantalla **Conectar con ARCA** (`#/conectar`, solo un admin). Mientras falte el certificado, los datos
del emisor o el punto de venta, la app arranca ahí; después queda en el menú. No hace falta saber
nada del SDK ni de ARCA:

1. **Tu CUIT** (se valida el dígito verificador).
2. **Pedí el certificado**: un botón genera la clave (queda en esta PC) y el pedido (CSR) con un alias
   propuesto; se copia con un clic y la app muestra **qué hacer en ARCA** según el ambiente (WSASS en
   homologación; Administración de Certificados Digitales, relaciones y punto de venta Web Services
   en producción), con el enlace a ARCA y "Ver los pasos con imágenes" (tutorial).
3. **Cargá el certificado**: se pega tal cual sale de ARCA (o se elige el `.crt`); si pegan la clave
   o el pedido por error, lo avisa.
4. **Probá la conexión** (`POST /api/conexion/probar`): ingreso a ARCA + permiso para `wsfe`; si falla,
   el error explicado y qué hacer. Si conecta, trae del padrón **razón social, domicilio y condición
   frente al IVA** y los **puntos de venta** Web Services (en homologación ARCA no los lista: propone
   el 1); el admin completa el inicio de actividades y confirma. Si el CUIT no es Responsable
   Inscripto lo avisa (un monotributista o exento emite Factura C, que este programa no hace).
5. **Factura de prueba**: en homologación, una Factura B de $ 121 con su CAE; después, "Ir a facturar".

Para producción: guía paso a paso en [`PRODUCCION.md`](PRODUCCION.md) (base en la nube, PC de la
planta, certificado y punto de venta en ARCA, pase a producción y primera factura real). El tutorial
largo (📘) sigue disponible para el detalle con imágenes.

**App de escritorio de Windows** (instalador `.exe`, ventana propia, impresión integrada sin el
agente aparte y pantalla de primera configuración del `.env`): [`escritorio/LEEME.md`](escritorio/LEEME.md)
(`cd escritorio && npm install && npm run instalador`).

| Comando | Qué hace |
|---|---|
| `npm run configurar` | Crea el `.env` fuera del proyecto (`-- --local`: completo para el Supabase local) |
| `npm start` | Servidor en `http://localhost:3000` |
| `npm test` | Tests (ARCA falso, nunca ARCA real) contra el Supabase **local** del proyecto |
| `npm run prueba:homologacion` | Pide email y contraseña de un usuario habilitado, emite una Factura B de $ 121 en homologación y muestra el CAE |
| `cd print-agent && npm install && npm start` | Agente de impresión ESC/POS (opción B) en `http://localhost:9100` |

## Requisitos
- Node 18.18 o más nuevo.
- Clave fiscal nivel 3 del titular del CUIT emisor, que tiene que ser **Responsable Inscripto**.
- Impresora térmica de 80 mm (o 58 mm) con su driver de Windows.
- Las migraciones 59 a 62 aplicadas en Supabase (`sql/`) y el rol `facturacion_app` con contraseña
  (`supabase/produccion/61_rol_facturacion.sql`).

## API (contrato entre `server/` y `public/`)

Todo es JSON. Salvo `POST /api/sesion` y `GET /api/salud`, todas las rutas exigen
`Authorization: Bearer <access_token>`. Errores: `{ "error": "mensaje en español" }` con 400 (dato
inválido), 401 (sin sesión o vencida), 403 (sin permiso), 409 (regla de negocio o ARCA), 500.
Los importes viajan como **número** (pesos con 2 decimales); el navegador no los calcula.

**Solo un admin configura** (migración 61): `PUT /api/configuracion`, `POST /api/configuracion/ambiente`,
`POST /api/certificados/generar`, `POST /api/certificados/subir`, `POST /api/conexion/probar`, `GET /api/log/vivo` y la descarga de `clave.key` responden 403
"Solo un administrador puede cambiar la configuración de facturación" a un facturador que no es admin
(facturar, emitir NC, clientes e historial siguen siendo de cualquier facturador habilitado y activo).
Generar la clave, descargarla, subir el certificado y cambiar el ambiente quedan en `facturacion_auditoria`
(quién, qué, en qué ambiente y cuándo; solo se lee desde la base).

| Método y ruta | Cuerpo / query | Respuesta |
|---|---|---|
| `GET /api/salud` | — | `{ ok: true }` |
| `POST /api/sesion` | `{ email, password }` | `{ access_token, refresh_token, expira_en, usuario: { id, email, nombre } }` |
| `POST /api/sesion/renovar` | `{ refresh_token }` | igual que el anterior |
| `GET /api/sesion` | — | `{ usuario }` |
| `GET /api/estado` | — | `{ ambiente: "homologacion"\|"produccion", configuracion_completa, certificado: { cargado, vence, cuit, dias_para_vencer } \| null, falta: [ "emisor"\|"punto_venta"\|"certificado"\|"impresora" ] }` (abre el asistente si `falta` no está vacío) |
| `GET /api/configuracion` | — | `{ cuit, razon_social, domicilio, iibb, inicio_actividades, condicion_iva, punto_venta, ambiente, papel_mm, logo, impresora_modo, agente_url, impresora_nombre, tope_identificacion }` |
| `PUT /api/configuracion` | mismos campos (sin `ambiente`) | la configuración guardada |
| `POST /api/configuracion/ambiente` | `{ ambiente, confirmacion }` (producción: `confirmacion = "Las facturas tendrán validez fiscal"`) | la configuración |
| `GET /api/certificados` | — | `{ homologacion: Estado, produccion: Estado }` con `Estado = { clave_generada, csr, certificado, cuit, vence, alias }` |
| `POST /api/certificados/generar` | `{ ambiente, alias }` | `{ csr }` (PEM; la clave queda en `<carpeta de certificados>/<ambiente>/`) |
| `GET /api/certificados/:ambiente/pedido.csr` · `/clave.key` | — | descarga del archivo (copia de seguridad) |
| `POST /api/certificados/subir` | `{ ambiente, certificado, clave? }` (texto PEM) | `Estado` |
| `GET /api/log/vivo` | — (solo admin) | `text/event-stream`: una línea `data: {json}` por evento desde que se abre (nada de antes, nada guardado; `: latido` cada 20 s). Evento: `{ id, hora, tipo: "inicio"\|"arca"\|"api"\|"servidor", nivel: "info"\|"error", titulo, … }`; `arca` suma `operacion, ambiente, cuit, origen, usuario, emision_id, duracion_ms, pedido, respuesta, error` (`pedido`/`respuesta` = `{ texto, cortado }`, sin PEM, token ni sign); `api` suma `ruta, status, duracion_ms, usuario, mensaje` |
| `POST /api/conexion/probar` | — (solo admin; 409 sin CUIT o sin certificado vigente del CUIT) | `{ ambiente, autenticacion: { ok, detalle, solucion? }, puntos_venta: [{ nro, tipo, habilitado, motivo }], punto_sugerido, aviso_puntos, emisor: { razon_social, domicilio, condicion_iva_id, condicion_iva } \| null, aviso_emisor }` (solo lee ARCA; no guarda nada) |
| `GET /api/vendedores` | — | `[{ id, nombre }]` |
| `GET /api/ventas` | `?estado=sin_facturar\|facturadas\|nc_pendiente&desde=AAAA-MM-DD&hasta=&vendedor=&empresa=&cursor=` | `{ ventas: [Venta], siguiente: cursor \| null }` (cada venta trae `empresa` y `factura_a`: `{ id, numero, depositada }` o null) |
| `GET /api/empresas` | `?buscar=` | `{ empresas: [Empresa] }`: `{ id, razon_social, cuit, activa, cliente_id, sin_facturar: { cantidad, total }, pendientes: { cantidad, total }, facturas_cantidad, ultima_venta, facturas: null }` (migración 73) |
| `GET /api/empresas/:id` | — | `Empresa` con `facturas`: `[{ id, numero, fecha, total, pendiente, cantidad_ventas, estado, depositada_en, emitida_en_arca, homologacion }]` (404 si no existe) |
| `POST /api/ventas/total` | `{ venta_ids }` | `{ cantidad, total, neto, iva }` |
| `GET /api/clientes` | `?buscar=&cursor=` | `{ clientes: [Cliente], siguiente }` |
| `POST /api/clientes` · `PUT /api/clientes/:id` | `{ nombre, doc_tipo: 80\|96, doc_nro, condicion_iva_id, domicilio, email }` | `Cliente` |
| `GET /api/padron/:cuit` | — | `{ nombre, domicilio, condicion_iva_id \| null }` (si ARCA falla: 409, se carga a mano) |
| `POST /api/facturas` | `{ venta_ids, cliente_id \| null, clase: "A"\|"B", agrupar: boolean }` | `{ emisiones: [Emision] }` (una por venta o una sola) |
| `POST /api/facturas/prueba` | `{ clase: "A"\|"B", cliente?: { doc_nro, nombre } }` | `{ emision: Emision }` (solo homologación) |
| `POST /api/notas-credito` | `{ venta_id }` | `{ emision: Emision }` |
| `POST /api/emisiones/:id/reintentar` | — | `{ emision: Emision }` |
| `GET /api/emisiones` | `?estado=&cursor=` | `{ emisiones: [Emision], siguiente }` |
| `GET /api/emisiones/:id` | — | `Emision` con `items`, `qr_url`, `qr_imagen` (data URL PNG) y `emisor` (para el ticket) |
| `POST /api/verificacion` | — | `{ chequeos: [{ id, titulo, ok, detalle, solucion }] }` (servidor; la impresora la verifica el navegador) |
| `GET /api/tutorial` · `PUT /api/tutorial` | `{ paso, hechos, terminado }` | el progreso |
| `GET /api/errores-arca` | — | `[{ codigo, titulo, explicacion, solucion }]` (tabla de errores comunes) |

- `Venta = { id, fecha, creado_en, precio, servicio_nombre, patente, vendedor_id, vendedor_nombre, caja_nombre, medio, anulada, anulada_en, anulada_motivo, factura: null | Comprobante, nc: null | Comprobante, emision_en_curso: null | { id, estado }, cliente_transferencia: null | "consumidor_final" | "empresa", empresa: null | { id, razon_social, cuit, cliente_id } }` con
  `empresa` = la empresa de una transferencia (la que eligió o creó el cajero; migración 72) y
  `cliente_id` = el cliente de facturación activo con ese CUIT, o `null` si todavía no está cargada, y
  `Comprobante = { tipo (código 1/6/3/8), clase ("A"|"B"), pto_vta, numero, numero_formateado, cae, cae_vto, fecha, neto, iva, emision_id }`.
- `Emision = { id, tipo ("factura"|"nota_credito"), clase, cbte_tipo, estado, ambiente, cuit_emisor, pto_vta, numero, numero_formateado, fecha, total, neto, iva, cae, cae_vto, receptor: { doc_tipo, doc_nro, nombre, condicion_iva_id, condicion_iva, domicilio }, cliente_id, venta_ids, asociada_id, prueba, mensaje, errores, observaciones, explicacion, intentos, usuario_nombre, creado_en, actualizado_en }`
  (`errores`/`observaciones` = `[{ code, msg }]` tal cual ARCA; `explicacion` = texto simple de `server/arca/errores.js` cuando hubo error o mensaje, si no `null`).
- `GET /api/emisiones/:id` agrega `fecha_serv_desde`, `fecha_serv_hasta`, `fecha_vto_pago`,
  `emisor: { razon_social, cuit, domicilio, iibb, inicio_actividades, condicion_iva }` (foto al enviar),
  `items: [{ venta_id, servicio_nombre, patente, fecha, precio }]`, en NC `asociada: { id, cbte_tipo, clase, pto_vta, numero, numero_formateado, fecha, cuit }`,
  `qr_url` (lo arma la BD, RG 4892) y `qr_imagen` (data URL PNG).
- Estados de una emisión que puede devolver facturar/reintentar (siempre 200): `autorizada`; `rechazada` (ARCA
  la rechazó: el número no se usó; **Reintentar** la prepara de nuevo con los mismos datos); `a_confirmar` (se
  cortó la respuesta: **Reintentar** consulta a ARCA antes de pedir otro número); `preparada` con `mensaje` (no
  se llegó a pedir número, ej. sin internet). Una regla que impide facturar (venta ya facturada, otra emisión
  a confirmar del mismo punto y tipo, falta el certificado…) es 409 con `{ error }`.
- `POST /api/facturas` con `agrupar: false` emite una por venta en serie y se frena en la primera que no
  queda autorizada: la respuesta trae entonces `error` (texto) además de `emisiones` (las intentadas).
  Hasta 50 ventas por pedido.
- Listados con cursor (`/api/ventas`, `/api/clientes`, `/api/emisiones`): `?limite=` opcional (1–500, 50 por
  defecto); `siguiente` = id para pedir la página siguiente o `null`.
- `GET /api/certificados` → `Estado = { clave_generada, csr, certificado, cuit, vence, alias, dias_para_vencer }`.
  Generar otra clave guarda la anterior en `<carpeta de certificados>/<ambiente>/anteriores/<fecha>/` (nunca se borra una clave).
- `POST /api/configuracion/ambiente`: a producción exige la frase **y** el certificado de producción cargado,
  vigente y del CUIT del emisor; volver a homologación: `{ ambiente: "homologacion", confirmacion: null }`.
- `PUT /api/tutorial`: `{ paso: entero 0–1000, hechos: objeto JSON libre (hasta 20 KB, ej. `_datos`), terminado: boolean }`.
- 404 `{ error }` para una ruta `/api/*` inexistente; los estáticos responden a GET y HEAD y un archivo que no
  existe da 404 (sin volver a `index.html`).
- Cabeceras: CSP (`script-src 'self'`, `style-src 'self' 'unsafe-inline'`, `img-src 'self' data: blob:`,
  `connect-src 'self'` + `http://localhost:9100` + el origen de `agente_url` de la base, leído al arrancar
  —antes del primer pedido— y actualizado al leer o guardar la configuración; el navegador aplica la CSP
  nueva al recargar la página), `nosniff`,
  `X-Frame-Options: SAMEORIGIN`, `Referrer-Policy: no-referrer`; `/api/*` con `Cache-Control: no-store`.
  El servidor escucha solo en `127.0.0.1` y responde 403 "Host no permitido" a todo pedido cuyo `Host`
  no sea `localhost:<PUERTO>` ni `127.0.0.1:<PUERTO>` (DNS rebinding).
- `GET /api/log/vivo`: la conexión dura lo que el token (se cierra al vencer su `exp`) y cada 60 s se
  revalida la sesión y el rol admin; antes de cerrar manda `{ tipo: "fin", motivo:
  "sesion_vencida"|"sin_permiso" }` y el navegador se reconecta con la sesión renovada. Hasta 5
  pantallas abiertas a la vez (429).
- `POST /api/sesion` / `renovar` y cualquier ruta: 403 con el mensaje de la BD si el usuario está
  desactivado o no está habilitado para facturar.

### Emisión: nunca dos CAE para una venta
Cola por ambiente/CUIT/punto de venta/tipo en el proceso y, en la BD, una sola emisión en curso por punto y
tipo. Antes de emitir se reconcilian las `a_confirmar` (y las `enviando` cortadas) del mismo punto y tipo con
`getVoucherInfo`: si figura y coincide (documento, importe, fecha y CAE de 14 dígitos) se autoriza con ese CAE;
si no figura se confirma con `getLastVoucher`: si el último ≥ número **no** se pide otro ("reintentá en unos
minutos"), si no, se descarta el número; la BD no deja descartarlo hasta **5 minutos** después de registrado
(ARCA puede estar procesándolo todavía): antes, la emisión sigue a confirmar con "ARCA puede estar procesando
todavía el comprobante…". Después: `getLastVoucher + 1` → número registrado en la BD →
`createVoucher` (`Concepto 2`, `FchServDesde/Hasta`, `FchVtoPago`, `Iva [{Id 5}]`, `CondicionIVAReceptorId`,
`CbtesAsoc` en NC) → autorizada / rechazada / a confirmar.

### "Buscar en ARCA" (padrón)
`ws_sr_constancia_inscripcion` (`getTaxpayerDetails`): nombre = razón social o apellido + nombre; domicilio
fiscal = dirección, localidad, provincia y CP. Condición frente al IVA **estimada** (el usuario la confirma):
con datos de monotributo → 6; impuesto 30 (IVA) activo → 1; 32 (IVA exento) → 4; 34 (IVA no alcanzado) → 15;
si no, `null` (se elige a mano). Monotributista Social (13) y Trabajador Independiente Promovido (16) no se
distinguen en la constancia. Si ARCA falla o no encuentra el CUIT: 409 y se carga a mano.

### Fuentes normativas (verificadas el 2026-12-09)
- ARCA, **WSFEv1 — Manual para el desarrollador RG 4291, Proyecto FE v4.8**, revisión del 01/12/2026
  (https://www.arca.gob.ar/ws/documentacion/manuales/manual-desarrollador-ARCA-COMPG.pdf, enlazado desde
  https://www.arca.gob.ar/ws/documentacion/ws-factura-electronica.asp): `CondicionIVAReceptorId` obligatorio
  según la RG 5616 (códigos 10242, 10243, 10245, 10246; la v4.8 ajusta 10245 y 10246); ImpTotal = ImpTotConc +
  ImpNeto + ImpOpEx + ImpTrib + ImpIVA (10048); número correlativo y fecha N±10 días para servicios (10016);
  Concepto 2/3 exige `FchServDesde`, `FchServHasta` y `FchVtoPago`; Factura A con DocTipo 80 (10013);
  punto de venta habilitado para el WS (10004/10006 en FECAESolicitar, 11002 en FECompUltimoAutorizado); errores
  generales 500–502 y 600–602; tabla de condiciones frente al IVA (1, 4, 5, 6, 13, 15, 16).
- ARCA, **WSAA — Manual del Desarrollador, Publicación 20.2.19** (https://www.afip.gob.ar/ws/WSAA/WSAAmanualDev.pdf),
  cap. 10: certificado no emitido por AC de confianza / de otro ambiente, computador no autorizado a acceder al
  servicio, "ya posee un TA válido" (lapso de 10 min en homologación y 2 min en producción), hora de la PC,
  firma inválida.
- La tabla completa con explicación y solución en español simple está en `server/arca/errores.js` (y en la app:
  Verificar → Errores comunes, `GET /api/errores-arca`).

## Pantalla y teclado
La app es **siempre en modo oscuro** (decisión 2026-12-23; `color-scheme: dark`, también en los
campos nativos). El ticket impreso no cambia: tiene sus propios estilos (`ticket.js`) y sale en
blanco, y el logo y las ilustraciones del tutorial se muestran sobre blanco.

En la compu la app ocupa justo la ventana, sin scroll de página: el menú es una **columna fija a la
izquierda** (marca, modo homologación/producción, pantallas con íconos, Tutorial y el usuario abajo),
las listas se desplazan en su propio recuadro (con el encabezado fijo), en Ventas el panel "Facturar"
y su botón quedan siempre a la vista, y Configuración y Verificar están en pestañas. En el celular el
menú va arriba (se desplaza de costado) y sigue el scroll normal. Todo es CSS (`public/estilos.css`):
los íconos del menú salen de `data-ruta`, sin cambiar el HTML de las pantallas.

| Teclas | Qué hacen |
|---|---|
| **Alt+1 … Alt+9** | Ir a cada pantalla del menú, en orden (Ventas, Empresas, Clientes, Historial, …) |
| **← / →** | Moverse por el menú, por las pestañas y por "Comprobantes / Ventas facturadas" |
| **↑ / ↓** | Fila anterior o siguiente de cualquier lista o tabla (Tab entra a la lista en una sola fila) |
| **Inicio / Fin**, **RePág / AvPág** | Primera o última fila; de a 10 filas |
| **Espacio** | Marcar o desmarcar la fila (ej. elegir ventas para facturar) |
| **Enter** | La acción principal de la fila (o marcarla si no tiene botones) |

Lógica en `public/lib/teclado.js`; el test en navegador real (`tests/server/navegador.test.js`)
comprueba en 1280×720, 1366×768 y 1920×1080 que ninguna pantalla tenga scroll de página ni tablas
más anchas que su recuadro, y el teclado.

## Log en vivo (solo admin)
Menú **Log** (decisión 2026-12-10): todo lo que pasa mientras la app está abierta, en homologación y
producción — cada llamada a ARCA (operación, lo que se mandó, lo que devolvió o el error, cuánto
tardó, quién y desde dónde: emisión #N, Verificar todo, Conectar con ARCA, buscar cliente), cada
pedido a la API con su estado y los errores del servidor. **No se guarda nada**: el servidor solo lo
transmite a las pantallas abiertas (`server/registro-vivo.js`, `GET /api/log/vivo`) y el navegador lo
junta en memoria de la pestaña (`public/lib/log-vivo.js`, hasta 1000 eventos) desde que entra un
admin; al cerrar la pestaña, recargar o salir, se borra. Filtros (ambiente, tipo, solo errores,
texto), pausa, limpiar y "Copiar" para mandar a soporte. Los secretos (PEM, token, sign) se tapan
antes de salir del servidor.

## Agente de impresión (opción B)
En la **app de escritorio** el agente va integrado (lo arranca `server/escritorio.js` en el mismo
proceso, en el 9100 y solo para la app): no hace falta instalarlo. Fuera de ella, `print-agent/` (ver `print-agent/README.md`): `npm install` y `npm start` en esa carpeta; para que arranque
con Windows, ejecutar **`print-agent/instalar-inicio-windows.ps1`** (clic derecho → "Ejecutar con
PowerShell"), que crea el acceso directo "Agente de impresion VTV" en la carpeta Inicio. Para
conectar la impresora: Configuración → Impresora → Opción B → **"Buscar impresoras"** (lista las de
Windows con su estado), elegirla, "Imprimir ticket de prueba" y "Guardar"; "Verificar todo" la busca
en esa lista. API (todo pedido con la cabecera `X-Agente-VTV: 1`):
`GET /estado` → `{ ok, impresora?, error? }`; `GET /impresoras` → `{ ok, impresoras: [{ nombre,
desconectada }], predeterminada, papel_mm }`; `POST /print` con `{ emision, papel_mm, impresora_nombre }` o
`{ prueba: true, emisor, papel_mm, impresora_nombre }`; CORS solo para `http://localhost:3000` (configurable
en `print-agent/config.json`), incluida la consulta previa del POST JSON.

## Tutorial integrado

El tutorial está dentro de la app (botón **📘 Tutorial**, ayudas **?** en cada pantalla y asistente
inicial). Tiene las mismas partes que este README:

1. **Antes de empezar**: qué se necesita y la diferencia entre homologación y producción.
2. **Clave privada y pedido de certificado (CSR)**: con el botón de la app o con `openssl`.
3. **ARCA en homologación**: WSASS, certificado de prueba y autorización a `wsfe` y a
   `ws_sr_constancia_inscripcion`; subir el `.crt` y la `.key` desde la app.
4. **Configuración en la app**: emisor, punto de venta, papel, logo, usuarios e impresora.
5. **Test en homologación**: "Verificar todo", facturas de prueba y errores comunes.
6. **Pasar a producción**: certificado nuevo, relaciones en ARCA, punto de venta "Factura
   Electrónica - Web Services", doble confirmación y primera factura real de monto bajo.
7. **Uso diario**: clientes, filtrar y facturar, Factura A, reimprimir, sin internet.

### Capturas reales
Cada paso muestra una ilustración que imita la pantalla de ARCA. Para reemplazarla por una captura
real, guardá el PNG con el nombre exacto en `public/tutorial/capturas/` (la lista completa, con qué
tiene que mostrar cada una, está en `public/tutorial/capturas/LEEME.md`).

| Archivo | Parte | Qué tiene que mostrar |
|---|---|---|
| `01-requisitos.png` | 1 | Lista de requisitos (no hace falta captura: es una ilustración de la app). |
| `02-modos.png` | 1 | Las dos insignias de modo (amarilla y verde) de la barra de la app. |
| `03-tus-datos.png` | 2 | El formulario "Tus datos" del tutorial completo. |
| `04-csr-app.png` | 2 | Configuración → Certificados, tarjeta Homologación con el alias y los botones Generar y Descargar. |
| `05-csr-openssl.png` | 2 | Consola con los dos comandos openssl ejecutados y los archivos clave.key y pedido.csr creados. |
| `06-clave-segura.png` | 2 | Ilustración de la copia de seguridad de la clave (no hace falta captura). |
| `07-arca-ingresar.png` | 3 | Pantalla de ingreso de ARCA con el CUIT y la clave fiscal. |
| `08-arca-adherir-wsass.png` | 3 | Administrador de Relaciones de Clave Fiscal → Adherir servicio con WSASS elegido. |
| `09-wsass-certificado.png` | 3 | WSASS → Nuevo Certificado con el alias, el CSR pegado y el certificado obtenido abajo. |
| `10-wsass-autorizar-wsfe.png` | 3 | WSASS → Crear autorización a servicio con el servicio wsfe elegido. |
| `11-wsass-autorizar-padron.png` | 3 | WSASS → Crear autorización a servicio con ws_sr_constancia_inscripcion elegido. |
| `12-subir-homologacion.png` | 3 | Configuración → Certificados → Homologación, Paso 2 con el .crt elegido y el aviso de certificado cargado. |
| `13-app-emisor.png` | 4 | Configuración → Datos del emisor completo. |
| `14-app-ticket.png` | 4 | Configuración → Ticket con el papel elegido y el logo. |
| `15-app-supabase.png` | 4 | El archivo .env abierto en el Bloc de notas (con las claves tapadas). |
| `16-impresora-driver.png` | 4 | Instalador del driver de la impresora térmica con el puerto USB elegido. |
| `17-impresora-papel.png` | 4 | Preferencias de impresión de la impresora térmica con el papel de 80 mm elegido. |
| `18-impresora-kiosk.png` | 4 | Propiedades del acceso directo de Chrome con --kiosk-printing en Destino. |
| `19-impresora-agente.png` | 4 | Consola con el agente de impresión escuchando en el puerto 9100 y el clic derecho sobre instalar-inicio-windows.ps1 → Ejecutar con PowerShell. |
| `20-impresora-prueba.png` | 4 | Configuración → Impresora con la opción elegida y el botón Imprimir ticket de prueba. |
| `21-test-verificar.png` | 5 | Verificar con todos los chequeos en ✅. |
| `22-test-factura-b.png` | 5 | Resultado de la Factura B de prueba aprobada con su CAE. |
| `23-test-factura-a.png` | 5 | Resultado de la Factura A de prueba aprobada con su CAE. |
| `24-test-errores.png` | 5 | La tabla de errores comunes de ARCA en Verificar. |
| `25-prod-clave.png` | 6 | Configuración → Certificados, tarjeta Producción con el alias de producción. |
| `26-prod-certificado.png` | 6 | Administración de Certificados Digitales con el alias agregado y el botón para descargar el certificado. |
| `27-prod-relacion-wsfe.png` | 6 | Nueva relación → ARCA → WebServices → Facturación Electrónica con el alias como representante. |
| `28-prod-relacion-padron.png` | 6 | Nueva relación → ARCA → WebServices → Constancia de Inscripción con el alias como representante. |
| `29-prod-punto-venta.png` | 6 | Alta de punto de venta con el sistema Factura Electrónica - Web Services. |
| `30-prod-subir.png` | 6 | Configuración → Certificados → Producción con el certificado cargado. |
| `31-prod-activar.png` | 6 | Las dos confirmaciones para pasar a producción. |
| `32-prod-primera.png` | 6 | Mis Comprobantes → Emitidos con la primera factura real. |
| `33-uso-cliente.png` | 7 | Clientes → Nuevo cliente con los datos traídos de ARCA. |
| `34-uso-facturar.png` | 7 | Ventas con dos ventas marcadas, Consumidor final y Factura B. |
| `35-uso-factura-a.png` | 7 | Ventas con un cliente Responsable Inscripto elegido y Factura A. |
| `36-uso-reimprimir.png` | 7 | Historial con una factura aprobada (Reimprimir) y una rechazada (Reintentar). |
| `37-uso-nota-credito.png` | 7 | Notas de crédito pendientes con el botón Emitir nota de crédito. |
| `38-uso-sin-internet.png` | 7 | Historial con una factura "a confirmar" y el botón Reintentar. |
