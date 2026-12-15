# Capturas reales del tutorial

Cada paso del tutorial muestra una **ilustración** que imita la pantalla (de ARCA, de Windows o de esta app),
con recuadros rojos numerados. Si en esta carpeta hay un PNG con el **nombre exacto** de la tabla, el
tutorial muestra esa captura en lugar de la ilustración (la app pregunta con `HEAD` si el archivo existe).

- Formato PNG, ancho recomendado 1600 px (se ve con zoom al tocarla).
- Tapá los datos sensibles (clave fiscal, claves de Supabase, la clave privada).
- Marcá con recuadros rojos numerados lo mismo que marca la ilustración: el texto del paso usa esos números.
- Si una captura no existe, se sigue viendo la ilustración: no hace falta tenerlas todas.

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
