// Errores comunes de ARCA explicados en español simple (para el usuario, no para el programador).
//
// Fuentes (verificadas el 2026-12-09):
// - WSFEv1, "Manual para el desarrollador — RG 4291, Proyecto FE v4.8", revisión del 01/12/2026
//   (https://www.arca.gob.ar/ws/documentacion/manuales/manual-desarrollador-ARCA-COMPG.pdf):
//   errores generales 500/501/502 y 600/601/602; FECAESolicitar 10004/10006 (punto de venta),
//   10013 (Factura A con CUIT), 10015 (documento del receptor), 10016 (número/fecha), 10048 (ImpTotal),
//   10242/10243/10245/10246 (Condición frente al IVA del receptor, obligatoria por la RG 5616; la v4.8
//   ajusta 10245 y 10246), 10238/10247 (CUIT del receptor), 10017/10041 (receptor de la Factura A en el
//   padrón); FECompUltimoAutorizado 11002 (punto de venta no habilitado en el WS).
// - WSAA, "Manual del Desarrollador, Publicación 20.2.19" (https://www.afip.gob.ar/ws/WSAA/WSAAmanualDev.pdf),
//   cap. 10 (FAQ): "Certificado no emitido por AC de confianza", "Computador no autorizado a acceder al
//   servicio", "El CEE ya posee un TA valido…", "El tiempo de expiración es inferior a la hora actual",
//   "Firma inválida o algoritmo no soportado".
//
// Cada entrada: `codigo` (el de ARCA, o un nombre propio si ARCA no da número), `titulo`, `explicacion`,
// `solucion` y `coincide` (expresiones que reconocen el texto del error cuando no viene el código).

