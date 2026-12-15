// Contenido del tutorial: las 7 partes de factura.md, paso por paso. Módulo puro (sin DOM).
// Los textos y comandos usan marcadores {cuit}, {razon_social}, {alias}, {alias_produccion} y
// {punto_venta} que se completan solos con los datos del usuario (rellenar()).

export const PARTES = [
  { numero: 1, titulo: "Antes de empezar" },
  { numero: 2, titulo: "Clave privada y pedido de certificado (CSR)" },
  { numero: 3, titulo: "ARCA en homologación (pruebas)" },
  { numero: 4, titulo: "Configuración dentro de la app" },
  { numero: 5, titulo: "Test en homologación" },
  { numero: 6, titulo: "Pasar a PRODUCCIÓN" },
  { numero: 7, titulo: "Uso diario" },
];

/** Lo que se muestra cuando todavía no hay un dato. */
export const PENDIENTES = {
  cuit: "TUCUIT",
  razon_social: "TU RAZON SOCIAL",
  alias: "facturacionvtvprueba",
  alias_produccion: "facturacionvtv",
  punto_venta: "(tu punto de venta)",
};

/** Marcadores que, si faltan, hay que pedirle al usuario (los alias tienen un valor por defecto). */
const OBLIGATORIOS = ["cuit", "razon_social"];

const COMANDOS_CSR = (alias) => [
  "openssl genrsa -out clave.key 2048",
  `openssl req -new -key clave.key -subj "/C=AR/O={razon_social}/CN={${alias}}/serialNumber=CUIT {cuit}" -out pedido.csr`,
];

