Quiero que construyas un programa SIMPLE de facturación electrónica para Argentina (ARCA/AFIP).
Stack: Node.js 18+ con Express (backend) + HTML/JS plano (frontend). Sin frameworks pesados.
Todo el texto de la interfaz en español, pensado para alguien que no es programador.

## Contexto
- Tengo una base en Supabase con una tabla de ventas cargadas por varios vendedores.
- Tabla de ventas: [NOMBRE_TABLA], columnas: id, total (precio final con IVA incluido),
  fecha [COLUMNA_FECHA], vendedor [COLUMNA_VENDEDOR], descripción [COLUMNA_DESCRIPCION si existe].
  (Dejá los nombres de tabla y columnas configurables en .env.)
- NO modifiques la lógica de ventas existente. Solo AGREGÁ columnas de factura a la tabla de ventas:
  factura_tipo, factura_pto_vta, factura_numero, factura_cae, factura_cae_vto,
  factura_fecha, factura_cliente_id, factura_neto, factura_iva, facturado_at.
  Una venta está "sin facturar" cuando factura_cae es null.
- Dame el SQL (alter table ... add column if not exists) y la tabla nueva de clientes.

## SDK de ARCA: usar @arcasdk/core (docs: https://www.afipts.com)
- import { Arca } from "@arcasdk/core";
- new Arca({ cuit, cert, key, production, ticketPath })  // cert y key = contenido de los archivos .crt/.key leídos con fs
- arca.electronicBillingService.getServerStatus()
- arca.electronicBillingService.getSalesPoints()
- arca.electronicBillingService.getLastVoucher(ptoVta, cbteTipo) -> { cbteNro }
- arca.electronicBillingService.createVoucher({...}) -> { CAE, CAEFchVto, Resultado, ... }
- arca.registerInscriptionProofService.getTaxpayerDetails(cuit) -> datos del padrón (constancia de inscripción)
- Payload de createVoucher: CantReg:1, PtoVta, CbteTipo, Concepto, DocTipo, DocNro, CbteDesde, CbteHasta,
  CbteFch ("YYYYMMDD" string), ImpTotal, ImpTotConc:0, ImpNeto, ImpOpEx:0, ImpIVA, ImpTrib:0,
  MonId:"PES", MonCotiz:1, Iva:[{Id:5, BaseImp, Importe}], CondicionIVAReceptorId (OBLIGATORIO:
  desde el 1/12/2026 ARCA rechaza las facturas que no lo informan).
- ImpTotal debe ser exactamente ImpTotConc + ImpNeto + ImpOpEx + ImpTrib + ImpIVA (redondear a 2 decimales
  y ajustar el IVA por diferencia para que cierre).
- Códigos: CbteTipo 1 = Factura A, 6 = Factura B. DocTipo 80 = CUIT, 96 = DNI, 99 = Consumidor Final (DocNro 0).
  Iva Id 5 = 21%. Concepto 1 = Productos (si es 2 o 3 hay que mandar FchServDesde, FchServHasta, FchVtoPago).
- CondicionIVAReceptorId: 1 Resp. Inscripto, 4 Exento, 5 Consumidor Final, 6 Monotributo,
  13 Monotributista Social, 16 Monotributo Trabajador Independiente Promovido, 15 IVA No Alcanzado.
- Si Resultado no es "A" o no viene CAE, mostrar al usuario los errores y observaciones de ARCA tal cual
  más una explicación en español simple.
- Usar getLastVoucher + 1 para el número y serializar la facturación con un mutex/cola para que dos
  facturas nunca pidan el mismo número. Antes de facturar, verificar que la venta siga sin CAE.

## Funciones
1. LOGIN: con Supabase Auth (email + contraseña). El backend valida el token y solo deja entrar a
   los emails listados en .env (FACTURADOR_EMAILS). El backend usa la service_role key; el frontend nunca la ve.
   El certificado y la clave de ARCA SOLO viven en el servidor.
2. CLIENTES: alta, edición y búsqueda. Campos: razón social/nombre, tipo doc (CUIT/DNI), número,
   condición IVA, domicilio, email. Validar el dígito verificador del CUIT.
   Botón "Buscar en ARCA" que completa razón social, domicilio y condición IVA desde el padrón
   (si falla, permitir carga manual).
3. VENTAS SIN FACTURAR: listado de todos los vendedores, filtro por vendedor y por fecha, total
   seleccionado, checkboxes para elegir una o varias.