export const ERRORES_ARCA = [
  {
    codigo: "certificado_vencido",
    titulo: "El certificado de ARCA está vencido",
    explicacion:
      "El certificado que habilita a este programa a facturar tiene fecha de vencimiento y ya pasó. ARCA no deja entrar con un certificado vencido.",
    solucion:
      "Pedí un certificado nuevo en ARCA (con el mismo pedido CSR o uno nuevo) y subilo en Configuración → Certificados.",
    coincide: [/cms\.cert\.expired/i, /certificado.*(vencido|expirado)/i, /certificate.*expired/i],
  },
  {
    codigo: "cms.cert.untrusted",
    titulo: "El certificado no corresponde a este ambiente",
    explicacion:
      "ARCA no reconoce el certificado: o no lo emitió ARCA, o es de homologación y se está usando en producción (o al revés). Cada ambiente necesita su propio certificado.",
    solucion:
      'Revisá que en Configuración → Certificados esté cargado el certificado del ambiente que estás usando (el de homologación sale de WSASS; el de producción, de "Administración de Certificados Digitales").',
    coincide: [
      /cms\.cert\.untrusted/i,
      /no emitido por AC de confianza/i,
      /Computador no autorizado a acceder a los servicios/i,
    ],
  },
  {
    codigo: "coe.notAuthorized",
    titulo: "El certificado no está autorizado para este servicio",
    explicacion:
      "El certificado es válido, pero en ARCA todavía no se le dio permiso para usar la facturación electrónica (wsfe) o la consulta de CUIT (ws_sr_constancia_inscripcion).",
    solucion:
      'En homologación: en WSASS, "Crear autorización a servicio" para wsfe y para ws_sr_constancia_inscripcion. En producción: Administrador de Relaciones de Clave Fiscal → Nueva relación → el servicio, con el alias del certificado como representante.',
    coincide: [
      /coe\.notAuthorized/i,
      /Computador no autorizado a acceder al servicio/i,
      /no autorizado a realizar esta operaci/i,
    ],
  },
  {
    codigo: "coe.alreadyAuthenticated",
    titulo: "ARCA ya entregó un permiso de acceso hace poco",
    explicacion:
      "Se pidió un nuevo permiso de acceso (ticket) a ARCA antes de tiempo: ARCA rechaza pedidos repetidos durante unos minutos (2 en producción, 10 en homologación).",
    solucion:
      "Esperá unos minutos y probá de nuevo. No borres la carpeta certs/tickets: ahí se guarda el permiso vigente.",
    coincide: [/coe\.alreadyAuthenticated/i, /ya posee un TA valido/i],
  },
  {
    codigo: "hora_pc",
    titulo: "La hora de la PC no coincide con la de ARCA",
    explicacion:
      "ARCA rechaza el pedido de acceso porque la fecha u hora de esta PC está atrasada o adelantada, o la zona horaria no es la de Argentina.",
    solucion:
      'En Windows: Configuración → Hora e idioma → activá "Establecer la hora automáticamente" y elegí la zona (UTC-03:00) Buenos Aires.',
    coincide: [/expiraci[oó]n es inferior a la hora actual/i, /generationTime/i],
  },
  {
    codigo: "cms.sign.invalid",
    titulo: "La clave no corresponde al certificado",
    explicacion:
      "La firma del pedido a ARCA no es válida: normalmente la clave privada (.key) no es la que se usó para pedir el certificado, o el certificado es de otro ambiente.",
    solucion:
      "Subí de nuevo el certificado junto con la clave .key con la que generaste el pedido (CSR). Si perdiste esa clave, generá una nueva y pedí otro certificado.",
    coincide: [/cms\.sign\.invalid/i, /cms\.bad/i, /Firma inv[aá]lida/i],
  },
  {
    codigo: "600",
    titulo: "ARCA no reconoce el permiso de acceso",
    explicacion:
      "El permiso de acceso (token) no corresponde al CUIT del emisor, o el certificado no está asociado a ese CUIT.",
    solucion:
      "Revisá que el CUIT de Configuración sea el mismo del certificado y que el certificado esté autorizado para wsfe. Si cambiaste el certificado, esperá unos minutos y probá de nuevo.",
    coincide: [/ValidacionDeToken/i, /No apareci[oó] CUIT en lista de relaciones/i],
  },
  {
    codigo: "10004",
    titulo: "El punto de venta no está habilitado para facturar por web services",
    explicacion:
      'El punto de venta configurado no existe en ARCA o no es del tipo "Factura Electrónica - Web Services" (RECE).',
    solucion:
      'En ARCA: "Administración de puntos de venta y domicilios" → crear un punto de venta con el sistema "Factura Electrónica - Web Services" y poner ese número en Configuración.',
    coincide: [
      /punto de venta.*no se encuentra habilitado/i,
      /punto de venta informado debe estar dado de alta/i,
    ],
  },
  {
    codigo: "11002",
    titulo: "El punto de venta no está habilitado en este servicio",
    explicacion:
      "ARCA no tiene ese punto de venta habilitado para la facturación electrónica por web services.",
    solucion:
      'Creá el punto de venta en "Administración de puntos de venta y domicilios" con el sistema "Factura Electrónica - Web Services" y cargá su número en Configuración.',
    coincide: [],
  },
  {
    codigo: "10006",
    titulo: "El número de punto de venta no es válido",
    explicacion: "El punto de venta tiene que ser un número entre 1 y 99998.",
    solucion: "Corregí el punto de venta en Configuración.",
    coincide: [],
  },
  {
    codigo: "10013",
    titulo: "La Factura A necesita el CUIT del cliente",
    explicacion: "En una Factura A el cliente se identifica siempre con su CUIT.",
    solucion: "Elegí un cliente con CUIT o hacé Factura B.",
    coincide: [],
  },
  {
    codigo: "10015",
    titulo: "Falta identificar al cliente o su documento no es válido",
    explicacion:
      "El tipo o el número de documento del cliente no son válidos, o el importe es alto y ARCA exige identificar al consumidor final.",
    solucion: "Elegí un cliente con CUIT o DNI correcto (revisalo en Clientes) y volvé a facturar.",
    coincide: [],
  },
  {
    codigo: "10016",
    titulo: "El número o la fecha no son los que espera ARCA",
    explicacion:
      "El número tiene que ser el siguiente al último autorizado y la fecha no puede ser anterior a la del último comprobante ni estar fuera del margen permitido (10 días para servicios).",
    solucion:
      "Volvé a intentar: el programa pide de nuevo el último número. Si sigue fallando, revisá que la fecha de la PC sea la correcta y que nadie esté facturando con el mismo punto de venta desde otro sistema.",
    coincide: [/no se corresponde con el pr[oó]ximo a autorizar/i],
  },
  {
    codigo: "10048",
    titulo: "El importe total no cierra",
    explicacion:
      "El total de la factura tiene que ser exactamente la suma del neto, el IVA y los otros importes. Hubo una diferencia de centavos.",
    solucion:
      "Volvé a preparar la factura. Si se repite, avisá al administrador del sistema (los importes los calcula la base de datos).",
    coincide: [/ImpTotal.*debe ser igual a la suma/i],
  },
  {
    codigo: "10242",
    titulo: "La condición frente al IVA del cliente no es válida",
    explicacion: "ARCA no acepta el valor informado como condición frente al IVA del cliente.",
    solucion:
      'Revisá la condición frente al IVA del cliente en Clientes (podés usar "Buscar en ARCA").',
    coincide: [],
  },
  {
    codigo: "10243",
    titulo: "La condición frente al IVA no corresponde a esta factura",
    explicacion:
      "La condición frente al IVA del cliente no se puede usar con este tipo de factura (por ejemplo, un consumidor final en una Factura A).",
    solucion:
      "Responsable Inscripto y Monotributo llevan Factura A; Consumidor Final, Exento e IVA No Alcanzado llevan Factura B. Corregí el cliente o el tipo de factura.",
    coincide: [],
  },
  {
    codigo: "10245",
    titulo: "Falta la condición frente al IVA del cliente",
    explicacion:
      "Desde la Resolución General 5616 la condición frente al IVA del receptor es obligatoria en todas las facturas.",
    solucion: "Cargá la condición frente al IVA del cliente en Clientes y volvé a facturar.",
    coincide: [],
  },
  {
    codigo: "10246",
    titulo: "Falta la condición frente al IVA del cliente",
    explicacion:
      "Desde la Resolución General 5616 la condición frente al IVA del receptor es obligatoria en todas las facturas.",
    solucion: "Cargá la condición frente al IVA del cliente en Clientes y volvé a facturar.",
    coincide: [/Condici[oó]n Frente al IVA del receptor es obligatori/i],
  },
  {
    codigo: "10238",
    titulo: "El CUIT del cliente no existe",
    explicacion: "ARCA no encuentra el CUIT del cliente en su padrón.",
    solucion: 'Revisá los 11 números del CUIT del cliente (podés usar "Buscar en ARCA").',
    coincide: [/CUIT receptora ingresada no existe/i],
  },
  {
    codigo: "10247",
    titulo: "El CUIT del cliente está inactivo o no es válido",
    explicacion: "ARCA tiene el CUIT del cliente como inactivo o inválido.",
    solucion:
      "Confirmá el CUIT con el cliente. Si está inactivo, facturale como consumidor final (Factura B).",
    coincide: [/CUIT receptora informada est[aá] inactiva/i],
  },
  {
    codigo: "10017",
    titulo: "El cliente de la Factura A no figura activo en ARCA",
    explicacion:
      "Para la Factura A el CUIT del cliente tiene que estar activo en el padrón de ARCA.",
    solucion:
      'Revisá el CUIT del cliente con "Buscar en ARCA". Si no está activo, corresponde Factura B.',
    coincide: [],
  },
  {
    codigo: "10041",
    titulo: "El cliente de la Factura A no figura activo en ARCA",
    explicacion:
      "Para la Factura A el CUIT del cliente tiene que estar activo en el padrón de ARCA.",
    solucion:
      'Revisá el CUIT del cliente con "Buscar en ARCA". Si no está activo, corresponde Factura B.',
    coincide: [],
  },
  {
    codigo: "500",
    titulo: "ARCA tiene un problema interno",
    explicacion:
      "El servicio de ARCA respondió con un error propio (no es un problema de tus datos).",
    solucion:
      "Esperá unos minutos y reintentá. La venta sigue sin facturar hasta que ARCA responda bien.",
    coincide: [/Error interno de aplicaci[oó]n/i, /Error interno de base de datos/i],
  },
  {
    codigo: "501",
    titulo: "ARCA tiene un problema interno",
    explicacion:
      "El servicio de ARCA respondió con un error propio (no es un problema de tus datos).",
    solucion:
      "Esperá unos minutos y reintentá. La venta sigue sin facturar hasta que ARCA responda bien.",
    coincide: [],
  },
  {
    codigo: "502",
    titulo: "ARCA tiene un problema interno",
    explicacion:
      "El servicio de ARCA respondió con un error propio (no es un problema de tus datos).",
    solucion:
      "Esperá unos minutos y reintentá. La venta sigue sin facturar hasta que ARCA responda bien.",
    coincide: [],
  },
  {
    codigo: "sin_conexion",
    titulo: "No hay conexión con ARCA",
    explicacion:
      'No se pudo hablar con ARCA: se cortó internet o ARCA no responde. Si la factura ya se había mandado, queda "a confirmar" y el programa consulta a ARCA antes de pedir otro número (nunca se factura dos veces).',
    solucion: 'Revisá la conexión a internet y tocá "Reintentar" en el Historial en unos minutos.',
    coincide: [
      /ECONNRESET|ECONNREFUSED|ETIMEDOUT|ENOTFOUND|EAI_AGAIN|socket hang up|timeout|network|fetch failed/i,
    ],
  },
  {
    codigo: "a_confirmar",
    titulo: "ARCA todavía no confirma la factura",
    explicacion:
      "La factura se mandó pero la respuesta no llegó. Hasta confirmarla con ARCA no se pide otro número para ese tipo de comprobante.",
    solucion:
      'Tocá "Reintentar" en el Historial en unos minutos: el programa consulta a ARCA y la confirma o la vuelve a mandar.',
    coincide: [/a confirmar/i, /reintent[aá] en unos minutos/i],
  },
];

