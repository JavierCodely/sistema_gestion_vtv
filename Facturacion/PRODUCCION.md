# Pasar la facturación a PRODUCCIÓN

Guía paso a paso para empezar a emitir facturas **con validez fiscal**, partiendo de una app que ya
factura en **homologación** (pruebas). Seguila en orden y no saltees los controles: una factura de
producción no se borra (solo se anula con una nota de crédito).

Mientras hacés el cambio, que **nadie facture**.

La app tiene además el tutorial con imágenes (📘, "Parte 6 – Pasar a producción") para ver cada
pantalla de ARCA.

---

## Parte A — La base de datos en la nube (una sola vez)

Si la app ya factura en homologación **contra la nube**, esta parte ya está hecha: hacé solo la
comprobación del punto 1 y seguí con la Parte B. Si hasta ahora facturabas contra el Supabase local,
hacé toda esta parte.

1. **Comprobá** en el SQL Editor de Supabase (Dashboard → SQL Editor → New query):

   ```sql
   select to_regclass('public.comprobantes') is null as arca_vieja_borrada,          -- true
          to_regclass('public.facturacion_emisiones') is not null as facturacion_nueva, -- true
          (select ambiente from public.facturacion_configuracion) as ambiente,        -- homologacion
          (select rolcanlogin from pg_roles where rolname = 'facturacion_app') as rol_app_habilitado; -- true
   ```

   - Si `facturacion_nueva` da `false`: aplicá en orden los SQL de `Facturacion/sql/` (01 a 05; ver
     `Facturacion/sql/LEEME.md`). Antes, hacé un backup (Dashboard → Database → Backups).
   - Si `rol_app_habilitado` da `false` o NULL: corré `supabase/produccion/61_rol_facturacion.sql` con
     una contraseña nueva de 40 letras y números (el archivo explica cómo generarla). Anotá la
     contraseña en un lugar seguro y **borrá la consulta del historial del SQL Editor**.

2. **Usuarios que facturan**: los administradores pueden siempre. Si un cajero tiene que facturar,
   habilitalo en el Sistema VTV → Usuarios → editar → "Puede facturar". (Si el switch no aparece,
   falta publicar la Edge Function: `npx supabase functions deploy admin-usuarios`.)

## Parte B — La PC donde corre la app

La app corre en la PC de la planta, con la impresora térmica. El `.env` y los certificados quedan en
esa PC, **fuera de OneDrive**.

1. Instalá Node 18.18 o más nuevo y copiá la carpeta `Facturacion/`. Adentro: `npm install`.
2. `npm run configurar` crea `%LOCALAPPDATA%\FacturacionVTV\.env`. Abrilo con el Bloc de notas y
   completá:

   | Variable | De dónde sale |
   |---|---|
   | `SUPABASE_URL` | Dashboard → Project Settings → API → Project URL (`https://<ref>.supabase.co`) |
   | `SUPABASE_ANON_KEY` | La clave publicable del mismo lugar (la misma que usa el Sistema VTV) |
   | `FACTURACION_DB_URL` | `postgresql://facturacion_app.<ref>:<contraseña>@<pooler>:6543/postgres`: Dashboard → Connect → **Transaction pooler** (de ahí salen `<ref>` y `<pooler>`) y la contraseña de la Parte A |
   | `PUERTO` | `3000` |

   **Nunca** pongas ahí la service_role ni la contraseña de `postgres`: la app las rechaza.
