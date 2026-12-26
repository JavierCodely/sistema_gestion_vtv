# SQL de la facturación nueva (para el SQL Editor de Supabase)

Estos cuatro archivos son **copias exactas** de las migraciones del proyecto:

| Archivo | Migración | Qué hace |
|---|---|---|
| `01_quitar_arca_antigua.sql` | `supabase/migrations/20261209000059_quitar_arca_antigua.sql` | Borra la integración ARCA anterior: `comprobantes`, `v_comprobantes`, `arca_*`, `preparar_factura`, `puede_emitir_comprobante`, los enums y los secretos de Vault `arca_certificado` / `arca_clave`. Conserva `cuit_valido()`. Deja `anular_venta` sin la nota de crédito automática (ahora es un estado de la venta). |
| `02_facturacion_ventas.sql` | `supabase/migrations/20261209000060_facturacion_ventas.sql` | Columnas `factura_*` y `nc_*` en `ventas`, tablas `facturacion_configuracion`, `facturacion_clientes`, `facturacion_emisiones`, `facturacion_tutorial` y las RPC internas `_facturacion_*` (solo para la service_role). El contrato de cada RPC está comentado al principio del archivo. |
| `03_facturacion_correcciones.sql` | `supabase/migrations/20261210000061_facturacion_correcciones.sql` | Correcciones de la revisión y la auditoría de seguridad: solo un **admin** configura (datos del emisor, ambiente, certificados y clave), tabla `facturacion_auditoria` (quién generó o descargó la clave, subió el certificado o cambió el ambiente), un número de comprobante no se descarta hasta 5 minutos después de registrado, cambiar CUIT o punto de venta cancela lo preparado, textos sin caracteres de control, agente de impresión solo en `localhost`/`127.0.0.1`. Los cambios de contrato están comentados al principio del archivo. |
| `04_facturacion_rol_propio.sql` | `supabase/migrations/20261213000062_facturacion_rol_propio.sql` | Rol propio **`facturacion_app`** para la app (en vez de la service_role, que pierde el acceso a las `_facturacion_*`): solo ejecuta las 25 RPC del contrato, sin tablas, sin BYPASSRLS ni herencia; se crea sin login (la contraseña la pone el admin con `supabase/produccion/61_rol_facturacion.sql`). Permiso para facturar por usuario (`perfiles.puede_facturar`, lo cambia el admin en Usuarios; los admin facturan siempre). Orden de bloqueo de `_facturacion_autorizar` y `_facturacion_cambiar_ambiente`, vendedores según el contrato, logo sin SVG (uno guardado se borra) y `facturacion_en_homologacion()` para la app principal. Los cambios de contrato están comentados al principio del archivo. |
| `05_facturacion_rol_tiempo_maximo.sql` | `supabase/migrations/20261214000063_facturacion_rol_tiempo_maximo.sql` | Topes de tiempo del rol `facturacion_app`: la base corta una consulta de más de 30 s, una espera de bloqueo de más de 10 s y una transacción abierta sin uso por más de 60 s. Se puede volver a correr sin problema. |

| `06_facturacion_empresa_de_venta.sql` | `supabase/migrations/20261223000072_facturacion_empresa_de_venta.sql` | `_facturacion_ventas` devuelve al final la empresa de una transferencia (`cliente_transferencia`, `empresa_id`, `empresa_razon_social`, `empresa_cuit`) y `empresa_cliente_id` (el cliente de facturación activo con ese CUIT): la app factura a la misma empresa que eligió o creó el cajero. Requiere las migraciones 64 y 70 (empresas). Se puede volver a correr (borra y recrea la función). |
| `07_facturacion_facturas_a.sql` | `supabase/migrations/20261224000073_facturacion_facturas_a.sql` | La factura de ARCA de las ventas de una empresa queda sola en **"Facturas A"** del admin (número de ARCA, sin depositar) para que marque el depósito; controla en la base que una factura de empresa vaya a su CUIT; pantalla "Empresas" de la app (`_facturacion_empresas`). Requiere el 06. **Se aplica una sola vez** (falla con `column "emision_id" of relation "facturas_a" already exists` si ya estaba). |

Si cambia una migración, se vuelve a copiar tal cual (nunca se editan acá).

## Cómo aplicarlas en la nube

Antes: hacé un backup (Dashboard → Database → Backups). En la nube no hay ninguna factura emitida,
así que no hay datos que pasar.

1. Dashboard → **SQL Editor** → New query → pegá **todo** `01_quitar_arca_antigua.sql` → **Run**.
   Tiene que terminar sin errores ("Success. No rows returned").
2. New query → pegá **todo** `02_facturacion_ventas.sql` → **Run**.
   Después, New query → pegá **todo** `03_facturacion_correcciones.sql` → **Run**, y lo mismo con
   `04_facturacion_rol_propio.sql`, `05_facturacion_rol_tiempo_maximo.sql`,
   `06_facturacion_empresa_de_venta.sql` (este, después de las migraciones 64 a 71 de la app principal) y
   `07_facturacion_facturas_a.sql`.
3. Ejecutá **en orden**: 01, 02, 03, 04, 05, 06 y 07. Cada uno se aplica una sola vez. El 01 no se puede volver a
   correr (las tablas viejas ya no existen), el 02 falla si ya se aplicó
   (`relation "facturacion_configuracion" already exists`), el 03 también
   (`relation "facturacion_auditoria" already exists`) y el 04
   (`column "puede_facturar" of relation "perfiles" already exists`): eso indica que ya estaba. El 05 y
   el 06 se pueden repetir (el 05 solo fija los topes del rol; el 06 borra y recrea una función); el 07 no.
4. Si se usa el historial de migraciones de la CLI, registralas como aplicadas:
   `npx supabase migration repair --status applied 20261209000059 20261209000060 20261210000061 20261213000062 20261214000063 20261223000072 20261224000073 --linked`.
5. Contraseña del rol de la app: `supabase/produccion/61_rol_facturacion.sql` (ver ese archivo: le pone
   LOGIN y contraseña a `facturacion_app` y explica la cadena del pooler,
   `postgresql://facturacion_app.<project_ref>:<contraseña>@<pooler>:6543/postgres`).

Comprobación rápida (en el SQL Editor):

```sql
select to_regclass('public.comprobantes') is null as arca_vieja_borrada,
       to_regclass('public.facturacion_emisiones') is not null as facturacion_nueva,
       (select ambiente from public.facturacion_configuracion) as ambiente,  -- homologacion
       (select rolcanlogin from pg_roles where rolname = 'facturacion_app') as rol_app_habilitado;
```

Después: desplegar la app principal sin la facturación vieja (la Edge Function `arca` ya no se usa:
`npx supabase functions delete arca`) y configurar la app `Facturacion/` (ver su README).

## En local

`npm run db:reset` aplica las cuatro migraciones junto con las demás y `supabase/seed.sql` le pone al rol
la contraseña `facturacion_local`:
`postgresql://facturacion_app:facturacion_local@127.0.0.1:54322/postgres`.