const POR_CODIGO = new Map(ERRORES_ARCA.map((e) => [String(e.codigo), e]));

/** Tabla para la pantalla "Errores comunes" (sin las expresiones internas). */
export function tablaErrores() {
  return ERRORES_ARCA.map(({ codigo, titulo, explicacion, solucion }) => ({
    codigo,
    titulo,
    explicacion,
    solucion,
  }));
}

function aLista(valor) {
  if (valor == null) return [];
  return Array.isArray(valor) ? valor : [valor];
}

/** Busca la entrada que explica un código o un texto. */
export function buscarError({ codigo, texto } = {}) {
  if (codigo != null && POR_CODIGO.has(String(codigo))) return POR_CODIGO.get(String(codigo));
  if (texto) {
    for (const e of ERRORES_ARCA) {
      if (e.coincide.some((re) => re.test(String(texto)))) return e;
    }
  }
  return null;
}

/**
 * Explicación simple de una respuesta con errores: `errores` y `observaciones` = [{code, msg}] de ARCA,
 * `mensaje` = texto libre (excepción, aviso). Devuelve null si no hay nada que explicar.
 */
export function explicar({ errores, observaciones, mensaje } = {}) {
  const items = [...aLista(errores), ...aLista(observaciones)];
  const vistas = new Set();
  const partes = [];
  for (const item of items) {
    const codigo = item?.code ?? item?.Code ?? item?.codigo;
    const texto = item?.msg ?? item?.Msg ?? item?.mensaje;
    const e = buscarError({ codigo, texto });
    if (e && !vistas.has(e.titulo)) {
      vistas.add(e.titulo);
      partes.push(`${e.explicacion} ${e.solucion}`);
    }
  }
  if (mensaje) {
    // Códigos que vienen dentro del texto, como "(11002) El punto de venta…".
    const codigos = [...String(mensaje).matchAll(/\((\d{3,5})\)/g)].map((m) => m[1]);
    const encontradas = [
      ...codigos.map((codigo) => buscarError({ codigo })),
      buscarError({ texto: mensaje }),
    ];
    for (const e of encontradas) {
      if (e && !vistas.has(e.titulo)) {
        vistas.add(e.titulo);
        partes.push(`${e.explicacion} ${e.solucion}`);
      }
    }
  }
  if (partes.length > 0) return partes.join(" ");
  if (items.length > 0) {
    return "ARCA no aceptó el comprobante por el motivo que figura arriba. Revisá los datos del cliente y de la configuración y volvé a intentar.";
  }
  return null;
}

