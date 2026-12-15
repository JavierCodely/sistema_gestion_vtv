// Validaciones de forma de lo que manda el navegador (las reglas de negocio las valida la BD).
import { ErrorHttp } from "./errores-http.js";

const FECHA = /^\d{4}-\d{2}-\d{2}$/;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function idEntero(valor, mensaje = "El número no es válido") {
  const texto = String(valor ?? "").trim();
  if (!/^\d{1,15}$/.test(texto) || Number(texto) < 1) throw new ErrorHttp(400, mensaje);
  return Number(texto);
}

export function idOpcional(valor, mensaje) {
  if (valor == null || String(valor).trim() === "") return null;
  return idEntero(valor, mensaje);
}

export function fechaOpcional(valor, nombre) {
  if (valor == null || String(valor).trim() === "") return null;
  const texto = String(valor).trim();
  if (!FECHA.test(texto) || Number.isNaN(Date.parse(`${texto}T00:00:00Z`))) {
    throw new ErrorHttp(400, `La fecha "${nombre}" no es válida (AAAA-MM-DD)`);
  }
  return texto;
}

export function uuidOpcional(valor, mensaje) {
  if (valor == null || String(valor).trim() === "") return null;
  if (!UUID.test(String(valor).trim())) throw new ErrorHttp(400, mensaje);
  return String(valor).trim();
}

export function limite(valor, porDefecto = 50) {
  if (valor == null || String(valor).trim() === "") return porDefecto;
  const n = Number(valor);
  if (!Number.isInteger(n) || n < 1 || n > 500)
    throw new ErrorHttp(400, "La cantidad por página tiene que estar entre 1 y 500");
  return n;
}

export function listaIds(valor, { maximo, mensajeVacio, mensajeMaximo }) {
  if (!Array.isArray(valor) || valor.length === 0) throw new ErrorHttp(400, mensajeVacio);
  const ids = [
    ...new Set(valor.map((v) => idEntero(v, "Hay un número de venta que no es válido"))),
  ];
  if (ids.length > maximo) throw new ErrorHttp(400, mensajeMaximo);
  return ids;
}

export function objetoPlano(valor) {
  return valor !== null && typeof valor === "object" && !Array.isArray(valor);
}

export function cuerpo(req) {
  if (!objetoPlano(req.body)) throw new ErrorHttp(400, "Faltan los datos (JSON)");
  return req.body;
}

export function clase(valor) {
  if (valor == null || valor === "") return null;
  const c = String(valor).trim().toUpperCase();
  if (c !== "A" && c !== "B") throw new ErrorHttp(400, "La factura tiene que ser A o B");
  return c;
}
