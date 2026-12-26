// Formato para mostrar. Nada de esto calcula dinero: solo escribe lo que manda la API.

/** 1234.5 → "$ 1.234,50". */
export function pesos(valor) {
  const n = Number(valor);
  if (!Number.isFinite(n)) return "—";
  const negativo = n < 0;
  const [entero, decimales] = Math.abs(n).toFixed(2).split(".");
  const conPuntos = entero.replace(/\B(?=(\d{3})+(?!\d))/g, ".");
  return `${negativo ? "−" : ""}$ ${conPuntos},${decimales}`;
}

/** "2026-12-09" (o un timestamp) → "09/12/2026". */
export function fecha(valor) {
  if (!valor) return "—";
  const texto = String(valor);
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(texto) ?? /^(\d{4})(\d{2})(\d{2})$/.exec(texto);
  if (m) return `${m[3]}/${m[2]}/${m[1]}`;
  const d = new Date(texto);
  if (Number.isNaN(d.getTime())) return texto;
  return new Intl.DateTimeFormat("es-AR", {
    timeZone: "America/Argentina/Buenos_Aires",
    day: "2-digit",
    month: "2-digit",
    year: "numeric",
  }).format(d);
}

/** Timestamp → "09/12/2026 14:35" en hora argentina. */
export function fechaHora(valor) {
  if (!valor) return "—";
  const d = new Date(valor);
  if (Number.isNaN(d.getTime())) return String(valor);
  const partes = new Intl.DateTimeFormat("es-AR", {
    timeZone: "America/Argentina/Buenos_Aires",
    day: "2-digit",
    month: "2-digit",
    year: "numeric",
    hour: "2-digit",
    minute: "2-digit",
    hour12: false,
  }).formatToParts(d);
  const p = Object.fromEntries(partes.map((x) => [x.type, x.value]));
  return `${p.day}/${p.month}/${p.year} ${p.hour}:${p.minute}`;
}

/** (1, 12) → "00001-00000012". */
export function numeroComprobante(ptoVta, numero) {
  if (ptoVta === null || ptoVta === undefined || numero === null || numero === undefined) return "";
  return `${String(ptoVta).padStart(5, "0")}-${String(numero).padStart(8, "0")}`;
}

/** Código de ARCA del comprobante: 1 → "01". */
export function codigoComprobante(cbteTipo) {
  return String(cbteTipo ?? "").padStart(2, "0");
}

const NOMBRES_CBTE = {
  1: "Factura A",
  6: "Factura B",
  3: "Nota de crédito A",
  8: "Nota de crédito B",
};

/** "Factura B 00003-00000012" a partir de una emisión o de la factura de una venta. */
export function nombreComprobante({ cbte_tipo, tipo, clase, pto_vta, numero, numero_formateado }) {
  const nombre =
    NOMBRES_CBTE[cbte_tipo] ??
    `${tipo === "nota_credito" ? "Nota de crédito" : "Factura"} ${clase ?? ""}`.trim();
  const nro = numero_formateado || numeroComprobante(pto_vta, numero);
  return nro ? `${nombre} ${nro}` : nombre;
}

/** Hoy en Argentina, "AAAA-MM-DD" (para los filtros de fecha). */
export function hoyEnArgentina(ahora = new Date()) {
  const p = Object.fromEntries(
    new Intl.DateTimeFormat("en-CA", {
      timeZone: "America/Argentina/Buenos_Aires",
      year: "numeric",
      month: "2-digit",
      day: "2-digit",
    })
      .formatToParts(ahora)
      .map((x) => [x.type, x.value]),
  );
  return `${p.year}-${p.month}-${p.day}`;
}

/** Escapa texto para meterlo en HTML generado como texto (ticket, SVG). */
export function escaparHtml(texto) {
  return String(texto ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#39;");
}

/**
 * Nombre de una factura A de una empresa (migración 73): las emitidas desde esta app guardan la clase
 * con el número ("A 00003-00000012" → "Factura A 00003-00000012"); las que carga el administrador,
 * su número libre ("Factura A 0003-12") o, sin número, el de la base ("Factura A N° 7").
 */
export function nombreFacturaA(numero, id) {
  if (numero && /^[AB] \d{5}-\d{8}$/.test(numero)) return `Factura ${numero}`;
  return numero ? `Factura A ${numero}` : `Factura A N° ${id}`;
}