const LISTA = [
  // --- PARTE 1 ----------------------------------------------------------------------------------
  {
    id: "requisitos",
    parte: 1,
    titulo: "Qué necesitás",
    texto: [
      "Antes de empezar, juntá estas cuatro cosas. Sin alguna de ellas no se puede facturar.",
      "El CUIT que factura tiene que ser Responsable Inscripto: así puede emitir Factura A y Factura B.",
    ],
    ilustracion: { tipo: "intro-requisitos" },
    pantalla: "Lista de requisitos (no hace falta captura: es una ilustración de la app).",
    checklist: [
      "Tengo la clave fiscal nivel 3 del titular del CUIT",
      "Sé el CUIT del emisor y es Responsable Inscripto",
      "Esta PC tiene Node instalado y el programa abre en http://localhost:3000",
      "Tengo la impresora térmica conectada",
    ],
  },
  {
    id: "modos",
    parte: 1,
    titulo: "Homologación y producción",
    texto: [
      "HOMOLOGACIÓN es el modo de pruebas: las facturas van a un ARCA de prueba y no tienen validez fiscal. Arriba lo ves en amarillo: 🧪 HOMOLOGACIÓN (pruebas).",
      "PRODUCCIÓN es el modo real: las facturas valen y se informan a ARCA. Arriba se ve en verde: ✅ PRODUCCIÓN.",
      "Primero se configura y se prueba todo en homologación. Producción se activa al final, desde la app, con doble confirmación.",
    ],
    ilustracion: { tipo: "intro-modos" },
    pantalla: "Las dos insignias de modo (amarilla y verde) de la barra de la app.",
    checklist: ["Entendí que empiezo en homologación (pruebas)"],
  },
  // --- PARTE 2 ----------------------------------------------------------------------------------
  {
    id: "tus-datos",
    parte: 2,
    titulo: "Tus datos",
    texto: [
      "Con estos datos se completan solos los comandos y los textos del tutorial. Si ya los cargaste en Configuración, se usan esos.",
      "El alias es un nombre corto para tu certificado, sin espacios (por ejemplo facturacionvtvprueba).",
    ],
    formularioDatos: true,
    ilustracion: { tipo: "app-datos" },
    pantalla: 'El formulario "Tus datos" del tutorial completo.',
    checklist: ["Completé mi CUIT y mi razón social"],
  },
  {
    id: "csr-app",
    parte: 2,
    titulo: "Generar la clave y el pedido con la app (recomendado)",
    texto: [
      'La forma más fácil: en Configuración → 4. Certificados de ARCA, en la tarjeta "Homologación", escribí el alias {alias} y tocá "Generar clave y pedido (CSR)".',
      "La app crea la clave privada (clave.key) y el pedido (pedido.csr) y los guarda en la carpeta certs de esta PC. No hace falta usar la consola.",
      "Descargá las dos cosas: el pedido para pegarlo en ARCA y la clave como copia de seguridad.",
    ],
    ilustracion: { tipo: "app-certificados", datos: { ambiente: "homologacion" } },
    pantalla:
      "Configuración → Certificados, tarjeta Homologación con el alias y los botones Generar y Descargar.",
    accion: { texto: "Abrir Configuración", ruta: "configuracion" },
    checklist: [
      "Generé la clave y el pedido",
      "Descargué pedido.csr",
      "Guardé una copia de clave.key en un lugar seguro",
    ],
  },
  {
    id: "csr-openssl",
    parte: 2,
    titulo: "Alternativa: generarlos con openssl",
    texto: [
      "Solo si preferís la consola (si ya los generaste con la app, salteá este paso).",
      'Abrí "Git Bash" o el Símbolo del sistema en una carpeta vacía y pegá estos dos comandos. Ya tienen tu CUIT, tu razón social y tu alias.',
      "Se crean clave.key y pedido.csr. Después, en la app, vas a subir el certificado junto con esta clave.key.",
    ],
    comandos: COMANDOS_CSR("alias"),
    ilustracion: { tipo: "csr-consola" },
    pantalla:
      "Consola con los dos comandos openssl ejecutados y los archivos clave.key y pedido.csr creados.",
    checklist: ["Ejecuté los dos comandos (o usé el botón de la app)"],
  },
  {
    id: "clave-segura",
    parte: 2,
    titulo: "Cuidá la clave privada",
    advertencia:
      "La clave .key es como la llave de tu firma: NO se comparte nunca (ni por WhatsApp, ni por mail, ni con soporte). Guardá una copia de seguridad en un pendrive o en tu gestor de contraseñas. Si se pierde, hay que pedir un certificado nuevo.",
    texto: ["El certificado (.crt) sí se puede mostrar: es público. La clave (.key) no."],
    ilustracion: { tipo: "clave-segura" },
    pantalla: "Ilustración de la copia de seguridad de la clave (no hace falta captura).",
    checklist: ["Tengo la copia de seguridad de clave.key"],
  },
  // --- PARTE 3 ----------------------------------------------------------------------------------
  {
    id: "arca-ingresar",
    parte: 3,
    titulo: "Entrar a ARCA con clave fiscal",
    texto: [
      'Entrá a www.arca.gob.ar y tocá "Iniciar sesión".',
      "Escribí el CUIT {cuit} (1), tocá Siguiente (2), escribí la clave fiscal (3) y tocá Ingresar (4).",
    ],
    ilustracion: { tipo: "arca-login" },
    pantalla: "Pantalla de ingreso de ARCA con el CUIT y la clave fiscal.",
    checklist: ["Entré a ARCA con mi clave fiscal"],
  },
  {
    id: "arca-adherir-wsass",
    parte: 3,
    titulo: "Adherir el servicio WSASS",
    texto: [
      'En el buscador de ARCA escribí "Administrador de Relaciones de Clave Fiscal" y entrá.',
      'Tocá "Adherir servicio" (1), buscá ARCA → Servicios interactivos → "WSASS - Autogestión Certificados Homologación" (2) y confirmá (3).',
      "Cerrá sesión y volvé a entrar: el servicio WSASS aparece en tus servicios.",
    ],
    ilustracion: { tipo: "arca-adherir" },
    pantalla: "Administrador de Relaciones de Clave Fiscal → Adherir servicio con WSASS elegido.",
    checklist: ["Adherí WSASS", "Cerré sesión y volví a entrar"],
  },
  {
    id: "wsass-certificado",
    parte: 3,
    titulo: "WSASS: crear el certificado de pruebas",
    texto: [
      'Entrá a WSASS y tocá "Nuevo Certificado" (1).',
      'En "Nombre simbólico del DN" escribí {alias} (2) y pegá el contenido de pedido.csr entero, de BEGIN a END (3). Tocá "Crear DN y obtener certificado" (4).',
      'Abajo aparece el certificado (5): copialo entero, pegalo en el Bloc de notas y guardalo como certificado.crt (en "Tipo" elegí "Todos los archivos").',
    ],
    ilustracion: { tipo: "wsass-nuevo" },
    pantalla:
      "WSASS → Nuevo Certificado con el alias, el CSR pegado y el certificado obtenido abajo.",
    checklist: ["Creé el certificado con el alias {alias}", "Lo guardé como certificado.crt"],
  },
  {
    id: "wsass-autorizar-wsfe",
    parte: 3,
    titulo: "WSASS: autorizar Facturación Electrónica (wsfe)",
    texto: [
      'En WSASS tocá "Crear autorización a servicio" (1).',
      'Elegí el alias {alias} (2), el CUIT representado {cuit} (3) y el servicio "wsfe - Facturación Electrónica" (4). Tocá "Crear autorización de acceso" (5).',
    ],
    ilustracion: {
      tipo: "wsass-autorizacion",
      datos: { servicio: "wsfe - Facturación Electrónica" },
    },
    pantalla: "WSASS → Crear autorización a servicio con el servicio wsfe elegido.",
    checklist: ["Autoricé wsfe"],
  },
  {
    id: "wsass-autorizar-padron",
    parte: 3,
    titulo: "WSASS: autorizar la búsqueda de clientes por CUIT",
    texto: [
      'Repetí lo mismo con el servicio "ws_sr_constancia_inscripcion" (Constancia de inscripción).',
      'Con esto funciona el botón "Buscar en ARCA" de Clientes, que completa la razón social, el domicilio y la condición frente al IVA.',
    ],
    ilustracion: {
      tipo: "wsass-autorizacion",
      datos: { servicio: "ws_sr_constancia_inscripcion" },
    },
    pantalla: "WSASS → Crear autorización a servicio con ws_sr_constancia_inscripcion elegido.",
    checklist: ["Autoricé ws_sr_constancia_inscripcion"],
  },
  {
    id: "subir-homologacion",
    parte: 3,
    titulo: "Subir el certificado a la app",
    texto: [
      'En Configuración → 4. Certificados, tarjeta "Homologación": elegí certificado.crt (1).',
      'Si generaste la clave con openssl (no con la app), elegí también clave.key (2). Tocá "Subir certificado" (3).',
      "La app revisa que el certificado y la clave se correspondan, el CUIT y el vencimiento. No copies archivos a mano en carpetas.",
    ],
    ilustracion: { tipo: "app-subir", datos: { ambiente: "homologacion" } },
    pantalla:
      "Configuración → Certificados → Homologación, Paso 2 con el .crt elegido y el aviso de certificado cargado.",
    accion: { texto: "Abrir Configuración", ruta: "configuracion" },
    checklist: ['Subí el certificado y la app dice "Certificado cargado"'],
  },
  // --- PARTE 4 ----------------------------------------------------------------------------------
  {
    id: "app-emisor",
    parte: 4,
    titulo: "Datos del emisor",
    texto: [
      "En Configuración → 1. Datos del emisor completá: CUIT {cuit}, razón social {razon_social}, domicilio comercial, Ingresos Brutos, inicio de actividades y condición frente al IVA (IVA Responsable Inscripto).",
      "Salen impresos en cada ticket, así que copialos tal cual figuran en tu constancia de ARCA. Tocá Guardar.",
    ],
    ilustracion: { tipo: "app-configuracion" },
    pantalla: "Configuración → Datos del emisor completo.",
    accion: { texto: "Abrir Configuración", ruta: "configuracion" },
    checklist: ["Completé y guardé los datos del emisor"],
  },
  {
    id: "app-ticket",
    parte: 4,
    titulo: "Punto de venta, papel y logo",
    texto: [
      "Punto de venta: en homologación podés usar el 1. En producción va el que crees en ARCA (Parte 6).",
      "Elegí el ancho del papel: 80 mm (el común) o 58 mm (1). Si querés, subí un logo PNG o JPG de hasta 300 KB (2). Tocá Guardar.",
    ],
    ilustracion: { tipo: "app-ticket" },
    pantalla: "Configuración → Ticket con el papel elegido y el logo.",
    checklist: ["Cargué el punto de venta", "Elegí el papel"],
  },
  {
    id: "app-supabase",
    parte: 4,
    titulo: "Conexión con la base y usuarios habilitados",
    texto: [
      'Esto se hace una sola vez. En la carpeta Facturacion corré "npm run configurar": crea el archivo .env en %LOCALAPPDATA%\\FacturacionVTV (fuera del proyecto y de OneDrive, solo para tu usuario). Abrilo con el Bloc de notas.',
      "SUPABASE_URL y la clave publicable salen de Supabase (Project Settings → API). FACTURACION_DB_URL es la conexión del rol facturacion_app (solo puede usar las funciones de facturación): la arma el administrador con el script 61_rol_facturacion.sql y el pooler de Supabase (ver el README). La contraseña queda SOLO en esta PC: nunca se comparte.",
      'Quién puede facturar no va en el .env: los administradores facturan siempre y al resto lo habilita el administrador en Usuarios del Sistema VTV ("Puede facturar"). Además tienen que ser usuarios activos.',
      "Después de cambiar el .env, cerrá y volvé a abrir el programa (npm start).",
    ],
    comandos: [
      "SUPABASE_URL=https://TU-PROYECTO.supabase.co\nSUPABASE_ANON_KEY=tu-clave-publicable\nFACTURACION_DB_URL=postgresql://facturacion_app.TU-PROYECTO:tu-contraseña@aws-0-sa-east-1.pooler.supabase.com:6543/postgres\nPUERTO=3000",
    ],
    ilustracion: { tipo: "app-configuracion" },
    pantalla: "El archivo .env abierto en el Bloc de notas (con las claves tapadas).",
    checklist: ["El .env está completo", "Puedo entrar con mi usuario"],
  },
  {
    id: "impresora-driver",
    parte: 4,
    titulo: "Impresora: instalar el driver",
    texto: [
      "Conectá la impresora térmica por USB y prendela. Instalá el driver que trae (CD o página del fabricante): elegí el puerto USB (1) y tocá Instalar (2).",
      'Cuando termine, la impresora aparece en Configuración de Windows → Impresoras y escáneres (por ejemplo "POS-80").',
    ],
    ilustracion: { tipo: "windows-driver" },
    pantalla: "Instalador del driver de la impresora térmica con el puerto USB elegido.",
    checklist: ["Instalé el driver", "La impresora aparece en Windows"],
  },
  {
    id: "impresora-papel",
    parte: 4,
    titulo: "Impresora: configurar el papel en Windows",
    texto: [
      "Configuración de Windows → Impresoras y escáneres → tu impresora (1) → Preferencias de impresión (2).",
      "En el tamaño de papel elegí 80 x 297 mm (o 58 x 297 mm) (3) y márgenes en 0 (4). Aceptá (5).",
      "Marcala como impresora predeterminada: así el ticket sale ahí.",
    ],
    ilustracion: { tipo: "windows-papel" },
    pantalla: "Preferencias de impresión de la impresora térmica con el papel de 80 mm elegido.",
    checklist: ["Configuré el papel", "La impresora térmica es la predeterminada"],
  },
  {
    id: "impresora-kiosk",
    parte: 4,
    titulo: "Opción A: acceso directo de Chrome que imprime sin preguntar",
    texto: [
      "Con la opción A el ticket se imprime desde Chrome. Para que salga directo, sin el cuadro de imprimir, se abre Chrome con --kiosk-printing.",
      'En el escritorio: clic derecho → Nuevo → Acceso directo. En la ubicación pegá el comando de abajo y ponele de nombre "Facturación VTV".',
      "Usá siempre ese acceso directo para facturar (cerrá antes las otras ventanas de Chrome).",
    ],
    comandos: [
      '"C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe" --kiosk-printing http://localhost:3000',
    ],
    ilustracion: { tipo: "chrome-kiosk" },
    pantalla: "Propiedades del acceso directo de Chrome con --kiosk-printing en Destino.",
    checklist: ["Creé el acceso directo con --kiosk-printing"],
  },
  {
    id: "impresora-agente",
    parte: 4,
    titulo: "Opción B: instalar el agente de impresión",
    texto: [
      "Solo si elegís la opción B (ESC/POS directo, con QR nativo y corte de papel). Si no, salteá este paso.",
      "Abrí el Símbolo del sistema y ejecutá los tres primeros comandos (npm install se hace una sola vez). Con npm start el agente queda escuchando en http://localhost:9100.",
      'Para que arranque solo con Windows: en la carpeta print-agent hacé clic derecho en instalar-inicio-windows.ps1 → "Ejecutar con PowerShell". Crea el acceso directo "Agente de impresion VTV" en la carpeta Inicio de Windows.',
      "Para sacarlo del inicio, ejecutá el mismo script con -Quitar (último comando).",
      "Si el agente no responde, la app imprime igual con la opción A y te avisa.",
    ],
    comandos: [
      "cd Facturacion\\print-agent",
      "npm install",
      "npm start",
      "powershell -ExecutionPolicy Bypass -File .\\instalar-inicio-windows.ps1 -Quitar",
    ],
    ilustracion: { tipo: "agente-instalar" },
    pantalla:
      "Consola con el agente de impresión escuchando en el puerto 9100 y el clic derecho sobre instalar-inicio-windows.ps1 → Ejecutar con PowerShell.",
    checklist: [
      "El agente está andando (solo opción B)",
      "Ejecuté instalar-inicio-windows.ps1 para que arranque con Windows",
    ],
  },
  {
    id: "impresora-prueba",
    parte: 4,
    titulo: "Elegir la opción e imprimir un ticket de prueba",
    texto: [
      "En Configuración → 3. Impresora elegí la opción A (1) o la B (2). En la B completá la dirección del agente y el nombre de la impresora tal cual figura en Windows.",
      'Tocá "Imprimir ticket de prueba" (3): la línea de números tiene que entrar entera en el papel.',
    ],
    ilustracion: { tipo: "app-impresora" },
    pantalla:
      "Configuración → Impresora con la opción elegida y el botón Imprimir ticket de prueba.",
    accion: { texto: "Abrir Configuración", ruta: "configuracion" },
    checklist: ["Elegí la opción y guardé", "El ticket de prueba salió bien"],
  },
  // --- PARTE 5 ----------------------------------------------------------------------------------
  {
    id: "test-verificar",
    parte: 5,
    titulo: "Verificar todo",
    texto: [
      'En Verificar tocá "Verificar todo" (1). La app revisa cada punto y muestra ✅ o ❌ (2). Cada ❌ dice cómo se arregla.',
    ],
    ilustracion: { tipo: "app-verificar" },
    pantalla: "Verificar con todos los chequeos en ✅.",
    accion: { texto: "Abrir Verificar", ruta: "verificar" },
    checklist: [
      "Certificado y clave cargados y correspondientes entre sí",
      "Vencimiento del certificado",
      "Conexión con ARCA",
      "Autenticación WSAA correcta",
      "Punto de venta y último comprobante",
      "Conexión con Supabase y lectura de ventas",
      "La impresora responde",
    ],
  },
  {
    id: "test-factura-b",
    parte: 5,
    titulo: "Emitir una Factura B de prueba ($ 121)",
    texto: [
      'En Verificar tocá "Emitir factura B de prueba ($121)" (1). Si sale bien vas a ver el CAE (2) y se imprime el ticket con la leyenda "Comprobante de prueba sin validez fiscal".',
    ],
    ilustracion: { tipo: "app-prueba", datos: { clase: "B" } },
    pantalla: "Resultado de la Factura B de prueba aprobada con su CAE.",
    accion: { texto: "Abrir Verificar", ruta: "verificar" },
    checklist: ["La Factura B de prueba salió con CAE", "Se imprimió el ticket"],
  },
  {
    id: "test-factura-a",
    parte: 5,
    titulo: "Emitir una Factura A de prueba",
    texto: [
      'Tocá "Emitir factura A de prueba" (1) y escribí un CUIT de un Responsable Inscripto (puede ser el tuyo, {cuit}).',
      "El ticket de la A muestra el neto, el IVA 21 % y el total por separado.",
    ],
    ilustracion: { tipo: "app-prueba", datos: { clase: "A" } },
    pantalla: "Resultado de la Factura A de prueba aprobada con su CAE.",
    checklist: ["La Factura A de prueba salió con CAE"],
  },
  {
    id: "test-errores",
    parte: 5,
    titulo: "Errores comunes de ARCA",
    texto: [
      "Si ARCA rechaza algo, la app muestra el error tal cual lo dice ARCA y abajo una explicación en castellano simple.",
      "En Verificar, al final, está la tabla de errores comunes (1): certificado vencido, servicio no autorizado, punto de venta inexistente, falta la condición frente al IVA del receptor, el total que no cierra, fecha fuera de rango y más, con cómo arreglar cada uno.",
    ],
    ilustracion: { tipo: "app-errores" },
    pantalla: "La tabla de errores comunes de ARCA en Verificar.",
    checklist: ["Sé dónde mirar si ARCA rechaza una factura"],
  },
  // --- PARTE 6 ----------------------------------------------------------------------------------
  {
    id: "prod-clave",
    parte: 6,
    titulo: "Nueva clave y pedido para PRODUCCIÓN",
    texto: [
      'Producción usa otro certificado: generá una clave y un pedido NUEVOS en Configuración → Certificados, tarjeta "Producción", con el alias {alias_produccion}.',
      "O con openssl (en otra carpeta, para no pisar la de pruebas):",
    ],
    comandos: COMANDOS_CSR("alias_produccion"),
    advertencia: "Guardá la copia de seguridad de esta clave nueva: es la de las facturas reales.",
    ilustracion: { tipo: "app-certificados", datos: { ambiente: "produccion" } },
    pantalla: "Configuración → Certificados, tarjeta Producción con el alias de producción.",
    accion: { texto: "Abrir Configuración", ruta: "configuracion" },
    checklist: [
      "Generé la clave y el pedido de producción",
      "Guardé la copia de la clave de producción",
    ],
  },
  {
    id: "prod-certificado",
    parte: 6,
    titulo: "ARCA: Administración de Certificados Digitales",
    texto: [
      'En ARCA entrá al servicio "Administración de Certificados Digitales" (si no lo tenés, adherilo como hiciste con WSASS).',
      'Tocá "Agregar alias" (1), escribí {alias_produccion} (2), elegí el pedido.csr de producción (3) y tocá "Agregar alias" (4).',
      "Entrá al alias y descargá el certificado (5). Guardalo como certificado.crt.",
    ],
    ilustracion: { tipo: "arca-certificados" },
    pantalla:
      "Administración de Certificados Digitales con el alias agregado y el botón para descargar el certificado.",
    checklist: ["Agregué el alias {alias_produccion}", "Descargué el certificado de producción"],
  },
  {
    id: "prod-relacion-wsfe",
    parte: 6,
    titulo: "ARCA: relación con Facturación Electrónica",
    texto: [
      'En el Administrador de Relaciones de Clave Fiscal tocá "Nueva Relación" (1) → Buscar (2) → ARCA → WebServices (3) → "Facturación Electrónica" (4).',
      "En Representante tocá Buscar y elegí el certificado (computador fiscal) {alias_produccion} (5). Confirmá (6).",
    ],
    ilustracion: {
      tipo: "arca-nueva-relacion",
      datos: { servicio_nombre: "Facturación Electrónica" },
    },
    pantalla:
      "Nueva relación → ARCA → WebServices → Facturación Electrónica con el alias como representante.",
    checklist: ["Creé la relación con Facturación Electrónica"],
  },
  {
    id: "prod-relacion-padron",
    parte: 6,
    titulo: "ARCA: relación con la constancia de inscripción",
    texto: [
      'Lo mismo con el servicio de la constancia de inscripción (ARCA → WebServices → "Consulta de Constancia de Inscripción" / ws_sr_constancia_inscripcion), con el mismo representante {alias_produccion}.',
    ],
    ilustracion: {
      tipo: "arca-nueva-relacion",
      datos: { servicio_nombre: "Constancia de Inscripción" },
    },
    pantalla:
      "Nueva relación → ARCA → WebServices → Constancia de Inscripción con el alias como representante.",
    checklist: ["Creé la relación con la constancia de inscripción"],
  },
  {
    id: "prod-punto-venta",
    parte: 6,
    titulo: "ARCA: crear el punto de venta Web Services",
    texto: [
      'Entrá a "Administración de puntos de venta y domicilios" → A/B/M de Puntos de Venta (1) → Agregar (2).',
      'Elegí un número libre (3), en Sistema "Factura Electrónica - Web Services" (4) y el domicilio de la planta (5). Aceptá (6).',
      "Anotá el número: va en Configuración → Punto de venta.",
    ],
    ilustracion: { tipo: "arca-puntos-venta" },
    pantalla: "Alta de punto de venta con el sistema Factura Electrónica - Web Services.",
    checklist: ["Creé el punto de venta Web Services y anoté el número"],
  },
  {
    id: "prod-subir",
    parte: 6,
    titulo: "Cargar el certificado y el punto de venta de producción",
    texto: [
      'En Configuración → Certificados, tarjeta "Producción": subí el certificado.crt de producción (y la clave si la hiciste con openssl).',
      "En 1. Datos del emisor cambiá el punto de venta por el que creaste y tocá Guardar.",
    ],
    ilustracion: { tipo: "app-subir", datos: { ambiente: "produccion" } },
    pantalla: "Configuración → Certificados → Producción con el certificado cargado.",
    accion: { texto: "Abrir Configuración", ruta: "configuracion" },
    checklist: ["Subí el certificado de producción", "Cargué el punto de venta de producción"],
  },
  {
    id: "prod-activar",
    parte: 6,
    titulo: "Pasar a PRODUCCIÓN",
    texto: [
      'En Configuración → 5. Modo de trabajo tocá "Pasar a PRODUCCIÓN" (1).',
      'Primero te pregunta "Las facturas tendrán validez fiscal. ¿Continuar?" (2) y después tenés que escribir la frase exacta (3) y confirmar (4).',
      'Arriba el indicador cambia a ✅ PRODUCCIÓN. Corré "Verificar todo" de nuevo.',
    ],
    ilustracion: { tipo: "app-produccion" },
    pantalla: "Las dos confirmaciones para pasar a producción.",
    accion: { texto: "Abrir Configuración", ruta: "configuracion" },
    checklist: ["Pasé a PRODUCCIÓN", '"Verificar todo" dio todo ✅ en producción'],
  },
  {
    id: "prod-primera",
    parte: 6,
    titulo: "Primera factura real y control en Mis Comprobantes",
    texto: [
      "Recomendación: hacé la primera factura real por un monto bajo.",
      'Después entrá en ARCA a "Mis Comprobantes" → Emitidos (1), buscá por la fecha de hoy (2) y fijate que esté con el mismo número y CAE que imprimió la app (3).',
    ],
    ilustracion: { tipo: "arca-mis-comprobantes" },
    pantalla: "Mis Comprobantes → Emitidos con la primera factura real.",
    checklist: ["Emití la primera factura real", "La vi en Mis Comprobantes"],
  },
  // --- PARTE 7 ----------------------------------------------------------------------------------
  {
    id: "uso-cliente",
    parte: 7,
    titulo: "Crear un cliente",
    texto: [
      'En Clientes tocá "Nuevo cliente" (1). Elegí CUIT o DNI y escribí el número (2).',
      'Con CUIT tocá "Buscar en ARCA" (3): completa la razón social, el domicilio y la condición frente al IVA. Si ARCA no responde, cargalos a mano.',
      "Revisá y tocá Guardar (4). Si el CUIT tiene un número mal, la app te avisa.",
    ],
    ilustracion: { tipo: "app-clientes" },
    pantalla: "Clientes → Nuevo cliente con los datos traídos de ARCA.",
    accion: { texto: "Abrir Clientes", ruta: "clientes" },
    checklist: ["Sé crear un cliente"],
  },
  {
    id: "uso-facturar",
    parte: 7,
    titulo: "Filtrar ventas y facturar a consumidor final",
    texto: [
      "En Ventas están las que no tienen factura, de todos los vendedores. Filtrá por vendedor y fechas (1) y marcá las que querés (2): arriba ves el total seleccionado.",
      'Dejá "Consumidor final" (3) y Factura B (4). Elegí una factura por venta o una sola con todas y tocá Facturar (5).',
      "Si ARCA la aprueba ves el CAE y se imprime el ticket solo. Si la rechaza, ves el error y qué hacer.",
    ],
    ilustracion: { tipo: "app-ventas", datos: { clase: "B" } },
    pantalla: "Ventas con dos ventas marcadas, Consumidor final y Factura B.",
    accion: { texto: "Abrir Ventas", ruta: "ventas" },
    checklist: ["Sé facturar a consumidor final"],
  },
  {
    id: "uso-factura-a",
    parte: 7,
    titulo: "Factura A",
    texto: [
      "La Factura A es para clientes con CUIT que son Responsables Inscriptos o monotributistas.",
      'Marcá "Un cliente" (3), buscalo y elegilo: la app propone la clase que le corresponde (4). Si elegís una que no corresponde, te lo dice y no deja seguir.',
    ],
    ilustracion: { tipo: "app-ventas", datos: { clase: "A" } },
    pantalla: "Ventas con un cliente Responsable Inscripto elegido y Factura A.",
    checklist: ["Sé hacer una Factura A"],
  },
  {
    id: "uso-reimprimir",
    parte: 7,
    titulo: "Reimprimir y reintentar",
    texto: [
      'En Historial están todas las facturas y notas de crédito. "Reimprimir" (1) vuelve a sacar el ticket.',
      'Las rechazadas o "a confirmar" tienen "Reintentar" (2).',
    ],
    ilustracion: { tipo: "app-historial" },
    pantalla: "Historial con una factura aprobada (Reimprimir) y una rechazada (Reintentar).",
    accion: { texto: "Abrir Historial", ruta: "historial" },
    checklist: ["Sé reimprimir un ticket"],
  },
  {
    id: "uso-nota-credito",
    parte: 7,
    titulo: "Notas de crédito",
    texto: [
      'Si en el Sistema VTV se anula una venta que ya tenía factura, aparece en "Notas de crédito". Tocá "Emitir nota de crédito" (1): sale una NC A o B, según la factura, por el importe de esa venta.',
    ],
    ilustracion: { tipo: "app-notas" },
    pantalla: "Notas de crédito pendientes con el botón Emitir nota de crédito.",
    accion: { texto: "Abrir Notas de crédito", ruta: "notas" },
    checklist: ["Sé emitir una nota de crédito"],
  },
  {
    id: "uso-sin-internet",
    parte: 7,
    titulo: "Si se corta internet o ARCA no responde",
    texto: [
      "Tranquilo: no se pierde nada. Si ARCA no respondió antes de dar un número, la venta queda sin facturar y la facturás después.",
      'Si ARCA no respondió después de pedir el número, la factura queda "a confirmar". Cuando vuelva internet tocá "Reintentar" (1): la app primero le pregunta a ARCA si la aprobó, así nunca hay dos facturas para la misma venta.',
    ],
    ilustracion: { tipo: "sin-internet" },
    pantalla: 'Historial con una factura "a confirmar" y el botón Reintentar.',
    checklist: ["Sé qué hacer si ARCA no responde"],
  },
];

