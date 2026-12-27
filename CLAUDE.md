# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 1. Proyecto

Sistema de ventas para una planta de VTV (Argentina). Se cobran servicios; cada servicio
puede consumir una **hoja de certificado** comprada por caja/libreta. Hay cajas con turnos,
una **caja de efectivo para cambio única y compartida**, gastos por categorías y reportes.
La **facturación electrónica ARCA** es una app aparte, `Facturacion/` (Node + Express + `@arcasdk/core`,
misma base; ver `Facturacion/PROMPT.md` y §9): la app principal no factura, solo muestra el estado.

Stack: Supabase (Postgres 17 + Auth + Realtime + Edge Functions). El frontend
(Vite + React + TS strict + Tailwind + shadcn + TanStack Query) se construye por fases (§8).

Idioma: código de dominio, mensajes de error y UI en **español rioplatense** ("tenés", "elegí").

## 2. Comandos

Requieren Docker corriendo. La CLI de Supabase va como devDependency (`npx supabase ...`).

Guía de comandos en orden (local, tests, instalación en la nube): `docs/COMANDOS.md`.

Primera vez: `npm install` → `npx playwright install chromium` → `npm run db:start` → `npm run env:local` (genera `.env.local`).

| Comando | Qué hace |
|---|---|
| `npm run dev` | Vite en `http://localhost:5173` |
| `npm run dev:remoto` | Vite contra el proyecto Supabase en la nube (lee `.env.remoto.local`, no commiteado; solo clave publicable) |
| `npm run typecheck` / `lint` / `format:check` | `tsc -b` · ESLint con `--max-warnings 0` · Prettier (`npm run format` corrige) |
| `npm run test` | Unit (Vitest + Testing Library, `tests/unit/**/*.test.{ts,tsx}`) |
| `npm run test:e2e` | Playwright (`tests/e2e/`): servidor propio en :5174 con URL/clave de `supabase status` (nunca la nube) + seed |
| `npm run db:start` / `db:stop` | Supabase local (API `127.0.0.1:54321`, DB `:54322`) |
| `npm run db:reset` | Recrea la BD: migraciones + `supabase/seed.sql` |
| `npm run sql:produccion` | Regenera `supabase/produccion/01_esquema_completo.sql` (todas las migraciones en una transacción, para el SQL Editor). Ver `supabase/produccion/LEEME.md` |
| `npm run db:types` | Regenera `src/types/database.ts`. **Correrlo tras cada migración** |
| `npm run test:db` | Tests pgTAP (`supabase/tests/database/*.sql`) |
| `npm run test:produccion` | Tests de los scripts de `supabase/produccion/` (hoy `60_control_cierres.sql`, ver `docs/CONTROL_CIERRES.md`): lo corren tal cual contra la BD local en una transacción con ROLLBACK |
| `npm run test:functions` | Tests de integración de Edge Functions (node:test, un archivo a la vez; hoy `admin-usuarios`) |
| `npm run facturacion:test` | Tests de la app `Facturacion/` (`npm ci` de sus dependencias; API con un ARCA falso contra el Supabase local con el rol `facturacion_app` + interfaz + print-agent; sin `.env` ni service_role). **Nunca ARCA real** |
| `npm run verificar` (= `verify`) | typecheck + lint + format + SQL de producción al día + unit + build + db:reset + pgTAP + scripts de producción + funciones + Facturacion + E2E. **Debe pasar antes de entregar cualquier cambio**. Corre en 6 partes, una por proceso (`scripts/verificar.mjs`, para no agotar la RAM; Vitest con 2 workers): `-- --lista`, `-- --desde N` (retomar), `-- --solo N`; cada una suelta como `verificar:<n>-<nombre>` |

- Un test unitario: `npx vitest run tests/unit/compartido/lib/formato.test.ts` (o `-t "nombre"`).
- Un E2E: `npx playwright test tests/e2e/auth.spec.ts` (o `-g "nombre"`).
- E2E con pantalla trabada en "Cargando…": `E2E_NETLOG=<carpeta> npx playwright test` guarda el net-log
  de Chromium por worker. En Docker Desktop/WSL el reenvío de puertos a veces corta el preflight CORS
  aunque Kong respondió (diagnóstico 2026-11-21): no es la base.
- Un archivo pgTAP: `npx supabase test db supabase/tests/database/05_ventas.sql`
- Un test de función: `node --test --test-name-pattern "ciclo completo" supabase/tests/functions/admin-usuarios.test.mjs`
- **Edge Functions nuevas**: el runtime local solo las detecta al arrancar → `npm run db:stop && npm run db:start`.
- **Edge runtime local en `oneshot`** (`supabase/config.toml`): un worker por petición. Con `per_worker` el
  worker acumulaba CPU y el runtime lo cortaba en medio de una petición (E2E de usuarios colgado).
  Cada llamada puede tardar unos segundos en frío: en los E2E, toda acción que llama a una Edge Function
  va envuelta en `conFuncion(page, "<función>", accion)` (`tests/e2e/utilidades.ts`), que espera la
  respuesta antes de las aserciones; los flujos largos llevan `test.setTimeout(90_000)`.
  En `oneshot`, con pedidos simultáneos el runtime a veces termina el worker antes de que salga la
  respuesta (503 vacío, log `connection aborted`; la función sí se ejecutó). Por eso los tests de
  funciones corren de a un archivo (`--test-concurrency=1`) y las E2E con `workers: 1`. No se
  reintenta automáticamente: la llamada pudo tener efecto. Es solo del runtime local, no de la nube.
- Usuarios del seed (solo local): `admin@vtv.local / admin1234`, `cajero@vtv.local / cajero1234`.

## Arquitectura del frontend

Capas (ESLint `no-restricted-imports` las hace cumplir): **`app/` → `modulos/` → `compartido/`**, nunca al revés.
Un módulo no importa de `app/`; `compartido/` no importa de ningún módulo.

```
src/
  main.tsx                 entrada (Vite)
  app/                     composición: App (providers), rutas.tsx, diferidas.tsx (lazy), páginas genéricas, index.css
  compartido/              sin lógica de negocio de un módulo concreto
    ui/                    componentes shadcn (npx shadcn@latest add <x> los deja acá; `chart` = gráficos sobre Recharts)
    componentes/           Cargando, Campo, ErrorFormulario, SelectorRango (Desde/Hasta de los reportes), FiltroPeriodo (Año + Mes + Turno), TextoLargo…
    lib/                   supabase, formato (ARS / hora AR / hoyEnArgentina), archivos (Storage `facturas-a`), cuit, errores, validaciones, query-client, salud, claves-descuentos, claves-impuestos, periodo (Año/Mes y semana actual), paginacion, rango-fechas (mesActual, revisarRango)
    tipos.ts               Rol, Perfil, Tablas, Enums (derivados de types/database.ts)
  modulos/<modulo>/        una carpeta por área de negocio: auth, usuarios, panel-admin, caja, cajas, servicios, certificados, ventas, gastos, fondos (caja de cambio + transferencia), descuentos, impuestos, dashboard, estadisticas, empresas (empresas y facturas A)
    api/                   acceso a datos: llamadas RPC/Edge Functions + hooks TanStack Query
    componentes/           un componente por archivo
    lib/                   lógica pura del módulo (validaciones, mapeos)
    paginas/               pantallas enrutables
  types/database.ts        generado (npm run db:types), no editar
  img/                     imágenes de fondo: loginimagen.jpg (login, velo bg-background/75) y cajaimagen.webp (`/caja`, fija, velo bg-background/90)
tests/
  unit/                    Vitest; espeja src/ (tests/unit/modulos/auth/Login.test.tsx ↔ src/modulos/auth/paginas/Login.tsx)
  e2e/                     Playwright (utilidades.ts: ingresar, salir, credenciales del seed)
  soporte/                 setup.ts y render.tsx (renderRuta con AuthContext falso, perfilDePrueba)
supabase/tests/            pgTAP y tests de Edge Functions (la CLI de Supabase exige esa ubicación)
```

- **Nunca** tests dentro de `src/`. Alias: `@/` → `src/`, `@tests/` → `tests/`.
- Esperas en tests unitarios: `waitFor`/`findBy*` de Testing Library (timeout de 3 s en `tests/soporte/setup.ts`,
  por las rutas `lazy` con la suite en paralelo). **No `vi.waitFor`**: tiene su propio timeout de 1 s y falla al azar.
- Pantallas nuevas: entrada en `app/rutas.tsx` con `lazy` (code splitting); el login queda liviano.
- `RutaProtegida` es solo UX: la seguridad real es la RLS/RPC.
- `compartido/` crece solo con cosas usadas por 2+ módulos; si algo es de un módulo, va en el módulo.
- Un módulo puede usar la `api/` y los `componentes/` de otro (ej. `ventas` usa `TablaVentas` y
  `DialogoCerrarTurno` de `caja`), nunca sus `paginas/`, y sin ciclos entre módulos.
- **Ventas en las listas** (historial del turno, detalle del admin, ventas pasadas): el `select` de
  `ventas` es `COLUMNAS_VENTA` (`caja/api`), que trae `precio_lista`, `monto_descuento`,
  `descuento_nombre`, `venta_pagos(medio, monto)` y `certificados(nombre, condicional)` (columna
  "Certificado" de `TablaVentas`: el entregado, con "Condicional" si lo es; "—" sin hoja). En "Estado"
  (decisión 2026-11-24, migración 48): "Vuelta de condicional" / "Vuelta de condicional fuera de plazo"
  y "Condicional vencida: se cobró de nuevo". El medio se muestra con `MedioDeVenta` ("Mixto" +
  detalle "Efectivo $ 5.000,00 + Transferencia $ 13.000,00" cuando `medio_pago` es NULL) y el descuento con
  `DescuentoDeVenta` (nombre, −monto, precio de lista; "—" sin descuento). Una transferencia muestra el
  cliente: "Consumidor final" o la razón social con `NombreEmpresa` (`useNombreEmpresa`, RPC
  `nombre_empresa`, clave `["empresas", "nombre", id]`; "…" mientras carga, "Empresa" si la BD devuelve
  NULL), y "Pendiente" si `cobrada_en` es NULL y la venta no está anulada (`detalleTransferencia`,
  `caja/lib/transferencia.ts`; una anulada ya no se cobra); `COLUMNAS_VENTA` trae
  `cliente_transferencia`, `empresa_id` y `cobrada_en`, nunca un embed de `empresas` (solo admin por
  RLS: al cajero le llegaría null; migración 66): el cajero ve la razón social por `nombre_empresa`.
  Venta con fecha pasada: solo Efectivo o QR/Móvil. `/admin/patentes` muestra el cliente
  (`CLIENTES_TRANSFERENCIA`; la razón social de `ventas_por_patente`), y "Pendiente" (sin anular) o
  "Cobrada". Nunca indexar por
  `medio_pago` sin contemplar NULL. Columna **"Factura"** (decisión 2026-12-09, migración 60;
  `estadoFactura` de `caja/lib/factura.ts`): `COLUMNAS_VENTA` trae `factura_tipo`, `factura_pto_vta`,
  `factura_numero` y `nc_cae` y muestra "Factura A|B 00003-00000012" (tipo 1 = A, 6 = B; punto de venta
  en 5 dígitos, número en 8), con "NC pendiente" si está anulada y sin `nc_cae` o "NC emitida" si lo
  tiene; "—" sin factura. Sin botones: factura y NC las emite la app `Facturacion/`. **Homologación**
  (migración 62): `useFacturacionEnHomologacion` (`caja/api`, RPC `facturacion_en_homologacion()`,
  releída cada minuto y al llegar un evento de tiempo real) → `estadoFactura(venta, enHomologacion)`
  marca la factura con el badge "Prueba (homologación)" en `TablaVentas` y "(de prueba, homologación)"
  en los avisos (`textoFactura`); solo si la venta tiene factura, y si la consulta falla la tabla se
  muestra igual, sin la marca. **En vivo también en `/caja`**: `CajaDeTrabajo` usa `useVentasEnVivo`
  (con la RLS del cajero), así la columna cambia sola cuando la app `Facturacion/` factura o emite la NC.
  **Anular** (`DialogoAnularVenta`) relee al abrir el estado de la factura de esa venta
  (`useFacturaDeVenta`, `staleTime: 0`) y no deja confirmar hasta tenerlo ("Revisando si la venta está
  facturada…"; si falla, el error y "Reintentar"): el aviso de "NC pendiente" nunca sale de una lista
  vieja (si la venta ya no se puede leer, usa la de la lista y decide la BD). En los tests unitarios,
  `responderFacturaActual(venta)` (`tests/unit/modulos/ventas/datos.ts`) responde esa relectura. `COLUMNAS_VENTA`
  trae también `categoria_id` y
  `categorias_servicio(nombre)`: el historial de la caja y las ventas de un turno del admin
  (`VentasDelTurno`) usan `FiltrosVentas` (`caja/componentes`; patente desde 3 caracteres, categoría
  —las de las ventas de la lista— y medio de pago: una mixta aparece en cada medio que usó, "Mixto"
  solo las mixtas; "Limpiar filtros") y filtran con `filtrarVentas` (`caja/lib/filtrar-ventas.ts`). Con algún filtro puesto, `ContadorFiltrado` (`caja/componentes`, `role="status"`) dice cuántas quedan: "Con estos filtros: 5 ventas de 23 · 1 anulada" (`contador-ventas`; en los gastos del turno del admin, `contador-gastos`); solo cantidades, nunca montos (el cajero no ve totales) — decisión 2026-12-15.
- **Venta en la caja** (`FormularioVenta`, decisión 2026-11-23): **1. Patente primero** (**obligatoria**,
  migración 38: vacía no avanza y avisa "Ingresá la patente del vehículo."; al pasarla se leen
  `condicionales_de_patente` y `ventas_anteriores_de_patente`; si alguna no se puede leer, no avanza y
  lo dice) → **patente repetida** (decisión 2026-11-24, migración 45): si ya se vendió **hoy** (mismo día
  de negocio, migración 49; las ventas de otros días no avisan), modal
  `DialogoPatenteRepetida` (`dialogo-patente-repetida`) con fecha, servicio y certificado de cada una
  ("Hoja B (condicional)", "(vuelta de condicional)", "Sin certificado") y "Continuar con la venta"
  (enfocado: Enter) o "Cancelar"/Esc (vuelve a la patente); al continuar, todo sigue igual. En los E2E,
  `escribirPatente` continúa sola si aparece el aviso; `escribirPatenteRepetida` lo deja abierto →
  si tiene una condicional
  **vigente**, pantalla "Vuelve de condicional" (`paso-condicional`: lo pagado y lo que falta) con
  "Aprobó: «servicio»" (pagada completa → directo a la confirmación a $ 0, "Sin cargo", manda
  efectivo con `p_precio_esperado` 0; pagada al 50% → medio de pago por el saldo) o "Es otra venta"; si
  solo tiene una **vencida**, modal `DialogoCondicionalVencida` ("Se pasó el límite de días de la
  condicional", `paso-condicional-vencida`, decisión 2026-11-24, migración 46) con "Continuar con el
  certificado" (vuelta fuera de plazo: cobra el saldo —"Sin cargo" o el 50% que faltaba— igual que la
  vuelta en plazo, manda `p_vuelta_vencida`; Esc desde el medio o la confirmación vuelve al modal),
  "Cobrar «servicio» completo", "Generar otra condicional" (solo si el servicio sigue teniendo certificado
  condicional) o "Es otra venta"; Esc vuelve a la patente → 2. categoría → 3. servicio (si elige el servicio de una
  condicional vigente, también es la vuelta) → **certificado** (solo si el servicio tiene un certificado
  condicional, `certificado_condicional_para_servicio`; migración 42): "«certificado de siempre»
  Aprobado" o "«certificado B» Condicional · N días" (manda `p_condicional`; si no se puede leer, se
  sigue con el de siempre y se avisa) → descuento (solo si
  `descuentos_para_servicio` trae opciones; "Sin descuento" marcado; si no se pueden leer, se sigue sin
  descuento y se avisa) → en una **condicional sin descuento**, "¿Cuánto paga?": Total o "50% ahora, el
  resto al volver" (`mitadCondicional`, vista previa; manda `p_condicional_mitad`; con descuento no se
  ofrece) → 4. medio (1 Efectivo, 2 **QR/Móvil**, 3 **Transferencia**, 4 **Mixto**; migración 64) →
  en **Transferencia** (bancaria), la ventana `DialogoTransferencia` (`dialogo-transferencia`, decisión
  2026-12-15): "¿Quién paga?" 1 **Consumidor final** (pagada en el momento) o 2 **Factura A (empresa)**:
  buscador obligatorio y enfocado (`BuscadorEmpresa`, combobox accesible con `aria-activedescendant`;
  desde 2 letras, `buscar_empresas` con espera corta; razón social y CUIT formateado) y "¿Ya depositó?"
  con **Pendiente de cobro marcado** (el caso de todos los días; Alt+P, Tab + flechas o clic lo pasan a
  "Pagado"). Flujo por teclado: 2 letras → ↓ → Enter (elige la empresa y pasa a la confirmación, que
  muestra en grande pagado o pendiente, `pago-transferencia`) → Enter (registra). Al pasar la patente se
  lee `empresa_de_patente`: si tiene una, la ventana abre en Factura A con "Última empresa de esta
  patente" (`empresa-elegida`; con el buscador vacío Enter sigue con ella, escribir busca otra; si no
  se puede leer, la venta sigue sin propuesta). La lectura va **en segundo plano**: la patente avanza
  sin esperarla y, si llega con la ventana abierta y sin empresa elegida, la toma. Con texto escrito y
  nada marcado, Enter **no** sigue con la propuesta: avisa "Marcá la empresa con ↓ y apretá Enter."; el
  buscador solo ofrece los resultados de lo que está escrito (mientras llega la búsqueda nueva, los de
  la anterior no se muestran ni se eligen). En "¿Ya depositó?" las flechas mueven la marca y el foco
  juntos (`tabIndex` 0 solo en la marcada). Esc vuelve un paso (confirmación → empresa → quién paga → medio). La
  confirmación dice "Transferencia · Consumidor final" o "Transferencia · Empresa (CUIT) · Pagado /
  Pendiente de cobro" → en Mixto (decisión 2026-11-23; desde la 64, efectivo + QR/Móvil) el cajero
  escribe **solo el efectivo** (campo grande; > 0 y menor que el precio) y el resto (precio final −
  efectivo, `revisarPagoMixto`, solo vista previa) se ve en grande como "Resto por QR/Móvil"; Enter →
  cuánto entregó y el vuelto **sobre la parte en efectivo** (Esc vuelve al efectivo; el resto va siempre
  por QR/Móvil, no se pregunta) → **confirmación
  en toda venta** (`PasoConfirmarVenta`, `paso-confirmar`): la patente en grande (`patente-a-confirmar`),
  servicio, lo que cobra, medio y el detalle (vuelto, 50%, vuelta); Enter registra, Esc vuelve al paso
  anterior. Si la BD rechaza por "vuelve de la condicional", vuelve a la patente con el mensaje.
  La vista previa usa el precio final de `descuentos_para_servicio` (o el del servicio sin descuento);
  la "Última venta" usa el `precio` que devolvió `registrar_venta` y avisa si el vuelto da negativo.
  **Precio esperado**: `useRegistrarVenta` manda siempre `p_precio_esperado` = el precio final en
  pantalla. Ante "El precio cambió…" (`esPrecioCambiado`) se muestra el mensaje, el catálogo ya está
  releído (la venta invalida servicios, categorías y `clavesDescuentos.paraServicios` en `onSuccess` y
  `onError`, que TanStack espera antes de rechazar `mutateAsync`) y el cajero vuelve al paso del
  descuento (o al siguiente si no hay) con el reparto mixto y lo entregado en blanco: ve el precio
  nuevo y confirma otra vez. **Nunca se reintenta sola.** Si el descuento elegido ya no se ofrece
  (desactivado, quitado del servicio o redondea a $ 0), la venta **no** se registra sin él: "El
  descuento elegido ya no está disponible: elegí otro." y vuelve al paso del descuento (si no quedan
  otros, lo avisa y sigue sin descuento a la vista del cajero).
- **Celular** (decisión 2026-11-25: el admin usa todo el panel desde el celular): debajo de `md` el menú
  del admin se abre con "Abrir el menú" de la barra (`Sheet` lateral, se cierra al elegir una pantalla)
  y ninguna pantalla tiene scroll horizontal. **Toda tabla de datos usa `<Table apilada>`**
  (`compartido/ui/table.tsx`): en el celular cada fila es una tarjeta y cada `TableCell` lleva
  `data-label="<encabezado>"` (la etiqueta se pinta con `::before`, sin texto extra en el DOM ni en los
  tests); la celda de botones lleva `data-acciones` y una celda vacía `max-md:hidden!`. Filas con muchos
  números: `apilada="grilla"` (dos columnas; `max-md:col-span-2` a todo el ancho). Lo tachado de una
  anulada lleva `max-md:no-underline` (si no, también se tacha la etiqueta). El contenedor de la tabla
  es `md:overflow-x-auto md:rounded-md md:border`. E2E: `tests/e2e/responsive.spec.ts` (390 px: todas
  las pantallas sin desborde, ventas como tarjetas).
- **Textos libres largos en las tablas** (decisión 2026-12-15): nota, descripción y motivo usan
  `TextoLargo` (`compartido/componentes`; `esTextoLargo` en `compartido/lib/texto-largo.ts`): hasta
  40 caracteres y sin saltos de línea, tal cual; si no, una sola línea con "…" (no agranda la fila) que
  al tocarla abre una ventana con el texto completo (`texto-completo`) y los demás datos del movimiento
  (`detalles`). Lo usan `TablaGastos` (nota y motivo de anulación), el libro de Fondos (descripción y
  nota) y las ventas mixtas (motivo).
- **PWA instalable en Android** (decisión 2026-11-26): `public/manifest.webmanifest` ("Sistema VTV",
  `standalone`, verde `#16a34a`, íconos 192/512 y maskable en `public/iconos/`), `public/sw.js` y
  `public/offline.html`. El service worker **no guarda datos ni pantallas** (la app trabaja siempre
  contra la BD): las pantallas van siempre a la red y, sin conexión, muestra "Sin conexión" con
  "Reintentar"; Supabase y los archivos de la app no pasan por él. Se registra solo en producción
  (`registrarServiceWorker`, `compartido/lib/pwa.ts`, desde `main.tsx`); `vercel.json` sirve `sw.js`
  y el manifiesto con `no-cache`. Si cambia `offline.html` o sus íconos, subir la versión de `CACHE`
  en `sw.js`. E2E: `tests/e2e/pwa.spec.ts` (manifiesto, tamaño real de los íconos y aviso sin conexión
  con el service worker registrado a mano, porque en desarrollo no se registra).
- **Contraseñas**: todo campo de contraseña usa `InputPassword` (`compartido/componentes`), con el
  botón "Mostrar contraseña" / "Ocultar contraseña" (ojo, `aria-pressed`, no envía el formulario).
  En los E2E, `getByLabel("Contraseña", { exact: true })`: sin `exact` también encuentra el botón.
- **Doble clic / doble Enter** (2026-11-27): `isPending` y el botón deshabilitado cambian recién en el
  render siguiente, así que todo formulario que registra dinero o stock se envía con `useEnvioUnico`
  (`compartido/lib/envio-unico.ts`: gasto, venta pasada, compra, ajuste, movimiento de Fondos); la venta
  de la caja tiene su candado `enviando` en `FormularioVenta`. Sin él, tres Enter rápidos registraban
  tres ventas. Los tests lo prueban con varios `fireEvent` dentro de un solo `act`.
- Diálogos con una escritura en curso no se cierran (Esc, la X o clic afuera): `onOpenChange` ignora
  el cierre mientras la mutación está `isPending` (ej. `DialogoCerrarTurno`, `DialogoDisponibilidad`).
  Los números de paso de patente (1), categoría (2), servicio (3), medio (4), mixto (5) y efectivo (5; 6 en un
  mixto) no cambian con los pasos sin número (condicional, descuento, ¿cuánto paga?, confirmación): los
  E2E los usan (`escribirPatente`, `cobrarYConfirmar`, `confirmarVenta` de `tests/e2e/utilidades.ts`).
  En los E2E el medio es "Efectivo" | "QR/Móvil" | "Transferencia"; por Transferencia,
  `cobrarYConfirmar`/`venderEnCaja` eligen consumidor final salvo `transferencia: { empresa, pagada? }`
  (`elegirClienteTransferencia`: busca, ↓ y Enter; con la empresa propuesta, Esc vuelve a "¿Quién paga?").
