# Agente de impresión ESC/POS (opción B)

Programa chico que queda abierto en la PC de facturación y manda los tickets directo a la impresora
térmica en lenguaje ESC/POS (tipo EPSON), con el QR nativo de la impresora y corte de papel. Si el
agente no responde, la app imprime sola con el navegador (opción A). No usa WebUSB.

## Instalar

```bash
cd Facturacion/print-agent
npm install
npm start                                # http://localhost:9100
```

No hace falta `config.json` para empezar: en la app, **Configuración → Impresora → Opción B →
"Buscar impresoras"** lista las impresoras de Windows y la elegís con un clic; después "Imprimir
ticket de prueba" y "Guardar". `config.json` (copia de `config.example.json`) solo hace falta para
otro puerto, otra dirección de la app o una impresora de red (`tcp://`).

Para que arranque solo con Windows: clic derecho en **`instalar-inicio-windows.ps1`** →
"Ejecutar con PowerShell". Crea el acceso directo "Agente de impresion VTV" en la carpeta Inicio
(se quita con `instalar-inicio-windows.ps1 -Quitar`).

## `config.json`

| Clave | Qué es |
|---|---|
| `puerto` | Puerto del agente (9100). Si lo cambiás, cambiá también "Dirección del agente" en Configuración de la app |
| `host` | `127.0.0.1`: solo esta PC puede usar el agente |
| `origenes` | Páginas que pueden mandar tickets (la app: `http://localhost:3000`). Cualquier otra recibe 403 |
| `impresora` | Impresora por defecto si la app no manda una: el **nombre exacto de Windows** (Configuración → Impresoras, ej. `POS-80`) o `tcp://192.168.0.50:9100` si es de red |
| `papel_mm` | 80 (48 caracteres por renglón) o 58 (32) si la app no lo manda |

La app manda en cada ticket el papel y el nombre de impresora de su Configuración; `config.json` es
el respaldo.

## API (la usa la app desde el navegador)

| Método y ruta | Cuerpo | Respuesta |
|---|---|---|
| `GET /estado` | — | `{ ok, impresora, error? }` de la impresora de `config.json` (ignora `?impresora=`) |
| `GET /impresoras` | — | `{ ok, impresoras: [{ nombre, desconectada }], predeterminada, papel_mm }`: las de Windows que se pueden usar por nombre (500 si Windows no responde) |
| `POST /print` | `{ emision, papel_mm, impresora_nombre }` (Emision autorizada de `GET /api/emisiones/:id`) | `{ ok: true, impresora }` o `{ ok: false, error }` |
| `POST /print` (prueba) | `{ prueba: true, emisor, papel_mm, impresora_nombre }` | igual |

CORS solo para los `origenes` configurados (incluida la consulta previa `OPTIONS` del POST JSON).
Todo pedido lleva la cabecera **`X-Agente-VTV: 1`** (la app la manda siempre; sin ella, 403).

## Cómo imprime

- Impresora de Windows por nombre (`printer:<nombre>`): los bytes ESC/POS van en modo RAW al spooler
  de Windows (`enviar-raw.ps1`, winspool), sin módulos nativos. La impresora tiene que tener su driver
  instalado y aceptar trabajos RAW (las térmicas POS lo hacen).
- Impresora de red (`tcp://IP:9100`): directo por la red.
- Ticket: emisor, "FACTURA A/B" o "NOTA DE CREDITO A/B" con código, número, fecha, cliente, ítems,
  en A neto + IVA 21 % + total, en B total + leyenda de la Ley 27.743, CAE y vencimiento, QR de ARCA
  (`printQR`) y, en homologación, "Comprobante de prueba sin validez fiscal"; `cut()` al final.