4. FACTURAR:
   - Factura B a Consumidor Final sin identificar (DocTipo 99, DocNro 0, condición 5).
   - Factura B a un cliente identificado (DNI o CUIT, con su condición IVA).
   - Factura A: solo clientes con CUIT y condición 1, 6, 13 o 16; si no, bloquear con un mensaje claro.
   - Opción: una factura por venta, o una sola factura que agrupe las ventas seleccionadas.
   - Los totales de las ventas incluyen IVA 21%: neto = total / 1.21, iva = total - neto.
   - Al aprobarse, guardar los datos de la factura en la/s fila/s de la venta e imprimir el ticket.
5. HISTORIAL: ventas facturadas, con botón de reimprimir.
6. TICKET TÉRMICO (80mm, configurable a 58mm): datos del emisor (razón social, CUIT, IIBB, domicilio,
   inicio de actividades, condición IVA), "FACTURA A/B" con código, punto de venta y número
   (0001-00000001), fecha, datos del cliente, detalle, en Factura A el neto + IVA 21% + total,
   en Factura B el total y la leyenda "Régimen de Transparencia Fiscal al Consumidor (Ley 27.743) -
   IVA Contenido: $X", CAE, vencimiento del CAE y el QR oficial de ARCA
   (https://www.afip.gob.ar/fe/qr/?p= + base64 del JSON {ver:1, fecha, cuit, ptoVta, tipoCmp, nroCmp,
   importe, moneda:"PES", ctz:1, tipoDocRec, nroDocRec, tipoCodAut:"E", codAut}).

## IMPRESORA TÉRMICA USB (las dos opciones, elegibles desde la configuración)
OPCIÓN A – Driver de Windows + navegador (por defecto):
  Imprimir con window.print() desde un iframe con el ticket en HTML,
  CSS @page { size: 80mm auto; margin: 0 }, body de 72mm de ancho (48mm para 58mm),
  fuente monoespaciada de 11-12px, QR como imagen de 35mm. Sin márgenes ni encabezados del navegador.
  Debe funcionar con Chrome abierto con --kiosk-printing (impresión directa sin diálogo).
OPCIÓN B – ESC/POS directo con agente local:
  Crear un "agente de impresión" en Node (carpeta /print-agent) que escuche en
  http://localhost:9100/print y reciba el JSON de la factura. Usar node-thermal-printer
  (tipo EPSON, compatible ESC/POS), imprimiendo en la impresora de Windows por nombre
  o por tcp://IP:9100 si es de red. Usar el QR nativo (printQR) con el link de ARCA, cut() al final,
  ancho de 48 caracteres (80mm) o 32 (58mm), configurable. Incluir un script para que arranque
  con Windows. Si el agente no responde, usar la opción A como alternativa automática.
  NO usar WebUSB.

## TUTORIAL INTEGRADO (OBLIGATORIO)

### Comportamiento
- La primera vez que se ejecuta el programa (o si falta configuración) se abre automáticamente
  un ASISTENTE DE CONFIGURACIÓN paso a paso, a pantalla completa, con barra de progreso,
  botones "Anterior / Siguiente" y la posibilidad de salir y retomar donde quedó
  (guardar el progreso en la base o en localStorage).
- En el menú principal debe haber siempre un botón "📘 Tutorial" para volver a verlo completo
  o saltar a cualquier sección desde un índice.
- Cada pantalla de la app tiene un ícono "?" que abre la parte del tutorial que corresponde a esa pantalla.
- En la pantalla principal, un indicador visible del modo: "🧪 HOMOLOGACIÓN (pruebas)" en amarillo
  o "✅ PRODUCCIÓN" en verde.

### Formato de cada paso
- Título, explicación corta en español simple, una IMAGEN/CAPTURA y una lista de verificación ("☐ Hice esto").
- Capturas de ARCA: como no podés sacar capturas reales, para cada paso:
  1. Creá una ilustración en SVG/HTML que imite la pantalla de ARCA, con flechas, recuadros
     rojos y números que marquen dónde hacer clic y qué completar.
  2. Dejá un espacio para reemplazarla por una captura real: /public/tutorial/capturas/NN-nombre.png
     (si el archivo existe se muestra la captura; si no, la ilustración). Listá en el README
     cada captura esperada y qué pantalla debe mostrar.
  3. Agregá zoom al hacer clic en la imagen.
- Los comandos (openssl, etc.) van en recuadros con botón "Copiar".
- Los datos del usuario (CUIT, alias) se completan solos en los comandos y textos
  con lo que cargó en pasos anteriores.

### Secciones del tutorial
PARTE 1 – Antes de empezar
  - Qué se necesita: clave fiscal nivel 3, CUIT del emisor, ser Responsable Inscripto
    (para emitir A y B), PC con Node instalado, impresora térmica.
  - Diferencia entre HOMOLOGACIÓN (pruebas, sin validez fiscal) y PRODUCCIÓN.

