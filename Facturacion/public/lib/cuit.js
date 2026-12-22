// Validación del CUIT en el navegador: es SOLO un aviso para el usuario. La que manda es la BD
// (cuit_valido) y el servidor.

const PESOS = [5, 4, 3, 2, 7, 6, 5, 4, 3, 2];

/** Deja solo los dígitos: "20-12345678-6" → "20123456786". */
export function soloDigitos(texto) {
  return String(texto ?? "").replace(/\D/g, "");
}

/** true si tiene 11 dígitos, un prefijo conocido y el dígito verificador correcto. */
export function cuitValido(texto) {
  const d = soloDigitos(texto);
  if (d.length !== 11) return false;
  if (!["20", "23", "24", "25", "26", "27", "30", "33", "34"].includes(d.slice(0, 2))) return false;
  const suma = PESOS.reduce((acc, peso, i) => acc + peso * Number(d[i]), 0);
  let verificador = 11 - (suma % 11);
  if (verificador === 11) verificador = 0;
  if (verificador === 10) return false;
  return verificador === Number(d[10]);
}

/** Mensaje para mostrar debajo del campo (null si está bien o vacío). */
export function avisoCuit(texto) {
  const d = soloDigitos(texto);
  if (d.length === 0) return null;
  if (d.length !== 11) return `El CUIT tiene 11 números (escribiste ${d.length}).`;
  if (!cuitValido(d)) return "Ese CUIT no es válido: revisá los números (el último no coincide).";
  return null;
}

/** "20123456786" → "20-12345678-6" (si no tiene 11 dígitos, lo deja como vino). */
export function formatearCuit(texto) {
  const d = soloDigitos(texto);
  if (d.length !== 11) return String(texto ?? "");
  return `${d.slice(0, 2)}-${d.slice(2, 10)}-${d.slice(10)}`;
}

/** Aviso para un DNI (entre 1.000.000 y 99.999.999). */
export function avisoDni(texto) {
  const d = soloDigitos(texto);
  if (d.length === 0) return null;
  const n = Number(d);
  if (n < 1_000_000 || n > 99_999_999) return "El DNI tiene 7 u 8 números.";
  return null;
}

/** "CUIT 20-12345678-6" o "DNI 30123456" de un cliente. */
export function textoDocumento(cliente) {
  if (!cliente) return "";
  return Number(cliente.doc_tipo) === 80
    ? `CUIT ${formatearCuit(cliente.doc_nro)}`
    : `DNI ${cliente.doc_nro}`;
}
