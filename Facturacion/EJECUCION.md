# Orden de ejecución — Facturación ARCA nueva

Cada etapa la hace el agente indicado y no se pasa a la siguiente con tests en rojo
(regla del proyecto). La especificación está en `PROMPT.md`.

| # | Etapa | Agente | Resultado verificable |
|---|---|---|---|
| 0 | Quitar la integración ARCA anterior (migración 59) | `db-supabase` | `npm run db:reset` + `npm run test:db` en verde |
| 1 | Modelo nuevo: columnas en `ventas`, clientes, emisiones, RPC `_facturacion_*` (migración 60) | `db-supabase` | pgTAP `45_facturacion.sql`, `sql:produccion`, `db:types`, copia en `Facturacion/sql/` |
| 2 | App principal sin la facturación vieja; columna "Factura" en las ventas | `frontend-react` | `typecheck`, `lint`, `test`, E2E en verde |
| 3 | Backend + ARCA en homologación (SDK, certificados, emisión, verificación) | `arca` | `npm --prefix Facturacion test` |
| 4 | Supabase + login | `arca` | tests de seguridad de la API |
| 5 | Clientes, ventas, facturación, NC, historial | `arca` (API) + `facturador-ui` (pantallas) | tests de integración con ARCA falso |
| 6 | Impresión: opción A (navegador) y B (agente ESC/POS) | `facturador-ui` + `arca` (print-agent) | ticket de prueba; tests del ticket |
| 7 | Tutorial integrado (asistente, índice, "?", ilustraciones, capturas) | `facturador-ui` | recorrido completo del asistente |
| 8 | QA de todo + revisión + seguridad | `qa-tester` → `revisor-codigo` → `ciberseguridad` | `npm run verificar` en verde |

## Cómo aplicarlo

### En local
```bash
npm run db:reset                 # aplica las migraciones 59 a 62 (el seed deja facturacion_app con login)
npm run db:types
cd Facturacion
npm install
npm run configurar -- --local    # crea %LOCALAPPDATA%\FacturacionVTV\.env para el Supabase local
npm test                         # ARCA falso + Supabase local
npm start                        # http://localhost:3000
```

### En la nube (Supabase)
1. SQL Editor → pegar y ejecutar `Facturacion/sql/01_quitar_arca_antigua.sql`.
2. SQL Editor → pegar y ejecutar `Facturacion/sql/02_facturacion_ventas.sql`.
   Después, `Facturacion/sql/03_facturacion_correcciones.sql` (migración 61) y
   `Facturacion/sql/04_facturacion_rol_propio.sql` (migración 62: rol `facturacion_app`).
   Por último `supabase/produccion/61_rol_facturacion.sql` con una contraseña nueva (le da LOGIN).
3. Borrar la Edge Function vieja: `npx supabase functions delete arca --project-ref <ref>`.
4. Desplegar el frontend principal (ya no tiene facturación).
5. En la PC de facturación: `npm install`, `npm run configurar` y completar el `.env` que crea en
   `%LOCALAPPDATA%\FacturacionVTV\` (fuera del proyecto y de OneDrive) con la URL del proyecto, la
   clave publicable y `FACTURACION_DB_URL` (pooler, usuario `facturacion_app.<ref>`); bajar el
   certificado SSL de Supabase como `supabase-ca.crt` en esa carpeta; `npm start`. La service_role
   **no** se usa. En Usuarios del Sistema VTV, prender "Puede facturar" a los que no son admin.

Detalle de cada paso y del tutorial: `README.md`.