3. Bajá el certificado SSL de Supabase (Dashboard → Database → SSL Configuration → *Download
   certificate*) y guardalo como `supabase-ca.crt` en `%LOCALAPPDATA%\FacturacionVTV\`, junto al `.env`.
4. `npm start` y abrí http://localhost:3000. Entrá con tu usuario de administrador.
   - Si arranca en "Conectar con ARCA", completá el asistente en **homologación** primero y emití la
     factura de prueba: así sabés que la PC, la base y la impresora andan antes de tocar producción.
   - Menú **Verificar** → "Verificar todo": todo en ✅ salvo lo que diga cómo resolverlo.

## Parte C — En ARCA: certificado y punto de venta de producción

Necesitás la **clave fiscal nivel 3** del titular del CUIT. El CUIT tiene que ser **Responsable
Inscripto** (la app emite Factura A y B; un monotributista emite C, que este programa no hace).

1. **Pedido del certificado** (en la app, todavía en homologación): Configuración → pestaña
   **4. Certificados** → tarjeta **Producción** → alias propuesto (`facturacionvtv`) → **Generar**.
   La app guarda la clave privada en esta PC y te muestra el pedido (CSR) para copiar o descargar.
2. **Copia de la clave**: en la misma tarjeta, descargá el `.key` y guardalo en un pendrive o lugar
   seguro **que no sea OneDrive ni el mail**. Si se pierde la PC, sin esa clave hay que pedir otro
   certificado. No la compartas con nadie.
3. Entrá a ARCA con el CUIT y la clave fiscal → servicio **"Administración de Certificados
   Digitales"** (si no aparece: "Administrador de Relaciones de Clave Fiscal" → "Adherir servicio").
   → **Agregar alias** → escribí el mismo alias → subí el `pedido.csr` → descargá el **certificado
   (.crt)**.
4. **Relación con Facturación Electrónica**: "Administrador de Relaciones de Clave Fiscal" →
   **Nueva relación** → ARCA → WebServices → **Facturación Electrónica** → como representante, elegí
   el alias del certificado. Repetí con **Constancia de Inscripción** (para que la app traiga sola los
   datos de los clientes por CUIT).
5. **Punto de venta**: "Administración de puntos de venta y domicilios" → agregá uno con el sistema
   **"Factura Electrónica - Web Services"** y anotá el número. Tiene que ser uno nuevo, de Web
   Services: no sirve uno de "Factura en línea" ni de Controlador Fiscal.

## Parte D — En la app: cargar y pasar a producción

1. Configuración → **4. Certificados** → tarjeta **Producción** → cargá el `.crt` (o pegá su texto).
   La app avisa si el certificado es de otro CUIT, si está vencido o si pegaste la clave por error.
2. Configuración → **1. Emisor**: revisá razón social, domicilio, IIBB, inicio de actividades y
   condición frente al IVA tal como figuran en ARCA (salen impresos en cada factura).
3. Configuración → **5. Modo de trabajo** → **Pasar a PRODUCCIÓN**:
   - primera confirmación: "Las facturas tendrán validez fiscal. ¿Continuar?" → Sí;
   - segunda: escribí exactamente `Las facturas tendrán validez fiscal`.
   Si falta el certificado de producción, está vencido o es de otro CUIT, la app no te deja pasar y
   dice por qué.
4. Enseguida, en **1. Emisor**, cambiá el **punto de venta** por el de producción (el de la Parte C,
   paso 5) y guardá.
5. Menú **Verificar** → "Verificar todo". Tienen que quedar en ✅ certificado, vencimiento, conexión
   con ARCA, autenticación (WSAA), punto de venta y base de datos. Cada ❌ dice cómo resolverlo.
   (En producción ya no hay "factura de prueba": la app no la deja emitir.)

Arriba de la app y en las ventas del Sistema VTV deja de aparecer la marca **"Prueba
(homologación)"**.

## Parte E — Primera factura real

1. Facturá **una venta real de monto bajo** (Factura B a consumidor final es lo más simple).
2. Controlala en ARCA → **"Mis Comprobantes"** → Emitidos: tienen que coincidir tipo, punto de venta,
   número, fecha, importe y CAE con el ticket.
3. Si todo coincide, ya pueden facturar normalmente. Si algo no coincide, **no sigas facturando** y
   revisá el menú Log (cada llamada a ARCA, con lo mandado y lo devuelto).

Desde acá:
- Una venta facturada que se anula en el Sistema VTV queda con **"NC pendiente"**: la nota de crédito
  se emite desde la app (Notas de crédito).
- Si ARCA no responde o se corta internet, la venta queda sin facturar y se reintenta después. La app
  nunca pide dos CAE para la misma venta.

## Si algo sale mal

- **Volver a homologación**: Configuración → 5. Modo de trabajo → "Volver a homologación". Las
  facturas reales que ya emitiste **siguen siendo reales** (y siguen en las ventas): si alguna estuvo
  mal, se corrige con su nota de crédito, en producción.
- **Errores de ARCA**: el menú Verificar y cada error muestran la explicación en español y qué hacer
  (certificado vencido, servicio no autorizado, punto de venta inexistente, etc.).
- **El certificado vence** (ARCA los da por 2 años): la app avisa los días que faltan. Para renovarlo,
  repetí la Parte C (pasos 1 a 4) y la Parte D paso 1, sin cambiar de modo.
- **Cortarle el acceso a la app** (por ejemplo, si se perdió la PC): en el SQL Editor,
  `alter role facturacion_app nologin;` y revocá el certificado en ARCA ("Administración de
  Certificados Digitales").

## Lista final

- [ ] Parte A: la comprobación da todo `true` y los usuarios que facturan están habilitados
- [ ] Parte B: la app arranca en la PC de la planta contra la nube y "Verificar todo" anda
- [ ] Parte C: copia de la clave de producción guardada fuera de OneDrive
- [ ] Parte C: certificado, relación con Facturación Electrónica y punto de venta Web Services
- [ ] Parte D: certificado cargado, modo PRODUCCIÓN, punto de venta de producción, todo en ✅
- [ ] Parte E: primera factura real controlada en "Mis Comprobantes"