- Listados con "Ver más": `useInfiniteQuery` con cursor sobre `id` (`order("id", desc)` + `lt("id", …)`,
  `siguienteCursor` y `TAMANO_PAGINA` de `compartido/lib/paginacion.ts`), nunca `range` por posición.
  Una vista sin `id` propio se pagina con `siguienteCursorDe(ultima, fila => cursor)`: el libro de Fondos
  (`v_movimientos_fondos`) ordena por `(fecha desc, clave desc)` y pide la página siguiente con
  `or(fecha.lt."<fecha>",and(fecha.eq."<fecha>",clave.lt."<clave>"))`, la fecha tal cual llega (con microsegundos).
- shadcn: tras `add`, verificar que importe `cn` de `@/compartido/lib/utils` (el CLI a veces mete un paquete `cn` externo).
- Versiones: React 19, React Router 8, Vite 8, TS 6, Tailwind 4, ESLint 10 (flat config), Vitest 5.
  En React 19.3 `FormEvent` está deprecado: usar `SubmitEvent<HTMLFormElement>`.

## 3. Principios de arquitectura

- **La BD es la fuente de verdad del dinero y el stock.** El frontend nunca calcula saldos,
  costos ni stock: llama RPC y lee vistas.
- **Lecturas**: el cliente lee tablas/vistas con RLS. Todas las vistas son
  `security_invoker = true` (el admin ve todo; el cajero, lo que pasó en los turnos **abiertos** de
  todas las cajas —ventas, `venta_pagos`, gastos—; de los turnos cerrados nada,
  migración 33). `turnos` y `v_turnos` son **solo admin**: el cajero no lee el efectivo, las
  observaciones ni los totales de ningún turno; elige la caja con `v_turnos_abiertos` (sin dinero, lee
  de la RPC `turnos_abiertos()`) y las políticas preguntan con `turno_abierto(id)` (nunca un `exists`
  sobre `turnos`, que para el cajero devolvería vacío).
  Las vistas **solo admin** que leen tablas que el cajero sí ve en parte (`ventas`, `venta_pagos`,
  `gastos`) filtran además con `where (select public.es_admin())` (ej. `v_movimientos_fondos`,
  `v_ventas_mixtas`, migración 34): la RLS sola le mostraría al cajero lo de los turnos abiertos.
- **Costos de certificados (costo por hoja, costo promedio, valor de stock, costo de venta, margen)**:
  nadie los lee de tablas ni vistas (`certificados` y `ventas` tienen `grant select` por columna, sin
  costos). El admin los obtiene solo por RPC: `stock_certificados_valorizado()`, `resumen_diario()` y
  el kardex `movimientos_certificado` (RLS admin). Por eso en `certificados`/`ventas` **nunca `select *`**:
  pedir columnas explícitas. Una columna nueva en esas tablas no es legible hasta sumarla al grant.
- **Escrituras con reglas de negocio** (ventas, turnos, gastos, compras, ajustes, efectivo,
  alertas): solo vía RPC `security definer` con `set search_path = ''`. No hay grants de
  INSERT/UPDATE para esas tablas.
- **CRUD simple de catálogo** (cajas, categorías de servicio, servicios, certificados,
  categorías de gasto, descuentos, impuestos): el admin escribe directo en la tabla, con **grants por columna**
  (ej. `certificados.stock_hojas` y `costo_promedio` no son editables por nadie).
- **Usuarios**: alta, rol, activación, permiso para facturar (`puede_facturar`, migración 62) y contraseña solo vía Edge Function `admin-usuarios`
  (usa service role). El perfil se crea por trigger desde `auth.users`
  (`user_metadata.nombre`, `app_metadata.rol`). Un trigger impide quedarse sin admin activo.
- **Efectivo**: todo movimiento de la caja de cambio (`caja_efectivo`, la caja general) pasa por
  `_mover_efectivo()` (bloquea la fila única, rechaza saldo negativo, escribe en `movimientos_efectivo`).
  El efectivo de un turno abierto (cajón) no es una tabla: lo calcula `_efectivo_en_caja(turno)` =
  efectivo inicial + la parte en efectivo de las ventas (`venta_pagos`) − gastos en efectivo, sin anulados (migraciones 27 y 30).
  La caja de cambio es la cuenta `efectivo` de **Fondos** (migración 34): su libro y su saldo no cambian.
- **Fondos** (migración 34, solo admin): cuentas `efectivo` (caja de cambio) y `transferencia` (la
  `tarjeta` se quitó en la migración 54 y su historia se sumó a transferencia). Desde la migración 64 la
  cuenta `transferencia` junta **QR/Móvil y transferencia bancaria** (no hay cuenta QR). El libro de transferencia **se calcula** en la vista `v_movimientos_fondos` desde
  `venta_pagos`/`ventas`, `turnos` (QR por cierre), `facturas_a` (depósitos), `gastos` (+ `compras_certificado`) y los manuales de `movimientos_fondos`: no
  hay triggers que copien filas, así nunca se desincroniza. Los saldos y totales salen solo de
  `resumen_fondos()`; los manuales, solo de `movimiento_fondos()` (bloquea la fila de `cuentas_fondos`).
- **Día de negocio** = `fecha_local(ts)` en `America/Argentina/Buenos_Aires`.
- Montos `numeric(12,2)`; costo por hoja `numeric(14,4)`.
- Errores: `raise exception` con mensaje en español listo para mostrar al cajero.
  SQLSTATE: `42501` permisos, `22023` dato inválido, `P0001` regla de negocio.
- Funciones con prefijo `_` son internas: sin `EXECUTE` para `authenticated`.
- **Montos de entrada**: toda RPC que reciba dinero llama `perform public._validar_monto(p, 'El monto')`
  (rechaza NULL, `NaN` —Postgres lo acepta en numeric y lo ordena por encima de todo—, ≤ 0, > 2 decimales
  y fuera de rango). Toda columna de dinero nueva lleva `check (col <> 'NaN'::numeric)`.
- **Textos libres**: CHECK `char_length(col) <= N` (nombres 100, notas/motivos 500, patente 10, proveedor 200);
  la UI usa los mismos límites (`LARGO_MAXIMO_*` en `compartido/lib/validaciones.ts`).
- RPC que escriben sobre un turno lo leen con `for share` (serializa con `cerrar_turno`).
- **Turnos de caja compartida** (migración 33): el turno es de la **caja**, no de una persona. Toda RPC
  que trabaja en una caja recibe el turno explícito (`p_turno_id`) y lo valida con la interna
  `_turno_para_trabajar(turno, para_actualizar)` (existe, abierto, bloqueado; ventas `for share`,
  gastos `for update`). Nunca se busca "el turno del usuario". `turnos.usuario_id` es solo historia
  (turnos anteriores a la 33); quién vendió o gastó está en `ventas.usuario_id` / `gastos.usuario_id`.
- **Nombres de otros usuarios**: el cajero solo lee su propio perfil (ni email ni rol ajenos). Para
  mostrar quién hizo un movimiento, las vistas usan `nombre_usuario(uuid)` (solo nombre completo: el
  admin, de cualquiera; los demás, el propio y el de quien vendió o gastó en un turno abierto).
- **Pedidos con límite de tiempo** (`compartido/lib/red.ts`, en el cliente de Supabase): 15 s REST/auth,
  150 s Edge Functions y 150 s Storage (`LIMITE_ARCHIVO_MS`, subidas de archivos). postgrest-js reintenta solo las lecturas; una escritura vencida muestra
  "La operación tardó demasiado" y nunca se reintenta sola.
- **Errores en la UI**: siempre `mensajeDeError(e, mensajes?)` (`compartido/lib/errores.ts`). Las RPC ya
  responden en español; los errores crudos de Postgres del CRUD directo (23505 repetido, 23503 en uso,
  23514 inválido, permisos) se traducen por código, con mensajes específicos por pantalla
  (ej. `MENSAJES_ERROR_CAJA`).
- **Validaciones genéricas** en `compartido/lib/validaciones.ts`: las primitivas que espejan reglas de
  la BD y usan varios módulos — `parsearMonto` (formato argentino `20.000,50`, mismas reglas que
  `_validar_monto`), `parsearEntero` (`1.000` sí, `2.5` no), `validarNombre`, `validarNota` y los
  `LARGO_MAXIMO_*` de los CHECK. Las reglas propias de un módulo van en `modulos/<m>/lib/`.
- **Caja de efectivo** (cuenta `efectivo` de Fondos): el saldo se lee solo con `useSaldoEfectivo`
  (`modulos/fondos/api/efectivo.ts`, también en la pantalla de Fondos); toda mutación que mueva efectivo
  invalida `claveEfectivo`. Toda venta, anulación, gasto, compra o corrección, apertura/cierre de turno y
  movimiento manual invalida además `claveFondos` (`modulos/fondos/api/claves.ts`, raíz de todo Fondos). **Solo el admin** lee el saldo y el libro
  (RLS, migración 26): el cajero no lo ve ni en el mensaje de "no alcanza" de un gasto.
- Nombres de catálogo: la BD los normaliza (trim + espacios simples) y son únicos sin distinguir mayúsculas.
- Catálogo con historial (servicios, cajas, certificados, categorías): en la UI se **desactiva**
  (`activo/activa = false`); borrar falla por FK si ya se usó en ventas, turnos o gastos.

## 4. Modelo de datos (`supabase/migrations/`, en orden)

