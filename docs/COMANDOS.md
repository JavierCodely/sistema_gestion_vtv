# Comandos del proyecto — en orden de ejecución

Guía rápida para levantar, probar y publicar el Sistema VTV. Todos los comandos se corren
**desde la carpeta del proyecto** (`vtv/`). Los que dicen *SQL Editor* se ejecutan en el
Dashboard de Supabase, no en la terminal.

Hay dos entornos:

| Entorno | Para qué | Base de datos | Archivo de configuración |
|---|---|---|---|
| **Local** | Desarrollar y correr los tests | Supabase en Docker (`127.0.0.1:54321`) | `.env.local` |
| **Nube** (`gestion_vtv`) | Uso real / pruebas en internet | `https://lrtxjqnskgfsckapfhfh.supabase.co` | `.env.remoto.local` |

Los dos `.env.*.local` no se suben a git. Solo llevan la URL y la **clave publicable**;
las claves `secret` / `service_role` nunca van en el frontend ni en estos archivos.

---

## Parte A — Desarrollo local (primera vez)

Requisitos: Node.js, Docker Desktop **abierto y corriendo**.

```bash
# 1. Instalar dependencias del proyecto
npm install

# 2. Instalar el navegador que usan los tests E2E
npx playwright install chromium

# 3. Levantar Supabase local en Docker (la primera vez descarga imágenes, tarda)
npm run db:start

# 4. Generar .env.local con la URL y la clave del Supabase local
npm run env:local

# 5. Abrir la app en http://localhost:5173
npm run dev
```

Usuarios de prueba (solo local, los crea `supabase/seed.sql`):

| Rol | Email | Contraseña |
|---|---|---|
| Admin | `admin@vtv.local` | `admin1234` |
| Cajero | `cajero@vtv.local` | `cajero1234` |

## Parte B — Día a día en local

```bash
npm run db:start          # Prender Supabase local (después de reiniciar la PC o Docker)
npm run dev               # App contra Supabase local
npm run db:stop           # Apagar Supabase local
npm run db:reset          # Borrar la base local y recrearla: migraciones + datos de prueba
```

Si agregás una **Edge Function nueva**, el runtime local solo la detecta al reiniciar:

```bash
npm run db:stop && npm run db:start
```

El runtime local de Edge Functions corre en modo `oneshot` (`supabase/config.toml`): cada llamada
arranca un worker nuevo, así que la primera respuesta puede tardar unos segundos. Es solo local; en
la nube no aplica. Si después de muchas horas encendido las funciones dejan de responder, reiniciá
con el mismo `db:stop && db:start`.

## Parte C — Tests y calidad

```bash
npm run verificar         # TODO junto. Debe pasar antes de entregar/commitear cualquier cambio
```

Para no consumir toda la memoria de la máquina, `verificar` (`scripts/verificar.mjs`) corre en
**6 partes, una por vez y cada una en su propio proceso** (al terminar una se libera su memoria) y
se detiene en la primera que falla. Los tests unitarios corren con 2 workers.

```bash
npm run verificar -- --lista      # ver las partes
npm run verificar -- --desde 4    # retomar desde la parte 4 después de corregir
npm run verificar -- --solo 5     # una sola parte
npm run verificar:2-unit          # o cada parte suelta
```

| Parte | Script | Pasos |
|---|---|---|
| 1 | `verificar:1-estatico` | 1 a 4 |
| 2 | `verificar:2-unit` | 5 (`vitest run --maxWorkers=2`) |
| 3 | `verificar:3-build` | 6 |
| 4 | `verificar:4-base` | 7 a 10 |
| 5 | `verificar:5-facturacion` | `npm run facturacion:test` (app `Facturacion/`, ARCA falso) |
| 6 | `verificar:6-e2e` | 11 |

Los pasos, en este orden:

