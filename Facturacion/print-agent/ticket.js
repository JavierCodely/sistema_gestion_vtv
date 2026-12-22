// Armado del ticket ESC/POS sobre una impresora de node-thermal-printer (o cualquier objeto con los
// mismos métodos: en los tests, uno que anota las órdenes). Solo formatea: los importes, el número y el
// QR vienen de la Emision que mandó la app (los calculó la base de datos).

export const ANCHO_POR_PAPEL = { 80: 48, 58: 32 };

const NOMBRE_TIPO = { 1: "FACTURA", 6: "FACTURA", 3: "NOTA DE CREDITO", 8: "NOTA DE CREDITO" };
const CLASE = { 1: "A", 3: "A", 6: "B", 8: "B" };
const DOCUMENTO = { 80: "CUIT", 96: "DNI", 99: "Doc." };

export function anchoDePapel(papelMm) {
  return ANCHO_POR_PAPEL[Number(papelMm)] ?? ANCHO_POR_PAPEL[80];
}

/** $ 12.100,00 */
export function pesos(valor) {
  const n = Number(valor ?? 0);
  const [entero, dec] = Math.abs(n).toFixed(2).split(".");
  return `${n < 0 ? "-" : ""}$ ${entero.replace(/\B(?=(\d{3})+(?!\d))/g, ".")},${dec}`;
}

/** 'AAAA-MM-DD' → 'dd/mm/aaaa' */
export function fecha(valor) {
  const m = String(valor ?? "").match(/^(\d{4})-(\d{2})-(\d{2})/);
  return m ? `${m[3]}/${m[2]}/${m[1]}` : "";
}

function cuit(valor) {
  const s = String(valor ?? "").replace(/\D/g, "");
  return s.length === 11 ? `${s.slice(0, 2)}-${s.slice(2, 10)}-${s.slice(10)}` : s;
}

function numeroComprobante(e) {
  if (e.numero_formateado) return e.numero_formateado;
  return `${String(e.pto_vta ?? 0).padStart(5, "0")}-${String(e.numero ?? 0).padStart(8, "0")}`;
}

// Controles C0/C1 y DEL (\p{Cc} = U+0000–U+001F y U+007F–U+009F): un texto con ESC (0x1B), GS (0x1D)…
// mandaría órdenes a la impresora.
const CONTROLES = /\p{Cc}/gu;

/** Texto sin caracteres de control (anti inyección de órdenes ESC/POS). */
export function limpiarTexto(texto) {
  return String(texto ?? "").replace(CONTROLES, " ");
}

/**
 * Envuelve la impresora: todo texto que se imprime pasa por limpiarTexto. Así ningún dato (emisor,
 * cliente, servicio, patente, URL del QR) puede meter órdenes ESC/POS.
 */
export function impresoraSegura(p) {
  return {
    alignCenter: () => p.alignCenter(),
    alignLeft: () => p.alignLeft(),
    bold: (v) => p.bold(Boolean(v)),
    setTextDoubleHeight: () => p.setTextDoubleHeight(),
    setTextNormal: () => p.setTextNormal(),
    drawLine: () => p.drawLine(),
    newLine: () => p.newLine(),
    cut: () => p.cut(),
    println: (t) => p.println(limpiarTexto(t)),
    leftRight: (a, b) => p.leftRight(limpiarTexto(a), limpiarTexto(b)),
    printQR: (t, o) => p.printQR(limpiarTexto(t), o),
  };
}

/** Corta un texto en renglones de `ancho` caracteres (por palabras). */
export function renglones(texto, ancho) {
  const palabras = limpiarTexto(texto).split(/\s+/).filter(Boolean);
  const salida = [];
  let actual = "";
  for (const p of palabras) {
    const palabra = p.length > ancho ? p.slice(0, ancho) : p;
    if (!actual) actual = palabra;
    else if (actual.length + 1 + palabra.length <= ancho) actual += ` ${palabra}`;
    else {
      salida.push(actual);
      actual = palabra;
    }
  }
  if (actual) salida.push(actual);
  return salida;
}

function bloqueEmisor(p, emisor, ancho) {
  if (!emisor) return;
  p.alignCenter();
  p.bold(true);
  for (const r of renglones(emisor.razon_social, ancho)) p.println(r);
  p.bold(false);
  if (emisor.cuit) p.println(`CUIT ${cuit(emisor.cuit)}`);
  if (emisor.iibb) p.println(`IIBB ${emisor.iibb}`);
  for (const r of renglones(emisor.domicilio, ancho)) p.println(r);
  if (emisor.inicio_actividades) {
    for (const r of renglones(`Inicio de actividades ${fecha(emisor.inicio_actividades)}`, ancho))
      p.println(r);
  }
  if (emisor.condicion_iva) for (const r of renglones(emisor.condicion_iva, ancho)) p.println(r);
}