| # | Migración | Contenido |
|---|---|---|
| 01 | `tipos` | Enums, `fecha_local`, `_texto_obligatorio` |
| 02 | `usuarios` | `perfiles`, trigger de alta, protección del último admin, `rol_actual()`, `es_admin()`, `_exigir_usuario()`, `_exigir_admin()` |
| 03 | `cajas_turnos` | `cajas`, `turnos` (índices únicos parciales: 1 turno abierto por caja y por usuario; el de usuario lo quita la 33) |
| 04 | `catalogo` | `categorias_servicio`, `servicios` |
| 05 | `certificados` | `certificados` (alcance global/categoría/servicio, 1 activo por destino; destinos múltiples desde la 39), kardex `movimientos_certificado`, `certificado_para_servicio()` |
| 06 | `efectivo` | `caja_efectivo` (fila única), `movimientos_efectivo`, `_mover_efectivo()`, `movimiento_efectivo()` |
| 07 | `gastos` | `categorias_gasto` (2 niveles + precarga de 9 rubros), `gastos`, `registrar_gasto()`, `anular_gasto()` |
| 08 | `compras_certificados` | `compras_certificado`, `registrar_compra_certificado()`, `ajustar_stock_certificado()` |
| 09 | `alertas` | `alertas`, `marcar_alertas_leidas()` |
| 10 | `ventas` | `ventas`, `registrar_venta()`, `anular_venta()` |
| 11 | `turnos` | `abrir_turno()`, `cerrar_turno()` |
| 12 | `vistas` | Vistas de reportes (§6) |
| 13 | `rls` | Revoke total, RLS, grants, default privileges, Realtime de `alertas` |
| 14 | `endurecimiento_seguridad` | `_validar_monto`, CHECK anti-NaN, largos máximos, locks (último admin, turno) — auditoría 2026-11-20 |
| 15 | `catalogo_nombres` | Nombres de cajas/categorías/servicios normalizados y únicos sin mayúsculas; `registrar_venta` rechaza servicios de categoría desactivada |
| 16 | `privilegios_funciones` | Quita EXECUTE de PUBLIC por defecto a nivel global (la 13 lo hacía por esquema, que no alcanza) y en todas las funciones existentes |
| 17 | `costos_solo_admin` | Grants por columna sin costos en `certificados`/`ventas`; `v_stock_certificados` sin costos; `v_resumen_diario` pasa a RPC admin `resumen_diario()`; `stock_certificados_valorizado()` |
| 18 | `certificados_admin` | Nombres de certificado normalizados y únicos sin mayúsculas; topes (hojas/unidad ≤ 10.000, stock mínimo ≤ 1.000.000); `registrar_compra_certificado` rechaza certificados desactivados y valida el total antes de guardarlo |
| 19 | `ajuste_stock_tope` | `ajustar_stock_certificado`: máximo 100.000 hojas por movimiento |
| 20 | `stock_tope` | Tope del stock acumulado por certificado (1.000.000.000 hojas): CHECK + mensaje claro en compra y ajuste |
| 21 | `corregir_compra` | Editar compras: `corregir_compra_certificado()` (anula la original revirtiendo hojas, costo promedio, gasto y efectivo, y registra la corregida), columnas `anulada*`/`reemplazada_por`, tipo de kardex `anulacion_compra`, vista `v_compras_certificado` (con `editable`) |
| 22 | `cajas_para_turno` | `cajas_para_turno()`: cajas activas con `ocupada`/`ocupada_por` (la RLS de `turnos` no deja ver los ajenos) |
| 23 | `facturacion_arca` | Configuración ARCA (fila única; certificado y clave en Vault), `arca_condiciones_iva` (de `FEParamGetCondicionIvaReceptor`), `comprobantes` (factura/NC, estados, numeración serializada), log `arca_intentos`, tickets WSAA, `preparar_factura()`, `puede_emitir_comprobante()`, internas `_arca_*` (solo service role), `anular_venta` genera la NC, vista `v_comprobantes` (con `qr_url`) |
| 24 | `arca_safeupdate` | `_arca_guardar_credenciales` y `_arca_actualizar_condiciones` con `WHERE` (pg-safeupdate rechazaba el UPDATE de la fila única) |
| 25 | `arca_emision_segura` | Numeración reservada mientras un número espera confirmación (índice `comprobantes_numeracion_reservada`); `toma` uuid que exigen todas las `_arca_*` de cierre (una ejecución vieja no pisa el estado); retomar una emisión colgada a los 10 min; foto del emisor en el comprobante (`emisor_*`, en `v_comprobantes`); el cajero espera 5 s entre intentos — auditoría 2026-11-20 |
| 26 | `nombre_apellido_efectivo_admin` | `perfiles.apellido` (NULL = falta completar, la app lo marca) y `nombre_completo` generada, que usan las vistas y `cajas_para_turno`; saldo y libro de efectivo solo admin; `_mover_efectivo` no revela el saldo al cajero y muestra montos en formato argentino; vista `v_movimientos_efectivo` — decisiones 2026-11-21 |
| 27 | `turno_efectivo_inicial` | Solo el admin abre turnos: `abrir_turno(caja, usuario, efectivo_inicial)` saca el efectivo inicial de la caja de cambio (`apertura_turno`); ventas y gastos en efectivo del turno quedan en el cajón (`_efectivo_en_caja`) y `cerrar_turno` devuelve el total a la caja de cambio (`cierre_turno`, foto en `turnos.efectivo_cierre`); `registrar_gasto(..., p_del_turno)`; gastos del admin y compras sin turno; `v_turnos` con `efectivo_inicial`, `gastos_efectivo`, `efectivo_en_caja`; rubro activo en gastos; nombres de categorías de gasto normalizados y únicos sin mayúsculas por rubro — decisiones 2026-11-21. Exige que no haya turnos abiertos al aplicarse |
| 28 | `turno_efectivo_cierre` | `v_turnos.efectivo_en_caja` = foto del cierre en turnos cerrados (NULL en los anteriores a la 27) y columna `efectivo_cierre`; `cajas_para_turno()` solo admin; **service_role sin DML por defecto** (como en la nube) y grants explícitos: arca (lectura de config, condiciones, comprobantes, ventas —por columna desde la 32—) y admin-usuarios (`perfiles`: lee id, nombre, apellido, nombre_completo, email, rol, activo; actualiza nombre, apellido, rol, activo) |
| 29 | `ventas_pasadas` | Ventas con fecha pasada (solo admin): `ventas.turno_id` NULL + `cargada_en` (CHECK: sin turno ⇔ cargada), `registrar_venta_pasada()`; `anular_venta` de una venta sin turno devuelve el efectivo desde la caja de cambio; trigger que impide facturarlas — decisiones 2026-11-21 |
| 30 | `pago_mixto` | `venta_pagos(venta_id, medio, monto)` = fuente de verdad del cobro (una fila por medio; relleno de las ventas existentes); `ventas.medio_pago` NULL = mixto; trigger de restricción **diferido** de coherencia ventas ↔ pagos; `registrar_venta(..., p_pagos jsonb)`; `_efectivo_en_caja`, `cerrar_turno`, `v_turnos`, `resumen_diario`, `anular_venta` reparten por las partes; `v_movimientos_caja.medio = 'mixto'` + columna `pagos`; internas `_validar_pagos_mixtos`, `_pesos` — decisiones 2026-11-22 |
| 31 | `descuentos` | Catálogo `descuentos` (porcentaje / monto fijo, CRUD admin por columna; el cajero lee los activos), `descuento_servicios` (disponibilidad por servicio, se fija con `fijar_servicios_descuento()`), `descuentos_para_servicio()`, `registrar_venta(..., p_descuento_id, p_precio_esperado)` con foto en `ventas` (`descuento_*`, `precio_lista`, `monto_descuento`; CHECK: valor sin NaN, nombre ≤ 100 y monto coherente con tipo/valor/precio de lista), `v_movimientos_caja` con el descuento, `resumen_descuentos()` — decisiones 2026-11-22 |
| 32 | `service_role_ventas_columnas` | service_role lee de `ventas` solo `id`, `turno_id`, `servicio_nombre`, `patente` (las que usa `v_comprobantes` para la Edge Function `arca`); antes leía la tabla entera, costos incluidos — auditoría 2026-11-22 |
| 33 | `turnos_caja_compartida` | El turno es de la caja: `abrir_turno(p_caja_id, p_efectivo_inicial)` sin usuario (`turnos.usuario_id` NULL, queda como historia; se quita "1 turno abierto por usuario"); `registrar_venta(p_turno_id, ...)` y `registrar_gasto(..., p_turno_id)` con turno explícito (interna `_turno_para_trabajar`); `cerrar_turno(p_turno_id, p_observaciones)` solo admin; RLS: `turnos`/`v_turnos` solo admin; el cajero lee ventas/pagos/gastos/comprobantes de turnos abiertos (nada de los cerrados) vía `turno_abierto(id)`; `cerrado_en = clock_timestamp()`; `comprobantes.actualizado_por` (lo carga `preparar_factura` al corregir, en `v_comprobantes`); facturar (`preparar_factura`, `puede_emitir_comprobante`): el cajero, cualquier venta de un turno abierto; `nombre_usuario(uuid)`; `v_turnos` sin cajero (+ `abierto_por`, `abierto_por_nombre`, `atendido_por`); vista `v_turnos_abiertos` (sobre `turnos_abiertos()`, sin dinero); `cajas_para_turno()` → `(id, nombre, ocupada, turno_id, abierto_en)`; firmas viejas borradas — decisión 2026-11-22. Se aplica con o sin turnos abiertos (los abiertos pasan a ser de la caja) |
| 34 | `fondos` | Sección **Fondos** (solo admin): enums `cuenta_fondos` (efectivo, transferencia, tarjeta) y `tipo_mov_fondos` (fondo_inicial, ingreso, retiro); `cuentas_fondos` (una fila por cuenta, para el `for update` de los retiros); `movimientos_fondos` (manuales de transferencia/tarjeta, monto con signo, nota ≤ 500, CHECK anti-NaN y de signo); vista calculada `v_movimientos_fondos` (libro unificado de las cuentas, con reversos de anulaciones); `v_ventas_mixtas` (informativa); `movimiento_fondos()`, `resumen_fondos()`, `resumen_ventas_mixtas()` — decisiones 2026-11-22 (la cuenta tarjeta se quitó en la 54) |
| 35 | `ventas_tiempo_real` | `v_turnos.fecha_apertura` (día de negocio de la apertura, al final de la vista); `resumen_turnos(p_desde, p_hasta)` (totales sumados de los turnos abiertos en el rango, solo admin); Realtime de `ventas`, `venta_pagos`, `gastos`, `turnos` y `comprobantes` (la RLS y los grants por columna de cada suscriptor filtran lo que llega: los costos nunca viajan) — decisión 2026-11-23 |
| 36 | `impuestos` | Sección **Impuestos** (solo admin, es un reporte): enum `tipo_impuesto` (porcentaje, monto_fijo por venta); `impuestos` (nombre, tipo, valor, `medios medio_pago[]` —al menos uno, sin repetidos—, `todos_servicios`, activo; CRUD admin por columna), `impuesto_servicios`; foto `venta_impuestos` (una fila por venta, impuesto y medio) calculada por el trigger de sentencia `venta_pagos_impuestos` (interna `_calcular_impuestos_venta`); `fijar_servicios_impuesto()`, `resumen_impuestos()` — decisiones 2026-11-23 |
| 37 | `dashboard` | Dashboard del admin (solo lectura): `ventas_por_dia(desde, hasta)` (un día por fila hasta hoy, máx. 366 días), `resumen_dashboard(desde, hasta, turno)` (total, servicio, categoría, descuento) y `resumen_gastos(desde, hasta, turno)` (total, compra de certificados, otros gastos, rubro, subcategoría); interna `_validar_rango_reporte` — decisiones 2026-11-23 |
| 38 | `patente_obligatoria` | Trigger `ventas_patente_obligatoria` (BEFORE INSERT): toda venta con turno lleva patente (22023 "Ingresá la patente del vehículo"); las ventas con fecha pasada siguen con patente opcional y las viejas sin patente no cambian — decisión 2026-11-23 |
| 39 | `certificados_destinos` | Un certificado se usa en **una o más categorías y/o servicios**, mezclados: `certificados.todos_servicios` (el "global" de antes) o `certificado_destinos` (una fila por categoría entera —también los servicios futuros— o servicio suelto; `activo` copiado de `certificados.activo` por el trigger `certificados_destinos_activo`); se quitan `alcance`, `categoria_id`, `servicio_id` y el enum `alcance_certificado` (los existentes conservan su destino); un solo activo por destino y nivel (índices `certificados_un_global_activo`, `certificados_uno_por_categoria`, `certificados_uno_por_servicio`, con aviso previo por nombre de `_validar_destinos_certificado`); `fijar_destinos_certificado()`; `certificado_para_servicio` (servicio > categoría > todos), `v_stock_certificados` y `stock_certificados_valorizado()` con `todos_servicios`, `categoria_ids`, `servicio_ids` y `aplica_a` ("Todos los servicios", "Sin asignar" o "Categoría Autos, Reverificación") — decisión 2026-11-23 |
| 40 | `condicionales` | **Condicionales** y búsqueda por patente: `servicios.condicional_de` (servicio aprobado) + `dias_vuelta` (1–365; trigger `servicios_condicional`: sin cadenas); foto en la venta (`ventas.condicional_servicio_id`, `condicional_vence` = día de negocio + días, trigger `ventas_condicional`); `ventas.vuelta_de` (una vuelta sin anular por condicional, índice `ventas_una_vuelta_por_condicional`); `registrar_venta` detecta la vuelta por patente y servicio y la registra a $ 0 descontando la hoja del aprobado; una condicional con vuelta no se anula (trigger `ventas_condicional_anulada`); `condicionales_vigentes()` (la reemplaza la 41), `ventas_por_patente()` (admin), interna `_normalizar_patente` — decisiones 2026-11-23. **Aplicada en la nube**: no se edita |
| 41 | `condicional_mitad` | **Condicional al 50%**: `ventas.condicional_saldo` (lo que falta pagar al volver; 0 si se pagó entera, y así quedan las vendidas con la 40); `registrar_venta(..., p_condicional_mitad)` (sin descuento) cobra round(precio / 2, 2); la vuelta cobra el saldo ($ 0 o la otra mitad), sin descuento; CHECK `ventas_precio_cobrado` (precio = lista − descuento − saldo; reemplaza `ventas_precio_con_descuento` y `ventas_vuelta_sin_cargo`); `condicionales_de_patente()` (vigentes y vencidas, con pagado y saldo; reemplaza `condicionales_vigentes`); `_calcular_impuestos_venta` reparte el monto fijo entre condicional y vuelta; `ventas_por_patente` con `condicional_saldo` — decisiones 2026-11-23 |
| 42 | `certificados_condicionales` | **La condicional es un certificado**: `certificados.condicional` + `dias_vuelta` (1–365; CHECK condicional ⇔ días; grant por columna al admin); `certificado_destinos.condicional` (copia por el trigger `certificados_destinos_activo`, ahora también al cambiar el tipo); índices `certificados_un_global_activo`, `certificados_uno_por_categoria` y `certificados_uno_por_servicio` por tipo; `_validar_destinos_certificado(…, p_condicional)`; interna `_certificado_para(servicio, condicional)`, `certificado_para_servicio` (el de siempre) y `certificado_condicional_para_servicio()`; `v_stock_certificados` y `stock_certificados_valorizado()` con `condicional`, `dias_vuelta`; `registrar_venta(..., p_condicional)` pone la foto de la condicional (sin trigger `ventas_condicional`); `condicionales_de_patente` sin `condicional_id` (`condicional_nombre` = el certificado entregado); se quitan `servicios.condicional_de`, `dias_vuelta` y su trigger (las condicionales configuradas se pasan solas) — decisiones 2026-11-23 |
| 43 | `gastos_eliminar_corregir` | `eliminar_categoria_gasto()` (solo admin: subcategoría sin gastos, o rubro sin gastos con sus subcategorías; ni la del sistema ni su rubro; se quita el DELETE directo sobre `categorias_gasto`); `corregir_gasto()` (solo admin, motivo: anula el original y registra el corregido en una transacción); `gastos.reemplazado_por` / `corrige_a`; `v_movimientos_caja` con `reemplazado_por`, `corrige_a` al final — decisiones 2026-11-24 |
| 44 | `certificados_costo_unidad` | `certificados.costo_unidad` (costo vigente de la libreta/caja/hoja; grant insert/update por columna, sin select); trigger `certificados_costo_unidad`: al cargarlo o cambiar las hojas por unidad fija `costo_promedio` = costo / hojas (todo el stock); `certificados_revaluacion` lo anota en el kardex (`tipo_mov_certificado` + `revaluacion`, 0 hojas, `costo_total` = cuánto cambió el valor del stock); `stock_certificados_valorizado()` con `costo_unidad` al final — decisión 2026-11-24 |
| 45 | `ventas_anteriores_patente` | `ventas_anteriores_de_patente()` (todos): ventas sin anular de la patente exacta con fecha, servicio, certificado entregado y si fue condicional o vuelta, sin montos ni quién vendió (aviso de patente repetida en la caja) — decisión 2026-11-24 |
| 46 | `condicional_vencida_vuelta` | `registrar_venta(..., p_vuelta_vencida)`: vuelta fuera de plazo de una condicional vencida (cajero o admin; cobra el saldo, sin descuento, hoja de siempre, `vuelta_de`) — decisión 2026-11-24 |
| 47 | `caja_efectivo_anular` | `efectivo_en_caja_de_turno()` (todos, turno abierto): el efectivo del cajón, único total que ve el cajero; `anular_venta`: el cajero anula **solo sus ventas** de un turno abierto (42501 si no); `nombre_usuario` también de quien anuló una venta de un turno abierto — decisiones 2026-11-24 |
| 48 | `condicional_vencida_estado` | `ventas.vuelta_fuera_de_plazo` y `ventas.condicional_vencida_de` (la venta del mismo servicio y patente se cobró de nuevo con una condicional vencida, completa u otra condicional; esa condicional queda resuelta: sale de `condicionales_de_patente` y no admite vuelta; anular la venta la libera), llenadas por el trigger `ventas_condicional_vencida` (BEFORE INSERT, sin cambiar firmas; no marca ventas con fecha pasada); CHECK `ventas_vuelta_o_recobro` — decisión 2026-11-24 |
| 49 | `patente_repetida_del_dia` | `ventas_anteriores_de_patente()` devuelve solo las ventas de **hoy** (día de negocio): el aviso de patente repetida salta solo si se vendió el mismo día — decisión 2026-11-25 |
| 50 | `resumen_ventas_de_turno` | `resumen_ventas_de_turno()` (todos): cantidad y monto de las ventas realizadas (sin anular) y anuladas del turno entero; el cajero, de un turno abierto; el admin, de cualquiera — decisión 2026-11-25 |
| 51 | `estadisticas` | Estadísticas del admin (solo lectura): `estadisticas_vehiculos()` (vehículos distintos, nuevos, que vuelven, repetidos, ticket promedio, anuladas), `estadisticas_categorias()` (tipo de vehículo = categoría), `estadisticas_condicionales()`, `estadisticas_horarios()` (día de la semana y hora), `comparacion_anual()`; internas `_inicio_dia_local`, `_validar_rango_estadisticas` (el rango filtra por `creado_en`, usa `ventas_creado`) — decisión 2026-11-25 |
| 52 | `arreglos_auditoria_contable` | Auditoría contable 2026-11-27: la vuelta de una condicional al 50% lleva del impuesto de monto fijo **lo que falta** para el total del par (antes 150,01 daba 75,01 + 75,01); `resumen_diario.costo_certificados` suma el costo de cada venta redondeado a 2 decimales (igual que el kardex); `_normalizar_patente` deja solo A-Z y 0-9 (como la UI) y el trigger `ventas_a_normalizar_patente` la aplica a toda venta (también las de fecha pasada); normaliza las ventas existentes |
| 53 | `certificados_servicios_de_turno` | `certificados_servicios_de_turno()` (todos): la ventana "Certificados y servicios" de un turno (hojas entregadas por certificado, con las de ventas anuladas aparte; servicios activos y vendidos con su precio y cuántas ventas sin anular se cobraron solo en efectivo y solo por transferencia; lo cobrado en $ solo para el admin, NULL para el cajero); mismo acceso que `resumen_ventas_de_turno` — decisión 2026-11-27 |
| 54 | `quitar_tarjeta` | **Sin tarjeta** (decisión 2026-11-27): `medio_pago` y `cuenta_fondos` = efectivo \| transferencia (se cambia el tipo: renombrar, crear el nuevo, `alter column … using`, borrar el viejo, recreando lo que depende de él). Los datos se pasan: la parte en tarjeta de cada pago (y de su impuesto) se suma a la de transferencia o pasa a transferencia (una mixta transferencia + tarjeta queda de un solo medio), las ventas solo con tarjeta pasan a transferencia, `impuestos.medios` sin tarjeta, la foto del cierre suma `total_tarjeta` a `total_transferencia` (se quita la columna) y los manuales de la cuenta tarjeta pasan a transferencia (se borra su fila de `cuentas_fondos`). Se recrean sin tarjeta `registrar_venta`, `registrar_venta_pasada`, `cerrar_turno`, `v_turnos`, `v_ventas_mixtas`, `v_movimientos_fondos`, `v_movimientos_caja`, `resumen_turnos`, `resumen_ventas_mixtas`, `resumen_diario`, `resumen_impuestos`, `resumen_fondos` y `movimiento_fondos` |
| 55 | `certificados_servicios_volatile` | `certificados_servicios_de_turno` pasa a `volatile`: PostgREST corre las `stable` en solo lectura y `_turno_para_trabajar` bloquea el turno (`for share`), así que al cajero le daba 25006 |
| 56 | `efectivo_inicial_de_turno` | `efectivo_inicial_de_turno()` (todos, turno abierto): el efectivo con el que se inició la caja; es lo único que devuelve (`turnos` sigue solo admin) — decisión 2026-11-30 |
| 57 | `conteo_cierre_turno` | **Conteo obligatorio al cerrar** (decisión 2026-12-02): `cerrar_turno(p_turno_id, p_efectivo_contado, p_observaciones)` (se borra la firma sin conteo; contado ≥ 0, NULL → 22023 "Contá el efectivo de la caja e ingresá cuánto hay"); vuelve a la caja de cambio **lo contado** (0 → sin movimiento; la nota del `cierre_turno` anota "(faltante de $ X)" / "(sobrante de $ X)"); foto en `turnos.efectivo_esperado`, `efectivo_contado` y `diferencia_cierre` (generada: contado − esperado, negativa = faltante; CHECK `turnos_conteo_coherente`: conteo solo en un turno cerrado y = `efectivo_cierre`); los cierres anteriores quedan con esperado = devuelto y sin conteo; `v_turnos` con las tres columnas al final |
| 58 | `faltante_sobrante_caja` | **Faltante y sobrante como movimientos propios** (decisión 2026-12-03): `tipo_mov_efectivo` + `faltante_cierre`, `sobrante_cierre`; `cerrar_turno` (misma firma) mete en la caja de cambio el `cierre_turno` por **lo esperado** y después la diferencia aparte (faltante = egreso negativo, sobrante = ingreso; nota "Turno #N: se esperaban $ X y se contaron $ Y"): juntos suman lo contado (`efectivo_cierre`); `v_movimientos_fondos` con origen `faltante_cierre` / `sobrante_cierre` ("Faltante de caja" / "Sobrante de caja"; compara los valores nuevos como texto: un enum agregado en la misma transacción no se usa como constante); los cierres hechos con la 57 no se reescriben |
| 59 | `quitar_arca_antigua` | **Se quita la facturación ARCA anterior** (decisión 2026-12-09, `Facturacion/PROMPT.md`): borra `v_comprobantes`, `comprobantes`, `arca_intentos`, `arca_tokens`, `arca_configuracion`, `arca_condiciones_iva`, `preparar_factura`, `puede_emitir_comprobante`, `_neto_iva`, las `_arca_*`, el trigger `comprobantes_sin_venta_pasada`, los enums `ambiente_arca`/`tipo_comprobante`/`estado_comprobante`, los secretos de Vault `arca_certificado`/`arca_clave` y el `select` de `ventas` de service_role (32); `comprobantes` sale de Realtime. Conserva `cuit_valido`. `anular_venta` = la de la 47 sin el bloque de comprobantes. Las migraciones 23–25 quedan como historia |
| 60 | `facturacion_ventas` | **Facturación nueva** (la emite la app `Facturacion/`, Node + `@arcasdk/core`): columnas `factura_*` (tipo 1\|6, pto_vta, numero, cae, cae_vto, fecha, cliente_id, neto, iva, `facturado_at`, emision_id) y `nc_*` en `ventas` (CHECK: todas juntas, neto + IVA = precio, solo con turno y precio > 0; NC solo de una anulada facturada, 1→3 / 6→8, mismo importe; `grant select` por columna a authenticated, nadie las escribe directo); tablas `facturacion_configuracion` (fila única), `facturacion_clientes`, `facturacion_emisiones` (cada factura/NC y su log; únicos: numeración y una sola emisión en curso por ambiente/CUIT/punto de venta/tipo) y `facturacion_tutorial` (RLS sin políticas ni grants); RPC internas `_facturacion_*` (solo service_role hasta la 62; desde la 62, solo el rol `facturacion_app`; contrato al principio de la migración y en §5). Copias para el SQL Editor en `Facturacion/sql/` |
| 61 | `facturacion_correcciones` | Revisión y auditoría de seguridad de la 60 (2026-12-10): **solo un admin configura** (`_facturacion_guardar_config` y `_facturacion_cambiar_ambiente` exigen rol admin, 42501; `_facturacion_exigir_admin(p_usuario_id)` para que el servidor lo pida antes de generar/subir certificados y descargar la clave); tabla `facturacion_auditoria` (RLS, sin grants; la escriben `_facturacion_auditar` —`generar_clave`, `descargar_clave`, `subir_certificado`— y `_facturacion_cambiar_ambiente`); `facturacion_emisiones.numero_registrado_en` (CHECK: va con `numero`) y `_facturacion_descartar_numero` rechaza (P0001 "ARCA puede estar procesando todavía…") si pasaron menos de 5 minutos; cambiar CUIT o punto de venta cancela las `preparada`; orden de bloqueo único (configuración → ventas → emisiones) en `_facturacion_tomar`; textos sin caracteres de control (`_facturacion_texto`, CHECK `*_sin_control`); `agente_url` solo `http://localhost|127.0.0.1:<puerto>`; service_role sin TRUNCATE/REFERENCES/TRIGGER en `facturacion_*`. Copia en `Facturacion/sql/03_facturacion_correcciones.sql` |
| 62 | `facturacion_rol_propio` | Auditoría de seguridad 2026-12-13: **rol propio `facturacion_app`** para la app `Facturacion/` (NOLOGIN en la migración, sin BYPASSRLS ni herencia ni pertenecer a otro rol; LOGIN y contraseña los pone el admin con `supabase/produccion/61_rol_facturacion.sql`, en local `supabase/seed.sql`): `usage` en `public` y `execute` solo sobre las 25 `_facturacion_*` del contrato, ningún privilegio sobre tablas; la service_role pierde el EXECUTE de todas. **`perfiles.puede_facturar`** (default false; los admin facturan siempre; lo escribe solo `admin-usuarios`, grant select/update por columna a service_role); `_facturacion_usuario` devuelve también `puede_facturar` y rechaza (42501 "Tu usuario no está habilitado para facturar…") a quien no puede. Orden de bloqueo configuración → ventas → emisiones también en `_facturacion_autorizar` (ventas antes que la emisión) y `_facturacion_cambiar_ambiente` (al pasar a producción, las ventas facturadas en homologación antes que las emisiones). `_facturacion_vendedores`: solo con ventas facturables o facturadas. Logo sin SVG (CHECK y mensaje; un SVG guardado se borra). `facturacion_en_homologacion()` (todos). Copia en `Facturacion/sql/04_facturacion_rol_propio.sql` |
| 63 | `facturacion_rol_tiempo_maximo` | Topes de tiempo del rol `facturacion_app` (auditoría 2026-12-13): `statement_timeout` 30 s, `lock_timeout` 10 s e `idle_in_transaction_session_timeout` 60 s (el servidor corta la espera a los 30 s, pero sin esto la consulta seguiría en la base con sus bloqueos). Copia en `Facturacion/sql/05_facturacion_rol_tiempo_maximo.sql` |
| 64 | `qr_transferencia_empresas` | **QR/Móvil y transferencia bancaria** (decisión 2026-12-15): `medio_pago` = efectivo \| qr \| transferencia (cambio de tipo como en la 54: la `transferencia` de siempre pasa a `qr` con toda su historia —`venta_pagos`, `ventas.medio_pago`, `venta_impuestos`, `impuestos.medios`—; los impuestos que tenían todos los medios pasan a los tres; default de `impuestos.medios` = los tres). `turnos.total_transferencia` se renombra `total_qr` y nace `total_transferencia` (0 en los cerrados) y `cerrado_por` (llenado desde el `cierre_turno`). Enum `cliente_transferencia` (consumidor_final, empresa); tabla **`empresas`** (razón social ≤ 200 única sin mayúsculas, CUIT válido y único —se guarda solo dígitos—, teléfono ≤ 50, email, nota ≤ 500, `activa`; trigger `_empresas_normalizar`; CRUD **solo admin** directo con grants por columna; el cajero usa `buscar_empresas`/`empresa_de_patente`). `ventas.cliente_transferencia`, `empresa_id`, `cobrada_en`, `cobrada_por`, `factura_a_id`, `cobro_factura_a_id` (grant select; CHECK: cliente ⇔ medio transferencia, empresa ⇔ cliente empresa, consumidor final siempre cobrado, cobro junto, transferencia solo con turno y precio > 0; FK compuesta `(factura_a_id, empresa_id)`). `registrar_venta(…, p_cliente_transferencia, p_empresa_id, p_transferencia_pagada)`; el mixto es **solo efectivo + qr** (`_validar_pagos_mixtos` y `_verificar_pagos_venta`); `registrar_venta_pasada` solo efectivo o qr; `cerrar_turno` guarda `total_qr`, `total_transferencia` y `cerrado_por`. Se recrean por medio: `v_turnos`, `v_movimientos_caja`, `v_ventas_mixtas` (`pago_qr`), `v_movimientos_fondos`, `movimiento_fondos`, `resumen_turnos`, `resumen_ventas_mixtas`, `resumen_diario`, `resumen_impuestos`, `certificados_servicios_de_turno`, `ventas_por_patente`. `cuenta_fondos` no cambia. Ninguna `_facturacion_*` cambia |
| 65 | `facturas_a_fondos` | **Facturas A de empresas** (documento que sube el admin, no ARCA) y libro nuevo de la cuenta transferencia (decisión 2026-12-15): tabla `facturas_a` (empresa, número ≤ 50 opcional, fecha, nota, `archivo_path`, depósito: `depositada_en/por`, `comprobante_path`, `deposito_nota`; lectura solo admin, escritura solo por RPC); bucket privado de Storage **`facturas-a`** (10 MB; PDF, JPEG, PNG, WEBP; políticas sobre `storage.objects`: solo un admin activo lee, sube, reemplaza y borra; los archivos se borran por la API de Storage —`storage.protect_delete` impide el DELETE por SQL—); RPC `buscar_empresas`, `empresa_de_patente`, `crear_factura_a`, `fijar_ventas_factura_a`, `actualizar_factura_a`, `adjuntar_archivo_factura_a`, `marcar_factura_a_depositada`, `adjuntar_comprobante_factura_a`, `eliminar_factura_a`, `resumen_empresas`, `ventas_empresa_vencidas`, `cantidad_ventas_empresa_vencidas`, `transferencias_de_turno`, `detalle_movimiento_fondos`; vistas `v_ventas_empresas` y `v_facturas_a`; internas `_archivo_factura_a` (el path tiene que existir en el bucket), `_ventas_para_factura_a`, `_factura_a_para_cambiar`, `_fecha_factura_a`, `_texto_opcional`, `_texto_busqueda`. `v_movimientos_fondos` (transferencia): QR **una fila por turno cerrado**, transferencias cobradas al vender una por venta, **una fila por depósito** de factura A, reversos |
| 66 | `nombre_empresa` | `nombre_empresa(p_empresa_id)` (como `nombre_usuario`): la razón social de una empresa para quien no lee `empresas` (solo admin): el admin, de cualquiera; los demás, solo la de una empresa con una venta en un turno **abierto** (NULL si no). `v_movimientos_caja.empresa_razon_social` al final. Las listas de ventas la muestran con `NombreEmpresa` (`caja/componentes`): `COLUMNAS_VENTA` ya no embebe `empresas` (al cajero le llegaba null y veía "Empresa" a secas) — decisión 2026-12-16 |
| 67 | `correcciones_revision` | Revisión de código de la 64–66 (2026-12-16). **Anulada después del cierre por marca**: `ventas.anulada_tras_cierre` y `gastos.anulado_tras_cierre` (CHECK: solo anuladas/os con turno), los pone el trigger `ventas_anulada_tras_cierre` / `gastos_anulado_tras_cierre` (BEFORE UPDATE OF anulada/anulado, internas `_ventas_anulada_tras_cierre` y `_gastos_anulado_tras_cierre`) leyendo el turno bloqueado, con `anulada_en`/`anulado_en` = `clock_timestamp()`: antes una anulación que esperaba el `for update` de `cerrar_turno` quedaba en la foto con hora anterior al cierre y Fondos no hacía el reverso del QR. `v_movimientos_fondos`, `detalle_movimiento_fondos` y `supabase/produccion/60_control_cierres.sql` usan la marca (relleno de las existentes con la comparación de horas). **Transferencias pendientes fuera de "Transferencia" y del neto** (decisión del usuario): `turnos.total_transferencia` = cobrado al cerrar + `turnos.total_transferencia_pendiente` (relleno de los cierres de la 64), `v_turnos` (`ventas_transferencia` cobrada, `neto` sin lo pendiente, `total_transferencia_pendiente` al final), `resumen_turnos` (vía `v_turnos`), `resumen_diario` (`total_transferencia` cobrada, `flujo_neto` sin lo pendiente) y `certificados_servicios_de_turno` (+ `transferencia_pendiente_cantidad`, `transferencia_pendiente_total`). Impuestos con `qr` suman `transferencia` (solo ventas nuevas). `cerrado_por` también desde `faltante_cierre`/`sobrante_cierre` (un cierre sin ningún movimiento de efectivo —esperado y contado $ 0— de antes de la 64 queda NULL; `cerrar_turno` lo guarda siempre). `_archivo_factura_a(path, empresa, factura, es_comprobante)` (carpeta `empresa/<id>/`, sin `..`, no de otra factura, no archivo y comprobante a la vez; índices únicos `facturas_a_archivo_unico` y `facturas_a_comprobante_unico`). `archivos_facturas_a_sin_uso()`. `detalle_movimiento_fondos`: monto = la parte del medio de la fila |
| 68 | `auditoria_seguridad` | Auditoría de seguridad de la 64–67 (2026-12-16). `ventas_transferencia_de_turno(p_turno_id)` (solo admin: cada venta por transferencia del turno con quién la registró, para controlar en el cierre y en el detalle del turno que no se cobre en efectivo y se cargue como transferencia; el flujo de la caja no cambia). Storage `facturas-a`: se quita la política UPDATE (nadie reemplaza ni mueve objetos) y la de DELETE pasa a "el admin borra lo que no se usa" (solo archivos que no son archivo ni comprobante de ninguna factura). `empresas` sin caracteres de control: `_empresas_normalizar` rechaza (22023) los de razón social, teléfono y email y en la nota admite solo `\n` (`\r\n` y `\r` pasan a `\n`); CHECK `empresas_*_sin_control`; limpieza previa de los datos. `anular_venta`: el cajero no anula una venta cobrada por un depósito (`cobro_factura_a_id`, 42501). service_role sin TRUNCATE, REFERENCES ni TRIGGER sobre `empresas` y `facturas_a` (lo controla `08_seguridad.sql`) |
| 69 | `auditoria_seguridad_2` | Segunda auditoría de seguridad de la 64–68 (2026-12-16). `anular_venta`: el cajero tampoco anula una venta que **está en una factura A** (`factura_a_id`, depositada o no; 42501 "Esta venta está en una factura A: la anula el administrador"; la cobrada por el depósito sigue con su mensaje). `v_facturas_a.estado` = `pendiente` \| `pagada` (depositada, o con ventas sin anular todas cobradas) \| **`sin_ventas`** (sin depositar y sin ventas sin anular; antes decía `pagada`); la vista filtra además con `es_admin()`. service_role sin TRUNCATE, REFERENCES, TRIGGER ni **MAINTAIN** sobre ninguna tabla o vista de `public` y sin privilegios sobre las secuencias (también en los privilegios por defecto de `postgres`; `08_seguridad.sql`). `empresas` rechaza además los **caracteres Unicode invisibles y de dirección del texto** (U+00AD, U+200B–U+200F, U+202A–U+202E, U+2060–U+2064, U+2066–U+2069, U+FEFF; mismos mensajes 22023 de la 68; CHECK `empresas_*_sin_invisibles`). `facturas_a.numero` (sin control ni invisibles), `nota` y `deposito_nota` (solo `\n`; `\r\n`/`\r` → `\n`): interna `_texto_libre(texto, máximo, nombre, saltos_de_linea)` (reemplaza a `_texto_opcional`, que se borra), 22023 "… tiene caracteres que no se pueden guardar …" y CHECK `facturas_a_*_sin_control`. `crear_factura_a`, `actualizar_factura_a` y `marcar_factura_a_depositada` validan los textos **después** de `_exigir_admin()`. Limpieza previa de los datos (empresas y facturas A; una razón social que queda repetida lleva "(empresa #id)") |
| 70 | `crear_empresa_caja` | **Empresa nueva desde la caja** (decisión 2026-12-21): `crear_empresa(p_razon_social, p_cuit) → (id, razon_social, cuit)` (cajero o admin; razón social y CUIT válidos; repetida por CUIT o razón social → P0001 con la empresa existente, desactivada → "pedile al administrador que la active"); `empresas.creada_por` (default `auth.uid()`, grant select). El resto de los datos y activar/desactivar siguen siendo del admin |
| 71 | `conteo_qr_cierre` | **Conteo de QR/Móvil al cerrar** (decisión 2026-12-21): `turnos.qr_contado` (CHECK ≥ 0 sin NaN; solo en un turno cerrado) y `diferencia_qr` (generada: anotado − `total_qr`, negativa = faltante). `cerrar_turno(p_turno_id, p_efectivo_contado, p_qr_contado, p_observaciones)` (se borra la firma de la 57; QR NULL → 22023 "Anotá cuánto entró por QR/Móvil (0 si no hubo cobros por QR)", negativo → 22023). `v_turnos` con `qr_contado`, `diferencia_qr` al final. `v_movimientos_fondos` (transferencia): el cierre de QR sigue entrando por lo esperado (`total_qr`) y, si no cuadra, una fila aparte `diferencia_qr:<turno>` (origen `faltante_cierre` / `sobrante_cierre`, "Faltante/Sobrante de QR/Móvil · caja X (turno #N)"). La transferencia bancaria no se cuenta (se controla por cliente y depósito) |
| 72 | `facturacion_empresa_de_venta` | **La empresa de la venta en la facturación** (decisión 2026-12-23): `_facturacion_ventas` (misma firma, sigue siendo una de las 25 del rol `facturacion_app`) devuelve al final `cliente_transferencia`, `empresa_id`, `empresa_razon_social`, `empresa_cuit` y `empresa_cliente_id` (el cliente de `facturacion_clientes` **activo** con ese CUIT, doc 80; se relacionan por CUIT, sin FK). En `Facturacion/` (Ventas), si las ventas elegidas son todas de una empresa, se factura a ella: su cliente queda elegido (Factura A si la condición lo permite) o se carga con su razón social y CUIT (condición frente al IVA y domicilio del padrón de ARCA o a mano, con `_facturacion_guardar_cliente`); ventas de distintas empresas → aviso; nunca se factura una venta de empresa a un cliente con otro CUIT. Copia en `Facturacion/sql/06_facturacion_empresa_de_venta.sql` |
| 73 | `facturacion_facturas_a` | **La factura de ARCA de una empresa queda en "Facturas A"** (decisión 2026-12-24): `facturas_a.emision_id` (única), `emision_cae`, `emision_ambiente` (las tres juntas; NULL en las cargadas a mano; al final de `v_facturas_a`). `_facturacion_autorizar` (misma firma) llama a la interna `_facturacion_factura_a_de_emision`: ventas de **una** empresa sin factura A → crea la factura A (número "A 00003-00000012" —las pantallas y Fondos le anteponen "Factura"—, fecha y quién emitió, sin depositar); todas en la misma factura A cargada a mano (sin emisión) y la emisión con todas sus ventas sin anular → la completa (número de ARCA, CAE); si no, nada (nunca falla: ARCA ya autorizó). `_facturacion_preparar` (misma firma): ventas de empresa → solo de esa empresa, a un cliente con su CUIT (doc 80), sin partir una factura A (P0001). Emitida en ARCA: `fijar_ventas_factura_a` y `eliminar_factura_a` → P0001; `actualizar_factura_a` solo cambia la nota. `_facturacion_cambiar_ambiente` a producción: las facturas A de homologación sin depositar se borran (ventas libres), las depositadas quedan como cargadas a mano sin número. `_facturacion_ventas(…, p_empresa_id bigint = null)` (+ `factura_a_id`, `factura_a_numero`, `factura_a_depositada` al final) y RPC nueva **`_facturacion_empresas(p_buscar, p_empresa_id)`** (son **26** las del rol). Relleno de las autorizadas antes. Orden de bloqueo configuración → facturas_a → ventas → emisiones. Copia en `Facturacion/sql/07_facturacion_facturas_a.sql` |
| 74 | `socios_fondos` | **Socios y fondos por socio** (decisión 2026-12-26): tabla `socios` (nombre ≤ 100 normalizado y único sin mayúsculas, `activo`, `saldo_efectivo` ≥ 0 que nadie escribe directo; CRUD **solo admin** con grants por columna: nombre y activo; no se borra, se desactiva). `turnos.socio_id` (NULL = turno anterior: fondo general). `abrir_turno(p_caja_id, p_socio_id, p_efectivo_inicial)` (se borra la firma de 2 parámetros): socio obligatorio y activo; el efectivo inicial sale **del efectivo del socio**. Todo lo del turno va al fondo del socio: `_mover_efectivo` (misma firma) toma el socio del turno (`p_turno_id`, el de la venta o el del gasto) y delega en la interna `_mover_efectivo_en(socio, …)` (NULL = caja de cambio; un socio bloquea su fila y no queda en negativo), así cierre, faltante/sobrante, anulaciones y correcciones después del cierre van al socio sin cambiar sus RPC. `movimientos_efectivo` y `movimientos_fondos` + `socio_id`, `traspaso_id`. Tabla `traspasos_fondos` (cuenta, desde o hacia un socio —el otro lado es el general—, monto, nota) y `traspaso_fondos(p_cuenta, p_monto, p_nota, p_desde_socio_id, p_hacia_socio_id)`. `movimiento_fondos(…, p_socio_id = null)`. `resumen_fondos` → una fila por **fondo** (general primero, después cada socio) y cuenta, con `socio_id`, `socio_nombre`, `socio_activo`. `resumen_gastos_socios(p_desde, p_hasta)`. `v_movimientos_fondos` (+ `socio_id`, `socio_nombre`, `traspaso_id`; origen `traspaso`): QR del cierre, su diferencia, transferencias cobradas al vender, gastos del turno y sus reversos → socio del turno; **depósitos de facturas A, ventas pasadas, gastos y compras del admin sin turno → fondo general**. `v_turnos`, `v_movimientos_caja` y `v_movimientos_efectivo` + `socio_id`, `socio_nombre` al final |