| Paso | Comando suelto | Qué revisa |
|---|---|---|
| 1 | `npm run typecheck` | Tipos de TypeScript |
| 2 | `npm run lint` | ESLint, sin warnings |
| 3 | `npm run format:check` | Formato (Prettier). `npm run format` lo corrige |
| 4 | `node scripts/generar-sql-produccion.mjs --verificar` | Que el SQL de producción esté al día con las migraciones |
| 5 | `npm run test` | Tests unitarios (Vitest) |
| 6 | `npm run build` | Que la app compile |
| 7 | `npm run db:reset` | Base local limpia |
| 8 | `npm run test:db` | Tests de base de datos (pgTAP) |
| 9 | `npm run test:produccion` | Tests del script `60_control_cierres.sql` (en una transacción con ROLLBACK) |
| 10 | `npm run test:functions` | Tests de la Edge Function `admin-usuarios` |
| 11 | `npm run test:e2e` | Tests de punta a punta en el navegador (Playwright), siempre contra Supabase local |

Correr un solo test:

```bash
npx vitest run tests/unit/compartido/lib/formato.test.ts
npx playwright test tests/e2e/auth.spec.ts
npx supabase test db supabase/tests/database/05_ventas.sql
node --test --test-name-pattern "ciclo completo" supabase/tests/functions/admin-usuarios.test.mjs
```

> En los E2E, las acciones que llaman a una Edge Function se envuelven en `conFuncion(...)`
> (`tests/e2e/utilidades.ts`): espera la respuesta de la función antes de seguir, en vez de
> depender de un tiempo fijo.

> **Facturación ARCA**: es la app aparte `Facturacion/` (la app principal no factura). Sus comandos,
> tests (`npm --prefix Facturacion test`, con ARCA falso) e instalación están en
> [`Facturacion/README.md`](../Facturacion/README.md) y [`Facturacion/EJECUCION.md`](../Facturacion/EJECUCION.md).

> Los E2E levantan su propio servidor en el puerto **5174** y toman la URL y la clave de
> `supabase status`, sin importar los `.env`: aunque tengas `npm run dev:remoto` abierto, nunca
> tocan la nube. Si Supabase local no está corriendo, avisan y no arrancan.

## Parte D — Instalar en la nube (proyecto `gestion_vtv`), una sola vez

Detalle completo en [`supabase/produccion/LEEME.md`](../supabase/produccion/LEEME.md).

```bash
# 1. Iniciar sesión en Supabase desde la terminal (abre el navegador)
npx supabase login

# 2. Vincular esta carpeta con el proyecto en la nube
npx supabase link --project-ref lrtxjqnskgfsckapfhfh
```

3. **SQL Editor** → pegar y ejecutar `supabase/produccion/01_esquema_completo.sql`
   (crea tablas, funciones, vistas y permisos; corre en una transacción).

```bash
# 4. Marcar las migraciones como aplicadas (para que un futuro db push no las repita)
npx supabase migration repair --status applied <versiones>
```

> Copiá el comando completo del encabezado de `supabase/produccion/01_esquema_completo.sql`:
> ahí está siempre con todas las versiones al día.

5. **Dashboard → Authentication** (configuración de seguridad):
   - Desactivar **Allow new users to sign up**.
   - **Minimum password length**: 8.
   - Activar **Secure password change**.
6. **Dashboard → Authentication → Users → Add user**: tu email + contraseña (≥ 8),
   marcando **Auto Confirm User**.
7. **SQL Editor** → `supabase/produccion/02_promover_primer_admin.sql`
   (editar el email en la línea marcada con `<<<`). Lo convierte en administrador.

```bash
# 8. Publicar la Edge Function de usuarios
npx supabase functions deploy admin-usuarios
```

> La facturación electrónica es la app `Facturacion/` (se instala en la PC de facturación; ver
> [`Facturacion/EJECUCION.md`](../Facturacion/EJECUCION.md)). Si la nube todavía tiene la Edge
> Function vieja `arca`, borrarla: `npx supabase functions delete arca`.

```bash
# 9. Probar la app contra la nube (lee .env.remoto.local) → http://localhost:5173
npm run dev:remoto
```

