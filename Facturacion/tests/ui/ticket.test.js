import { test } from "node:test";
import assert from "node:assert/strict";
import {
  armarTicket,
  armarTicketPrueba,
  cssTicket,
  claseDe,
  tituloDe,
} from "../../public/ticket.js";
import { pesos, numeroComprobante, nombreComprobante } from "../../public/lib/formato.js";

const emisor = {
  razon_social: "PLANTA VTV S.A.",
  cuit: "30712345671",
  domicilio: "Ruta 3 km 10",
  iibb: "901-123456-7",
  inicio_actividades: "2020-03-01",
  condicion_iva: "IVA Responsable Inscripto",
};

function emisionB(extra = {}) {
  return {
    id: 1,
    tipo: "factura",
    clase: "B",
    cbte_tipo: 6,
    estado: "autorizada",
    ambiente: "homologacion",
    pto_vta: 1,
    numero: 1,
    fecha: "2026-12-09",
    total: 121,
    neto: 100,
    iva: 21,
    cae: "76123456789012",
    cae_vto: "2026-12-19",
    receptor: {
      doc_tipo: 99,
      doc_nro: "0",
      nombre: null,
      condicion_iva_id: 5,
      condicion_iva: "Consumidor Final",
    },
    items: [
      { servicio_nombre: "Auto particular", patente: "AB123CD", fecha: "2026-12-09", precio: 121 },
    ],
    qr_imagen: "data:image/png;base64,iVBORw0KGgo=",
    emisor,
    ...extra,
  };
}

test("formato: pesos, número de comprobante y nombre", () => {
  assert.equal(pesos(1234567.5), "$ 1.234.567,50");
  assert.equal(pesos(0), "$ 0,00");
  assert.equal(numeroComprobante(1, 1), "00001-00000001");
  assert.equal(numeroComprobante(3, 12), "00003-00000012");
  assert.equal(
    nombreComprobante({ cbte_tipo: 6, pto_vta: 3, numero: 12 }),
    "Factura B 00003-00000012",
  );
  assert.equal(
    nombreComprobante({ cbte_tipo: 3, numero_formateado: "00001-00000002" }),
    "Nota de crédito A 00001-00000002",
  );
});

test("Factura B: total + leyenda de la Ley 27.743 con el IVA contenido que manda la API", () => {
  const html = armarTicket(emisionB());
  assert.match(html, /FACTURA B/);
  assert.match(html, /Código 06/);
  assert.match(html, /Nº 00001-00000001/);
  assert.match(
    html,
    /Régimen de Transparencia Fiscal al Consumidor \(Ley 27\.743\) - IVA Contenido: \$ 21,00/,
  );
  assert.match(html, /TOTAL<\/span><span>\$ 121,00/);
  assert.doesNotMatch(html, /Neto gravado/);
  assert.match(html, /Consumidor Final/);
  assert.match(html, /CAE: 76123456789012/);
  assert.match(html, /Vto\. CAE: 19\/12\/2026/);
  assert.match(html, /<img class="qr" src="data:image\/png;base64,iVBORw0KGgo="/);
  assert.match(html, /CUIT: 30-71234567-1/);
  assert.match(html, /IIBB: 901-123456-7/);
  assert.match(html, /Inicio de actividades: 01\/03\/2020/);
  assert.match(html, /Auto particular - Patente AB123CD/);
});

test("Factura A: neto + IVA 21 % + total y datos del cliente con CUIT", () => {
  const html = armarTicket(
    emisionB({
      clase: "A",
      cbte_tipo: 1,
      pto_vta: 2,
      numero: 345,
      neto: 58677.69,
      iva: 12322.31,
      total: 71000,
      receptor: {
        doc_tipo: 80,
        doc_nro: "20123456786",
        nombre: "Juan Pérez",
        condicion_iva_id: 1,
        condicion_iva: "IVA Responsable Inscripto",
        domicilio: "Calle 1",
      },
    }),
  );
  assert.match(html, /FACTURA A/);
  assert.match(html, /Código 01/);
  assert.match(html, /00002-00000345/);
  assert.match(html, /Neto gravado<\/span><span>\$ 58\.677,69/);
  assert.match(html, /IVA 21 %<\/span><span>\$ 12\.322,31/);
  assert.match(html, /TOTAL<\/span><span>\$ 71\.000,00/);
  assert.doesNotMatch(html, /Ley 27\.743/);
  assert.match(html, /Cliente: Juan Pérez/);
  assert.match(html, /CUIT: 20-12345678-6/);
});

