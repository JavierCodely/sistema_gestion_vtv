# Instalación de la base en producción (SQL Editor)

Ejecutar en el SQL Editor del Dashboard de Supabase, **en este orden**:

| Orden | Script | Qué hace | Cuándo |
|---|---|---|---|
| 1 | `01_esquema_completo.sql` | Todas las migraciones de `supabase/migrations/` en una transacción: tablas, funciones, vistas, RLS, categorías de gasto precargadas | Una sola vez, en un proyecto vacío |
| 2 | Dashboard → Authentication → Users → **Add user** | Crear el primer usuario (email + contraseña ≥ 8, marcar *Auto Confirm User*) | Después del paso 1 |
| 3 | `02_promover_primer_admin.sql` | Lo convierte en administrador (editar email, nombre y apellido en las líneas marcadas) | Después del paso 2 |

Después del paso 1, registrá las migraciones como aplicadas (desde la carpeta del proyecto, con
`npx supabase link` hecho), para que un futuro `supabase db push` no las aplique de nuevo:

```
npx supabase migration repair --status applied <versiones>
```

El comando exacto, con todas las versiones, está en el **encabezado de `01_esquema_completo.sql`**
(se regenera solo con cada migración nueva: copialo de ahí).

Además, en el Dashboard → Authentication:
- Desactivar **Allow new users to sign up** (los usuarios los crea el admin desde la app).
- **Minimum password length**: 8.
- Activar **Secure password change**.

Y desplegar la Edge Function: `npx supabase functions deploy admin-usuarios` (la facturación
ya no es una Edge Function: la hace la app `Facturacion/`, ver `Facturacion/sql/LEEME.md`).

**Rol de la app de facturación** (migración 62): `61_rol_facturacion.sql` le pone LOGIN y contraseña al
rol `facturacion_app` (la migración lo crea sin login; la contraseña no va en git). Ese rol solo ejecuta
las RPC `_facturacion_*`. La app `Facturacion/` se conecta con el pooler de Supabase:
`postgresql://facturacion_app.<project_ref>:<contraseña>@<pooler>:6543/postgres` (Dashboard → Connect →
Transaction pooler). En local no hace falta: `supabase/seed.sql` le pone `facturacion_local`
(`postgresql://facturacion_app:facturacion_local@127.0.0.1:54322/postgres`). El estado de la nube ya instalada está en
[`docs/COMANDOS.md`](../../docs/COMANDOS.md) (Parte E).

## Controles (solo lectura)

| Script | Qué controla |
|---|---|
| `60_control_cierres.sql` ([explicación y tests](../../docs/CONTROL_CIERRES.md)) | Cada **turno cerrado**: lo que guardó el cierre (ventas, efectivo, transferencia, gastos, efectivo devuelto) contra lo recalculado desde las ventas, sus pagos y los gastos que no estaban anulados al cerrar, y lo que salió y volvió de la caja de cambio. También que los pagos de cada venta sumen su precio y que el saldo de la caja de cambio sea la suma de su libro. No modifica nada: una fila por control, las que fallan (`ok = false`) primero |

## Volver a probar desde cero (solo proyectos de prueba)

| Script | Qué borra | Después |
|---|---|---|
| `50_reiniciar_datos.sql` | Los **datos**, sin tocar el esquema: ventas (con las condicionales, enteras o al 50%, y sus vueltas), turnos, gastos (con sus correcciones), compras, kardex (con los cambios de costo), caja de cambio (a $ 0), Fondos, alertas, facturas y notas de crédito (`facturacion_emisiones`, columnas `factura_*`/`nc_*`), la auditoría de facturación (`facturacion_auditoria`: quién generó o descargó la clave, subió el certificado o cambió el ambiente) y, si se borra el catálogo, los clientes de facturación; opcional: catálogo (cajas, servicios, certificados con su costo por unidad, descuentos, impuestos). Opcional también: rubros y subcategorías de gasto (vuelven a los de fábrica). Conserva **todos los usuarios** y la configuración de facturación (emisor, punto de venta, ambiente). Exige escribir `EMPEZAR DE CERO`; con facturas autorizadas en producción, además `BORRAR FACTURAS REALES` | Fondos → Efectivo → "Fondo inicial" y abrir turnos |
| `51_borrar_gastos.sql` | Todos los **gastos**, también los corregidos y sus correcciones (salvo los automáticos de compras de certificados) y, opcional, sus rubros y subcategorías (o volver a los de fábrica). Recalcula el libro y el saldo de la caja de cambio: la plata de los gastos en efectivo vuelve. Exige escribir `BORRAR GASTOS` | — |
| `53_borrar_ventas.sql` | Todas las **ventas** (con su cobro, impuestos, facturas/NC de `Facturacion/` con su log de ARCA y alertas) y todos los **turnos**, y deja **Fondos en $ 0**: vacía el libro de la caja de cambio y los manuales de transferencia; los gastos y compras por transferencia se conservan y se compensan con un "Ajuste a $ 0". El **stock no cambia** (la salida de cada venta queda en el kardex como ajuste). Conserva gastos (sin turno), compras, catálogo y usuarios. Opcional: numeración de ventas y turnos desde 1. Exige escribir `BORRAR VENTAS`; con facturas autorizadas en producción, además `BORRAR FACTURAS REALES` | Fondos → Efectivo → "Fondo inicial" y abrir turnos |
| `52_borrar_usuarios.sql` | **Usuarios** (login, email y perfil): todos, o todos menos el admin indicado. Solo si no tienen operaciones (si tienen, correr antes `50_reiniciar_datos.sql`). Exige escribir `BORRAR USUARIOS` | Si no quedó nadie: repetir pasos 2 y 3 |
| `90_deshacer_primer_admin.sql` | Solo el usuario indicado (login + perfil). Se niega si ya tiene operaciones registradas | Repetir pasos 2 y 3 |
| `99_borrar_todo.sql` | **Todo**: tablas y datos, funciones, tipos, usuarios de Authentication e historial de migraciones. Exige escribir `BORRAR TODO` en el script. El rol `facturacion_app` queda (los roles son de todo el servidor, no del esquema) con su contraseña: al reinstalar, la migración 62 lo reutiliza sin tocar su contraseña | Repetir desde el paso 1 |

Todos corren en una transacción: si algo falla, no se borra nada. **Nunca** uses `99` con datos reales.

## Mantenimiento
- `01_esquema_completo.sql` es **generado**: no editarlo. Tras cambiar `supabase/migrations/`,
  correr `npm run sql:produccion`. `npm run verificar` falla si quedó desactualizado.
- Cambios futuros en una base ya instalada: ejecutar solo las migraciones nuevas
  (o `npx supabase db push`, solo si el historial de migraciones está al día), nunca de nuevo el esquema completo.
- `supabase/seed.sql` (usuarios `admin1234` / `cajero1234`) es solo para desarrollo local: **nunca** en producción.