10. En la app: Fondos → pestaña Efectivo → "Fondo inicial" con el efectivo disponible para cambio (y, si
    hace falta, "Saldo inicial" en Transferencia); después "Abrir turno" de cada caja con su efectivo
    inicial. Si algún usuario figura con "Falta el apellido", completarlo en Usuarios.

## Parte E — Cambios futuros en la base de datos

```bash
# 1. Crear una migración NUEVA (nunca editar una ya commiteada)
npx supabase migration new nombre_del_cambio

# 2. Aplicarla en local y regenerar los tipos de TypeScript
npm run db:reset
npm run db:types

# 3. Regenerar el SQL combinado de producción
npm run sql:produccion

# 4. Verificar todo
npm run verificar

# 5. Subir SOLO las migraciones nuevas a la nube (o pegarlas en el SQL Editor)
npx supabase migration list --linked     # ver qué falta aplicar
npx supabase db push                     # aplica las pendientes

# 6. Si cambió una Edge Function, volver a publicarla
npx supabase functions deploy admin-usuarios
```

> En una base ya instalada **nunca** se vuelve a correr `01_esquema_completo.sql`.

**Estado de la nube (`gestion_vtv`), verificado el 2026-11-30** (solo lectura: funciones con su cuerpo y
permisos, columnas, restricciones, índices, vistas, enums, triggers, políticas, grants y Realtime,
comparados contra una base local con las 55 migraciones):

| Qué | Estado |
|---|---|
| Migraciones 001–055 | Todas aplicadas: el esquema coincide con el repo |
| Migración 056 (`efectivo_inicial_de_turno`, posterior a esa verificación) | **Falta aplicarla**, antes de publicar el frontend que la usa |
| Migración 057 (`conteo_cierre_turno`) | **Falta aplicarla**. Borra la firma vieja de `cerrar_turno`: aplicarla y publicar el frontend nuevo **juntos** (con el frontend viejo, "Cerrar turno" falla hasta publicar el nuevo) |
| Migración 058 (`faltante_sobrante_caja`) | **Falta aplicarla**, después de la 057 (va con el mismo deploy) |
| Migraciones 059 (`quitar_arca_antigua`), 060 (`facturacion_ventas`), 061 (`facturacion_correcciones`), 062 (`facturacion_rol_propio`) y 063 (`facturacion_rol_tiempo_maximo`) | **Faltan aplicarlas**, en ese orden y después de la 056–058 (copias para el SQL Editor y pasos en `Facturacion/sql/LEEME.md`). La 059 borra la facturación vieja: borrar también la Edge Function `arca` de la nube. Después de la 062, ponerle la contraseña al rol de la app con `supabase/produccion/61_rol_facturacion.sql` y volver a publicar `admin-usuarios` (`puede_facturar`) |
| Historial de migraciones | Registradas solo 001–028. Las aplicadas desde el SQL Editor (029 en adelante) **no están registradas** |
| Edge Functions `admin-usuarios` y `arca` | Publicadas e idénticas al repo a esa fecha. La `arca` se quitó del repo (2026-12-09, migración 59): borrarla de la nube al aplicar la 59 |

La única otra diferencia es esperada: en la nube `service_role` no tiene EXECUTE por defecto sobre las
funciones (el local sí); las RPC `_facturacion_*` de la app `Facturacion/` lo tienen explícito para su rol
`facturacion_app` (migración 62; la service_role ya no las ejecuta).

Falta solo registrar el historial. **No correr `db push` antes**: intentaría repetir de la 029 en adelante.
Este comando solo anota las versiones, no vuelve a ejecutar nada:

```bash
npx supabase migration repair --linked --status applied 20261121000029 20261122000030 20261122000031 20261122000032 20261122000033 20261122000034 20261123000035 20261123000036 20261123000037 20261123000038 20261123000039 20261123000040 20261123000041 20261123000042 20261124000043 20261124000044 20261124000045 20261124000046 20261124000047 20261124000048 20261125000049 20261125000050 20261125000051 20261127000052 20261127000053 20261127000054 20261127000055
npx supabase migration list --linked     # no debe faltar ninguna
```