test("usa numero_formateado de la API si viene", () => {
  const html = armarTicket(emisionB({ numero_formateado: "00009-00000099" }));
  assert.match(html, /Nº 00009-00000099/);
});

test("notas de crédito: código 03 / 08 y título", () => {
  const ncB = emisionB({ tipo: "nota_credito", cbte_tipo: 8, clase: undefined });
  assert.equal(claseDe(ncB), "B");
  assert.equal(tituloDe(ncB), "NOTA DE CRÉDITO");
  const html = armarTicket(ncB);
  assert.match(html, /NOTA DE CRÉDITO B/);
  assert.match(html, /Código 08/);
  const htmlA = armarTicket(emisionB({ tipo: "nota_credito", cbte_tipo: 3, clase: "A" }));
  assert.match(htmlA, /NOTA DE CRÉDITO A/);
  assert.match(htmlA, /Código 03/);
});

test("homologación lleva 'sin validez fiscal'; producción no", () => {
  assert.match(armarTicket(emisionB()), /Comprobante de prueba sin validez fiscal/);
  assert.doesNotMatch(armarTicket(emisionB({ ambiente: "produccion" })), /sin validez fiscal/);
});

test("80 mm: hoja de 80, cuerpo de 72 mm, monoespaciada 12 px y QR de 35 mm", () => {
  const css = cssTicket(80);
  assert.match(css, /@page \{ size: 80mm auto; margin: 0; \}/);
  assert.match(css, /width: 72mm/);
  assert.match(css, /monospace; font-size: 12px/);
  assert.match(css, /\.qr \{[^}]*width: 35mm; height: 35mm/);
});

test("58 mm: hoja de 58, cuerpo de 48 mm y letra de 11 px", () => {
  const html = armarTicket(emisionB(), { papel: 58 });
  assert.match(html, /@page \{ size: 58mm auto; margin: 0; \}/);
  assert.match(html, /width: 48mm/);
  assert.match(html, /font-size: 11px/);
  assert.match(html, /data-papel="58"/);
});

test("escapa los textos (un nombre con HTML no se interpreta)", () => {
  const html = armarTicket(
    emisionB({
      receptor: { doc_tipo: 96, doc_nro: "30123456", nombre: '<img src=x onerror="alert(1)">' },
    }),
  );
  assert.doesNotMatch(html, /<img src=x/);
  assert.match(html, /&lt;img src=x onerror=&quot;alert\(1\)&quot;&gt;/);
  assert.match(html, /DNI: 30123456/);
});

test("solo acepta imágenes data: para el QR y el logo", () => {
  const html = armarTicket(emisionB({ qr_imagen: "javascript:alert(1)" }), {
    logo: "http://malo/x.png",
  });
  assert.doesNotMatch(html, /javascript:/);
  assert.doesNotMatch(html, /http:\/\/malo/);
  const conLogo = armarTicket(emisionB(), { logo: "data:image/png;base64,AAA" });
  assert.match(conLogo, /<img class="logo" src="data:image\/png;base64,AAA"/);
});

test("sin ítems (factura de prueba) muestra una línea con el total", () => {
  const html = armarTicket(emisionB({ items: [], prueba: true }));
  assert.match(html, /Comprobante de prueba<\/span><span>\$ 121,00/);
});

test("ticket de prueba de la impresora: ancho y columnas según el papel", () => {
  const html80 = armarTicketPrueba({ ...emisor, papel_mm: 80 });
  assert.match(html80, /TICKET DE PRUEBA/);
  assert.match(html80, /\b1234567890(1234567890){3}12345678\b/); // 48 columnas
  const html58 = armarTicketPrueba({ ...emisor, papel_mm: 58 });
  assert.match(html58, /size: 58mm auto/);
  assert.match(html58, /<div>(1234567890){3}12<\/div>/); // 32 columnas
});