Reglas que no son obvias leyendo una sola tabla:
- **Certificado a usar**: el activo más específico (servicio > categoría > todos los servicios).
  Un certificado se usa en todos los servicios (`todos_servicios`) o en una o más categorías enteras
  y/o servicios sueltos, mezclados (`certificado_destinos`, migración 39; decisión 2026-11-23). Un
  certificado nuevo no se usa en ninguna venta hasta fijarle los destinos ("Sin asignar"). Un solo
  certificado **activo** por categoría, por servicio y para todos; uno desactivado puede tener un
  destino ocupado, pero no se activa mientras choque (P0001 con el nombre del destino y del otro
  certificado; uno de siempre y uno condicional no chocan entre sí). En `/admin/certificados` el
  alta/edición es solo de datos (con el switch de condicional y sus días) y el botón **"Se usa en"**
  (`DialogoDestinosCertificado`, se abre solo al crear) fija los destinos de una vez con
  `fijar_destinos_certificado`: switch "Todos los servicios" o, por categoría, "Toda la categoría"
  (sus servicios quedan "Incluido por la categoría") y switches por servicio. Fijar destinos y
  activar/desactivar invalidan `["certificados"]` y `["caja", "certificado"]`.
- **Condicionales** (decisiones 2026-11-23, migraciones 40 a 42): la condicional es un **certificado**,
  no un servicio (migración 42; reemplaza el "servicio condicional" de la 40). En `/admin/certificados` un
  certificado se marca **"Es un certificado de condicional"** con los **días para volver** (por defecto
  30) y se asigna con "Se usa en" como cualquier otro: cada destino tiene a lo sumo un certificado activo
  **de siempre** y uno **condicional** (los índices únicos y `_validar_destinos_certificado` van por tipo;
  copia `certificado_destinos.condicional`). Ej.: servicio "Auto particular" $ 71.000 con "Certificado E"
  y "B condicional". En la caja, al elegir el servicio se elige el certificado; la condicional cobra
  **el precio del servicio**, **entera o al 50%** (el 50% solo sin descuento: con descuento, entera), y
  descuenta la hoja B. Si la misma patente vuelve dentro del plazo y se vende **el mismo servicio**, la
  venta es **automática**: cobra lo que faltaba ($ 0 si pagó el total; el 50% restante si pagó la mitad),
  sin descuento, y descuenta la hoja de siempre (`ventas.vuelta_de`). Con una condicional vigente del
  servicio no se hace otra (P0001 "…: registrá la vuelta"). Una sola vuelta por condicional; después se
  cobra entero. **Vencido el plazo**, lo pagado queda registrado en la patente (`condicionales_de_patente`
  la sigue listando con `vigente = false`): la caja avisa con un modal que se pasó el límite de días y
  ofrece **continuar con el certificado** (vuelta fuera de plazo, migración 46: cajero o admin; cobra el
  saldo —$ 0 si pagó el total, el 50% que faltaba si pagó la mitad—, sin descuento, con la hoja de siempre
  y `vuelta_de` como una vuelta en plazo; se reconoce porque el día de la vuelta es posterior a
  `condicional_vence`), cobrar el servicio completo, otra condicional o es otra venta. Lo elegido queda en la venta
  (migración 48): la vuelta fuera de plazo con `vuelta_fuera_de_plazo`; cobrar de nuevo el mismo servicio
  (completo u otra condicional) con `condicional_vencida_de`, y esa condicional vencida queda resuelta
  (no vuelve a aparecer ni admite vuelta; anular esa venta la libera). El vencimiento es foto de la venta (`condicional_vence` = día de negocio +
  días del certificado; cambiarlos no cambia las vendidas). Anular la vuelta libera la condicional; una
  condicional con vuelta no se anula hasta anular la vuelta. Las ventas con fecha pasada no llevan
  certificado: nunca son condicionales ni vuelta. Al aplicar la 42, cada servicio condicional de la 40
  pasó su certificado (el que se usaba solo en él) al servicio aprobado como condicional, y quedó
  desactivado. La caja marca "Condicional hasta dd/mm/aaaa", "Al 50%: al
  volver paga $ X" y "Vuelta de condicional" en el historial. **Impuestos** de una condicional al 50%: el
  porcentaje se calcula sobre lo cobrado en cada venta y el monto fijo se reparte en proporción (mitad y
  mitad), así entre la condicional y su vuelta queda registrado el impuesto completo (la vuelta lleva lo que falta, sin un centavo de más: migración 52); una vuelta a $ 0
  (condicional pagada entera) no lleva impuesto.
- **Patentes** (admin, `/admin/patentes`, módulo `ventas`): busca las ventas cuya patente empieza con lo
  escrito (mín. 3 caracteres, en la URL `?patente=`) con `ventas_por_patente`: fecha, servicio y
  categoría, **certificado entregado**, precio, medio, caja y quién vendió, anuladas, y la relación
  condicional ↔ vuelta (con "Pagó el 50%: faltan $ X"). Una patente puede tener muchas ventas.
- **Venta sin stock** (o sin certificado configurado): se registra igual, `sin_stock = true`,
  costo 0, y se inserta una alerta `venta_sin_stock`. El stock nunca baja de 0.
- **Stock bajo**: alerta `stock_bajo` solo al *cruzar* `stock_minimo` hacia abajo con una venta.
- **Compra**: suma hojas (`unidades × hojas_por_unidad`), recalcula costo promedio ponderado
  y crea automáticamente un gasto en la categoría con `sistema = 'compra_certificados'`
  (Insumos › Compra de certificados), que no se carga a mano ni se anula.
- **Costo de la unidad** (decisión 2026-11-24, migración 44): al crear o editar un certificado el admin
  carga opcionalmente el "Costo por libreta/caja/hoja ($)"; la BD fija el costo por hoja de **todo el
  stock** = costo / hojas por unidad (ej. libreta de 25 hojas a $ 3.700 → $ 148; 300 hojas valen
  $ 44.400) y lo anota en el kardex ("Cambio de costo"). El diálogo muestra la vista previa
  (`costoPorHoja`, "Cada hoja: $ 148,00 · las 300 hojas en stock valen …"). Las compras siguen
  promediando y no tocan `costo_unidad` ("Registrar compra" lo propone); un cambio de costo después de
  una compra hace que esa compra ya no se pueda editar. Vaciar el costo no cambia el costo por hoja.
- **Ajuste de stock**: valuado al costo promedio vigente, no lo modifica, no genera gasto.
- **Compra de un certificado desactivado**: se rechaza (hay que activarlo antes). El ajuste sí se permite.
- **Editar una compra** (solo admin, motivo obligatorio): solo la **última** del certificado, sin ventas,
  ajustes ni compras posteriores (así el costo de ventas ya hechas nunca cambia). Se anula la original
  (vuelven sus hojas, el costo promedio anterior, se anula su gasto y, si fue en efectivo, vuelve el
  dinero) y se registra la corregida con la misma presentación, todo en una transacción. La original
  queda tachada con motivo y enlazada (`reemplazada_por`). Si ya hubo movimientos: ajuste de stock.
- **Categoría desactivada**: sus servicios no se pueden vender (lo controla `registrar_venta`).
- **Gastos sin tope**: el cajero puede cargar gastos de cualquier monto (decisión del negocio); la
  garantía es que todo queda registrado (usuario, turno, caja, nota) y solo el admin anula.
  Con cajas compartidas (migración 33) el cajero puede gastar en efectivo contra el cajón de
  **cualquier** caja abierta, no solo la que eligió: se acepta así (decisión del negocio,
  2026-11-22, tras la auditoría), sin tope ni "presencia"; el admin ve quién cargó cada gasto ("Cargó").
- **Costos de certificados solo para el admin** (decisión del negocio): ver §3 "Costos" y la migración 17.
- **Anular venta** (admin; el cajero solo sus ventas de un turno abierto, decisión 2026-11-24,
  migración 47; motivo obligatorio y queda quién, cuándo y por qué —"Anuló: nombre" en el historial—;
  si estaba facturada, la nota de crédito queda pendiente —"NC pendiente"— y se emite desde la app
  `Facturacion/`; el diálogo de anular lo avisa): la hoja NO vuelve al stock; si fue en efectivo, el monto sale del
  cajón si el turno sigue abierto, o de la caja de cambio si ya cerró (si no alcanza, se rechaza).
  Una transferencia **cobrada por el depósito de una factura A** (`cobro_factura_a_id`, migración 68) o
  que **está en una factura A**, depositada o no (`factura_a_id`, migración 69), la anula solo el admin:
  el cajero recibe 42501 (anularla cambia la factura y, si ya se depositó, Fondos).
- **Gastos**: siempre a una subcategoría activa de un rubro activo; `habilitada_caja` solo existe en
  subcategorías. **Eliminar** un rubro o subcategoría (solo admin, `eliminar_categoria_gasto`, migración
  43; decisión 2026-11-24) solo si no tiene gastos (el rubro se va con sus subcategorías vacías); con
  gastos la BD lo rechaza ("…desactivala en vez de eliminarla") y el historial nunca cambia; la del
  sistema y su rubro no tienen "Eliminar". **Corregir** un gasto (solo admin, motivo obligatorio,
  `corregir_gasto`, como la corrección de compras): se anula el original (queda tachado como
  "Corregido" con el motivo, `reemplazado_por`) y se registra el corregido ("Corrección", `corrige_a`)
  con subcategoría, monto, fuente y nota nuevos y **la misma fecha, turno, caja y quién lo cargó**. En
  efectivo, el original vuelve y el corregido se paga con el cajón si el turno sigue abierto o con la
  caja de cambio si no (si no alcanza, no cambia nada). Puede quedar la subcategoría del original
  aunque esté desactivada. Los gastos de compras de certificados se corrigen desde la compra. El cajero necesita turno abierto y categoría habilitada y paga con el cajón (si no
  alcanza, se rechaza sin decirle montos). El admin desde `/admin/gastos` paga con la caja de cambio y
  el gasto no queda en ningún turno; desde `/caja` (`p_turno_id` de la caja donde trabaja) paga con ese
  cajón. El cajero siempre pasa `p_turno_id` (la caja elegida). Las compras
  de certificados nunca van a un turno. Anular un gasto en efectivo lo devuelve al cajón (turno abierto)
  o a la caja de cambio.
- **Turnos y efectivo** (decisiones del negocio, 2026-11-21 y 2026-11-22): solo el admin abre turnos,
  **de una caja y sin elegir quién atiende**, con un **efectivo inicial obligatorio > 0** para cambio,
  que sale de la caja de cambio. **Cualquier usuario activo (cajero o admin) trabaja en cualquier caja
  con turno abierto** y varios comparten el mismo cajón; cada venta y cada gasto guardan quién los hizo.
  En `/caja` (cajero y admin) el usuario elige la caja abierta donde trabaja (`v_turnos_abiertos`,
  reconsultada cada 15 s) y toda venta/gasto manda ese `p_turno_id`: con una sola queda elegida; con
  varias elige en una lista y cambia con el selector "Estás trabajando en" de arriba; se recuerda la
  última caja elegida (`localStorage` "vtv-caja-elegida", id de la caja; solo comodidad, se valida que
  siga abierta). Si la caja elegida se cierra (deja de estar en la lista o la venta responde "ya se
  cerró") vuelve a la elección con un aviso y **nunca pasa sola a otra caja** (es otro cajón). Lógica en
  `modulos/caja/lib/caja-elegida.ts`. Sin cajas abiertas ve "Esperá que el administrador abra una caja"
  (el admin, un botón "Abrir turno"). El historial y los gastos de la caja muestran quién hizo cada
  movimiento ("Vendió" con `nombre_usuario`, "Cargó" con `usuario_nombre`). **Solo el admin cierra** (`cerrar_turno(p_turno_id, ...)`). Se
  abren y cierran desde la **barra superior fija** (ver "Barra de turnos"). Al cerrar, el efectivo del cajón vuelve a la caja de cambio; el
  admin lo ve en el detalle del turno ("Efectivo de la caja"). En un turno cerrado el detalle separa la
  **foto del cierre** (efectivo inicial, ventas en efectivo al cerrar = `total_efectivo`, efectivo
  esperado, efectivo contado y devuelto = `efectivo_cierre`) de lo de **hoy en vivo** (ventas y gastos en efectivo sin anuladas):
  lo que se anule después sale de la caja de cambio y no cambia la foto (`v_turnos` no guarda foto de
  los gastos en efectivo, por eso solo se muestran en vivo). El cajero no
  lee `turnos` ni `v_turnos` (RLS, auditoría 2026-11-22): del cajón ve, por RPC, solo el efectivo inicial
  (migración 56) y el efectivo en caja (migración 47) de una caja **abierta**; los de un turno cerrado
  son solo del admin. El admin atendiendo una caja carga gastos en cualquier subcategoría.
  **Conteo al cerrar** (decisiones 2026-12-02 y 2026-12-03, migraciones 57 y 58): el diálogo de cierre
  (`DialogoCerrarTurno`) **ocupa toda la pantalla, sin scroll** (en el celular, una columna). A la
  izquierda se elige la caja y, al elegirla, sus **totales en vivo** (`TotalesCierre`,
  `useTotalesParaCierre` sobre `v_turnos`, releídos cada 10 s): efectivo inicial, ventas en efectivo,
  gastos en efectivo, ventas por QR/Móvil (`cierre-ventas-qr`), por transferencia y las transferencias
  pendientes (`cierre-transferencia-pendiente`), cantidad y total vendido, el bloque **"Transferencias
  del turno"** (`TransferenciasDelTurno`, `transferencias_de_turno`: por cliente, cobradas y pendientes;
  montos solo para el admin, el cajero ve cantidades) y, en grande, el **efectivo que
  debería haber en la caja** (`efectivo_en_caja`). A la derecha, el "Efectivo contado en la caja ($)"
  y, debajo, "Entró por QR/Móvil ($)" (migración 71: lo que muestra la app del banco; se compara con
  `ventas_qr`, `revisarConteoQr`, `cierre-diferencia-qr`; en Fondos › Transferencia queda el cierre por lo
  esperado y el "Faltante/Sobrante de QR/Móvil" aparte; el detalle del turno lo muestra con
  `diferencia-qr` y el historial debajo del conteo, `conteo-qr-<id>`), los dos
  **obligatorios** (campo grande, aceptan 0) y, mientras se escribe, la **diferencia** en grande
  ("Cuadra" / "Faltan $ X" en rojo / "Sobran $ X"; vista previa de `revisarConteo`,
  `caja/lib/conteo-cierre.ts`). En la caja de cambio queda lo contado: el `cierre_turno` por lo
  esperado y el **"Faltante de caja"** (egreso) o **"Sobrante de caja"** (ingreso) aparte (migración
  58); el aviso final usa la `diferencia_cierre` que registró la BD. El detalle muestra
  "Efectivo esperado", "Efectivo contado y devuelto" y "Conteo al cerrar" (`DiferenciaCierre`,
  `compartido/componentes`: "Cuadra", "Faltan $ X" en rojo, "Sobran $ X", "Sin conteo" en los cierres
  anteriores a la 57) y el historial de turnos, la columna "Conteo". En los E2E,
  `cerrarTurnoDesdeBarra` cuenta lo esperado (`efectivoEsperadoLocal`, `qrEsperadoLocal`) salvo que se
  le pase `contado` / `qr`.
- **Totales de turno**: `cerrar_turno` guarda una foto en `turnos.total_*`; `v_turnos` los
  calcula en vivo. Los anulados nunca suman.
- **El cajero no ve totales** (decisión del negocio, 2026-11-20): en `/caja` ve solo la lista de ventas
  y gastos del turno de la caja donde trabaja (de todos los que vendieron, con quién hizo cada una;
  sin sumas). **Excepción (decisión 2026-11-24, migración 47)**: en HISTORIAL ve el **"Efectivo en
  caja"** de la caja donde trabaja (`efectivo_en_caja_de_turno`, `efectivo-en-caja`, reconsultado cada
  15 s) y, al lado, el **"Efectivo inicial"** con el que se abrió (decisión 2026-11-30, migración 56,
  `efectivo_inicial_de_turno`, `efectivo-inicial`), busca por patente (desde 3 caracteres, solo las ventas de ese turno; `caja/lib/buscar-patente.ts`)
  y anula sus ventas ("Anular", `DialogoAnularVenta` de `caja/componentes`, sin emitir la NC).
  **Excepción (decisión 2026-11-25, migración 50)**: también ve el total de ventas **realizadas** y
  **anuladas** del turno (cantidad y monto, `resumen_ventas_de_turno`, `total-realizadas` /
  `total-anuladas`, reconsultado cada 15 s); nunca los totales por medio, gastos ni neto. **Excepción (decisión 2026-11-27, migración 53)**: el botón
  **"Certificados y servicios"** (`DialogoCertificadosServicios`, también en las ventas de cada turno del
  admin) abre una ventana con las hojas entregadas por certificado (y las de ventas anuladas aparte) y,
  por servicio, el precio y cuántas se cobraron en efectivo y por transferencia (sin anuladas ni mixtas);
  lo cobrado en $ lo ve solo el admin (al cajero la BD se lo manda en NULL). Los totales por medio, gastos y neto los ve el admin en `/admin/ventas` (lee `v_turnos`).
  **Al cerrar, el admin cuenta el cajón** (migración 57, ver "Turnos y efectivo"). Desde la migración 33 es también **regla de seguridad** para los datos del
  turno: la RLS de `turnos` es solo admin, así que el cajero no lee `efectivo_cierre`, `observaciones`
  ni los totales por medio (`v_turnos` le devuelve 0 filas); el efectivo inicial y el efectivo en caja, solo
  de un turno abierto y por RPC (migraciones 47 y 56). Lo único que podría sumar por su cuenta es el precio
  de cada venta y el monto de cada gasto que ve en la lista de los turnos abiertos. La caja de cambio
  (saldo y libro) es solo del admin (RLS).
- **Usuarios: nombre y apellido** (decisión 2026-11-21): obligatorios al crear y editar (Edge Function
  y UI). Los que vienen de antes con una sola palabra (ej. el primer admin del Dashboard) quedan con
  `apellido` NULL y la pantalla de usuarios los marca "Falta el apellido". Las vistas muestran
  `nombre_completo`.