> Si alguna vez se aplica una migración desde el SQL Editor, hay que registrarla después con
> `npx supabase migration repair --linked --status applied <versión>`: el SQL Editor no escribe el
> historial y `db push` intentaría aplicarla de nuevo.

**Control de los cierres** (solo lectura, SQL Editor): `supabase/produccion/60_control_cierres.sql`. Ver
[`CONTROL_CIERRES.md`](CONTROL_CIERRES.md).

## Parte F — Volver a probar la instalación desde cero (solo proyecto de prueba)

En el **SQL Editor**:

| Script | Qué hace | Después |
|---|---|---|
| `supabase/produccion/50_reiniciar_datos.sql` | Borra los **datos** (ventas, turnos, gastos, compras, caja de cambio a $ 0, Fondos, facturas y notas de crédito de la app `Facturacion/` con su auditoría —y sus clientes solo con `v_borrar_catalogo = true`—; opcional el catálogo —con descuentos e impuestos— y los rubros de gasto creados) y deja la base instalada con todos los usuarios. Exige escribir `EMPEZAR DE CERO` | Fondos → "Fondo inicial" y abrir turnos |
| `supabase/produccion/51_borrar_gastos.sql` | Borra los **gastos** (no los de compras de certificados) y, opcional, sus rubros y subcategorías; recalcula la caja de cambio. Exige escribir `BORRAR GASTOS` | — |
| `supabase/produccion/53_borrar_ventas.sql` | Borra las **ventas** (con cobros, impuestos, facturas y alertas) y los **turnos**, y deja los **Fondos en $ 0** (caja de cambio y manuales vacíos; ajuste a $ 0 por los gastos por transferencia). No cambia el stock ni borra gastos, compras, catálogo o usuarios. Exige escribir `BORRAR VENTAS` | Fondos → "Fondo inicial" y abrir turnos |
| `supabase/produccion/52_borrar_usuarios.sql` | Borra los **usuarios** (login, email y perfil): todos o todos menos tu admin. Solo sin operaciones: antes correr `50_reiniciar_datos.sql`. Exige escribir `BORRAR USUARIOS` | Si no quedó nadie: pasos D6 y D7 |
| `supabase/produccion/90_deshacer_primer_admin.sql` | Borra solo el usuario indicado (si no tiene operaciones) | Repetir pasos D6 y D7 |
| `supabase/produccion/99_borrar_todo.sql` | ⚠ Borra **todo**: tablas, datos, usuarios e historial de migraciones. Exige escribir `BORRAR TODO` | Repetir desde el paso D3 |

## Parte G — Git

```bash
git status                    # qué cambió
git add -A                    # preparar todo
git commit -m "mensaje"       # guardar (solo con npm run verificar en verde)
git log --oneline             # historial
```

Se trabaja en la rama `desarrollo`; `main` queda para lo estable.

---

## Referencia rápida de scripts npm

| Comando | Qué hace |
|---|---|
| `npm run dev` | App local contra Supabase local |
| `npm run dev:remoto` | App local contra Supabase en la nube |
| `npm run build` | Compila la app para publicar (en Vercel, `vercel.json` hace que cualquier ruta —ej. recargar `/admin/ventas`— devuelva `index.html`; sin eso, 404) |
| `npm run db:start` / `db:stop` | Prender / apagar Supabase local |
| `npm run db:reset` | Recrear base local (migraciones + seed) |
| `npm run db:types` | Regenerar `src/types/database.ts` (tras cada migración) |
| `npm run env:local` | Generar `.env.local` del Supabase local |
| `npm run sql:produccion` | Regenerar `supabase/produccion/01_esquema_completo.sql` |
| `npm run typecheck` / `lint` / `format:check` | Tipos, ESLint y formato (`npm run format` corrige) |
| `npm run test` / `test:db` / `test:produccion` / `test:functions` / `test:e2e` | Cada suite de tests por separado |
| `npm run verificar` | Todos los chequeos y tests |
