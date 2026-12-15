// Ticket térmico (80 mm o 58 mm) armado como HTML a partir de una Emision de GET /api/emisiones/:id.
// Módulo puro: no toca el DOM ni la red, y no calcula importes (neto, IVA, total y QR vienen de la API).

import {
  escaparHtml as e,
  pesos,
  fecha,
  numeroComprobante,
  codigoComprobante,
} from "./lib/formato.js";

const CLASE_POR_CBTE = { 1: "A", 3: "A", 6: "B", 8: "B" };

/** Clase A/B de la emisión (la manda la API; si no, se deduce del código). */
export function claseDe(emision) {
  return emision.clase ?? CLASE_POR_CBTE[emision.cbte_tipo] ?? "";
}

/** "FACTURA" o "NOTA DE CRÉDITO". */
export function tituloDe(emision) {
  const nc = emision.tipo === "nota_credito" || [3, 8].includes(Number(emision.cbte_tipo));
  return nc ? "NOTA DE CRÉDITO" : "FACTURA";
}

/** CSS del ticket: hoja del ancho del rollo, sin márgenes ni encabezados del navegador. */
export function cssTicket(papel = 80) {
  const ancho = Number(papel) === 58 ? 48 : 72;
  const hoja = Number(papel) === 58 ? 58 : 80;
  const letra = Number(papel) === 58 ? 11 : 12;
  return `
@page { size: ${hoja}mm auto; margin: 0; }
* { box-sizing: border-box; }
html, body { margin: 0; padding: 0; background: #fff; color: #000; }
body { width: ${ancho}mm; margin: 0 auto; padding: 2mm 0;
  font-family: "Courier New", Consolas, "Lucida Console", monospace; font-size: ${letra}px; line-height: 1.25; }
.centro { text-align: center; }
.der { text-align: right; }
.fuerte { font-weight: bold; }
.grande { font-size: ${letra + 4}px; font-weight: bold; }
.linea { border-top: 1px dashed #000; margin: 1.5mm 0; }
.fila { display: flex; justify-content: space-between; gap: 2mm; }
.fila span:first-child { overflow-wrap: anywhere; }
.fila span:last-child { white-space: nowrap; }
.chico { font-size: ${letra - 1}px; }
.logo { display: block; max-width: ${Math.min(ancho, 40)}mm; max-height: 20mm; margin: 0 auto 1mm; }
.qr { display: block; width: 35mm; height: 35mm; margin: 2mm auto 1mm; image-rendering: pixelated; }
.aviso { border: 1px solid #000; padding: 1mm; margin: 1.5mm 0; text-align: center; font-weight: bold; }
.caja-letra { display: inline-block; border: 2px solid #000; padding: 0 2mm; font-size: ${letra + 8}px; font-weight: bold; }
`;
}

function fila(izq, der, clase = "") {
  return `<div class="fila ${clase}"><span>${izq}</span><span>${der}</span></div>`;
}

function textoDocumento(receptor) {
  const tipo = Number(receptor?.doc_tipo);
  const nro = String(receptor?.doc_nro ?? "");
  if (tipo === 80 && nro.length === 11)
    return `CUIT: ${nro.slice(0, 2)}-${nro.slice(2, 10)}-${nro.slice(10)}`;
  if (tipo === 80) return `CUIT: ${nro}`;
  if (tipo === 96) return `DNI: ${nro}`;
  return "";
}