/** Pasos con su número de captura ("07-arca-ingresar.png"). */
export const PASOS = LISTA.map((p, i) => ({
  ...p,
  captura: `${String(i + 1).padStart(2, "0")}-${p.id}.png`,
}));

/** Índice de un paso por su id (-1 si no existe). */
export function indiceDe(id) {
  return PASOS.findIndex((p) => p.id === id);
}

/** Paso que hay que mostrar según lo que falta configurar (GET /api/estado → falta). */
export const PASO_POR_FALTANTE = {
  emisor: "app-emisor",
  punto_venta: "app-ticket",
  certificado: "csr-app",
  impresora: "impresora-prueba",
};

/** Une los datos del usuario: los de la app (configuración) ganan a los cargados en el tutorial. */
export function unirDatos(...fuentes) {
  const datos = {};
  for (const fuente of fuentes) {
    for (const [clave, valor] of Object.entries(fuente ?? {})) {
      if (valor !== undefined && valor !== null && String(valor).trim() !== "")
        datos[clave] = String(valor).trim();
    }
  }
  return datos;
}

/** Reemplaza {cuit}, {razon_social}, {alias}… por los datos (o por un marcador visible). */
export function rellenar(texto, datos = {}) {
  return String(texto).replace(/\{(\w+)\}/g, (todo, clave) => {
    const valor = datos[clave];
    if (valor !== undefined && valor !== null && String(valor).trim() !== "")
      return String(valor).trim();
    return PENDIENTES[clave] ?? todo;
  });
}

/** Datos obligatorios que faltan en un texto (para avisar "completá tu CUIT en Tus datos"). */
export function faltantes(texto, datos = {}) {
  const usados = [...String(texto).matchAll(/\{(\w+)\}/g)].map((m) => m[1]);
  return [...new Set(usados)].filter(
    (c) => OBLIGATORIOS.includes(c) && !String(datos[c] ?? "").trim(),
  );
}
