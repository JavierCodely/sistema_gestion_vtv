// Generador de ilustraciones SVG que imitan las pantallas de ARCA, de Windows y de esta app, con
// recuadros rojos numerados y flechas que marcan dónde tocar. Módulo puro: devuelve texto SVG.
// Se reemplazan por capturas reales en tutorial/capturas/NN-nombre.png (ver capturas/LEEME.md).

import { escaparHtml as e } from "../lib/formato.js";

const C = {
  azul: "#1f3f77",
  celeste: "#2f9bd6",
  fondo: "#f4f6f9",
  borde: "#c5ccd6",
  texto: "#1f2937",
  suave: "#6b7280",
  rojo: "#dc2626",
  verde: "#16a34a",
  amarillo: "#facc15",
  blanco: "#ffffff",
};
const LETRA = "Segoe UI, Arial, Helvetica, sans-serif";

// --- Primitivas ---------------------------------------------------------------------------------

export function texto(
  x,
  y,
  t,
  { tam = 14, peso = 400, color = C.texto, ancla = "start", mono = false } = {},
) {
  return `<text x="${x}" y="${y}" font-family="${mono ? "Consolas, Courier New, monospace" : LETRA}" font-size="${tam}" font-weight="${peso}" fill="${color}" text-anchor="${ancla}">${e(t)}</text>`;
}

export function caja(
  x,
  y,
  w,
  h,
  { relleno = C.blanco, borde = C.borde, radio = 4, grosor = 1 } = {},
) {
  return `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${radio}" fill="${relleno}" stroke="${borde}" stroke-width="${grosor}"/>`;
}

export function boton(x, y, w, h, t, { primario = false, color } = {}) {
  const fondo = color ?? (primario ? C.celeste : C.blanco);
  return (
    caja(x, y, w, h, { relleno: fondo, borde: primario || color ? fondo : C.borde, radio: 5 }) +
    texto(x + w / 2, y + h / 2 + 5, t, {
      tam: 13,
      peso: 600,
      color: primario || color ? C.blanco : C.texto,
      ancla: "middle",
    })
  );
}

export function campo(x, y, w, etiqueta, valor = "", { alto = 30 } = {}) {
  return (
    texto(x, y - 6, etiqueta, { tam: 12, color: C.suave }) +
    caja(x, y, w, alto, { radio: 3 }) +
    texto(x + 8, y + alto / 2 + 5, valor, { tam: 13, mono: true })
  );
}

/** Recuadro rojo con el número del paso. */
export function marca(n, x, y, w, h) {
  return (
    `<g class="marca" data-numero="${n}">` +
    `<rect x="${x - 4}" y="${y - 4}" width="${w + 8}" height="${h + 8}" rx="6" fill="none" stroke="${C.rojo}" stroke-width="3"/>` +
    `<circle cx="${x - 4}" cy="${y - 4}" r="13" fill="${C.rojo}"/>` +
    texto(x - 4, y + 1, String(n), { tam: 14, peso: 700, color: C.blanco, ancla: "middle" }) +
    `</g>`
  );
}

/** Flecha roja (punta dibujada, sin ids para que no choquen varios SVG en la página). */
export function flecha(x1, y1, x2, y2) {
  const ang = Math.atan2(y2 - y1, x2 - x1);
  const p = (a, d) =>
    `${(x2 - d * Math.cos(ang + a)).toFixed(1)},${(y2 - d * Math.sin(ang + a)).toFixed(1)}`;
  return (
    `<g class="flecha"><line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" stroke="${C.rojo}" stroke-width="3" stroke-linecap="round"/>` +
    `<polygon points="${x2},${y2} ${p(0.45, 14)} ${p(-0.45, 14)}" fill="${C.rojo}"/></g>`
  );
}

/** Ventana de navegador con la barra de direcciones. */
export function ventana({ titulo, url, cuerpo, alto = 500 }) {
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 800 ${alto}" role="img" aria-label="${e(titulo)}" class="ilustracion">
<title>${e(titulo)}</title>
${caja(0, 0, 800, alto, { relleno: C.fondo, borde: "#9aa3af", radio: 8 })}
<rect x="1" y="1" width="798" height="34" rx="8" fill="#e5e7eb"/>
<circle cx="18" cy="18" r="6" fill="#ef4444"/><circle cx="36" cy="18" r="6" fill="#f59e0b"/><circle cx="54" cy="18" r="6" fill="#22c55e"/>
${caja(80, 7, 620, 22, { radio: 11 })}
${texto(95, 23, url, { tam: 12, color: C.suave })}
${cuerpo}
</svg>`;
}

/** Encabezado azul de ARCA con el usuario a la derecha. */
export function encabezadoArca(subtitulo, d = {}) {
  return (
    `<rect x="1" y="35" width="798" height="56" fill="${C.azul}"/>` +
    texto(24, 70, "ARCA", { tam: 26, peso: 800, color: C.blanco }) +
    texto(110, 60, "Agencia de Recaudación", { tam: 11, color: "#cfe3ff" }) +
    texto(110, 75, "y Control Aduanero", { tam: 11, color: "#cfe3ff" }) +
    (subtitulo ? texto(260, 69, subtitulo, { tam: 16, peso: 600, color: C.blanco }) : "") +
    texto(776, 60, (d.razon_social || "TU RAZÓN SOCIAL").toUpperCase(), {
      tam: 11,
      color: C.blanco,
      ancla: "end",
    }) +
    texto(776, 76, `CUIT ${d.cuit || "20XXXXXXXXX"}`, { tam: 11, color: "#cfe3ff", ancla: "end" })
  );
}

/** Encabezado de la propia app de facturación. */
function encabezadoApp(pantalla) {
  return (
    `<rect x="1" y="35" width="798" height="44" fill="#14532d"/>` +
    texto(20, 63, "Facturación VTV", { tam: 16, peso: 700, color: C.blanco }) +
    caja(170, 47, 190, 22, { relleno: C.amarillo, borde: C.amarillo, radio: 11 }) +
    texto(265, 62, "🧪 HOMOLOGACIÓN (pruebas)", { tam: 11, peso: 700, ancla: "middle" }) +
    texto(
      20,
      104,
      [
        "Ventas",
        "Clientes",
        "Historial",
        "Notas de crédito",
        "Configuración",
        "Verificar",
        "📘 Tutorial",
      ].join("   ·   "),
      { tam: 12, color: C.suave },
    ) +
    texto(20, 136, pantalla, { tam: 20, peso: 700 })
  );
}

function consola(titulo, lineas) {
  const cuerpo = lineas
    .map((l, i) => texto(24, 80 + i * 22, l, { tam: 13, color: "#d1fae5", mono: true }))
    .join("");
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 800 320" role="img" aria-label="${e(titulo)}" class="ilustracion">
<title>${e(titulo)}</title>
${caja(0, 0, 800, 320, { relleno: "#111827", borde: "#374151", radio: 8 })}
<rect x="1" y="1" width="798" height="30" rx="8" fill="#374151"/>
${texto(16, 21, titulo, { tam: 12, color: "#e5e7eb" })}
${cuerpo}
</svg>`;
}