/**
 * Tapa en un texto todo bloque PEM, el token y la firma (sign) de ARCA —como etiqueta XML, con o sin
 * prefijo de espacio de nombres y atributos (`<a:token xmlns:a="…">`), escapada (`&lt;token&gt;`) o
 * como clave JSON— y la contraseña de una cadena de conexión postgresql://. Nunca van a los logs ni a
 * las respuestas.
 */
export function taparSecretos(texto) {
  return String(texto ?? "")
    .replace(/-----BEGIN [^-]+-----[\s\S]*?-----END [^-]+-----/g, "[PEM oculto]")
    .replace(
      /(<\s*(?:[\w.-]+:)?(token|sign)\b[^>]*>)[\s\S]*?(<\s*\/\s*(?:[\w.-]+:)?\2\s*>)/gi,
      "$1[oculto]$3",
    )
    .replace(
      /(&lt;\s*(?:[\w.-]+:)?(token|sign)\b(?:(?!&gt;)[\s\S])*&gt;)[\s\S]*?(&lt;\s*\/\s*(?:[\w.-]+:)?\2\s*&gt;)/gi,
      "$1[oculto]$3",
    )
    .replace(/("?(?:[\w.-]+:)?(?:token|sign)"?\s*[:=]\s*"?)[A-Za-z0-9+/=]{20,}/gi, "$1[oculto]")
    .replace(/(postgres(?:ql)?:\/\/[^:/@\s]+:)[^@\s]+@/gi, "$1[oculto]@");
}

/** `taparSecretos` y cortado a 2000 caracteres (mensajes de error y del servidor). */
export function sanear(texto) {
  return taparSecretos(texto).slice(0, 2000);
}

/** Mensaje + explicación de una excepción (red, WSAA, SDK). */
export function explicarExcepcion(error) {
  const mensaje = sanear(error?.message ?? error);
  const e =
    buscarError({ codigo: error?.code, texto: mensaje }) ??
    buscarError({ texto: String(error?.code ?? "") });
  return {
    mensaje,
    explicacion: e
      ? `${e.explicacion} ${e.solucion}`
      : 'ARCA respondió con un error inesperado. Probá de nuevo en unos minutos y, si se repite, corré "Verificar todo".',
  };
}
