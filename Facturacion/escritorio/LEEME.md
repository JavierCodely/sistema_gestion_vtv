# App de escritorio de Windows (Tauri)

La facturación como programa de Windows, con instalador `.exe`: se abre desde el menú Inicio, en su
propia ventana, sin abrir el navegador ni una consola, y **la impresora térmica funciona sin
instalar el agente aparte**.

## Cómo funciona

```
Facturacion VTV.exe (Rust + Tauri, WebView2)
  └─ node.exe (lo trae el instalador) server/escritorio.js
        ├─ la app de siempre en http://localhost:3000 (server/iniciar.js)
        └─ el agente de impresión en http://localhost:9100 (print-agent/servicio.js)
```

- La ventana (`src-tauri/src/main.rs`) muestra primero la pantalla local `ui/` ("Abriendo la
  facturación…"), arranca Node y, cuando el servidor escribe `FACTURACION_ESCRITORIO_LISTA <url>`,
  pasa a esa dirección (solo `http://localhost` o `127.0.0.1`). Si el servidor no arranca o se cae,
  vuelve a `ui/` con el error, las últimas líneas del servidor y **Reintentar**.
- Node queda con la entrada estándar conectada a la ventana: al cerrarla (aun de golpe) el servidor
  se cierra solo y nunca queda ocupando el puerto. Una sola facturación abierta a la vez (la segunda
  trae al frente la primera).
- La app de facturación (`http://localhost`) **no tiene acceso a Tauri**: los comandos
  `estado_servidor` y `reintentar` solo los usa la pantalla local.
- **Impresora**: el agente va integrado. En la app, Configuración → Impresora → **opción B** →
  "Buscar impresoras", elegila e "Imprimir ticket de prueba". Si ya había un agente abierto
  (`print-agent`, el de antes) en el 9100, se usa ese; conviene quitarlo del inicio de Windows
  (`print-agent/instalar-inicio-windows.ps1 -Quitar`). La opción A (navegador) también funciona.
- **Primera vez en una PC** (sin `%LOCALAPPDATA%\FacturacionVTV\.env`, o con uno incompleto): en vez
  de la app aparece "Configurar la facturación" (`server/escritorio/configurar.html`), que pide la
  Project URL y la clave publicable de Supabase, la conexión con el rol `facturacion_app` y, para la
  nube, el certificado SSL de Supabase. **Prueba la conexión antes de guardar**, deja el `.env` (y
  `supabase-ca.crt`) en la carpeta privada con permisos solo del usuario y abre la app. El guardado
  exige la cabecera `X-Configurar-VTV` y el `Host` local: otra página no puede cambiar la conexión.
  Los certificados de ARCA se cargan después, como siempre, en "Conectar con ARCA".

## Armar el instalador

Requisitos en la PC donde se arma (una vez): Node 24, Rust (`winget install Rustlang.Rustup`) y las
Build Tools de Visual Studio con "Desarrollo de escritorio con C++" (MSVC y Windows SDK).

```bash
cd Facturacion/escritorio
npm install
npm run instalador
```

`npm run instalador` corre `preparar.mjs` (copia la app y sus dependencias de producción a
`src-tauri/recursos/app/` y el `node.exe` actual a `src-tauri/recursos/node/`; nunca un `.env`,
certificados ni claves: lo controla al final) y `tauri build`. El instalador queda en
`src-tauri/target/release/bundle/nsis/Facturacion VTV_1.0.0_x64-setup.exe`.

- Se instala **para el usuario** (sin permisos de administrador) en
  `%LOCALAPPDATA%\Programs\Facturacion VTV`, con acceso en el menú Inicio y desinstalador.
- Si la PC no tiene WebView2 (Windows 10 viejo), el instalador lo descarga.
- `npm run dev`: la ventana en modo desarrollo (con la consola de Rust).
- Al cambiar la versión, cambiala en `src-tauri/tauri.conf.json` y `src-tauri/Cargo.toml`.

## Tests

Los de Node corren con `npm run facturacion:test` (sin ARCA ni la nube):
`tests/server/escritorio.test.js` (primera configuración, arranque con la impresión integrada,
agente solo para la app), `tests/server/escritorio-paquete.test.js` (todo lo que importa el servidor
se empaqueta; nunca un `.env` ni certificados; el servidor se cierra si se cierra la ventana) y
`tests/ui/escritorio.test.js` (las dos pantallas). La ventana de Rust se prueba armando el instalador.