// --- Escenas ------------------------------------------------------------------------------------

const ESCENAS = {
  "intro-requisitos": () =>
    ventana({
      titulo: "Lo que necesitás antes de empezar",
      url: "Lista de requisitos",
      alto: 420,
      cuerpo: [
        ["🔑", "Clave fiscal nivel 3", "del titular del CUIT que factura"],
        ["🧾", "CUIT del emisor", "Responsable Inscripto (emite A y B)"],
        ["💻", "Esta PC con Node instalado", "y el programa de facturación abierto"],
        ["🖨️", "Impresora térmica", "de 80 mm (o 58 mm) con su driver"],
      ]
        .map(([ic, t1, t2], i) => {
          const y = 60 + i * 88;
          return (
            caja(40, y, 720, 72, { radio: 10 }) +
            texto(80, y + 46, ic, { tam: 30, ancla: "middle" }) +
            texto(120, y + 32, t1, { tam: 18, peso: 700 }) +
            texto(120, y + 54, t2, { tam: 13, color: C.suave }) +
            marca(i + 1, 40, y, 720, 72)
          );
        })
        .join(""),
    }),

  "intro-modos": () =>
    ventana({
      titulo: "Homologación y producción",
      url: "Dos modos de trabajo",
      alto: 380,
      cuerpo:
        caja(40, 70, 340, 270, { relleno: "#fef9c3", borde: C.amarillo, radio: 12 }) +
        texto(210, 115, "🧪 HOMOLOGACIÓN", { tam: 22, peso: 800, ancla: "middle" }) +
        texto(210, 150, "Pruebas. Sin validez fiscal.", { tam: 14, ancla: "middle" }) +
        texto(210, 180, "Certificado de WSASS.", { tam: 14, ancla: "middle" }) +
        texto(210, 210, "Podés equivocarte tranquilo.", { tam: 14, ancla: "middle" }) +
        caja(420, 70, 340, 270, { relleno: "#dcfce7", borde: C.verde, radio: 12 }) +
        texto(590, 115, "✅ PRODUCCIÓN", { tam: 22, peso: 800, ancla: "middle" }) +
        texto(590, 150, "Facturas reales, con validez.", { tam: 14, ancla: "middle" }) +
        texto(590, 180, "Certificado de producción.", { tam: 14, ancla: "middle" }) +
        texto(590, 210, "Se activa al final, desde la app.", { tam: 14, ancla: "middle" }) +
        flecha(385, 205, 415, 205) +
        marca(1, 40, 70, 340, 270),
    }),

  "csr-consola": (d) =>
    consola("Símbolo del sistema (o Git Bash) — carpeta Facturacion\\certs", [
      "> openssl genrsa -out clave.key 2048",
      "Generating RSA private key, 2048 bit long modulus",
      `> openssl req -new -key clave.key -subj "/C=AR/O=${d.razon_social || "RAZON SOCIAL"}/`,
      `      CN=${d.alias || "alias"}/serialNumber=CUIT ${d.cuit || "20XXXXXXXXX"}" -out pedido.csr`,
      "> dir",
      "clave.key    pedido.csr      ← dos archivos nuevos",
    ]),

  "clave-segura": () =>
    ventana({
      titulo: "La clave privada no se comparte",
      url: "Copia de seguridad",
      alto: 360,
      cuerpo:
        caja(60, 70, 300, 240, { relleno: "#fee2e2", borde: C.rojo, radio: 12 }) +
        texto(210, 140, "🔑 clave.key", { tam: 24, peso: 800, ancla: "middle" }) +
        texto(210, 185, "NO por WhatsApp", { tam: 15, ancla: "middle", color: C.rojo }) +
        texto(210, 210, "NO por mail", { tam: 15, ancla: "middle", color: C.rojo }) +
        texto(210, 235, "NO a nadie", { tam: 15, ancla: "middle", color: C.rojo }) +
        flecha(370, 190, 440, 190) +
        caja(450, 70, 290, 240, { relleno: "#dcfce7", borde: C.verde, radio: 12 }) +
        texto(595, 140, "💾 Copia", { tam: 24, peso: 800, ancla: "middle" }) +
        texto(595, 185, "Pendrive guardado", { tam: 15, ancla: "middle" }) +
        texto(595, 210, "o gestor de contraseñas", { tam: 15, ancla: "middle" }) +
        marca(1, 450, 70, 290, 240),
    }),

  "arca-login": (d) =>
    ventana({
      titulo: "Ingreso a ARCA con clave fiscal",
      url: "https://auth.afip.gob.ar/contribuyente_/login.xhtml",
      cuerpo:
        encabezadoArca("", { razon_social: " ", cuit: " " }) +
        caja(230, 120, 340, 330, { radio: 10 }) +
        texto(400, 160, "Ingresar con Clave Fiscal", { tam: 18, peso: 700, ancla: "middle" }) +
        campo(270, 210, 260, "CUIT / CUIL", d.cuit || "20XXXXXXXXX") +
        marca(1, 270, 210, 260, 30) +
        boton(270, 260, 260, 34, "Siguiente", { primario: true }) +
        marca(2, 270, 260, 260, 34) +
        campo(270, 335, 260, "Clave", "••••••••") +
        marca(3, 270, 335, 260, 30) +
        boton(270, 390, 260, 34, "Ingresar", { primario: true }) +
        marca(4, 270, 390, 260, 34),
    }),

  "arca-adherir": () =>
    ventana({
      titulo: "Administrador de Relaciones de Clave Fiscal: adherir servicio",
      url: "https://auth.afip.gob.ar/contribuyente_/... Administrador de Relaciones",
      cuerpo:
        encabezadoArca("Administrador de Relaciones de Clave Fiscal") +
        boton(40, 120, 200, 36, "Adherir servicio", { primario: true }) +
        marca(1, 40, 120, 200, 36) +
        flecha(245, 138, 300, 160) +
        caja(310, 120, 450, 240, { radio: 8 }) +
        texto(330, 150, "Servicios disponibles", { tam: 15, peso: 700 }) +
        texto(330, 185, "▸ ARCA", { tam: 14, peso: 600 }) +
        texto(350, 215, "▸ Servicios interactivos", { tam: 14 }) +
        caja(370, 232, 370, 30, { relleno: "#e0f2fe", borde: C.celeste }) +
        texto(380, 252, "WSASS - Autogestión Certificados Homologación", { tam: 13, peso: 600 }) +
        marca(2, 370, 232, 370, 30) +
        boton(600, 310, 140, 34, "Confirmar", { primario: true }) +
        marca(3, 600, 310, 140, 34) +
        texto(
          40,
          420,
          'Después cerrá sesión y volvé a entrar: el servicio aparece en "Mis servicios".',
          { tam: 13, color: C.suave },
        ),
    }),

  "wsass-nuevo": (d) =>
    ventana({
      titulo: "WSASS: nuevo certificado",
      url: "https://wsass-homo.afip.gob.ar/wsass/portal/main.aspx",
      cuerpo:
        encabezadoArca("WSASS - Autogestión Certificados Homologación", d) +
        caja(20, 105, 180, 370, { relleno: "#eef2f7" }) +
        texto(35, 140, "Nuevo Certificado", { tam: 13, peso: 700, color: C.celeste }) +
        marca(1, 30, 125, 160, 22) +
        texto(35, 175, "Crear autorización", { tam: 13 }) +
        texto(35, 200, "a servicio", { tam: 13 }) +
        texto(35, 235, "Ver autorizaciones", { tam: 13 }) +
        campo(230, 140, 300, "Nombre simbólico del DN (alias)", d.alias || "facturacionvtvprueba") +
        marca(2, 230, 140, 300, 30) +
        texto(230, 200, `CUIT del contribuyente: ${d.cuit || "20XXXXXXXXX"}`, {
          tam: 12,
          color: C.suave,
        }) +
        texto(230, 228, "Solicitud de certificado en formato PKCS#10", {
          tam: 12,
          color: C.suave,
        }) +
        caja(230, 236, 540, 110) +
        texto(240, 258, "-----BEGIN CERTIFICATE REQUEST-----", { tam: 12, mono: true }) +
        texto(240, 278, "MIICyDCCAbACAQAwgYIxCzAJBgNVBAYTAkFSMR…", {
          tam: 12,
          mono: true,
          color: C.suave,
        }) +
        texto(240, 298, "-----END CERTIFICATE REQUEST-----", { tam: 12, mono: true }) +
        marca(3, 230, 236, 540, 110) +
        boton(230, 365, 280, 34, "Crear DN y obtener certificado", { primario: true }) +
        marca(4, 230, 365, 280, 34) +
        texto(230, 430, "Abajo aparece el certificado: copialo entero (de BEGIN a END) → paso 5.", {
          tam: 13,
          color: C.rojo,
          peso: 600,
        }) +
        marca(5, 228, 414, 545, 22),
    }),

  "wsass-autorizacion": (d) =>
    ventana({
      titulo: `WSASS: crear autorización a servicio (${d.servicio || "wsfe"})`,
      url: "https://wsass-homo.afip.gob.ar/wsass/portal/main.aspx",
      cuerpo:
        encabezadoArca("WSASS - Autogestión Certificados Homologación", d) +
        caja(20, 105, 180, 370, { relleno: "#eef2f7" }) +
        texto(35, 140, "Nuevo Certificado", { tam: 13 }) +
        texto(35, 175, "Crear autorización", { tam: 13, peso: 700, color: C.celeste }) +
        texto(35, 195, "a servicio", { tam: 13, peso: 700, color: C.celeste }) +
        marca(1, 30, 160, 160, 42) +
        campo(
          230,
          140,
          320,
          "Nombre simbólico del DN a autorizar",
          d.alias || "facturacionvtvprueba",
        ) +
        marca(2, 230, 140, 320, 30) +
        campo(230, 210, 320, "CUIT representada", d.cuit || "20XXXXXXXXX") +
        marca(3, 230, 210, 320, 30) +
        campo(230, 280, 420, "Servicio al que desea acceder", `${d.servicio || "wsfe"} ▾`) +
        marca(4, 230, 280, 420, 30) +
        boton(230, 350, 280, 34, "Crear autorización de acceso", { primario: true }) +
        marca(5, 230, 350, 280, 34),
    }),

  "arca-certificados": (d) =>
    ventana({
      titulo: "Administración de Certificados Digitales",
      url: "https://auth.afip.gob.ar/contribuyente_/... Administración de Certificados Digitales",
      cuerpo:
        encabezadoArca("Administración de Certificados Digitales", d) +
        boton(40, 120, 180, 34, "Agregar alias", { primario: true }) +
        marca(1, 40, 120, 180, 34) +
        campo(40, 200, 300, "Alias", d.alias_produccion || "facturacionvtv") +
        marca(2, 40, 200, 300, 30) +
        texto(40, 264, "Archivo del pedido (CSR)", { tam: 12, color: C.suave }) +
        boton(40, 272, 200, 32, "Seleccionar archivo") +
        texto(250, 293, "pedido.csr", { tam: 13, mono: true }) +
        marca(3, 40, 272, 280, 32) +
        boton(40, 330, 160, 34, "Agregar alias", { primario: true }) +
        marca(4, 40, 330, 160, 34) +
        caja(400, 120, 370, 120) +
        texto(415, 150, `Alias: ${d.alias_produccion || "facturacionvtv"}`, {
          tam: 14,
          peso: 600,
        }) +
        texto(415, 178, "Certificado válido ✔", { tam: 13, color: C.verde }) +
        boton(415, 195, 120, 30, "Ver") +
        boton(545, 195, 200, 30, "Descargar certificado", { primario: true }) +
        marca(5, 545, 195, 200, 30),
    }),

  "arca-nueva-relacion": (d) =>
    ventana({
      titulo: `Nueva relación: ${d.servicio_nombre || "Facturación Electrónica"}`,
      url: "https://auth.afip.gob.ar/contribuyente_/... Administrador de Relaciones",
      cuerpo:
        encabezadoArca("Administrador de Relaciones de Clave Fiscal", d) +
        boton(40, 115, 170, 34, "Nueva Relación", { primario: true }) +
        marca(1, 40, 115, 170, 34) +
        boton(40, 175, 120, 30, "Buscar") +
        marca(2, 40, 175, 120, 30) +
        texto(180, 195, "ARCA  ›  WebServices  ›", { tam: 14, peso: 600 }) +
        marca(3, 176, 178, 186, 24) +
        caja(380, 176, 300, 28, { relleno: "#e0f2fe", borde: C.celeste }) +
        texto(390, 195, d.servicio_nombre || "Facturación Electrónica", { tam: 13, peso: 600 }) +
        marca(4, 380, 176, 300, 28) +
        texto(40, 260, "Representante", { tam: 13, color: C.suave }) +
        boton(40, 268, 120, 30, "Buscar") +
        caja(175, 268, 320, 30) +
        texto(185, 288, `Computador fiscal: ${d.alias_produccion || "facturacionvtv"}`, {
          tam: 13,
          mono: true,
        }) +
        marca(5, 40, 268, 455, 30) +
        boton(40, 340, 160, 34, "Confirmar", { primario: true }) +
        marca(6, 40, 340, 160, 34),
    }),

  "arca-puntos-venta": (d) =>
    ventana({
      titulo: "Administración de puntos de venta y domicilios",
      url: "https://serviciosweb.afip.gob.ar/... ABM puntos de venta",
      cuerpo:
        encabezadoArca("Administración de puntos de venta y domicilios", d) +
        texto(40, 130, "A/B/M de Puntos de Venta", { tam: 14, peso: 600, color: C.celeste }) +
        marca(1, 36, 114, 190, 22) +
        boton(40, 160, 120, 32, "Agregar…", { primario: true }) +
        marca(2, 40, 160, 120, 32) +
        campo(40, 240, 160, "Número", d.punto_venta || "2") +
        marca(3, 40, 240, 160, 30) +
        campo(230, 240, 400, "Sistema", "Factura Electrónica - Web Services ▾") +
        marca(4, 230, 240, 400, 30) +
        campo(40, 320, 590, "Domicilio", "Seleccioná el domicilio de la planta ▾") +
        marca(5, 40, 320, 590, 30) +
        boton(40, 390, 130, 34, "Aceptar", { primario: true }) +
        marca(6, 40, 390, 130, 34),
    }),

  "arca-mis-comprobantes": (d) =>
    ventana({
      titulo: "Mis Comprobantes: emitidos",
      url: "https://serviciosweb.afip.gob.ar/... Mis Comprobantes",
      cuerpo:
        encabezadoArca("Mis Comprobantes", d) +
        boton(40, 120, 150, 50, "Emitidos", { primario: true }) +
        marca(1, 40, 120, 150, 50) +
        campo(230, 140, 260, "Fecha del comprobante", "09/12/2026 - 09/12/2026") +
        marca(2, 230, 140, 260, 30) +
        boton(510, 140, 110, 30, "Buscar", { primario: true }) +
        caja(40, 210, 720, 110) +
        texto(
          55,
          235,
          "Fecha      Tipo          Pto. Vta  Número   Receptor           Total      CAE",
          { tam: 12, mono: true, color: C.suave },
        ) +
        texto(
          55,
          265,
          "09/12/2026 6 - Factura B  00002     00000001 Consumidor Final   $ 1.000   7612…",
          { tam: 12, mono: true },
        ) +
        marca(3, 50, 250, 700, 24),
    }),

  "windows-driver": () =>
    ventana({
      titulo: "Instalar el driver de la impresora térmica",
      url: "Instalador del fabricante (CD o página del fabricante)",
      alto: 380,
      cuerpo:
        caja(150, 70, 500, 270, { radio: 8 }) +
        `<rect x="151" y="71" width="498" height="34" fill="#dbeafe"/>` +
        texto(170, 94, "Instalación del controlador POS-80", { tam: 14, peso: 700 }) +
        texto(170, 140, "1. Conectá la impresora por USB y prendela.", { tam: 14 }) +
        texto(170, 170, "2. Elegí el puerto USB (USB001).", { tam: 14 }) +
        caja(170, 185, 220, 28) +
        texto(180, 204, "USB001 (Puerto virtual USB) ▾", { tam: 12 }) +
        marca(1, 170, 185, 220, 28) +
        texto(170, 245, "3. Tocá Instalar y esperá el aviso de listo.", { tam: 14 }) +
        boton(470, 285, 160, 36, "Instalar", { primario: true }) +
        marca(2, 470, 285, 160, 36),
    }),

  "windows-papel": () =>
    ventana({
      titulo: "Configurar el papel en Windows",
      url: "Configuración › Bluetooth y dispositivos › Impresoras y escáneres",
      cuerpo:
        texto(30, 80, "Impresoras y escáneres  ›  POS-80", { tam: 18, peso: 700 }) +
        marca(1, 26, 62, 330, 24) +
        texto(30, 130, "Preferencias de impresión", { tam: 14, color: C.celeste, peso: 600 }) +
        marca(2, 26, 114, 200, 22) +
        caja(260, 150, 500, 300, { radio: 8 }) +
        `<rect x="261" y="151" width="498" height="30" fill="#e5e7eb"/>` +
        texto(275, 171, "Preferencias de impresión de POS-80  ›  Papel/Calidad  ›  Avanzado", {
          tam: 12,
          peso: 600,
        }) +
        campo(285, 220, 300, "Tamaño del papel", "80(72.1) x 297 mm ▾") +
        marca(3, 285, 220, 300, 30) +
        campo(285, 290, 300, "Márgenes", "0 mm") +
        marca(4, 285, 290, 300, 30) +
        boton(600, 400, 140, 32, "Aceptar", { primario: true }) +
        marca(5, 600, 400, 140, 32) +
        texto(30, 480, 'Con papel de 58 mm elegí "58(48) x 297 mm".', { tam: 13, color: C.suave }),
    }),

  "chrome-kiosk": () =>
    ventana({
      titulo: "Acceso directo de Chrome con --kiosk-printing",
      url: "Escritorio › clic derecho en el acceso directo › Propiedades",
      cuerpo:
        caja(150, 70, 500, 380, { radio: 8 }) +
        `<rect x="151" y="71" width="498" height="30" fill="#e5e7eb"/>` +
        texto(170, 92, "Propiedades: Facturación VTV", { tam: 13, peso: 600 }) +
        texto(170, 130, "Acceso directo", { tam: 13, peso: 700, color: C.celeste }) +
        marca(1, 166, 114, 110, 22) +
        campo(170, 180, 460, "Destino", '"…\\chrome.exe" --kiosk-printing http://localhost:3000', {
          alto: 34,
        }) +
        marca(2, 170, 180, 460, 34) +
        campo(170, 260, 460, "Iniciar en", "C:\\Program Files\\Google\\Chrome\\Application") +
        boton(370, 400, 120, 32, "Aceptar", { primario: true }) +
        marca(3, 370, 400, 120, 32) +
        texto(170, 350, "La impresora térmica tiene que ser la predeterminada.", {
          tam: 13,
          color: C.rojo,
          peso: 600,
        }),
    }),

  "agente-instalar": () =>
    consola("Símbolo del sistema — agente de impresión (opción B)", [
      "> cd Facturacion\\print-agent",
      "> npm install",
      "added 30 packages",
      "> npm start",
      "Agente de impresión escuchando en http://localhost:9100",
      "Inicio con Windows: clic derecho en instalar-inicio-windows.ps1",
      '  → Ejecutar con PowerShell (crea "Agente de impresion VTV" en Inicio)',
    ]),

  "app-datos": (d) =>
    ventana({
      titulo: "Tus datos para el tutorial",
      url: "http://localhost:3000 — Tutorial",
      cuerpo:
        encabezadoApp("Tus datos") +
        campo(40, 180, 320, "CUIT (11 números, sin guiones)", d.cuit || "") +
        marca(1, 40, 180, 320, 30) +
        campo(400, 180, 360, "Razón social", d.razon_social || "") +
        marca(2, 400, 180, 360, 30) +
        campo(40, 260, 320, "Alias del certificado de pruebas", d.alias || "facturacionvtvprueba") +
        marca(3, 40, 260, 320, 30) +
        campo(
          400,
          260,
          360,
          "Alias del certificado de producción",
          d.alias_produccion || "facturacionvtv",
        ),
    }),

  "app-certificados": (d) =>
    ventana({
      titulo: "Configuración: certificados de ARCA",
      url: "http://localhost:3000/#/configuracion",
      cuerpo:
        encabezadoApp("Configuración › 4. Certificados de ARCA") +
        caja(30, 160, 360, 320, { radio: 8 }) +
        texto(45, 190, d.ambiente === "produccion" ? "Producción" : "Homologación (pruebas)", {
          tam: 16,
          peso: 700,
        }) +
        campo(
          45,
          230,
          330,
          "Alias del certificado",
          d.ambiente === "produccion"
            ? d.alias_produccion || "facturacionvtv"
            : d.alias || "facturacionvtvprueba",
        ) +
        marca(1, 45, 230, 330, 30) +
        boton(45, 280, 260, 34, "Generar clave y pedido (CSR)", { primario: true }) +
        marca(2, 45, 280, 260, 34) +
        boton(45, 335, 240, 30, "⬇️ Descargar pedido.csr") +
        marca(3, 45, 335, 240, 30) +
        boton(45, 380, 330, 30, "⬇️ Descargar clave.key (copia de seguridad)") +
        marca(4, 45, 380, 330, 30) +
        caja(410, 160, 360, 120, { relleno: "#fef3c7", borde: "#f59e0b", radio: 8 }) +
        texto(425, 195, "⚠️ La clave .key no se comparte", { tam: 14, peso: 700 }) +
        texto(425, 222, "nunca y necesita copia de seguridad.", { tam: 13 }),
    }),

  "app-subir": (d) =>
    ventana({
      titulo: "Configuración: subir el certificado",
      url: "http://localhost:3000/#/configuracion",
      cuerpo:
        encabezadoApp("Configuración › 4. Certificados de ARCA") +
        caja(30, 160, 500, 300, { radio: 8 }) +
        texto(
          45,
          190,
          d.ambiente === "produccion" ? "Producción — Paso 2" : "Homologación — Paso 2",
          { tam: 16, peso: 700 },
        ) +
        texto(45, 225, "Certificado (.crt) que descargaste de ARCA", { tam: 12, color: C.suave }) +
        boton(45, 233, 180, 30, "Elegir archivo") +
        texto(235, 253, "certificado.crt", { tam: 13, mono: true }) +
        marca(1, 45, 233, 320, 30) +
        texto(45, 295, "Clave (.key) — solo si NO la generaste con esta app", {
          tam: 12,
          color: C.suave,
        }) +
        boton(45, 303, 180, 30, "Elegir archivo") +
        marca(2, 45, 303, 180, 30) +
        boton(45, 370, 200, 36, "Subir certificado", { primario: true }) +
        marca(3, 45, 370, 200, 36) +
        texto(560, 240, "✅ Certificado cargado", { tam: 14, color: C.verde, peso: 700 }) +
        texto(560, 265, `CUIT ${d.cuit || "20XXXXXXXXX"}`, { tam: 13 }),
    }),

  "app-configuracion": (d) =>
    ventana({
      titulo: "Configuración: datos del emisor",
      url: "http://localhost:3000/#/configuracion",
      cuerpo:
        encabezadoApp("Configuración › 1. Datos del emisor") +
        campo(30, 180, 230, "CUIT del emisor", d.cuit || "") +
        campo(280, 180, 480, "Razón social", d.razon_social || "") +
        campo(30, 250, 480, "Domicilio comercial", "") +
        campo(530, 250, 230, "Ingresos Brutos (IIBB)", "") +
        campo(30, 320, 230, "Inicio de actividades", "dd/mm/aaaa") +
        campo(280, 320, 300, "Condición frente al IVA", "IVA Responsable Inscripto") +
        campo(600, 320, 160, "Punto de venta", d.punto_venta || "") +
        marca(1, 30, 180, 730, 30) +
        marca(2, 30, 250, 730, 30) +
        marca(3, 30, 320, 730, 30) +
        boton(640, 420, 120, 36, "Guardar", { primario: true }) +
        marca(4, 640, 420, 120, 36),
    }),

  "app-ticket": () =>
    ventana({
      titulo: "Configuración: papel y logo",
      url: "http://localhost:3000/#/configuracion",
      cuerpo:
        encabezadoApp("Configuración › 2. Ticket") +
        texto(40, 190, "◉ 80 mm (el más común)      ○ 58 mm", { tam: 15 }) +
        marca(1, 36, 172, 320, 26) +
        texto(40, 250, "Logo (opcional, PNG o JPG, hasta 300 KB)", { tam: 12, color: C.suave }) +
        boton(40, 258, 180, 30, "Elegir archivo") +
        marca(2, 40, 258, 180, 30) +
        caja(520, 160, 200, 300, { radio: 4 }) +
        texto(620, 200, "TU LOGO", { tam: 14, peso: 700, ancla: "middle", color: C.suave }) +
        texto(620, 230, "RAZÓN SOCIAL", { tam: 12, ancla: "middle", mono: true }) +
        texto(620, 270, "FACTURA B", { tam: 14, peso: 700, ancla: "middle", mono: true }) +
        texto(620, 295, "00002-00000001", { tam: 12, ancla: "middle", mono: true }),
    }),

  "app-impresora": () =>
    ventana({
      titulo: "Configuración: impresora",
      url: "http://localhost:3000/#/configuracion",
      cuerpo:
        encabezadoApp("Configuración › 3. Impresora") +
        texto(40, 190, "◉ Opción A: con el navegador (driver de Windows)", { tam: 15 }) +
        marca(1, 36, 172, 380, 26) +
        texto(40, 230, "○ Opción B: con el agente de impresión (ESC/POS)", { tam: 15 }) +
        marca(2, 36, 212, 380, 26) +
        campo(60, 280, 300, "Dirección del agente", "http://localhost:9100") +
        campo(400, 280, 300, "Nombre de la impresora en Windows", "POS-80") +
        boton(40, 380, 250, 36, "🖨️ Imprimir ticket de prueba") +
        marca(3, 40, 380, 250, 36) +
        boton(320, 380, 120, 36, "Guardar", { primario: true }),
    }),

  "app-verificar": () =>
    ventana({
      titulo: "Verificar todo",
      url: "http://localhost:3000/#/verificar",
      cuerpo:
        encabezadoApp("Verificar") +
        boton(30, 155, 200, 40, "🔍 Verificar todo", { primario: true }) +
        marca(1, 30, 155, 200, 40) +
        [
          "Certificado y clave cargados y correspondientes",
          "Vencimiento del certificado",
          "Conexión con ARCA",
          "Autenticación WSAA",
          "Punto de venta y último comprobante",
          "Supabase y lectura de ventas",
          "La impresora responde",
        ]
          .map((t, i) => texto(40, 230 + i * 34, `${i === 6 ? "❌" : "✅"}  ${t}`, { tam: 14 }))
          .join("") +
        marca(2, 30, 212, 450, 236) +
        texto(500, 438, "← cada ❌ dice cómo se arregla", { tam: 13, color: C.rojo, peso: 600 }),
    }),

  "app-prueba": (d) =>
    ventana({
      titulo: "Facturas de prueba",
      url: "http://localhost:3000/#/verificar",
      cuerpo:
        encabezadoApp("Verificar › 2. Facturas de prueba") +
        boton(30, 160, 280, 38, "Emitir factura B de prueba ($121)", {
          primario: d.clase !== "A",
        }) +
        boton(330, 160, 240, 38, "Emitir factura A de prueba", { primario: d.clase === "A" }) +
        marca(1, d.clase === "A" ? 330 : 30, 160, d.clase === "A" ? 240 : 280, 38) +
        caja(30, 230, 740, 150, { relleno: "#dcfce7", borde: C.verde, radio: 8 }) +
        texto(
          50,
          265,
          `${d.clase === "A" ? "Factura A" : "Factura B"} 00001-00000001 — ✅ Aprobada`,
          { tam: 16, peso: 700 },
        ) +
        texto(
          50,
          295,
          d.clase === "A"
            ? "Total $ 121,00 · Cliente de prueba"
            : "Total $ 121,00 · Consumidor Final",
          { tam: 14 },
        ) +
        texto(50, 325, "CAE 76123456789012 · vence el 19/12/2026", { tam: 14, mono: true }) +
        marca(2, 46, 308, 360, 24) +
        boton(50, 340, 170, 30, "🖨️ Imprimir ticket"),
    }),

  "app-errores": () =>
    ventana({
      titulo: "Errores comunes de ARCA",
      url: "http://localhost:3000/#/verificar",
      cuerpo:
        encabezadoApp("Verificar › 3. Errores comunes") +
        caja(30, 160, 740, 300) +
        texto(45, 185, "Código   Qué pasó                     Cómo se arregla", {
          tam: 13,
          mono: true,
          color: C.suave,
        }) +
        [
          "10016   Fecha fuera de rango          Facturá dentro de los 5 días",
          "10013   Falta condición IVA receptor  Revisá el cliente",
          "600     Certificado vencido           Pedí uno nuevo en ARCA",
          "11002   Punto de venta inexistente    Crealo como Web Services",
        ]
          .map((l, i) => texto(45, 220 + i * 34, l, { tam: 13, mono: true }))
          .join("") +
        marca(1, 40, 200, 720, 140),
    }),

  "app-produccion": () =>
    ventana({
      titulo: "Pasar a PRODUCCIÓN con doble confirmación",
      url: "http://localhost:3000/#/configuracion",
      cuerpo:
        encabezadoApp("Configuración › 5. Modo de trabajo") +
        boton(30, 160, 220, 40, "Pasar a PRODUCCIÓN", { color: C.rojo }) +
        marca(1, 30, 160, 220, 40) +
        caja(280, 150, 480, 120, { radio: 8 }) +
        texto(300, 185, "Las facturas tendrán validez fiscal. ¿Continuar?", {
          tam: 14,
          peso: 600,
        }) +
        boton(600, 215, 140, 32, "Sí, continuar", { color: C.rojo }) +
        marca(2, 600, 215, 140, 32) +
        caja(280, 300, 480, 150, { radio: 8 }) +
        texto(300, 330, "Escribí exactamente:", { tam: 13 }) +
        campo(300, 345, 440, "", "Las facturas tendrán validez fiscal") +
        marca(3, 300, 345, 440, 30) +
        boton(560, 395, 180, 32, "Pasar a PRODUCCIÓN", { color: C.rojo }) +
        marca(4, 560, 395, 180, 32),
    }),

  "app-clientes": () =>
    ventana({
      titulo: "Clientes: nuevo cliente",
      url: "http://localhost:3000/#/clientes",
      cuerpo:
        encabezadoApp("Clientes") +
        boton(560, 155, 200, 36, "➕ Nuevo cliente", { primario: true }) +
        marca(1, 560, 155, 200, 36) +
        campo(30, 240, 180, "Tipo de documento", "CUIT ▾") +
        campo(230, 240, 230, "Número", "30712345678") +
        marca(2, 30, 240, 430, 30) +
        boton(480, 240, 180, 30, "🔎 Buscar en ARCA") +
        marca(3, 480, 240, 180, 30) +
        campo(30, 320, 360, "Nombre o razón social", "EMPRESA S.A.") +
        campo(410, 320, 350, "Condición frente al IVA", "IVA Responsable Inscripto ▾") +
        boton(640, 410, 120, 34, "Guardar", { primario: true }) +
        marca(4, 640, 410, 120, 34),
    }),

  "app-ventas": (d) =>
    ventana({
      titulo:
        d.clase === "A" ? "Ventas: Factura A a un cliente" : "Ventas: facturar a consumidor final",
      url: "http://localhost:3000/#/ventas",
      cuerpo:
        encabezadoApp("Ventas") +
        campo(30, 170, 200, "Vendedor", "Todos ▾") +
        campo(250, 170, 150, "Desde", "01/12/2026") +
        campo(420, 170, 150, "Hasta", "09/12/2026") +
        marca(1, 30, 170, 540, 30) +
        caja(30, 220, 440, 260) +
        [
          "☑ 09/12 14:05  AB123CD  $ 71.000,00",
          "☑ 09/12 14:30  AC456EF  $ 71.000,00",
          "☐ 09/12 15:10  AA789GH  $ 45.000,00",
        ]
          .map((l, i) => texto(45, 255 + i * 34, l, { tam: 13, mono: true }))
          .join("") +
        marca(2, 40, 237, 300, 62) +
        caja(490, 220, 280, 260, { radio: 8 }) +
        texto(505, 248, "2 ventas · Total $ 142.000,00", { tam: 13, peso: 700 }) +
        texto(
          505,
          285,
          d.clase === "A" ? "○ Consumidor final  ◉ Un cliente" : "◉ Consumidor final  ○ Un cliente",
          { tam: 12 },
        ) +
        marca(3, 500, 270, 260, 22) +
        texto(
          505,
          325,
          d.clase === "A" ? "○ Factura B   ◉ Factura A" : "◉ Factura B   ○ Factura A",
          { tam: 12 },
        ) +
        marca(4, 500, 310, 260, 22) +
        texto(505, 365, "◉ Una por venta  ○ Una sola", { tam: 12 }) +
        boton(505, 420, 250, 40, "Facturar 2 ventas", { primario: true }) +
        marca(5, 505, 420, 250, 40),
    }),

  "app-historial": () =>
    ventana({
      titulo: "Historial: reimprimir",
      url: "http://localhost:3000/#/historial",
      cuerpo:
        encabezadoApp("Historial") +
        caja(30, 160, 740, 280) +
        texto(45, 190, "Fecha       Comprobante                Total         Estado", {
          tam: 13,
          mono: true,
          color: C.suave,
        }) +
        texto(45, 225, "09/12/2026  Factura B 00002-00000012   $ 71.000,00   ✅ Aprobada", {
          tam: 13,
          mono: true,
        }) +
        boton(620, 240, 140, 28, "🖨️ Reimprimir") +
        marca(1, 620, 240, 140, 28) +
        texto(45, 300, "09/12/2026  Factura B 00002-00000013   $ 45.000,00   ❌ Rechazada", {
          tam: 13,
          mono: true,
        }) +
        boton(620, 315, 140, 28, "Reintentar", { primario: true }) +
        marca(2, 620, 315, 140, 28),
    }),

  "app-notas": () =>
    ventana({
      titulo: "Notas de crédito pendientes",
      url: "http://localhost:3000/#/notas",
      cuerpo:
        encabezadoApp("Notas de crédito") +
        caja(30, 160, 740, 200) +
        texto(45, 195, "Venta #812  AB123CD  $ 71.000,00  Factura B 00002-00000012", {
          tam: 13,
          mono: true,
        }) +
        boton(560, 215, 200, 32, "Emitir nota de crédito", { primario: true }) +
        marca(1, 560, 215, 200, 32),
    }),

  "sin-internet": () =>
    ventana({
      titulo: "Sin internet o ARCA no responde",
      url: "http://localhost:3000/#/historial",
      alto: 400,
      cuerpo:
        encabezadoApp("Historial") +
        caja(30, 160, 740, 200, { relleno: "#fef9c3", borde: C.amarillo, radio: 8 }) +
        texto(50, 195, "Factura B 00002-00000014 — ⏳ A confirmar (ARCA no respondió)", {
          tam: 14,
          peso: 700,
        }) +
        texto(
          50,
          225,
          "La venta sigue sin facturar o queda a confirmar: no se pierde ni se duplica.",
          { tam: 13 },
        ) +
        boton(50, 260, 160, 34, "Reintentar", { primario: true }) +
        marca(1, 50, 260, 160, 34),
    }),
};

/** Tipos de ilustración disponibles. */
export const TIPOS = Object.keys(ESCENAS);

/**
 * SVG de una ilustración.
 * @param {string} tipo uno de TIPOS
 * @param {object} datos { cuit, razon_social, alias, alias_produccion, punto_venta, servicio, servicio_nombre, clase, ambiente }
 */
export function ilustracion(tipo, datos = {}) {
  const escena = ESCENAS[tipo];
  if (!escena) {
    return ventana({
      titulo: "Ilustración",
      url: "",
      alto: 200,
      cuerpo: texto(400, 120, "(sin ilustración)", { ancla: "middle", color: C.suave }),
    });
  }
  return escena(datos);
}
