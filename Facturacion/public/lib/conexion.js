// Lógica pura del asistente "Conectar con ARCA" (sin DOM): en qué paso arrancar, qué hacer en ARCA
// según el ambiente y la revisión del certificado pegado. El servidor y la BD validan de nuevo.

export const PASOS_CONEXION = [
  { numero: 1, titulo: "Tu CUIT" },
  { numero: 2, titulo: "Pedí el certificado en ARCA" },
  { numero: 3, titulo: "Cargá el certificado" },
  { numero: 4, titulo: "Probá la conexión y confirmá tus datos" },
  { numero: 5, titulo: "Factura de prueba" },
];

export const URL_INGRESO_ARCA = "https://auth.afip.gob.ar/contribuyente_/login.xhtml";

/**
 * Paso en el que conviene arrancar según lo que ya está hecho.
 * @param {{ config?: object, certificado?: object }} estado config = GET /api/configuracion;
 *   certificado = el Estado del ambiente actual de GET /api/certificados
 */
export function pasoInicial({ config, certificado } = {}) {
  if (!config?.cuit) return 1;
  const c = certificado ?? {};
  if (!c.certificado || Number(c.dias_para_vencer) < 0) return c.csr ? 3 : 2;
  if (c.cuit && c.cuit !== config.cuit) return 2; // certificado de otro CUIT: pedir uno nuevo
  return 4;
}

/** true si ya está todo para facturar (certificado del CUIT y configuración completa). */
export function conectado({ config, certificado } = {}) {
  return pasoInicial({ config, certificado }) === 4 && Boolean(config?.completa);
}

/**
 * Qué hacer en ARCA para obtener el certificado y autorizarlo, por ambiente.
 * Cada paso: { texto, detalle?, enlace? }. `seccion` = id del tutorial con las imágenes.
 */
export function pasosEnArca(ambiente, { alias } = {}) {
  const nombreAlias = alias || "el alias que elegiste";
  if (ambiente === "produccion") {
    return {
      seccion: "prod-certificado",
      pasos: [
        {
          texto: "Entrá a ARCA con tu CUIT y clave fiscal (nivel 3 o más).",
          enlace: URL_INGRESO_ARCA,
        },
        {
          texto: 'Abrí el servicio "Administración de Certificados Digitales".',
          detalle:
            'Si no aparece, adherilo en "Administrador de Relaciones de Clave Fiscal" → "Adherir servicio".',
        },
        {
          texto: `Tocá "Agregar alias", escribí ${nombreAlias} y subí el archivo pedido.csr (o pegá el pedido).`,
        },
        {
          texto: "Descargá el certificado (.crt) que te da ARCA y cargalo en el paso 3.",
        },
        {
          texto:
            'En "Administrador de Relaciones de Clave Fiscal" → "Nueva relación" → ARCA → WebServices → "Facturación Electrónica": elegí como representante el alias del certificado.',
          detalle:
            'Hacé lo mismo con "Constancia de Inscripción" para que el programa traiga solo los datos de los clientes.',
        },
        {
          texto:
            'En "Administración de puntos de venta y domicilios" creá un punto de venta con el sistema "Factura Electrónica - Web Services" (anotá el número).',
        },
      ],
    };
  }
  return {
    seccion: "arca-ingresar",
    pasos: [
      {
        texto: "Entrá a ARCA con tu CUIT y clave fiscal.",
        enlace: URL_INGRESO_ARCA,
      },
      {
        texto:
          'Abrí "WSASS - Autogestión Certificados Homologación" (el servicio de pruebas de ARCA).',
        detalle:
          'Si no aparece, adherilo en "Administrador de Relaciones de Clave Fiscal" → "Adherir servicio" → ARCA → Servicios interactivos → WSASS.',
      },
      {
        texto: `En WSASS tocá "Nuevo Certificado": nombre ${nombreAlias}, pegá el pedido (CSR) y tocá "Crear DN y obtener certificado".`,
        detalle: "Abajo aparece el certificado: copialo entero y pegalo en el paso 3.",
      },
      {
        texto:
          'En WSASS tocá "Crear autorización a servicio": elegí tu certificado y el servicio "wsfe" (Facturación Electrónica).',
      },
      {
        texto:
          'Repetí "Crear autorización a servicio" con "ws_sr_constancia_inscripcion" (para traer solos los datos por CUIT).',
      },
    ],
  };
}

const PEM_CERTIFICADO = /-----BEGIN CERTIFICATE-----[\s\S]+?-----END CERTIFICATE-----/;

/**
 * Revisa el certificado pegado o leído de un archivo. Devuelve { certificado } (el PEM limpio) o
 * { error } con qué hacer. Si pegan la clave o el pedido por error, lo dice.
 */
export function revisarCertificado(texto) {
  const t = String(texto ?? "").trim();
  if (!t) return { error: "Pegá el certificado que te dio ARCA o elegí el archivo .crt." };
  if (/PRIVATE KEY/.test(t))
    return {
      error:
        "Eso es la clave privada, no el certificado. La clave no se pega en ningún lado: pegá el certificado que te dio ARCA.",
    };
  if (/CERTIFICATE REQUEST/.test(t))
    return {
      error:
        "Eso es el pedido (CSR) que se le manda a ARCA. Pegá lo que ARCA te devolvió: empieza con -----BEGIN CERTIFICATE-----.",
    };
  const pem = t.match(PEM_CERTIFICADO);
  if (!pem)
    return {
      error:
        "No parece un certificado: tiene que empezar con -----BEGIN CERTIFICATE----- y terminar con -----END CERTIFICATE-----. Copialo entero.",
    };
  return { certificado: `${pem[0]}\n` };
}

/** El alias: solo letras y números (lo exige ARCA). */
export function aliasValido(alias) {
  return /^[A-Za-z0-9]{1,50}$/.test(String(alias ?? "").trim());
}

/** Alias propuesto: "factura" + CUIT (+ "prueba" en homologación). */
export function aliasPropuesto(ambiente, cuit) {
  const base = `factura${String(cuit ?? "").replace(/\D/g, "")}`;
  return ambiente === "produccion" ? base : `${base}prueba`;
}

/** Faltantes de GET /api/estado que resuelve el asistente "Conectar con ARCA". */
export const FALTA_CONECTAR = ["certificado", "emisor", "punto_venta"];

/** "conectar" si falta conectar con ARCA (la app arranca ahí); si no, null. */
export function rutaInicial(estado) {
  const falta = Array.isArray(estado?.falta) ? estado.falta : [];
  return falta.some((f) => FALTA_CONECTAR.includes(f)) ? "conectar" : null;
}