function bloqueEmisor(emisor = {}, logo) {
  const partes = [];
  const imagen = logo ?? emisor.logo;
  if (imagen && /^data:image\//.test(imagen))
    partes.push(`<img class="logo" src="${e(imagen)}" alt="">`);
  partes.push(`<div class="centro fuerte">${e(emisor.razon_social ?? "")}</div>`);
  if (emisor.domicilio) partes.push(`<div class="centro">${e(emisor.domicilio)}</div>`);
  if (emisor.cuit) {
    const c = String(emisor.cuit);
    const cuit = c.length === 11 ? `${c.slice(0, 2)}-${c.slice(2, 10)}-${c.slice(10)}` : c;
    partes.push(`<div class="centro">CUIT: ${e(cuit)}</div>`);
  }
  if (emisor.iibb) partes.push(`<div class="centro">IIBB: ${e(emisor.iibb)}</div>`);
  if (emisor.inicio_actividades)
    partes.push(
      `<div class="centro">Inicio de actividades: ${e(fecha(emisor.inicio_actividades))}</div>`,
    );
  partes.push(
    `<div class="centro">${e(emisor.condicion_iva ?? "IVA Responsable Inscripto")}</div>`,
  );
  return partes.join("\n");
}

function bloqueItems(emision) {
  const items = Array.isArray(emision.items) ? emision.items : [];
  if (items.length === 0) {
    const descripcion = emision.prueba
      ? "Comprobante de prueba"
      : "Servicio de verificación técnica";
    return fila(e(descripcion), e(pesos(emision.total)));
  }
  return items
    .map((it) => {
      const descripcion = [
        it.servicio_nombre ?? it.descripcion ?? "Servicio",
        it.patente ? `Patente ${it.patente}` : null,
      ]
        .filter(Boolean)
        .join(" - ");
      const cuando = it.fecha ? `<div class="chico">${e(fecha(it.fecha))}</div>` : "";
      return `${fila(e(descripcion), e(pesos(it.precio ?? it.total)))}${cuando}`;
    })
    .join("\n");
}

/**
 * HTML completo del ticket (documento para el iframe de impresión).
 * @param {object} emision Emision con emisor, items, qr_imagen
 * @param {{ papel?: 58|80, logo?: string }} [opciones]
 */
export function armarTicket(emision, { papel = 80, logo } = {}) {
  const clase = claseDe(emision);
  const titulo = tituloDe(emision);
  const numero = emision.numero_formateado || numeroComprobante(emision.pto_vta, emision.numero);
  const receptor = emision.receptor ?? {};
  const homologacion = emision.ambiente === "homologacion";
  const consumidorFinal = Number(receptor.doc_tipo) === 99 || !receptor.doc_tipo;

  const totales =
    clase === "A"
      ? [
          fila("Neto gravado", e(pesos(emision.neto))),
          fila("IVA 21 %", e(pesos(emision.iva))),
          fila("TOTAL", e(pesos(emision.total)), "grande"),
        ].join("\n")
      : [
          fila("TOTAL", e(pesos(emision.total)), "grande"),
          `<div class="chico">Régimen de Transparencia Fiscal al Consumidor (Ley 27.743) - IVA Contenido: ${e(
            pesos(emision.iva),
          )}</div>`,
        ].join("\n");

  const asociado = emision.asociada
    ? `<div>Comprobante asociado: ${e(
        emision.asociada.numero_formateado ??
          numeroComprobante(emision.asociada.pto_vta, emision.asociada.numero),
      )}</div>`
    : "";

  const qr =
    emision.qr_imagen && /^data:image\//.test(emision.qr_imagen)
      ? `<img class="qr" src="${e(emision.qr_imagen)}" alt="Código QR de ARCA">`
      : "";

  return `<!doctype html>
<html lang="es-AR">
<head>
<meta charset="utf-8">
<title>${e(titulo)} ${e(clase)} ${e(numero)}</title>
<style>${cssTicket(papel)}</style>
</head>
<body data-papel="${Number(papel) === 58 ? 58 : 80}">
${bloqueEmisor(emision.emisor, logo)}
<div class="linea"></div>
<div class="centro"><span class="caja-letra">${e(clase)}</span></div>
<div class="centro grande">${e(titulo)} ${e(clase)}</div>
<div class="centro">Código ${e(codigoComprobante(emision.cbte_tipo))}</div>
<div class="centro fuerte">Nº ${e(numero)}</div>
<div class="centro">Fecha: ${e(fecha(emision.fecha))}</div>
${asociado}
<div class="linea"></div>
${
  consumidorFinal
    ? "<div>Cliente: Consumidor Final</div>"
    : [
        `<div>Cliente: ${e(receptor.nombre ?? "")}</div>`,
        `<div>${e(textoDocumento(receptor))}</div>`,
        receptor.condicion_iva ? `<div>${e(receptor.condicion_iva)}</div>` : "",
        receptor.domicilio ? `<div>${e(receptor.domicilio)}</div>` : "",
      ].join("\n")
}
<div class="linea"></div>
${bloqueItems(emision)}
<div class="linea"></div>
${totales}
<div class="linea"></div>
<div>CAE: ${e(emision.cae ?? "")}</div>
<div>Vto. CAE: ${e(fecha(emision.cae_vto))}</div>
${qr}
${homologacion ? '<div class="aviso">Comprobante de prueba sin validez fiscal</div>' : ""}
<div class="centro chico">Comprobante autorizado por ARCA</div>
</body>
</html>`;
}

/**
 * Ticket de prueba de la impresora (no es un comprobante): sirve para ver el ancho y el corte.
 * @param {object} config configuración (emisor y papel)
 */
export function armarTicketPrueba(config = {}) {
  const papel = Number(config.papel_mm) === 58 ? 58 : 80;
  const columnas = papel === 58 ? 32 : 48;
  return `<!doctype html>
<html lang="es-AR">
<head><meta charset="utf-8"><title>Ticket de prueba</title><style>${cssTicket(papel)}</style></head>
<body data-papel="${papel}">
${bloqueEmisor(config, config.logo)}
<div class="linea"></div>
<div class="centro grande">TICKET DE PRUEBA</div>
<div class="centro">No es un comprobante</div>
<div class="linea"></div>
<div>Papel: ${papel} mm</div>
<div>${"1234567890".repeat(Math.ceil(columnas / 10)).slice(0, columnas)}</div>
<div class="chico">Si la línea de números entra entera en el papel, el ancho está bien.</div>
<div class="linea"></div>
<div class="centro">¡Listo! La impresora funciona.</div>
</body>
</html>`;
}