PARTE 2 – Generar clave privada y pedido de certificado (CSR)
  - Comandos openssl con el CUIT ya completado:
    openssl genrsa -out clave.key 2048
    openssl req -new -key clave.key -subj "/C=AR/O=RAZON SOCIAL/CN=ALIAS/serialNumber=CUIT XXXXXXXXXXX" -out pedido.csr
  - Alternativa: botón en la app que genere la clave y el CSR solo (con node-forge o crypto)
    y los guarde en /certs, para no usar la consola.
  - Advertencia destacada: la clave .key no se comparte nunca y debe tener copia de seguridad.

PARTE 3 – Configuración en ARCA para HOMOLOGACIÓN (pruebas)
  - Entrar con clave fiscal → Administrador de Relaciones de Clave Fiscal → adherir el servicio
    "WSASS - Autogestión Certificados Homologación".
  - En WSASS: crear un certificado nuevo (alias + pegar el CSR) → copiar el certificado → guardarlo como .crt.
  - En WSASS: "Crear autorización a servicio" para wsfe (Facturación Electrónica) y para
    ws_sr_constancia_inscripcion (búsqueda de clientes por CUIT).
  - En la app: subir el .crt y la .key desde la pantalla de configuración (no a mano en carpetas).

PARTE 4 – Configuración dentro de la app
  - Datos del emisor: razón social, CUIT, domicilio, IIBB, inicio de actividades, condición IVA.
  - Punto de venta, tamaño del papel (58/80 mm), logo opcional.
  - Conexión a Supabase y usuarios habilitados.
  - Impresora: elegir opción A o B, con guía visual para instalar el driver, configurar el papel en Windows,
    crear el acceso directo de Chrome con --kiosk-printing (opción A) o instalar el agente (opción B),
    y botón "Imprimir ticket de prueba".

PARTE 5 – Test en homologación (con verificación automática)
  - Botón "Verificar todo" que revise y muestre ✅/❌ con la solución de cada error:
    ☐ certificado y clave cargados y correspondientes entre sí
    ☐ vencimiento del certificado
    ☐ conexión con ARCA (getServerStatus)
    ☐ autenticación WSAA correcta
    ☐ punto de venta y último comprobante (getLastVoucher)
    ☐ conexión con Supabase y lectura de ventas
    ☐ impresora responde
  - Botón "Emitir factura B de prueba ($121)" y "Emitir factura A de prueba" → mostrar CAE e imprimir ticket.
  - Tabla de errores comunes de ARCA con su explicación en español simple y cómo solucionarlos
    (certificado vencido, servicio no autorizado, punto de venta inexistente, condición IVA del receptor
    faltante, ImpTotal que no cierra, fecha fuera de rango, etc.).

PARTE 6 – Pasar a PRODUCCIÓN
  - Generar una NUEVA clave y un nuevo CSR para producción.
  - En ARCA: servicio "Administración de Certificados Digitales" → agregar alias → subir CSR →
    descargar el certificado.
  - Administrador de Relaciones de Clave Fiscal → Nueva relación → ARCA → WebServices →
    Facturación Electrónica → elegir como representante el certificado (alias) creado.
    Lo mismo para la constancia de inscripción.
  - Crear el punto de venta en "Administración de puntos de venta y domicilios" con el sistema
    de emisión "Factura Electrónica - Web Services", y anotar su número.
  - En la app: cargar el certificado y la clave de producción, cambiar a modo PRODUCCIÓN
    con una confirmación doble ("Las facturas tendrán validez fiscal. ¿Continuar?"), y correr "Verificar todo" de nuevo.
  - Recomendación: emitir una primera factura real de monto bajo y controlarla en
    "Mis Comprobantes" de ARCA.

PARTE 7 – Uso diario
  - Cómo crear un cliente, filtrar ventas, facturar a consumidor final / factura A, reimprimir.
  - Qué hacer si se corta internet o ARCA no responde (la venta queda sin facturar y se reintenta).

## Entregables
- Código completo, .env.example comentado, SQL para Supabase y un README en español con los mismos
  pasos del tutorial y un "inicio rápido": npm install, npm start, abrir http://localhost:3000.
- El tutorial completo funcionando dentro de la app (asistente inicial + botón "Tutorial" + ayudas "?"),
  con las ilustraciones de cada pantalla de ARCA y la lista de capturas reales para reemplazarlas.
- Script de prueba que en homologación emita una Factura B de $121 y muestre el CAE.
- Primero todo en HOMOLOGACIÓN (production:false). Pasar a producción solo desde la app
  (o cambiando el .env), sin tocar código.
- Construilo por etapas y probá cada una antes de seguir: 1) backend + ARCA en homologación,
  2) Supabase + login, 3) clientes y facturación, 4) impresión, 5) tutorial.