/** Ticket de una emisión autorizada. */
export function armarTicket(impresora, e, { ancho = 48 } = {}) {
  const p = impresoraSegura(impresora);
  if (e?.estado !== "autorizada" || !e.cae) {
    throw new Error("Solo se imprimen comprobantes autorizados (con CAE)");
  }
  const tipo = Number(e.cbte_tipo);
  const clase = e.clase ?? CLASE[tipo];
  bloqueEmisor(p, e.emisor, ancho);
  p.drawLine();
  p.alignCenter();
  p.setTextDoubleHeight();
  p.bold(true);
  p.println(`${NOMBRE_TIPO[tipo] ?? "COMPROBANTE"} ${clase}`);
  p.setTextNormal();
  p.println(`Cod. ${String(tipo).padStart(2, "0")}`);
  p.bold(false);
  p.println(`Nro ${numeroComprobante(e)}`);
  p.println(`Fecha ${fecha(e.fecha)}`);
  p.drawLine();

  p.alignLeft();
  const r = e.receptor ?? {};
  if (Number(r.doc_tipo) === 99 || !r.doc_tipo) {
    p.println("Cliente: Consumidor Final");
  } else {
    for (const linea of renglones(`Cliente: ${r.nombre ?? ""}`, ancho)) p.println(linea);
    p.println(
      `${DOCUMENTO[r.doc_tipo] ?? "Doc."} ${Number(r.doc_tipo) === 80 ? cuit(r.doc_nro) : r.doc_nro}`,
    );
  }
  if (r.condicion_iva)
    for (const linea of renglones(`IVA: ${r.condicion_iva}`, ancho)) p.println(linea);
  if (r.domicilio) for (const linea of renglones(r.domicilio, ancho)) p.println(linea);
  if (e.asociada) {
    const asociado = `Comprobante asociado: ${NOMBRE_TIPO[e.asociada.cbte_tipo] === "FACTURA" ? "Factura" : "Comp."} ${CLASE[e.asociada.cbte_tipo] ?? ""} ${e.asociada.numero_formateado ?? ""}`;
    for (const linea of renglones(asociado, ancho)) p.println(linea);
  }
  p.drawLine();

  for (const item of e.items ?? []) {
    const descripcion = [item.servicio_nombre, item.patente].filter(Boolean).join(" ");
    const lineas = renglones(descripcion, Math.max(ancho - 16, 10));
    lineas.forEach((linea, i) => {
      if (i === lineas.length - 1) p.leftRight(linea, pesos(item.precio));
      else p.println(linea);
    });
  }
  p.drawLine();

  if (clase === "A") {
    p.leftRight("Neto gravado", pesos(e.neto));
    p.leftRight("IVA 21%", pesos(e.iva));
  }
  p.bold(true);
  p.leftRight("TOTAL", pesos(e.total));
  p.bold(false);
  if (clase === "B") {
    for (const linea of renglones(
      `Régimen de Transparencia Fiscal al Consumidor (Ley 27.743) - IVA Contenido: ${pesos(e.iva)}`,
      ancho,
    )) {
      p.println(linea);
    }
  }
  p.drawLine();
  p.println(`CAE: ${e.cae}`);
  p.println(`Vto. CAE: ${fecha(e.cae_vto)}`);
  if (e.qr_url) {
    p.alignCenter();
    p.printQR(e.qr_url, { cellSize: ancho >= 48 ? 6 : 4, correction: "M", model: 2 });
  }
  if (e.ambiente === "homologacion" || e.prueba) {
    p.alignCenter();
    p.bold(true);
    for (const linea of renglones("Comprobante de prueba sin validez fiscal", ancho))
      p.println(linea);
    p.bold(false);
  }
  p.newLine();
  p.cut();
}

/** Ticket de prueba de la impresora (sin datos fiscales). */
export function armarTicketPrueba(impresora, emisor, { ancho = 48, ahora = new Date() } = {}) {
  const p = impresoraSegura(impresora);
  bloqueEmisor(p, emisor, ancho);
  p.drawLine();
  p.alignCenter();
  p.bold(true);
  p.println("TICKET DE PRUEBA");
  p.bold(false);
  p.println(ahora.toLocaleString("es-AR", { timeZone: "America/Argentina/Buenos_Aires" }));
  for (const r of renglones(`Papel de ${ancho === 48 ? 80 : 58} mm (${ancho} caracteres)`, ancho))
    p.println(r);
  p.drawLine();
  p.alignLeft();
  p.println("1234567890".repeat(Math.ceil(ancho / 10)).slice(0, ancho));
  p.leftRight("Izquierda", "Derecha");
  p.alignCenter();
  for (const r of renglones("Si se ve completo, la impresora está lista.", ancho)) p.println(r);
  p.newLine();
  p.cut();
}