- **Usuarios: "Puede facturar"** (migración 62): `perfiles.puede_facturar` habilita al usuario a entrar y
  facturar en la app `Facturacion/`; lo escribe solo la Edge Function `admin-usuarios`
  (`puede_facturar` en `crear` y `actualizar`). En `/admin/usuarios`, switch "Puede facturar"
  (`CampoPuedeFacturar`) en el alta y la edición de un cajero y columna "Facturación" ("Puede
  facturar" / "No factura"); los admin facturan siempre: sin switch, "Siempre (administrador)" y la
  explicación en el diálogo (al editar un admin no se manda `puede_facturar`).
- **Gastos del cajero**: carga en subcategorías habilitadas para la caja, en la caja donde trabaja
  (`p_turno_id`), y ve la lista de los gastos de ese turno, **sin totales ni saldo**. El admin carga en cualquier subcategoría (con o sin turno), anula
  y administra rubros/subcategorías (`habilitada_caja`, activar/desactivar) en `/admin/gastos`.
- **Barra de turnos** (decisión 2026-11-22): la barra superior es **fija** (`sticky top-0`) en el panel
  y en la caja. En el panel del admin (desde `md`) el contenido tiene **scroll propio** (`<main
  data-testid="contenido-admin">` con `overflow-y-auto`; el layout ocupa la ventana con `h-svh`): el menú
  y la barra quedan fijos y, al cambiar de pantalla, el contenido vuelve arriba. En el celular, scroll normal. El admin ve siempre **"Abrir turno"** y **"Cerrar turno"** (en `/admin/*` y en `/caja`)
  y, fuera de `/caja`, **"Ir a la caja"** si hay alguna caja abierta (solo con la consulta ya respondida).
  "Abrir turno" abre el modal **sin "Atiende"** (el turno es de la caja, migración 33): caja (la
  **primera libre ya elegida**, orden de `cajas_para_turno`, se puede cambiar) y efectivo inicial; sin
  cajas libres lo explica y no deja enviar. El modal es grande (texto y selects grandes) y el efectivo
  inicial va en un campo grande que acepta **solo dígitos** y pone el punto de miles mientras se escribe
  (`conPuntosDeMiles`, `caja/lib/vuelto.ts`; el cursor no salta al poner o sacar puntos). "Cerrar turno" lista los turnos abiertos (`v_turnos` con
  `abierto = true`: caja, desde cuándo, quiénes atendieron —`atendido_por`—; si hay uno solo ya queda
  elegido) y llama `cerrar_turno(p_turno_id, p_observaciones)`; sin turnos abiertos queda deshabilitado
  con el motivo. **El cajero no cierra turnos**: no tiene botón de cerrar. En el detalle de un turno el
  botón es "Cerrar este turno".
  En pantallas chicas los botones de la barra quedan solo con ícono (nombre accesible por `aria-label`).
  Después de abrir no se navega. Abrir y cerrar invalidan `["turnos"]` (`v_turnos`, turnos abiertos y
  cajas abiertas de `/caja`), `["caja"]` (cajas para turno, historial), `claveEfectivo` y `claveFondos`. Tema claro/oscuro propio (`compartido/lib/tema.ts` + `ProveedorTema`; clase `dark`, guardado en `localStorage` "vtv-tema", aplicado antes de pintar por el script de `index.html`). No usar `next-themes`: renderiza un `<script>` dentro de React y React 19 lo rechaza en una SPA.
- **Ventas con fecha pasada** (decisión del negocio, 2026-11-21): carga histórica, solo el admin, en
  `/admin/ventas/pasadas`. Elige fecha y hora (hora AR, anterior a este momento, desde 2000; la hora es
  **opcional**: vacía = 00:00 de ese día, decisión 2026-11-23), caja (**propuesta**: la que tiene turno
  abierto —la primera por nombre si hay varias— o, sin ninguna abierta, la única activa; se puede cambiar),
  servicio (también desactivados), medio de pago, precio (propone el actual; acepta $ 0) y patente.
  **Sin turno** (no tocan totales ni fotos de turnos), `creado_en` = fecha elegida (los reportes por
  día la cuentan ahí) y `cargada_en` = cuándo se cargó. **No descuentan hojas** ni generan alertas.
  En efectivo, **el monto entra a la caja de cambio** al cargarla; anularla lo saca de ahí. **No se
  facturan** (la app `Facturacion/` solo lista ventas con turno; CHECK `ventas_factura_importes`).
- **Pago mixto** (decisión del negocio, 2026-11-22): una venta con turno (cajero o admin atendiendo una
  caja) se cobra con efectivo + transferencia (los dos medios que hay desde la migración 54), cada parte > 0 (`_validar_monto`), que suman el precio
  final. El cobro vive en `venta_pagos` (una fila por medio, también en las ventas simples, las pasadas
  y las anuladas); `ventas.medio_pago` es el medio si fue uno solo y **NULL si fue mixto** (no se agregó
  'mixto' al enum: `sql:produccion` corre todo en una transacción y un valor nuevo de enum no se puede
  usar en la misma transacción; además 'mixto' no debe poder aparecer como medio de una parte). Un
  trigger de restricción diferido exige al cerrar la transacción que los pagos sumen el precio y
  coincidan con `medio_pago`. **Todo total por medio se calcula desde `venta_pagos`**, nunca desde
  `ventas.medio_pago`. Solo la parte en efectivo entra al cajón y, al anular, vuelve solo esa parte
  (del cajón si el turno sigue abierto; si no, de la caja de cambio). Las ventas pasadas: un solo medio.
  Desde la migración 64 el mixto es **solo efectivo + QR/Móvil**: la transferencia bancaria se cobra
  entera (22023 "La transferencia bancaria se cobra entera, sin mezclar con otro medio: el pago mixto es
  efectivo + QR/Móvil").
- **QR/Móvil y transferencia bancaria** (decisión 2026-12-15, migraciones 64 y 65): `medio_pago` =
  efectivo | qr | transferencia. Lo que antes se llamaba transferencia es **`qr`** ("QR/Móvil", toda su
  historia se pasó); `transferencia` es ahora la **transferencia bancaria**. Ojo en el frontend: en
  `v_turnos`, `resumen_turnos`, `resumen_diario`, `resumen_impuestos` y `turnos`, `*_transferencia`
  cambió de significado (lo de antes es `*_qr`). Una venta por transferencia exige el **cliente**
  (`p_cliente_transferencia`): **consumidor final** (siempre cobrada al vender; `p_transferencia_pagada`
  NULL o true) o **empresa** (`p_empresa_id` activa y `p_transferencia_pagada` obligatorio: true =
  cobrada al vender, false = **pendiente**); con otro medio los tres van NULL. Una transferencia de $ 0
  se rechaza (venta sin cargo → efectivo). **Lo pendiente no suma** (decisión 2026-12-16, migración 67):
  "Transferencia" y "Neto" / "Flujo neto" (`v_turnos`, `resumen_turnos`, `resumen_diario`, la foto del
  cierre y `certificados_servicios_de_turno`) son solo lo cobrado; lo pendiente va aparte ("Pendiente de
  cobro", `*_transferencia_pendiente`). El total vendido (`ventas_total`, `total_ventas`) sí lo incluye:
  efectivo + QR + transferencia + pendiente = total. Ventas con fecha pasada: solo efectivo o QR. Cobrada =
  `ventas.cobrada_en`/`cobrada_por` (al vender o al depositar la factura, `cobro_factura_a_id`).
  Los gastos con fuente transferencia salen de la cuenta transferencia, como siempre.
- **Empresas** (solo admin; el cajero las busca con `buscar_empresas` y la caja propone la de la patente
  con `empresa_de_patente`; **cajero y admin cargan una nueva desde la caja** con razón social y CUIT,
  `crear_empresa`, migración 70: en `DialogoTransferencia` el botón "Nueva empresa (Alt+N)" del
  buscador abre `FormularioNuevaEmpresa` (`empresas/componentes`) con lo escrito en el buscador —dígitos
  al CUIT, letras a la razón social, `empresaNuevaDesdeBusqueda`—; Enter guarda y la deja elegida
  ("Empresa nueva (recién cargada)"), Esc vuelve al buscador): CRUD directo de `empresas` (grants por columna: razón social, CUIT,
  teléfono, email, nota, activa); una empresa usada no se borra (FK): se desactiva. **Razón social en las
  listas de ventas** (decisión del usuario, 2026-12-16): el cajero la ve con `nombre_empresa` en su
  historial (empresas con ventas en un turno abierto); no es un dato reservado: ya ve razón social y CUIT
  de las activas con `buscar_empresas`. **CUIT en `buscar_empresas`** (decisión 2026-12-16, auditoría): se
  queda, el cajero lo necesita para elegir la empresa y el CUIT es público. **`empresa_de_patente`**
  (decisión del usuario): es la propuesta de la caja y una **excepción** a "el cajero no ve los turnos
  cerrados", igual que `ventas_anteriores_de_patente`: mira las ventas de la patente en cualquier turno,
  pero solo devuelve id, razón social y CUIT de la empresa (nada de la venta ni del turno). **Sin
  caracteres de control** (migración 68): razón social, teléfono y email los rechazan (22023 "… tiene
  caracteres que no se pueden guardar …"; en la razón social, tabulaciones y saltos de línea siguen
  siendo espacios); la nota admite solo saltos de línea. Desde la migración 69 tampoco admiten los
  **invisibles y de dirección del texto** (U+00AD, U+200B–U+200F, U+202A–U+202E, U+2060–U+2064,
  U+2066–U+2069, U+FEFF), con los mismos mensajes.
- **Control de las transferencias del turno** (decisión del usuario, 2026-12-16, migración 68): un cajero
  podría cobrar en efectivo y cargar la venta como transferencia (de empresa, pendiente o pagada). El
  flujo de la caja no cambia: el admin lo controla con `ventas_transferencia_de_turno(p_turno_id)`
  (cada venta por transferencia del turno, abierto o cerrado, con quién la registró y quién la cobró),
  que se muestra en el cierre de caja y en el detalle del turno: `ControlTransferencias`
  (`caja/componentes`, hook `useVentasTransferenciaDeTurno`, clave bajo `["caja", "ventas"]`). En el
  cierre (sin scroll) es el botón "Ver el detalle de las transferencias", que abre la lista en una
  ventana y recién ahí consulta; en el detalle del turno, la sección "Control de las transferencias"
  (`control-transferencia-<id>`): hora, patente, servicio, precio, cliente, Pagado / Pendiente /
  Anulada (tachada), quién la registró, "Cobró: X" si la cobró otro y la factura A (número, depositada
  o no). Si la consulta falla, muestra el error y el resto de la pantalla sigue.
- **Facturas A** (solo admin, migración 65): un documento que **sube el admin** (no sale de ARCA) que
  junta varias transferencias de **una** empresa. `crear_factura_a` (ventas de esa empresa, sin anular,
  que no estén en otra factura), `fijar_ventas_factura_a` (reemplaza el conjunto; nunca vacío: para
  quitarla, `eliminar_factura_a`), `actualizar_factura_a`, `adjuntar_archivo_factura_a`. **Depósito**:
  `marcar_factura_a_depositada` cobra las ventas pendientes sin anular de la factura (una sola fila
  "Depósito" en Fondos › Transferencia por lo que cobró; si ya estaban todas cobradas se marca igual, sin
  dinero) con comprobante opcional (`adjuntar_comprobante_factura_a` después). Depositada: no cambian sus
  ventas ni se elimina. Eliminar una sin depositar libera sus ventas (la UI borra el archivo de Storage).
  Una venta anulada antes del depósito queda en la factura sin sumar; anular una ya cobrada genera el
  reverso en transferencia (las ventas de una factura A las anula solo el admin, migración 69). **Estado**
  (`v_facturas_a.estado`, migración 69): `pendiente` (alguna venta sin anular sin cobrar), `pagada`
  (depositada, o con sus ventas sin anular todas cobradas) o `sin_ventas` (sin depositar y con todas sus
  ventas anuladas: no cuenta como pagada; la tarjeta muestra "Sin ventas (todas anuladas)"
  —`factura-sin-ventas-<id>`— y no ofrece "Depositado"). **Textos** (migración 69): el número no admite
  caracteres de control ni invisibles; la nota y la nota del depósito, solo saltos de línea (22023). Archivos en el bucket privado `facturas-a`, en la carpeta de la empresa
  `empresa/<empresa_id>/…` (migración 67): las RPC verifican que exista, que sea de esa carpeta (sin
  `..`), que no sea de otra factura y que la factura y el comprobante sean archivos distintos (22023). Los
  **archivos sueltos** (subidos y nunca guardados, o reemplazados) de más de 1 día los lista
  `archivos_facturas_a_sin_uso()` y la pantalla de Facturas A los borra por la API de Storage.
  **Políticas del bucket** (migración 68): el admin activo lee, sube y borra **solo archivos que no usa
  ninguna factura**; no hay política UPDATE (nadie reemplaza ni mueve objetos). Reemplazar el archivo de
  una factura: se sube uno nuevo, la RPC (`adjuntar_*`) deja de usar el viejo y recién ahí se borra.
  **Aceptado** (auditoría 2026-12-16): la URL firmada para ver un archivo dura 120 s, y Storage guarda el
  tipo que declara el cliente (el bucket limita a PDF/JPEG/PNG/WEBP por ese tipo, no por el contenido):
  solo el admin sube y lee. **Alerta de 7 días**: una transferencia de empresa pendiente con 7 o más días desde la
  venta está vencida (`v_ventas_empresas.vencida`, `ventas_empresa_vencidas()`, contador
  `cantidad_ventas_empresa_vencidas()`): se calcula al consultar, sin la tabla `alertas`.
  **Pantalla** (módulo `empresas`): `/admin/facturas-a` (menú "Facturas A" con el badge rojo de
  `cantidad_ventas_empresa_vencidas`, `badge-vencidas`; si no se puede leer, sin badge): aviso de las
  ventas con 7 días o más (`aviso-vencidas`), las empresas que deben arriba en tarjetas destacadas
  (`empresa-deudora-<id>`: pendiente, vencidas, sin factura) y las al día abajo en una tabla chica (la
  fila abre la empresa), "Nueva empresa" (`DialogoEmpresa`; CUIT con `cuitValido` de
  `compartido/lib/cuit.ts`, igual que la BD). `/admin/facturas-a/empresas/:id`: datos y "Editar empresa",
  **ventas sin factura** (`v_ventas_empresas`: fecha y hora, patente, servicio, certificado, caja ·
  vendió, precio, cobro) y "Nueva factura A" (casillas, todas marcadas; fecha, número y nota opcionales,
  archivo opcional), y las **facturas** (`TarjetaFacturaA`, sin depositar primero): total, ventas,
  pendiente, ver/descargar archivo y comprobante (`BotonArchivo`, URL firmada de 2 minutos), "Ver
  ventas", "Cambiar ventas" y "Eliminar" (sin depositar), "Editar datos", adjuntar/reemplazar archivo,
  **"Depositado"** (comprobante y nota opcionales) y, depositada, adjuntar el comprobante. **Archivos**
  (`compartido/lib/archivos.ts`): se validan tipo (PDF, JPG, PNG, WEBP) y 10 MB antes de subir; path
  único `empresa/<id>/<uuid>.<ext>`; **primero se sube y después se llama la RPC** (`subirYRegistrar`).
  Si la base la rechaza (error con `code`, `esRechazoDeLaBase`) se borra lo subido; si no hubo respuesta
  segura (venció el tiempo, se cortó la red) se relee `facturas_a` por el path: si quedó guardado, la
  operación salió bien; si no, se muestra el error y el archivo **no se borra** (la RPC podría estar
  terminando; si quedó suelto, lo levanta la limpieza). Al reemplazar, antes de borrar el anterior se
  relee la factura: si todavía lo usa (otro admin al mismo tiempo), no se borra; al eliminar, se borran
  sus archivos (si no se puede, avisa). **Limpieza**: al entrar a `/admin/facturas-a`, una vez por
  visita y en segundo plano (`useLimpiarArchivosSinUso`), borra los de `archivos_facturas_a_sin_uso()`;
  si falla, solo deja la traza en la consola. Las ventas sin factura se listan de a 50 con "Ver más
  ventas" (cursor por `id`). En "Nueva factura A" / "Cambiar ventas", "Elegidas: N · $ X" es una **vista
  previa** (suma en centavos, como el pago mixto; el total real es el de `v_facturas_a`). "Cambiar
  ventas" no se cierra mientras se guarda. Las mutaciones de facturas invalidan también en `onError`. Storage tiene su propio límite de 150 s en `red.ts`. Los tests
  unitarios simulan Storage con `archivosSubidos`, `archivosBorrados` y `fallarStorage` de
  `tests/soporte/supabase-falso.ts` (y `responderRpcEnCurso` deja una RPC en curso).
- **Descuentos** (decisión del negocio, 2026-11-22): catálogo del admin (`/admin/descuentos`) con tipo
  porcentaje (0 < valor < 100) o monto fijo; se habilita **por servicio** (`fijar_servicios_descuento`
  con el conjunto final; el switch de categoría es un atajo de la UI y un servicio nuevo no se suma
  solo). Un descuento opcional por venta, solo con turno, activo y habilitado para el servicio. La BD
  calcula: descuento = porcentaje redondeado a 2 decimales o el monto fijo; `precio` = lista −
  descuento, **> 0**. La venta guarda una foto (`descuento_id/nombre/tipo/valor`, `precio_lista`,
  `monto_descuento`): editar el descuento después no la cambia. `precio` sigue siendo lo cobrado: el
  pago mixto, los totales, el cajón, los reportes, la factura y la anulación usan el precio final.
  Ventas viejas y pasadas: sin descuento (`precio_lista = precio`, monto 0). Un descuento usado no se
  borra (FK): se desactiva. En `/admin/descuentos`: lista (nombre, tipo, valor "10 %" / "$ 2.000,00",
  cantidad de servicios, switch activo), alta/edición con las validaciones de los CHECK
  (`descuentos/lib/validaciones.ts`), diálogo "Servicios" con todas las categorías y todos sus servicios
  (desactivados marcados; el switch de categoría prende/apaga todos y muestra "Parcial: x de n") que
  guarda el conjunto con `fijar_servicios_descuento`, y estadísticas de `resumen_descuentos` (por
  defecto el mes actual: cantidad, total descontado, ranking por descuento y por servicio). Las
  mutaciones de descuentos invalidan `["descuentos"]` (lista, `descuentos_para_servicio` y estadísticas);
  también las del catálogo de servicios (precio, activar/desactivar servicio o categoría). Las ventas y
  anulaciones invalidan las estadísticas, y la venta (ok o rechazada) además los
  `descuentos_para_servicio`. Las claves viven en `compartido/lib/claves-descuentos.ts` (las usan
  `descuentos`, `caja` y `servicios`; así `servicios` no importa de `descuentos` y no hay ciclo).
- **Ventas del admin** (decisión 2026-11-23): `/admin/ventas` muestra arriba los **turnos abiertos en
  vivo** (`v_turnos` con `abierto = true`; con varios, una pestaña por caja): totales por medio
  (Efectivo, QR/Móvil, Transferencia **cobrada** y, aparte, "Pendiente de cobro" —`<prefijo>-Pendiente de
  cobro`—, tal como los separa la BD desde la migración 67: el neto no incluye lo pendiente y el
  frontend no resta nada; el historial de turnos marca "Pendiente de cobro $ X" debajo de la
  transferencia; el detalle de un turno cerrado muestra "Cobros al cerrar el turno" con la foto
  `total_qr`, `total_transferencia` y `total_transferencia_pendiente`; `DialogoCertificadosServicios`
  tiene la columna "Pendiente por transferencia" y, para el admin, "Pendiente de cobro" en $; el
  bloque "Transferencias del turno" también en el detalle del turno),
  gastos, neto y **"Efectivo en caja"** destacado dentro de la misma tarjeta de totales (`TotalesVentas`
  con `efectivoEnCaja`, `vivo-efectivo-en-caja`; decisión 2026-11-24), con el **"Efectivo inicial"** al lado
  (`vivo-efectivo-inicial`, también columna del historial de turnos; decisión 2026-11-30) y la lista de ventas (con
  el estado de la factura y "Anular"); abajo el **historial de
  turnos** filtrado por **fecha de apertura** (`SelectorRango` sobre `v_turnos.fecha_apertura`, por
  defecto el mes actual) con los totales del período (`resumen_turnos`, los suma la BD) y la tabla
  (decisión 2026-12-05) con solo **Caja · Apertura · Cierre** (hora; "Abierto" si sigue abierto) **·
  Efectivo en caja · QR/Móvil · Transferencia (con "Pendiente $ X" debajo) · Gastos · Conteo · Detalle**. **Tocar cualquier parte de la fila** abre el detalle del turno (decisión 2026-12-15; el nombre de la caja y "Ver" son enlaces para el teclado). Las ventas de cada turno
  (`VentasDelTurno`, en vivo y en el detalle) muestran también sus **gastos** (`TablaGastos` con
  `conUsuario`: fecha y hora, rubro › subcategoría, nota, pagado con, quién lo cargó, monto, estado) y
  `FiltrosVentas` recibe `mostrar`: filtro **"Mostrar"** (Ventas y gastos / Solo ventas / Solo gastos;
  con solo gastos no se ofrecen patente ni categoría y el medio filtra los gastos, `filtrarGastos`). El detalle permite anular ventas (`anular_venta`) y cerrar un turno
  abierto (`cerrar_turno(p_turno_id)`). **Tiempo real**: `useVentasEnVivo` (`caja/api/tiempo-real.ts`,
  en la lista y en el detalle del admin y en la caja de trabajo de `/caja`) se suscribe a
  `postgres_changes` de `ventas`, `venta_pagos`, `gastos` y `turnos` y, agrupando los eventos (400 ms),
  invalida `["turnos"]`, `["caja", "ventas"]`, `["gastos", "turno"]`, `["caja", "efectivo"]` y
  `["facturacion", "homologacion"]` (cuando la app `Facturacion/` factura o emite la NC, cambia la fila de `ventas`
  y llega como evento): el evento es solo un aviso, los datos se vuelven a leer de
  las vistas. Al reconectarse vuelve a consultar todo. Arriba, el estado: "En vivo" / "Conectando…" /
  "Sin conexión en vivo" + botón "Actualizar". Los tests unitarios simulan Realtime con
  `emitirCambio(tabla)` y `cambiarEstadoCanales(estado)` de `tests/soporte/supabase-falso.ts`.
- **Dashboard** (decisiones del negocio, 2026-11-23; solo admin, portada `/admin`, módulo `dashboard`,
  todo con shadcn: Card, Chart sobre Recharts, Select, Table): arriba **"Ventas de esta semana"** en barras
  de lunes a domingo (`semanaActual` de `compartido/lib/periodo.ts`, hora AR; "Del lunes dd/mm/aaaa al
  domingo dd/mm/aaaa"): `ventas_por_dia` trae solo los días que ya pasaron, así que un lunes hay una sola
  barra; abajo el día que más se vendió y cada día con total y cantidad. Después, con `FiltroPeriodo`
  (**Año** + **Mes**, "Todo el año" = el año entero, o **Turno**; siempre muestra "Del dd/mm/aaaa al
  dd/mm/aaaa" o el turno): ventas, total vendido y descuentos realizados; servicios y categorías más
  vendidos (por cantidad); descuentos (ventas, cobrado, descontado); gastos (total, compra de
  certificados, otros gastos) y en qué se gastó más (por rubro y por subcategoría); impuestos con el mismo
  filtro (`resumen_impuestos`: total, por medio de pago y por impuesto). Cada gráfico es de
  una serie, con tooltip y la tabla de los mismos números debajo. Las consultas se repiten cada vez que
  se entra (`staleTime: 0`, `refetchOnMount: "always"`): no hace falta invalidarlas desde otras pantallas.
  Ningún total se calcula en el frontend.
- **Estadísticas** (decisión 2026-11-25; solo admin, `/admin/estadisticas`, módulo `estadisticas`, migración
  51): `FiltroPeriodo` sin turno (sin `onTurno` solo ofrece Año + Mes; por defecto el **año** actual
  entero). Vehículos = **patentes distintas** (las ventas sin patente no suman): nuevos (primera venta
  de la patente) y que vuelven (ya tenía una venta antes del período), repetidos (más de una venta en
  el período **sin contar la vuelta de una condicional**), ticket promedio y anuladas; tipo de vehículo
  = categoría de servicio (vehículos distintos y total, `GraficoRanking` con `etiquetaCantidad`);
  condicionales vendidas en el período (al 50%, volvieron en plazo / fuera de plazo, cobradas de nuevo,
  vigentes y vencidas sin volver); horarios pico por día (los 7) y por hora (sin huecos), **sin las
  ventas con fecha pasada** (su hora es opcional); año contra año por mes (ventas, total y vehículos;
  siempre del año elegido aunque haya un mes). Sin anuladas salvo "Ventas anuladas". Reusa `Dato`,
  `Bloque` (`dashboard/componentes/Tarjetas.tsx`), `GraficoRanking` y `GraficoColumnas` del dashboard.
  **Las ventas no se sobrescriben por patente repetida** (decisión 2026-11-25): cada venta es un cobro,
  una hoja y quizás una factura; las estadísticas por vehículo salen de agrupar por patente.
- **Impuestos** (decisiones del negocio, 2026-11-23; solo admin, `/admin/impuestos`): **no cambian lo
  que paga el cliente** (precio, cobro, cajón, factura y Fondos siguen igual): de cada venta la BD
  calcula cuánto corresponde a cada impuesto y lo guarda como **foto** en `venta_impuestos` al
  registrarse (también las ventas con fecha pasada). Cambiar, desactivar o crear un impuesto rige para
  las ventas que vienen; las anteriores no cambian. Un impuesto alcanza a **todos los servicios**
  (`todos_servicios`, también los futuros) o a una lista, y a **uno o más medios de pago**. Cálculo:
  base alcanzada = lo pagado con medios del impuesto (`venta_pagos`); porcentaje → round(base × valor /
  100, 2); monto fijo → **por venta**, prorrateado por la parte pagada con medios alcanzados (venta
  entera alcanzada o precio $ 0 → el valor entero). El total se reparte entre los medios alcanzados en
  proporción a lo pagado (pago mixto) y la parte más grande se lleva el redondeo: la suma da exacto.
  Lo calcula un trigger de sentencia sobre `venta_pagos` (las RPC insertan todos los pagos de una venta
  en una sentencia): ninguna venta queda sin calcular. Las anuladas conservan su foto y el reporte las
  excluye. Un impuesto usado no se borra (FK): se desactiva. Pantalla: catálogo (nombre, tipo, valor
  "3 %" / "$ 150,00 por venta", medios "Todos" / "Transferencia", servicios "Todos" / "n
  servicios", switch activo), diálogo de alta/edición con switches de medios ("Todos los medios de
  pago" + uno por medio), diálogo "Servicios" (switch "Todos los servicios" o `SelectorServicios` de
  `servicios/componentes`, compartido con descuentos) y **reporte** de `resumen_impuestos`: filtro
  **Año** (del siguiente al 2000) + **Mes** ("Todo el año" = el año entero; un mes = ese mes;
  `compartido/lib/periodo.ts`) + **Turno** opcional (turnos abiertos en el período; con un turno se
  filtra solo por el turno), tarjeta de totales (total, efectivo, transferencia, ventas
  alcanzadas) y tabla por impuesto. Las ventas, anulaciones y ventas pasadas invalidan
  `clavesImpuestos.resumenes` (`compartido/lib/claves-impuestos.ts`).
- **Socios** (decisión 2026-12-26, migración 74; solo admin, `/admin/socios`, módulo `fondos`: página
  `Socios`, hooks `useSocios`/`useCrearSocio`/`useActualizarSocio` en `fondos/api/socios.ts`): al abrir
  una caja se elige el **socio** (`DialogoAbrirTurno`, select "¿Qué cuenta?" (los socios activos), ya elegido
  si hay uno solo; sin socios activos no deja abrir) y el efectivo inicial sale de su efectivo. **Todo lo
  del turno es del socio**: al cerrar vuelve a su efectivo lo contado (con el faltante/sobrante), el QR
  del cierre y las transferencias cobradas al vender entran a su transferencia y **los gastos del turno
  son suyos** (Gastos muestra la columna "Socio" y la tabla "Gastos por socio", `GastosPorSocio`,
  `resumen_gastos_socios`); lo que se anula o corrige después del cierre también sale o vuelve a él.
  **Fondo general** (la caja de cambio y la transferencia de siempre): los gastos y compras del admin
  sin turno, las ventas con fecha pasada, los turnos anteriores a la 74 y **los depósitos de las
  facturas A** (las transferencias pendientes de empresas siempre terminan en el general). Los socios
  pasan plata al general (o la reciben) con los traspasos, en efectivo o transferencia. El socio se ve
  en el detalle del turno (`socio-turno`), el historial de turnos y la lista de "Cerrar turno".
  **Turnos por socio** (decisión 2026-12-26, `TurnosPorSocio` en `/admin/socios`, `useTurnosDeSocios`
  sobre `v_turnos` con `eq socio_id`, sin migración): arriba los socios en tarjetas chicas
  (`socios-lista`: nombre —enlace a su fondo—, efectivo, switch activo y editar); abajo, filtro de
  socio ("Todos los socios" o uno) y `FiltroPeriodo` (año + mes, por fecha de apertura) y **una tabla
  por socio** (`turnos-socio-<id>`, con su nombre y "Desactivado" si corresponde; consulta y "Ver más"
  propios), **de a dos por fila desde 1440 px** (2×2 con cuatro socios) sin scroll horizontal (celdas
  de 11 px y montos sin "$": el encabezado dice "($)"; el E2E del turno completo lo mide). Columnas:
  fecha con el nombre del día (enlace al detalle del turno, `nombreDelDia`), hora de apertura
  (`horaArgentina`), efectivo esperado / **contado** (+ diferencia), QR/Móvil esperado / **anotado**
  (+ diferencia; `DiferenciaCierre`, en `compartido/componentes`), gastos y transferencia (+ "Pend.").
  Abiertos: lo de ahora "en vivo", sin conteo. Al cerrar, al socio entra lo contado (cierre por lo esperado + faltante/sobrante) y,
  en transferencia, lo anotado de QR (cierre por lo esperado + su diferencia). En los
  E2E, `ingresarEfectivo` carga el efectivo del socio del seed (`SOCIO_SEED`, "Socio 1") e
  `ingresarEnCajaDeCambio`, el del general.
- **Fondos** (decisión del negocio, 2026-11-22; reemplaza a "Caja de efectivo", solo admin): pestañas
  **Efectivo · Transferencia · Mixto** (la pestaña Crédito/Débito y la cuenta `tarjeta` se quitaron en la
  migración 54, decisión 2026-11-27). **Por fondo** (migración 74): arriba "Saldos por fondo"
  (`TablaFondos`, `fondos-tabla`: el general y cada socio con su efectivo y transferencia); tocar uno lo
  elige (`?fondo=<id>`, sin el parámetro = el general; `fondo-elegido`) y las tarjetas, las pestañas,
  los manuales y el libro son de ese fondo. Botones de traspaso (`DialogoTraspaso`): en un socio "Pasar
  al fondo general" / "Recibir del fondo general"; en el general "Pasar a un socio" / "Recibir de un
  socio" (elige el socio). En el general, Efectivo = la caja de cambio; en un socio, su efectivo. Lo que
  sigue describe el fondo general. Todo sale de la BD, sin cargar nada a mano por operación:
  - **Efectivo** = la caja de cambio de siempre (`movimientos_efectivo`, mismas reglas). Las ventas en
    efectivo de un turno abierto están en el cajón: entran a esta cuenta con el `cierre_turno` (por lo
    esperado) y, si el conteo no cuadró, el "Faltante de caja" (egreso) o "Sobrante de caja" (ingreso)
    aparte (migración 58).
  - **Transferencia** (QR/Móvil + transferencia bancaria, migración 65): ingresos = **QR: una fila por
    turno cerrado** ("Cierre de caja X (turno #N) · QR/Móvil", por `turnos.total_qr`, en `cerrado_en`,
    clave `cierre_qr:<turno>`; el QR de un turno abierto todavía no está) y, de las ventas QR con fecha
    pasada, una fila por venta; **transferencia bancaria**: una fila por venta cobrada al vender
    (`venta:<id>:transferencia`) y **una fila por depósito** de factura A (`deposito:<factura>`, origen
    `deposito`, por lo que cobró ese depósito); una venta pendiente no entra hasta el depósito. Reversos:
    una venta QR anulada después del cierre (o pasada) y una transferencia ya cobrada anulada. Detalle de
    cualquier fila: `detalle_movimiento_fondos(clave)`. Egresos de transferencia = gastos
    con `fuente = 'transferencia'`; **una compra de certificados se cuenta por su gasto automático**
    (`compras_certificado.gasto_id`; la fila de la compra solo aporta `compra_id` y el certificado), así
    nunca se cuenta dos veces.
  - **Anulaciones**: el movimiento original queda en su fecha y se agrega un **reverso** con fecha de
    anulación (`ventas.anulada_en`, `gastos.anulado_en`, la hora real: `clock_timestamp()`). Si una venta
    QR se anuló con el turno ya cerrado (`ventas.anulada_tras_cierre`, migración 67; nunca por comparar
    horas) estaba en el cierre de QR y tiene su reverso; si se anuló con el turno abierto, no entró
    nunca. Corregir una compra anula su gasto (reverso
    `compra_anulada`) y la corregida trae el suyo.
  - **Saldo negativo**: los egresos automáticos nunca se rechazan (como siempre), así que el saldo de
    transferencia puede quedar negativo y se muestra así. Un **retiro manual** no puede dejar la cuenta en
    negativo (P0001 "No alcanza el saldo de transferencias: hay $ X y el retiro es de $ Y"); los retiros
    se serializan con `for update` sobre `cuentas_fondos`.
  - **Manuales**: `movimiento_fondos(cuenta, tipo, monto, nota)` para las dos cuentas (en `efectivo`
    deriva en `movimiento_efectivo`: misma regla y mismo libro).
  - **Mixto es informativa**: sin saldo ni manuales. Cada parte de una venta mixta ya está en su cuenta
    (transferencia como `venta`; efectivo vía cajón → cierre de turno). `v_ventas_mixtas` y
    `resumen_ventas_mixtas()` (con `incluido_en_cuentas = true`) **nunca se suman** a las cuentas.
  - **Totales** (`resumen_fondos`): saldo de todos los tiempos; en el rango, `ingresos` = suma de las
    filas de sentido ingreso (ventas menos sus anulaciones, ingresos manuales, cierres de turno),
    `egresos` = −suma de las de sentido egreso (gastos y compras menos sus anulaciones, retiros,
    aperturas de turno), `neto` = ingresos − egresos = suma del libro en el rango.
  - **Diferencia con `resumen_diario`**: `resumen_diario` (y `resumen_ventas_mixtas`) excluyen las ventas
    anuladas en el día de la venta, aunque se hayan anulado después (el pasado cambia); Fondos deja la
    venta en su día y resta el reverso el día de la anulación (el pasado no cambia). En un rango sin
    anulaciones, `total_transferencia` de `resumen_diario` = `ingresos` de esa cuenta.
    El efectivo no se compara: `resumen_diario.total_efectivo` es lo cobrado en efectivo (cajón incluido)
    y la cuenta `efectivo` es la caja de cambio.
  - **Pantalla** `/admin/fondos` (módulo `fondos`; `/admin/efectivo` redirige a `?pestana=efectivo`):
    arriba Desde/Hasta (`SelectorRango`, por defecto el mes actual en hora AR) y una tarjeta por cuenta
    con el saldo actual (efectivo: `useSaldoEfectivo`; transferencia: `resumen_fondos`)
    e ingresos, egresos y neto del rango; saldo o neto negativo en rojo. Pestañas (shadcn Tabs) Efectivo ·
    Transferencia · Mixto: la elegida va en la URL (`?pestana=`) y se recuerda en
    `localStorage` "vtv-fondos-pestana" (con try/catch; la URL gana). Cada cuenta: saldo, botones
    "Fondo inicial" (efectivo) o "Saldo inicial" (las otras), "Ingreso" y "Retiro" (`parsearMonto`,
    nota obligatoria ≤ 500; efectivo usa `movimiento_efectivo`, que devuelve el saldo para el aviso; las
    otras, `movimiento_fondos`; el rechazo "No alcanza el saldo…" se muestra en el diálogo) y el libro
    del rango ("Del dd/mm/aaaa al dd/mm/aaaa"; fecha, origen legible, descripción + nota, caja, quién,
    monto con signo: ingresos en verde, egresos en rojo; marcas "Reverso", "Mixto" y "Fecha pasada";
    en efectivo además el saldo después de cada movimiento, de `v_movimientos_efectivo`) con "Ver más".
    Mixto (efectivo + QR/Móvil): aviso fijo de que ya está incluido en las otras pestañas, tarjetas de
    `resumen_ventas_mixtas` y la lista de `v_ventas_mixtas` con el reparto por medio (`pago_qr`; anuladas
    tachadas) y "Ver más". **Detalle de cada fila de Transferencia** (decisión 2026-12-15): tocar
    cualquier parte de la fila (o su botón "Ver", para el teclado) abre `DialogoDetalleMovimiento`
    (`detalle-movimiento`) con `detalle_movimiento_fondos(p_clave)` (`useDetalleMovimiento`; el jsonb se
    controla con `aDetalleMovimiento` antes de usarlo): en un **cierre de QR** el turno y sus ventas QR
    (lo que aportó cada una; la mixta, solo su parte); en un **depósito** la empresa, la factura A con su
    archivo y comprobante (`BotonArchivo`, URL firmada) y sus ventas ("Cobrada en este depósito"); en una
    venta, sus datos. `nombreOrigen(origen, clave)` nombra los orígenes nuevos: "Cierre de QR/Móvil"
    (clave `cierre_qr:`, origen `cierre_turno`), "Depósito de factura A", "Venta por transferencia" /
    "Venta por QR/Móvil". El libro lee además `turno_id` y `factura_a_id`.
    Tablas con scroll propio en móvil. Ningún total se calcula en el frontend.

## 5. Contrato de RPC

Todas requieren usuario autenticado y **activo**. Devuelven la fila afectada.

| RPC | Quién | Notas |
|---|---|---|
| `abrir_turno(p_caja_id bigint, p_socio_id bigint, p_efectivo_inicial numeric) → turnos` | admin | Turno de la caja, sin usuario (`usuario_id` NULL, `abierto_por` = admin), **de un socio** (migración 74; NULL → 22023 "Elegí el socio al que va la plata de esta caja", inexistente o desactivado → 22023 "El socio no existe o está desactivado"). Caja activa y libre; el efectivo inicial (> 0) sale del efectivo del socio (P0001 "No alcanza el efectivo de X: tiene $ … y se necesitan $ …") |
| `cerrar_turno(p_turno_id bigint, p_efectivo_contado numeric, p_qr_contado numeric, p_observaciones text = null) → turnos` | admin | Cualquier turno abierto. QR/Móvil anotado obligatorio (≥ 0, migración 71): guarda `qr_contado` y `diferencia_qr` (anotado − `total_qr`), que va aparte en Fondos › Transferencia. Conteo obligatorio (≥ 0, migración 57): vuelve a la caja de cambio lo contado; guarda `efectivo_esperado`, `efectivo_contado` y `diferencia_cierre` (contado − esperado). Foto por medio: `total_efectivo`, `total_qr` (entra a Fondos › Transferencia como "Cierre de caja X (turno #N) · QR/Móvil"), `total_transferencia` (**cobrada** al cerrar) y `total_transferencia_pendiente` (empresas sin cobrar, migración 67); `cerrado_por` = el admin que cierra, siempre (migración 64) |
| `registrar_venta(p_turno_id bigint, p_servicio_id bigint, p_medio_pago medio_pago = null, p_patente text = null, p_pagos jsonb = null, p_descuento_id bigint = null, p_precio_esperado numeric = null, p_condicional_mitad boolean = false, p_condicional boolean = false, p_vuelta_vencida bigint = null, p_cliente_transferencia cliente_transferencia = null, p_empresa_id bigint = null, p_transferencia_pagada boolean = null) → ventas` | todos | **Transferencia** (migración 64): `p_cliente_transferencia` obligatorio con `p_medio_pago = 'transferencia'` (22023 "Indicá si la transferencia es de un consumidor final o de una empresa"); consumidor final: sin empresa (22023 "Una transferencia de consumidor final no lleva empresa"), `p_transferencia_pagada` NULL o true (false → 22023 "La transferencia de un consumidor final se cobra en el momento"); empresa: `p_empresa_id` (22023 "Elegí la empresa que paga la transferencia"; inexistente/desactivada → 22023 "La empresa no existe o está desactivada") y `p_transferencia_pagada` (22023 "Indicá si la empresa ya hizo la transferencia o si queda pendiente de cobro"); con otro medio o mixto, los tres NULL (22023 "El cliente, la empresa y si ya pagó solo se indican cuando se cobra por transferencia"); precio $ 0 → 22023 "Una venta sin cargo no se cobra por transferencia: elegí efectivo". Mixto: solo efectivo + qr. `p_turno_id` **obligatorio**: turno abierto de la caja donde se trabaja (NULL → 22023 "Elegí la caja en la que estás trabajando"; inexistente → 22023; cerrado → P0001 "El turno de la caja "X" ya se cerró: elegí una caja abierta"). `usuario_id` = quien vende. Un medio (`p_medio_pago`) **o** pago mixto (`p_pagos` = `[{"medio":"efectivo","monto":5000},{"medio":"qr","monto":13000}]`, efectivo + qr, que suman el precio final; un medio desconocido como "tarjeta" → 22023 "El medio de pago "tarjeta" no es válido"), nunca los dos. `p_descuento_id` opcional (activo y habilitado para el servicio). `p_precio_esperado` opcional = precio final que vio el cajero: monto válido o `0` exacto (servicio de $ 0); si no coincide con el calculado, P0001 "El precio cambió: ahora es $ X. Revisá la venta." (sin el parámetro no se compara). Patente **obligatoria** (migración 38; 22023 "Ingresá la patente del vehículo") y se normaliza (mayúsculas, sin espacios). **Condicional** (`p_condicional`, migración 42): usa el certificado condicional del servicio (sin él, 22023 "El servicio "X" no tiene un certificado condicional…") y guarda la foto (`condicional_servicio_id` = el mismo servicio, `condicional_vence`, `condicional_saldo`); con una condicional vigente del servicio, P0001 "…: registrá la vuelta". **Condicional al 50%** (`p_condicional_mitad`, migración 41, solo con `p_condicional`): cobra round(precio / 2, 2) y guarda el resto en `condicional_saldo`; sin `p_condicional` → 22023 "Solo una condicional se puede pagar al 50%"; con descuento → P0001 "Con un descuento la condicional se paga completa…". **Vuelta de condicional**: si la patente tiene una condicional vigente y sin usar de este servicio, la venta cobra su saldo ($ 0 si se pagó entera) con `vuelta_de` (con descuento: P0001 "La patente X vuelve de la condicional del dd/mm/aaaa: no lleva descuento"; precio esperado distinto: P0001 "…: corresponde cobrar $ X. Revisá la venta."). **Vuelta fuera de plazo** (`p_vuelta_vencida` = id de la condicional vencida, migración 46): igual que la vuelta (saldo, sin descuento, hoja de siempre, `vuelta_de`); tiene que ser de la patente y el servicio (si no, 22023 "La condicional elegida no es de la patente…"), sin anular (P0001 "…está anulada…") ni usada (P0001 "…ya se usó en otra venta…"); con `p_condicional` → 22023; si la patente tiene una vigente del servicio, P0001 "…: registrá la vuelta". `ventas.id` = número de venta |
| `condicionales_de_patente(p_patente text) → setof (venta_id, fecha, condicional_nombre, servicio_id, servicio_nombre, vence, vigente, pagado, saldo)` | todos | Condicionales sin usar de la patente (normalizada), sin anular: vigentes primero (las más viejas antes) y después las vencidas (las más nuevas antes), hasta 20. `condicional_nombre` = el certificado condicional entregado; `servicio_id` = el servicio al que vuelve; `pagado` = lo cobrado; `saldo` = lo que cobra la vuelta (0 si pagó el total). Sin costos |
| `ventas_anteriores_de_patente(p_patente text) → setof (venta_id, fecha, servicio_nombre, certificado_nombre, condicional, vuelta)` | todos | Ventas sin anular **de hoy** (día de negocio, migración 49) de la patente exacta (normalizada; vacía → 22023), de la más nueva a la más vieja, hasta 20. `fecha` = día de negocio; `certificado_nombre` NULL si no entregó (ventas con fecha pasada). Sin montos, medio, caja, usuario ni costos: el cajero ve así también ventas de turnos cerrados |
| `ventas_por_patente(p_patente text) → setof (id, creado_en, patente, caja_nombre, usuario_nombre, servicio_nombre, categoria_nombre, precio, medio, anulada, venta_pasada, certificado_nombre, sin_stock, condicional_vence, condicional_saldo, condicional_servicio, vuelta_de, vuelta_venta_id, cliente_transferencia, empresa_razon_social, cobrada_en)` | admin | Patentes que empiezan con el texto (≥ 3 caracteres, si no 22023), de la más nueva a la más vieja, hasta 500. `medio` = `'mixto'` en un pago mixto. Sin costos |
| `descuentos_para_servicio(p_servicio_id bigint) → setof (id, nombre, tipo, valor, precio_lista, monto_descuento, precio_final)` | todos | Descuentos activos habilitados para el servicio que descuentan algo (monto redondeado > 0) y dejan precio final > 0, con los montos calculados por la BD. Vacío si el servicio o su categoría están desactivados |
| `fijar_servicios_descuento(p_descuento_id bigint, p_servicio_ids bigint[]) → descuentos` | admin | Reemplaza de una vez (atómico) los servicios donde se puede usar; `'{}'` = ninguno |
| `resumen_descuentos(p_desde date = null, p_hasta date = null) → setof (agrupacion, id, nombre, cantidad_ventas, total_descontado)` | admin | Sin anuladas, rango por día de negocio. `agrupacion` = `total` (1 fila, id NULL) · `descuento` · `servicio` (nombres actuales del catálogo); en ese orden y de mayor a menor total descontado |
| `registrar_venta_pasada(p_fecha date, p_hora time, p_caja_id bigint, p_servicio_id bigint, p_medio_pago medio_pago, p_precio numeric, p_patente text = null) → ventas` | admin | Sin turno ni hoja de certificado; efectivo a la caja de cambio; no facturable. Solo efectivo o qr (transferencia → 22023 "Las ventas con fecha pasada se cargan en efectivo o QR/Móvil") |
| `anular_venta(p_venta_id bigint, p_motivo text) → ventas` | todos | Motivo obligatorio; guarda `anulada_por`, `anulada_en`, `anulada_motivo`. Admin: cualquiera. Cajero (migración 47): solo las suyas de un turno abierto (ajena → 42501 "Solo podés anular las ventas que registraste vos…"; turno cerrado o venta pasada → 42501 "Solo el administrador anula ventas de un turno cerrado"; cobrada por el depósito de una factura A → 42501 "Esta venta ya se cobró con el depósito de una factura A: la anula el administrador", migración 68; en una factura A, depositada o no → 42501 "Esta venta está en una factura A: la anula el administrador", migración 69); si estaba facturada, la NC queda pendiente (`nc_cae` NULL) y la emite un facturador desde la app `Facturacion/` |
| `resumen_ventas_de_turno(p_turno_id bigint) → setof (realizadas_cantidad, realizadas_total, anuladas_cantidad, anuladas_total)` | todos | 1 fila: ventas sin anular y anuladas del turno entero (`precio` = lo cobrado). Cajero: turno abierto (mismas validaciones que `registrar_venta`); admin: cualquier turno (inexistente → 22023). Lo muestran `ResumenVentasTurno` (`caja/componentes`) en el historial de la caja y en las ventas de cada turno del admin, sin depender de los filtros |
| `certificados_servicios_de_turno(p_turno_id bigint) → setof (agrupacion, id, nombre, categoria_nombre, condicional, precio, cantidad, anuladas, efectivo_cantidad, qr_cantidad, transferencia_cantidad, efectivo_total, qr_total, transferencia_total, transferencia_pendiente_cantidad, transferencia_pendiente_total)` | todos | Migración 53 (por medio desde la 64; pendientes aparte desde la 67: `transferencia_*` = cobradas, `transferencia_pendiente_*` = de empresas sin cobrar; en las filas de certificado, 0 y NULL). `agrupacion` = `certificado` (hojas entregadas en el turno: `cantidad` sin anular, `anuladas` aparte; una venta sin stock no cuenta) · `servicio` (activos de categorías activas y los vendidos en el turno; `precio` actual; `efectivo_cantidad`/`qr_cantidad`/`transferencia_cantidad` = ventas sin anular de un solo medio, las mixtas no cuentan); certificados primero. `*_total` solo admin (NULL para el cajero). Acceso como `resumen_ventas_de_turno`. La muestra `DialogoCertificadosServicios` (`caja/componentes`) |
| `efectivo_en_caja_de_turno(p_turno_id bigint) → numeric` | todos | Efectivo del cajón (`_efectivo_en_caja`: inicial + ventas en efectivo − gastos en efectivo, sin anulados) de un turno **abierto** (mismas validaciones que `registrar_venta`). Migración 47 |
| `efectivo_inicial_de_turno(p_turno_id bigint) → numeric` | todos | Efectivo con el que se abrió un turno **abierto** (mismas validaciones que `registrar_venta`). Migración 56 |
| `registrar_gasto(p_categoria_id bigint, p_monto numeric, p_fuente fuente_fondos, p_nota text, p_turno_id bigint = null) → gastos` | todos | Nota obligatoria. Cajero: `p_turno_id` obligatorio (turno abierto, mismas validaciones que `registrar_venta`) + categoría habilitada; paga con ese cajón. Admin: con `p_turno_id` paga con el cajón de esa caja; sin él, caja de cambio y sin turno |
| `anular_gasto(p_gasto_id bigint, p_motivo text) → gastos` | admin | No aplica a gastos de compra de certificados |
| `corregir_gasto(p_gasto_id bigint, p_categoria_id bigint, p_monto numeric, p_fuente fuente_fondos, p_nota text, p_motivo text) → gastos` | admin | Devuelve el corregido (misma fecha, turno, caja y usuario que el original, `corrige_a`); el original queda anulado con el motivo y `reemplazado_por`. Rechaza anulados y gastos de compras |
| `eliminar_categoria_gasto(p_categoria_id bigint) → categorias_gasto` | admin | Subcategoría sin gastos, o rubro sin gastos (con sus subcategorías). Con gastos → P0001 "…desactivala/desactivalo en vez de eliminarla/o"; la del sistema → 42501. Es el único DELETE de `categorias_gasto` |
| `registrar_compra_certificado(p_certificado_id bigint, p_unidades int, p_costo_unidad numeric, p_fuente fuente_fondos, p_proveedor text = null) → compras_certificado` | admin | Para la UI: hojas = `unidades × hojas_por_unidad`, costo/hoja = `costo_unidad / hojas_por_unidad` |
| `corregir_compra_certificado(p_compra_id bigint, p_unidades int, p_costo_unidad numeric, p_fuente fuente_fondos, p_proveedor text, p_motivo text) → compras_certificado` | admin | Devuelve la compra corregida. Rechaza si no es el último movimiento del certificado o ya fue corregida |
| `ajustar_stock_certificado(p_certificado_id bigint, p_hojas int, p_nota text) → movimientos_certificado` | admin | `p_hojas` con signo, ≠ 0 |
| `movimiento_efectivo(p_tipo tipo_mov_efectivo, p_monto numeric, p_nota text) → movimientos_efectivo` | admin | Solo `fondo_inicial`, `ingreso`, `retiro`; monto positivo |
| `movimiento_fondos(p_cuenta cuenta_fondos, p_tipo tipo_mov_fondos, p_monto numeric, p_nota text, p_socio_id bigint = null) → v_movimientos_fondos` | admin | Manual en cualquier cuenta de un fondo (`p_socio_id` NULL = el general; migración 74). En el general, `efectivo` deriva en `movimiento_efectivo`. Monto > 0 (`_validar_monto`; el retiro resta), nota obligatoria ≤ 500. Un retiro no deja la cuenta del fondo en negativo (P0001). Devuelve la fila del libro |
| `traspaso_fondos(p_cuenta cuenta_fondos, p_monto numeric, p_nota text, p_desde_socio_id bigint = null, p_hacia_socio_id bigint = null) → traspasos_fondos` | admin | Migración 74. Entre un socio y el fondo general, en efectivo o transferencia: exactamente uno de los dos socios (si no, 22023 "Un traspaso es entre un socio y el fondo general: elegí el socio"). El origen no queda en negativo (P0001 con el saldo). Deja una fila en cada fondo (origen `traspaso`: "Pasado a X" / "Recibido de X", "Pasado al fondo general" / "Recibido del fondo general") |
| `resumen_gastos_socios(p_desde date = null, p_hasta date = null) → setof (socio_id, socio_nombre, cantidad, total, total_efectivo, total_transferencia)` | admin | Migración 74. Gastos sin anular por fondo: el socio del turno; sin turno o de turnos anteriores, "Fondo general" (siempre la primera fila). Socios desactivados solo si tienen gastos |
| `fijar_servicios_impuesto(p_impuesto_id bigint, p_todos boolean, p_servicio_ids bigint[]) → impuestos` | admin | `p_todos = true`: todos los servicios (también los futuros; la lista queda vacía). Si no, reemplaza la lista de una vez (`'{}'` = ninguno) |
| `resumen_impuestos(p_desde date = null, p_hasta date = null, p_turno_id bigint = null) → setof (agrupacion, id, nombre, cantidad_ventas, total, total_efectivo, total_qr, total_transferencia)` | admin | Sin anuladas; día de negocio de la venta y/o turno. `agrupacion` = `total` (siempre 1 fila, en 0 si no hay nada) · `impuesto` (nombre actual), de mayor a menor total |
| `estadisticas_vehiculos(p_desde date, p_hasta date) → setof (ventas_cantidad, ventas_total, ticket_promedio, ventas_sin_patente, vehiculos, vehiculos_nuevos, vehiculos_que_vuelven, vehiculos_repetidos, anuladas_cantidad, anuladas_total)` | admin | 1 fila. Ambas fechas obligatorias (22023). Vehículos = patentes distintas; repetidos sin contar vueltas de condicional |
| `estadisticas_categorias(p_desde date, p_hasta date) → setof (categoria_id, nombre, ventas, vehiculos, total)` | admin | Por categoría (nombre actual), de más a menos vehículos. Sin anuladas |
| `estadisticas_condicionales(p_desde date, p_hasta date) → setof (condicionales, al_50, volvieron_en_plazo, volvieron_fuera_plazo, cobradas_de_nuevo, vigentes_sin_volver, vencidas_sin_volver)` | admin | 1 fila: condicionales sin anular vendidas en el rango y qué pasó con cada una |
| `estadisticas_horarios(p_desde date, p_hasta date) → setof (agrupacion, valor, cantidad, total)` | admin | `dia` (1 = lunes … 7, siempre los 7) y `hora` (de la primera a la última con ventas, sin huecos). Sin anuladas ni ventas con fecha pasada |
| `comparacion_anual(p_anio integer) → setof (mes, ventas, total, vehiculos, ventas_anterior, total_anterior, vehiculos_anterior)` | admin | 12 filas. Año entre 2000 y 2100 (22023). Sin anuladas |
| `ventas_por_dia(p_desde date, p_hasta date) → setof (fecha, cantidad, total)` | admin | Ambas fechas obligatorias, máx. 366 días. Un día por fila (0 sin ventas) hasta `least(p_hasta, hoy)`: los días que no llegaron no vienen. Sin anuladas; día de negocio |
| `resumen_dashboard(p_desde date = null, p_hasta date = null, p_turno_id bigint = null) → setof (agrupacion, id, nombre, cantidad, total, total_descontado)` | admin | Sin anuladas. `agrupacion` = `total` (siempre 1 fila) · `servicio` · `categoria` (nombres actuales) · `descuento`; cada grupo de más a menos ventas |
| `resumen_gastos(p_desde date = null, p_hasta date = null, p_turno_id bigint = null) → setof (agrupacion, id, nombre, cantidad, total)` | admin | Sin anulados. `total`, `compra_certificados` y `otros_gastos` (1 fila cada uno, en 0 si no hay) · `rubro` · `subcategoria` ("Rubro › Sub"), de mayor a menor. Las compras, por su gasto automático (nunca tienen turno) |
| `resumen_turnos(p_desde date = null, p_hasta date = null) → setof (cantidad_turnos, turnos_abiertos, ventas_cantidad, ventas_efectivo, ventas_qr, ventas_transferencia, ventas_transferencia_pendiente, ventas_total, gastos_total, neto)` | admin | `ventas_transferencia` = lo cobrado; `ventas_transferencia_pendiente` = lo que falta cobrar; `ventas_total` = todo lo vendido (incluye lo pendiente); `neto` = cobrado − gastos (migración 67). 1 fila: turnos con apertura (día de negocio, `v_turnos.fecha_apertura`) en el rango, totales en vivo sin anulados |
| `resumen_fondos(p_desde date = null, p_hasta date = null) → setof (socio_id, socio_nombre, socio_activo, cuenta, saldo, ingresos, egresos, neto, cantidad_movimientos)` | admin | Una fila por **fondo** (el general primero, `socio_id` NULL y "Fondo general"; después cada socio, los activos antes) y cuenta (efectivo, transferencia; nunca "mixto") — migración 74. `saldo` de todos los tiempos; el resto, filas del libro con `fecha_local` en el rango; `neto` = suma del libro en el rango. Para el general: `where socio_id is null` |
| `resumen_ventas_mixtas(p_desde date = null, p_hasta date = null) → setof (cantidad_ventas, total, total_efectivo, total_qr, incluido_en_cuentas)` | admin | 1 fila. Ventas mixtas no anuladas por día de venta. **Informativo**: ya incluido en las cuentas (`incluido_en_cuentas = true`), no sumar |
| `marcar_alertas_leidas(p_ids bigint[] = null) → int` | admin | `null` = todas; devuelve cuántas marcó |
| `certificado_para_servicio(p_servicio_id bigint) → bigint` | todos | Para mostrar en Ventas qué hoja se usará (el certificado de siempre) |
| `certificado_condicional_para_servicio(p_servicio_id bigint) → bigint` | todos | El certificado condicional del servicio (null si no tiene): la caja ofrece "Condicional" solo si existe |
| `fijar_destinos_certificado(p_certificado_id bigint, p_todos boolean, p_categoria_ids bigint[], p_servicio_ids bigint[]) → void` | admin | Reemplaza de una vez dónde se usa: `p_todos = true` (listas vacías) o las categorías enteras y los servicios sueltos (`'{}'` = ninguno). Si el certificado está activo y un destino ya es de otro activo: P0001 con nombres |
| `cajas_para_turno() → setof (id, nombre, ocupada, turno_id, abierto_en)` | admin | Cajas activas: libre u ocupada (con su turno abierto y desde cuándo) |
| `turnos_abiertos() → setof (id, caja_id, caja_nombre, abierto_en)` | todos | Turnos abiertos sin dinero, por nombre de caja. La usa `v_turnos_abiertos` (el cliente lee la vista) |
| `turno_abierto(p_turno_id bigint) → boolean` | todos | Solo sí/no (false si no existe, está cerrado o es NULL). La usan las políticas de `ventas`, `venta_pagos` y `gastos` |
| `nombre_usuario(p_usuario_id uuid) → text` | todos | Nombre completo para mostrar quién hizo un movimiento: el admin, de cualquiera; los demás, el propio o el de quien vendió/gastó en un turno abierto (si no, NULL). La usa `v_movimientos_caja` |
| `_facturacion_*` (26 RPC: `_facturacion_exigir_admin`, `_auditar` (migración 61), `_facturacion_usuario`, `_config`, `_guardar_config`, `_cambiar_ambiente`, `_vendedores`, `_ventas`, `_total_seleccion`, `_clientes`, `_guardar_cliente`, `_preparar`, `_preparar_nc`, `_preparar_prueba`, `_tomar`, `_registrar_numero`, `_autorizar`, `_rechazar`, `_sin_respuesta`, `_descartar_numero`, `_emisiones`, `_emision`, `_tutorial_leer`, `_tutorial_guardar`, `_estado_base`, `_empresas` (migración 73)) | **solo el rol `facturacion_app`** (app `Facturacion/`, conexión directa a Postgres; migración 62: la service_role ya no) | Migraciones 60, 61 y 62 (configurar, certificados y clave: solo admin); la 72 suma a `_facturacion_ventas` la empresa de la venta y su cliente de facturación; la 73, el filtro `p_empresa_id`, la factura A de la venta y `_facturacion_empresas` (estado de cada empresa y sus facturas A). Firmas exactas, qué devuelve cada una y el protocolo de emisión (preparar → tomar → registrar número → autorizar / rechazar / sin respuesta; reconciliar las `a_confirmar` con `descartar_numero` o `autorizar`) en el comentario inicial de `supabase/migrations/20261209000060_facturacion_ventas.sql` (y los cambios, en los de la 61 y la 62; un número no se descarta hasta 5 minutos después de registrado). **Reciben `p_usuario_id`** (perfil activo y habilitado para facturar —admin o `perfiles.puede_facturar`—, si no 42501; lo verifica `_facturacion_usuario`, que devuelve `id, email, nombre_completo, rol, activo, puede_facturar`): `_usuario`, `_exigir_admin`, `_auditar`, `_guardar_config`, `_cambiar_ambiente`, `_guardar_cliente`, `_preparar`, `_preparar_nc`, `_preparar_prueba`, `_tomar`, `_tutorial_leer`, `_tutorial_guardar`. **Sin `p_usuario_id`** (el servidor ya validó al usuario antes): `_config`, `_vendedores`, `_ventas`, `_total_seleccion`, `_clientes`, `_emision`, `_emisiones`, `_registrar_numero`, `_autorizar`, `_rechazar`, `_sin_respuesta`, `_descartar_numero`, `_estado_base`, `_empresas`. `_facturacion_clientes`/`_facturacion_emisiones` coinciden con el nombre del tipo array de sus tablas: llamarlas con argumentos con nombre (como `supabase.rpc`) |
| `stock_certificados_valorizado() → setof (… columnas de v_stock_certificados, costo_promedio, valor_stock, …, costo_unidad)` | admin | Stock con valuación; `costo_unidad` al final (migración 44, NULL si no se cargó) |
| `resumen_diario(p_desde date = null, p_hasta date = null) → setof (fecha, cantidad_ventas, total_ventas, total_efectivo, total_qr, total_transferencia, total_transferencia_pendiente, total_gastos, flujo_neto, costo_certificados, margen_bruto, ventas_sin_stock)` | admin | Reporte por día (hora AR), sin anulados; rango opcional. `total_transferencia` = cobrada (hoy, aunque se haya depositado después), `total_transferencia_pendiente` aparte, `total_ventas` = todo lo vendido, `flujo_neto` = total − pendiente − gastos (migración 67) |
| `archivos_facturas_a_sin_uso() → setof (path text, subido_en timestamptz)` | admin | Migración 67. Objetos del bucket `facturas-a` con más de 1 día que no son el archivo ni el comprobante de ninguna factura, del más viejo, hasta 1000. La pantalla de Facturas A los borra por la API de Storage. Nunca devuelve uno en uso |
| `crear_empresa(p_razon_social text, p_cuit text) → setof (id, razon_social, cuit)` | todos | Migración 70. Empresa nueva desde la caja ("Nueva empresa", Alt+N en el buscador de la transferencia). Razón social obligatoria ≤ 200 (normalizada), CUIT válido (se guarda en dígitos); 22023 si falta o es inválido. Repetida: P0001 "Ya existe la empresa X con ese CUIT: buscala por el CUIT" / "Ya existe una empresa con la razón social X (CUIT Y)…"; desactivada → P0001 "…pedile al administrador que la active"; dos a la vez → P0001 "Otra persona acaba de cargar esa empresa…". Guarda `creada_por` |
| `buscar_empresas(p_texto text) → setof (id, razon_social, cuit)` | todos | Migración 65. Empresas **activas** cuya razón social (sin acentos ni mayúsculas) contiene el texto o cuyo CUIT contiene sus dígitos; < 2 caracteres → 22023 "Escribí al menos 2 letras o números de la razón social o el CUIT"; por razón social, hasta 20. El CUIT se muestra a propósito (público; el cajero lo usa para elegir) |
| `empresa_de_patente(p_patente text) → setof (id, razon_social, cuit)` | todos | La empresa (activa) de la última transferencia de empresa sin anular de esa patente (normalizada; vacía → 22023 "Ingresá la patente del vehículo"); 0 o 1 fila. Excepción a "el cajero no ve los turnos cerrados" (como `ventas_anteriores_de_patente`): mira ventas de cualquier turno pero solo devuelve id, razón social y CUIT |
| `crear_factura_a(p_empresa_id bigint, p_venta_ids bigint[], p_fecha date, p_numero text = null, p_nota text = null, p_archivo_path text = null) → facturas_a` | admin | Ventas por transferencia de esa empresa (repetidas se ignoran). Errores: lista vacía 22023 "Elegí al menos una venta para la factura"; inexistente 22023 "Hay una venta que no existe en la lista"; de otra empresa o no transferencia 22023 "La venta #N no es una transferencia de X"; en otra factura P0001 "La venta #N ya está en otra factura"; anulada P0001 "La venta #N está anulada: no se puede facturar"; fecha NULL 22023 "Ingresá la fecha de la factura", fuera de rango 22023 "La fecha de la factura tiene que estar entre el 01/01/2000 y hoy"; archivo que no está en el bucket 22023 "El archivo no está subido: volvé a subirlo"; fuera de `empresa/<empresa_id>/` (o con `..`) 22023 "El archivo no es de la carpeta de esta empresa: subilo de nuevo desde la factura"; de otra factura 22023 "Ese archivo ya está en otra factura: subí uno nuevo"; el mismo como factura y comprobante (en `adjuntar_archivo_factura_a`, `marcar_factura_a_depositada` y `adjuntar_comprobante_factura_a`) 22023 "La factura y el comprobante del depósito tienen que ser archivos distintos" (migración 67); número ≤ 50, nota ≤ 500; número con caracteres de control o invisibles 22023 "El número de la factura tiene caracteres que no se pueden guardar: escribilo de nuevo sin pegarlo", nota con control (salvo saltos de línea) o invisibles 22023 "La nota tiene caracteres que no se pueden guardar (solo se admiten saltos de línea)" (también en `actualizar_factura_a` y, como "La nota del depósito …", en `marcar_factura_a_depositada`; migración 69, siempre después del control de admin) |
| `fijar_ventas_factura_a(p_factura_id bigint, p_venta_ids bigint[]) → facturas_a` | admin | Reemplaza el conjunto de ventas (mismas reglas; una anulada que ya estaba puede quedar). Inexistente 22023 "La factura no existe"; depositada P0001 "La factura ya está depositada: no se pueden cambiar sus ventas ni quitarla" |
| `actualizar_factura_a(p_factura_id bigint, p_fecha date, p_numero text = null, p_nota text = null) → facturas_a` | admin | Fecha, número y nota (vacíos = NULL). También en una depositada |
| `adjuntar_archivo_factura_a(p_factura_id bigint, p_archivo_path text) → facturas_a` | admin | Fija o reemplaza el archivo (NULL lo quita; borrar el objeto viejo lo hace la UI por Storage) |
| `marcar_factura_a_depositada(p_factura_id bigint, p_comprobante_path text = null, p_nota text = null) → facturas_a` | admin | Cobra las ventas pendientes sin anular (`cobrada_en`, `cobrada_por`, `cobro_factura_a_id`) → una fila `deposito` en Fondos › Transferencia. Ya depositada P0001 "La factura ya estaba marcada como depositada"; sin ventas sin anular P0001 "La factura no tiene ventas sin anular: no hay nada que depositar" |
| `adjuntar_comprobante_factura_a(p_factura_id bigint, p_comprobante_path text) → facturas_a` | admin | Comprobante del depósito (NULL lo quita). Sin depositar P0001 "El comprobante es del depósito: primero marcá la factura como depositada" |
| `eliminar_factura_a(p_factura_id bigint) → facturas_a` | admin | Solo sin depositar; libera las ventas y devuelve la fila borrada (la UI borra sus archivos de Storage) |
| `resumen_empresas() → setof (empresa_id, razon_social, cuit, activa, pendientes_cantidad, pendientes_total, cobradas_cantidad, cobradas_total, sin_factura_cantidad, vencidas_cantidad, ultima_venta)` | admin | Todas las empresas; sin anuladas; primero las que deben, de mayor a menor deuda |
| `ventas_empresa_vencidas() → setof (venta_id, creado_en, fecha, dias, empresa_id, empresa_razon_social, patente, servicio_nombre, precio, factura_a_id)` | admin | Transferencias de empresa pendientes sin anular con 7 o más días desde la venta, de la más vieja |
| `cantidad_ventas_empresa_vencidas() → integer` | admin | El contador de la alerta de 7 días |
| `transferencias_de_turno(p_turno_id bigint) → setof (cliente, empresa_id, empresa_razon_social, cobradas_cantidad, cobradas_total, pendientes_cantidad, pendientes_total)` | todos | Transferencias sin anular del turno por cliente (consumidor final; cada empresa). Acceso como `resumen_ventas_de_turno` (`volatile`); los `*_total` solo admin (NULL para el cajero) |
| `ventas_transferencia_de_turno(p_turno_id bigint) → setof (id bigint, creado_en timestamptz, patente text, servicio_nombre text, precio numeric, cliente cliente_transferencia, empresa_id bigint, empresa_razon_social text, cobrada_en timestamptz, cobrada_por uuid, cobrada_por_nombre text, pendiente boolean, usuario_id uuid, usuario_nombre text, anulada boolean, anulada_en timestamptz, factura_a_id bigint, factura_numero text, factura_depositada boolean)` | admin | Migración 68. Cada venta por transferencia del turno (abierto o cerrado; también las anuladas), por `creado_en` e id: quién la registró (`usuario_*`), quién la cobró y cuándo (`cobrada_*`; `pendiente` = sin cobrar) y su factura A (`factura_depositada` NULL sin factura). NULL → 22023 "Elegí el turno"; inexistente → 22023 "El turno elegido no existe". `stable`, sin bloqueos |
| `detalle_movimiento_fondos(p_clave text) → jsonb` | admin | Una fila del libro de Fondos con lo que la explica: `{clave, cuenta, origen, tipo, sentido, fecha, descripcion, nota, monto, usuario_nombre, turno: {id, caja_id, caja_nombre, abierto_en, cerrado_en, total_qr} \| null, factura: {id, empresa_id, empresa_razon_social, empresa_cuit, numero, fecha, nota, archivo_path, depositada_en, depositada_por_nombre, comprobante_path, deposito_nota} \| null, ventas: [{id, creado_en, patente, servicio_nombre, categoria_nombre, certificado_nombre, condicional, precio, monto, medio, anulada, anulada_en, caja_nombre, usuario_nombre, cliente_transferencia, empresa_razon_social, cobrada_en, cobrada_en_este_deposito}]}` (cierre QR: las ventas QR que estaban al cerrar —sin anular o con `anulada_tras_cierre`—; depósito: las ventas de la factura; venta: esa venta; si no, `[]`; `monto` = la parte de la venta en el medio de la fila: QR, efectivo —una mixta, solo su efectivo— o transferencia; migración 67). Vacía 22023 "Elegí el movimiento"; inexistente 22023 "El movimiento no existe" |
| `facturacion_en_homologacion() → boolean` | todos | Migración 62. `true` si la facturación (`facturacion_configuracion.ambiente`) está en homologación: las facturas que muestran las ventas son de prueba. `stable`, sin bloqueos. Ojo: al volver de producción a homologación, las facturas reales emitidas en producción siguen en las ventas |
| `nombre_empresa(p_empresa_id bigint) → text` | todos | Migración 66. Razón social de la empresa: el admin, de cualquiera; los demás, solo si la empresa está en una venta de un turno abierto (si no, NULL; también NULL si no existe). `stable`, sin bloqueos. La usan `NombreEmpresa` y `v_movimientos_caja` |
| `rol_actual() → rol_usuario`, `es_admin() → boolean` | todos | `null`/`false` si el usuario está desactivado |
| `fecha_local(ts timestamptz) → date`, `cuit_valido(p_cuit text) → boolean` | todos | Auxiliares sin datos: día de negocio y validación del CUIT |

Enums: `medio_pago` = efectivo | qr | transferencia (sin tarjeta desde la 54; `qr` = la transferencia de antes y `transferencia` = bancaria desde la 64) ·
`cliente_transferencia` = consumidor_final | empresa · `fuente_fondos` = efectivo | transferencia ·
`unidad_compra` = caja | libreta | unidad ·
`tipo_descuento` = porcentaje | monto_fijo · `cuenta_fondos` = efectivo | transferencia ·
`tipo_mov_fondos` = fondo_inicial | ingreso | retiro · `tipo_impuesto` = porcentaje | monto_fijo ·
`rol_usuario` = admin | cajero · `tipo_alerta` = venta_sin_stock | stock_bajo ·
`tipo_mov_certificado` = compra | venta | ajuste | anulacion_compra | revaluacion ·
`tipo_mov_efectivo` = fondo_inicial | ingreso | retiro | venta | anulacion_venta | gasto | anulacion_gasto |
apertura_turno | cierre_turno | faltante_cierre | sobrante_cierre (migración 58).

Edge Function `admin-usuarios` (POST, `Authorization: Bearer <jwt del admin>`), responde
`{ usuario }` o `{ error }`:
`{accion:"crear", nombre, apellido, email, password, rol, puede_facturar?}` · `{accion:"actualizar", id, nombre?, apellido?, rol?, puede_facturar?}` ·
`{accion:"activar", id, activo}` · `{accion:"cambiar_password", id, password}` (mín. 8 caracteres).
El admin no puede desactivarse ni quitarse el rol a sí mismo. `usuario` = `{id, nombre, apellido, nombre_completo, email,
rol, activo, puede_facturar}`. `puede_facturar` (boolean, migración 62; si no es boolean, 400 "Indicá si el usuario
puede facturar"): habilita al usuario en la app `Facturacion/` (los admin facturan siempre); al crear, por defecto
false (si no se puede guardar, el alta se deshace).

La Edge Function `arca` se quitó (migración 59): la facturación la hace la app `Facturacion/` con el rol
`facturacion_app` (migración 62) y las RPC `_facturacion_*` (ver `Facturacion/PROMPT.md`).

## 6. Vistas

| Vista | Uso |
|---|---|
| `v_movimientos_caja` | Ventas + gastos juntos, con quién hizo cada uno (`usuario_id`, `usuario_nombre` —también para el cajero cuando lo hizo un compañero, vía `nombre_usuario`—). `tipo` = venta/gasto; **gastos con `monto` negativo** (fila roja); `anulada` para tacharlas (excluirlas de totales). `medio` = `'mixto'` en un pago mixto y `pagos` = detalle `[{medio, monto}]` (NULL en gastos); `descuento_nombre`, `monto_descuento`, `precio_lista` (NULL en gastos; `monto` es lo cobrado); al final `reemplazado_por`, `corrige_a` (correcciones de gastos, migración 43) y `cliente_transferencia`, `empresa_id`, `cobrada_en` (migración 64; NULL en gastos y en ventas que no son transferencia) y `empresa_razon_social` (migración 66, vía `nombre_empresa` para quien no es admin). Filtrar por `turno_id`, `caja_id`, `fecha_local`, etc. |
| `v_turnos` | **Solo admin** (RLS de `turnos`; al cajero, 0 filas). Turnos con caja (sin cajero: el turno es de la caja), `abierto_por`/`abierto_por_nombre` (admin que lo abrió), `atendido_por` (text[]: quienes vendieron o gastaron, más el cajero asignado de los turnos anteriores a la 33), `abierto`, foto del cierre `total_efectivo`, `total_qr`, `total_transferencia`, totales en vivo por medio `ventas_efectivo`, `ventas_qr`, `ventas_transferencia` (solo lo cobrado, migración 67) y `ventas_transferencia_pendiente`, `ventas_total` (todo lo vendido), `neto` (= `ventas_total` − pendiente − gastos) (desde `venta_pagos`: una venta mixta suma en cada medio su parte), gastos y neto, y efectivo del cajón (`efectivo_inicial`, `gastos_efectivo`, `efectivo_en_caja` —en vivo si está abierto, foto del cierre si no—, `efectivo_cierre`); `fecha_apertura` = día de negocio de la apertura (filtro del historial); al final el conteo del cierre `efectivo_esperado`, `efectivo_contado`, `diferencia_cierre` (migración 57; NULL el conteo en cierres anteriores), `cerrado_por`, `cerrado_por_nombre` (migración 64) y `total_transferencia_pendiente` (foto del cierre, migración 67; `total_transferencia` = cobrada al cerrar) y `qr_contado`, `diferencia_qr` (QR/Móvil anotado al cerrar, migración 71; NULL en cierres anteriores) |
| `v_turnos_abiertos` | `id`, `caja_id`, `caja_nombre`, `abierto_en` de los turnos abiertos, **sin dinero**: para que el usuario elija la caja donde trabaja. Envuelve `turnos_abiertos()` (security definer) porque el cajero no lee `turnos`; sin relación embebible con `cajas` |
| `v_stock_certificados` | Stock en hojas, `semaforo` (ok/bajo/sin_stock), `todos_servicios`, `categoria_ids`, `servicio_ids`, `aplica_a` (texto) y al final `condicional`, `dias_vuelta`. **Sin costos** (el admin usa `stock_certificados_valorizado()`) |
| `v_compras_certificado` | Compras con certificado, usuario, estado de anulación y `editable` (regla de §4). Solo admin (RLS) |
| `v_gastos_por_categoria` | Totales por fecha, rubro, subcategoría y fuente |
| `v_movimientos_efectivo` | Libro de la caja de cambio con quién hizo cada movimiento (`usuario_nombre`). Solo admin (RLS de `movimientos_efectivo`) |
| `v_movimientos_fondos` | **Solo admin** (`es_admin()` en la vista). Libro de Fondos de las dos cuentas (efectivo y transferencia): `cuenta`, `clave` (única), `fecha`, `fecha_local`, `origen` (venta, venta_anulada, gasto, gasto_anulado, compra, compra_anulada, manual, apertura_turno, cierre_turno —en transferencia, el QR del turno—, faltante_cierre, sobrante_cierre, deposito), `tipo` (detalle: el tipo manual o el de `movimientos_efectivo`), `sentido` (ingreso/egreso), `descripcion`, `nota`, `monto` con signo, `usuario_id`/`usuario_nombre`, `venta_id`, `gasto_id`, `compra_id`, `movimiento_id`, `turno_id`, `caja_id`/`caja_nombre`, `pago_mixto`, `venta_pasada`, `factura_a_id`, `empresa_id`. Efectivo = `movimientos_efectivo` fila por fila; transferencia = QR por cierre de turno, transferencias por venta o por depósito (ver §4 Fondos). Paginar por `(fecha desc, clave desc)` |
| `v_ventas_mixtas` | **Solo admin**. Ventas con pago mixto (con turno): fecha, caja, servicio, patente, quién vendió, `precio`, `pago_efectivo`, `pago_qr`, `pagos` jsonb, anulación. Informativa (ya está en las cuentas). Paginar por `id desc` |
| `v_ventas_empresas` | **Solo admin**. Transferencias de empresas: id, creado_en, fecha_local, empresa_id, empresa_razon_social, empresa_cuit, patente, servicio_id, servicio_nombre, categoria_nombre, certificado_nombre, condicional, precio, turno_id, caja_id, caja_nombre, usuario_id, usuario_nombre, anulada, anulada_en, cobrada_en, cobrada_por, cobrada_por_nombre, `pendiente`, `cobrada_al_vender`, factura_a_id, factura_numero, cobro_factura_a_id, `dias_sin_cobrar`, `vencida` (pendiente con ≥ 7 días). Paginar por `id desc` |
| `v_facturas_a` | **Solo admin**. Facturas A: id, empresa_id, empresa_razon_social, empresa_cuit, numero, fecha, nota, archivo_path, creada_por(_nombre), creada_en, depositada_en, depositada_por(_nombre), comprobante_path, deposito_nota, `depositada`, `cantidad_ventas` y `cantidad_anuladas`, `total` / `cobrado` / `pendiente` (sin anuladas), `cantidad_pendientes`, `estado` ('pendiente' \| 'pagada' \| 'sin_ventas', migración 69) |
| `venta_pagos` (tabla) | Cobro de cada venta por medio (misma RLS que `ventas`). Para mostrar el detalle de un pago mixto |

Saldo de efectivo: `select saldo from caja_efectivo` (**solo admin**, migración 26); los saldos de todas
las cuentas de Fondos, con `resumen_fondos()`.
Tiempo real: Realtime `postgres_changes` sobre `public.alertas` (RLS: solo admin) y, desde la migración
35, `ventas`, `venta_pagos`, `gastos` y `turnos` (`comprobantes` hasta la 59). Realtime aplica la RLS del suscriptor y
envía solo las columnas con SELECT: una tabla nueva en la publicación hereda exactamente lo que el
usuario puede leer por REST (revisar grants por columna antes de publicarla).

## 7. Cambiar la base de datos

- **Nunca editar una migración ya commiteada**: crear una nueva (`npx supabase migration new <nombre>`).
- Las migraciones 13 y 16 revocan los privilegios por defecto: **toda tabla, vista o función nueva
  necesita `grant` explícito** a `authenticated`, RLS habilitada (las vistas con
  `security_invoker = true`). `08_seguridad.sql` falla si una tabla queda sin RLS o una vista sin invoker;
  `12_privilegios_funciones.sql` falla si `anon` puede ejecutar alguna función o `authenticated` una
  interna (`_*`) o de trigger.
- **service_role no tiene SELECT/INSERT/UPDATE/DELETE por defecto** (migración 28, igual que los proyectos
  nuevos de Supabase en la nube; el local se los daba y ocultaba el error). Si una Edge Function lee o
  escribe una tabla con service_role, la migración le da el `grant` exacto (por columna si se puede).
  `08_seguridad.sql` controla la lista. Los tests nunca usan service_role por REST para preparar datos:
  usan `npx supabase db query` contra la BD local.
- **Todo `UPDATE`/`DELETE` lleva `WHERE`**, aun sobre una tabla de fila única (`where id`): las sesiones de
  la API cargan `pg-safeupdate` y rechazan el resto ("UPDATE requires a WHERE clause"). pgTAP no lo detecta
  (no pasa por PostgREST); lo detectan los tests de Edge Functions.
- **EXECUTE de service_role**: en la nube tampoco lo tiene por defecto sobre las funciones (verificado
  2026-11-29: solo las que se lo dan explícito, como las `_facturacion_*`); el local sí se lo da y oculta el error.
  Toda RPC que una Edge Function llame con service_role necesita su `grant execute ... to service_role`
  en la migración.
- **Rol `facturacion_app`** (migración 62): la app `Facturacion/` se conecta directo a Postgres con este rol
  (no con la service_role). Solo `usage` en `public` y `execute` sobre las 26 `_facturacion_*` del contrato
  (todas `security definer`: corren como su dueño); nada sobre tablas, sin BYPASSRLS ni herencia.
  `08_seguridad.sql` y `12_privilegios_funciones.sql` lo controlan: una RPC nueva para la app necesita
  `grant execute ... to facturacion_app` y sumarse a esas listas. La migración lo crea NOLOGIN; la
  contraseña: en la nube `supabase/produccion/61_rol_facturacion.sql` (cadena del pooler
  `postgresql://facturacion_app.<project_ref>:<pass>@<pooler>:6543/postgres`), en local `supabase/seed.sql`
  (`postgresql://facturacion_app:facturacion_local@127.0.0.1:54322/postgres`). Los roles son del servidor:
  sobreviven a `db reset` (la migración lo reutiliza). En pgTAP se actúa como la app con
  `grant facturacion_app to postgres with inherit false, set true; set local role facturacion_app;`
  (más `grant usage on schema extensions` para pgTAP), dentro de la transacción del test.
- **Estado de la nube**: en `docs/COMANDOS.md` (Parte E). El SQL Editor no escribe el historial de
  migraciones: `migration list --linked` no dice qué está aplicado, se comprueba comparando los objetos.
- RPC nuevas: `security definer`, `set search_path = ''`, nombres calificados (`public.x`),
  empezar con `perform public._exigir_usuario()` o `_exigir_admin()`.
  Una RPC que llama `_turno_para_trabajar` (o cualquier `for share`/`for update`) **no puede ser
  `stable`**: PostgREST corre las `stable` en una transacción de solo lectura (25006). pgTAP no lo ve
  (no pasa por PostgREST); lo controla `40_certificados_servicios_de_turno.sql`.
- Revisión de seguridad: agente `ciberseguridad` (auditoría completa o de un diff).
- Tests pgTAP: incluir `\ir _helpers.psql`; usar `pg_temp.escenario()` para datos base,
  `pg_temp.como(uid)` para actuar como un usuario y `reset role` para volver a postgres.
  Los tests no dependen del seed. Un UPDATE bloqueado por RLS no lanza error (afecta 0 filas):
  verificar el dato, no la excepción.

## 8. Agentes (`.claude/agents/`)

`db-supabase` (migraciones, RPC, pgTAP), `frontend-react` (UI), `analisis-datos` (RPC de reportes y
análisis con datos locales), `dashboard` (pantallas de dashboard con shadcn Chart), `qa-tester` (escribe y corre
tests, reporta), `revisor-codigo` (revisión antes de commitear), `ciberseguridad` (auditoría de seguridad),
`auditor-contable` (comprueba en la base local que el dinero cierre; solo lectura),
`arca` (backend de la app `Facturacion/`: `@arcasdk/core`, certificados, emisión, notas de crédito),
`facturador-ui` (pantallas de la app `Facturacion/`). Flujo por fase:
agente de implementación → `qa-tester` → `revisor-codigo` → commit con todo en verde.
No se pasa de fase con tests en rojo.

| Fase | Contenido |
|---|---|
| −1 | BD completa, Edge Function, tests pgTAP y de función (**hecha**) |
| 0 | (**hecha**) Scaffold: Vite + React + TS strict, Tailwind, shadcn, router, TanStack Query, cliente Supabase, ESLint + Prettier, Vitest, Playwright, scripts `dev`/`build`/`typecheck`/`lint`/`test`/`test:e2e`; tipos generados (`supabase gen types`); sumar todo a `verificar` |
| 1 | (**hecha**) Auth, layout por rol, guardas de rutas, pantalla de usuarios |
| 2 | (**hecha**) Admin: cajas, categorías de servicio, servicios |
| 3 | (**hecha**) Admin: certificados, compras (con edición/corrección), ajustes, kardex, stock |
| 4 | (**hecha**) Caja: abrir turno, ventas, historial del turno (sin totales), cerrar turno; admin: turnos con totales, anular venta, cerrar turno ajeno |
| 4b | Reemplazada (decisión 2026-12-09): la facturación de la app principal (Edge Function `arca`, `/admin/facturacion`, `/comprobantes/:id`) se quitó (migración 59). La facturación es la app `Facturacion/` (agentes `arca` y `facturador-ui`; orden en `Facturacion/EJECUCION.md`). La app principal solo muestra la columna "Factura" de las ventas. Ver §9 |
| 5 | (**hecha**) Gastos (admin y caja, con categorías) + caja de efectivo (solo admin); nombre y apellido de usuarios; barra superior fija con "Abrir turno" / "Cerrar turno" (2026-11-22); modo oscuro y tema verde de shadcn; turnos abiertos por el admin con efectivo inicial y efectivo del cajón al cerrar |
| 5b | (**hecha**) Caja compartida, pago mixto, descuentos, Fondos, ventas con fecha pasada, ventas en vivo, impuestos, condicionales, patentes, corrección de gastos |
| 6 | Dashboard (**hecho**, migración 37) y estadísticas (**hecho**, migración 51). **Falta** la pantalla de alertas en tiempo real (`/admin/alertas` muestra `EnConstruccion`; la tabla, la RPC y Realtime ya están en la BD) |
| 7 | Panel responsive y PWA (**hecho**). **Falta** pulido de accesibilidad, estados vacíos/errores, rendimiento; E2E completo |

Calidad exigida: TypeScript strict sin `any`, ESLint sin warnings, tests nuevos (unit + E2E del
flujo) en cada fase, ejecutados y en verde. Si un requisito es ambiguo, preguntar antes de inventar.

## 9. Facturación electrónica ARCA (decisión del negocio, 2026-12-09)

La facturación es la app aparte **`Facturacion/`** (Node + Express + HTML/JS, SDK `@arcasdk/core`;
especificación en `Facturacion/PROMPT.md`, orden de trabajo en `Facturacion/EJECUCION.md`). Usa la misma
base con el rol propio `facturacion_app` (migración 62; antes la service_role) y **solo** las RPC internas `_facturacion_*` (migración 60); la integración
anterior (Edge Function `arca`, `comprobantes`, `/admin/facturacion`, `/comprobantes/:id`, simulador) se
quitó en la migración 59.

- **Conexión** (auditoría 2026-12-13, migraciones 62 y 63): el servidor de `Facturacion/` entra a Postgres con el
  rol `facturacion_app` (`FACTURACION_DB_URL`, `pg`; local `postgresql://facturacion_app:facturacion_local@127.0.0.1:54322/postgres`,
  nube por el pooler `facturacion_app.<ref>` con SSL verificado y el certificado de Supabase en
  `FACTURACION_DB_CA`/`supabase-ca.crt`), que solo ejecuta las 26 `_facturacion_*` (consultas cortadas a los 30 s
  por la base, migración 63); la clave publicable, solo para el login. **Sin service_role.** Factura quien
  `_facturacion_usuario` acepta: activo y admin o `perfiles.puede_facturar` (Usuarios → "Puede facturar");
  `FACTURADOR_EMAILS` ya no existe.
- **`.env` y certificados fuera del proyecto** (OneDrive): `%LOCALAPPDATA%\FacturacionVTV\.env` (o
  `FACTURACION_ENV`; `npm run configurar`, `-- --local` para el Supabase local) y
  `%LOCALAPPDATA%\FacturacionVTV\certs` (o `FACTURACION_DIR_CERTS`), con permisos solo del usuario. Un
  `Facturacion/.env` no se lee: la app avisa al arrancar cómo moverlo.
- **Servidor**: 403 a todo `Host` que no sea `localhost|127.0.0.1:<PUERTO>` (DNS rebinding); la CSP lleva
  el `agente_url` de la base desde el arranque y, al guardar otra dirección en Configuración, la página se
  recarga ("Buscar impresoras" con una dirección sin guardar pide guardarla antes); el log en vivo se cierra
  al vencer el token, se revalida cada 60 s y admite hasta 5 pantallas.

- **La app principal no factura**: solo lee de `ventas` `factura_tipo`, `factura_pto_vta`,
  `factura_numero` y `nc_cae` (grant por columna) y los muestra en la columna "Factura" de `TablaVentas`
  ("Factura B 00003-00000012", "NC pendiente", "NC emitida" o "—"; ver "Ventas en las listas").
- **Anular una venta facturada** (en la app principal) la deja con la **nota de crédito pendiente**
  (anulada + `factura_cae` + sin `nc_cae`): el diálogo de anular lo avisa y la NC se emite desde
  `Facturacion/` (A → NC A, B → NC B, por el importe de esa venta).
- **Conectar con ARCA** (decisión 2026-12-10): asistente de 5 pasos de `Facturacion/` (`#/conectar`,
  solo admin; la app arranca ahí mientras falte certificado, emisor o punto de venta): CUIT → generar
  el pedido (CSR) con los pasos en ARCA por ambiente → pegar el certificado → `POST /api/conexion/probar`
  (ingreso + `wsfe`, puntos de venta y datos del emisor del padrón, solo lectura; avisa si el CUIT no
  es Responsable Inscripto) → Factura B de prueba. Lógica en `server/arca/conexion.js` y
  `public/lib/conexion.js`; detalle en `Facturacion/README.md`.
- **Log en vivo** (decisión 2026-12-10): menú "Log" de `Facturacion/` (solo admin) con cada llamada a
  ARCA (lo mandado, lo devuelto o el error), cada pedido a la API y los errores del servidor, en
  homologación y producción. **No se guarda nada** (ni base, ni archivo): el servidor lo transmite a
  las pantallas abiertas (`GET /api/log/vivo`) y el navegador lo junta en memoria de la pestaña; al
  salir, se borra. Secretos tapados antes de salir del servidor.
- **App de escritorio de Windows** (decisión 2026-12-24; `Facturacion/escritorio/`, ver su `LEEME.md`):
  Tauri 2 (Rust, `src-tauri/src/main.rs`) + el `node.exe` y la app que copia `preparar.mjs` a
  `src-tauri/recursos/` (no va a git); `npm run instalador` → NSIS por usuario. La ventana corre
  `server/escritorio.js` y abre la URL que anuncia (`FACTURACION_ESCRITORIO_LISTA <url>`, solo
  localhost); el servidor se cierra si se corta su stdin (ventana cerrada). **Impresión integrada**: el
  agente (`print-agent/servicio.js`) corre en el mismo proceso en el 9100 con la app como único origen
  (opción B, sin cambios en la base). Sin `.env` válido, pantalla de primera configuración
  (`server/escritorio/configurar.*`: prueba la conexión antes de guardar, cabecera `X-Configurar-VTV`,
  Host local). La app de `http://localhost` no tiene acceso a Tauri. `npm start` sigue igual
  (`server/index.js` → `server/iniciar.js`).
- **Empresas y Facturas A** (decisión 2026-12-24, migración 73): pantalla "Empresas" de `Facturacion/`
  (`public/pantallas/empresas.js`, `GET /api/empresas` y `/api/empresas/:id` sobre `_facturacion_empresas`):
  cada empresa con sus ventas sin facturar, lo que falta cobrar y sus facturas A ("Pendiente de depósito",
  "Depositada", "De prueba"). "Facturar sus ventas" abre `#/ventas?empresa=N` (`ctx.parametro`): elige
  todas y propone una sola factura. Al autorizarse, la base la guarda en `facturas_a`; el admin marca el
  depósito en `/admin/facturas-a` como siempre (`TarjetaFacturaA`: "Emitida en ARCA", CAE, sin cambiar
  ventas ni eliminar, solo la nota; nombre con `nombreFacturaA`, `compartido/lib/factura-a.ts`).
- **Siempre en modo oscuro** (decisión 2026-12-23): `color-scheme: dark` y paleta oscura fija en
  `public/estilos.css` (sin modo claro); menú lateral fijo desde 801 px (íconos por `data-ruta`, solo
  CSS). El ticket impreso no usa esa hoja (estilos propios en `ticket.js`, sale en blanco).
- **Pantalla y teclado** (decisión 2026-12-10): en la compu (desde 801 px) la app ocupa justo la
  ventana, **sin scroll de página** (`body.app-completa`): cada pantalla se desplaza por dentro y las
  listas en su propio recuadro (`.ocupa-alto` + `.llena`, encabezado fijo); Ventas con "Facturar"
  siempre a la vista; Configuración y Verificar en pestañas (`?pestana=` en la URL). Teclado
  (`public/lib/teclado.js`, por delegación): ↑/↓, Inicio/Fin, RePág/AvPág en toda tabla (`tbody tr`)
  y lista `[data-navegable] [data-item]`, Espacio marca, Enter hace la acción principal
  (`[data-principal]`); ←/→ en el menú y en `[data-flechas]`; Alt+1…9 a cada pantalla; pestañas
  con `pestanas()`. Test en navegador real: `Facturacion/tests/server/navegador.test.js`.
- **Impresora** (opción B): Configuración → "Buscar impresoras" lista las de Windows desde el agente
  (`GET /impresoras`); todo pedido al agente lleva `X-Agente-VTV: 1`.
- Neto, IVA, clase (A/B) y numeración los decide la BD; nunca dos CAE para una venta. Todo empieza en
  homologación; producción se activa solo desde `Facturacion/`, con doble confirmación.
