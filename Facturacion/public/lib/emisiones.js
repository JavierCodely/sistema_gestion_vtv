// Cómo se muestra el resultado de una emisión (factura o NC) y su impresión.

import { h } from "./dom.js";
import { pesos, fecha, nombreComprobante } from "./formato.js";
import { notificar } from "./dialogos.js";
import { imprimirEmision } from "../impresion.js";

const ESTADOS = {
  preparada: { texto: "⏸️ No se envió", clase: "amarillo" },
  enviando: { texto: "Enviando a ARCA…", clase: "gris" },
  a_confirmar: { texto: "⏳ A confirmar (ARCA no respondió)", clase: "amarillo" },
  autorizada: { texto: "✅ Aprobada", clase: "verde" },
  rechazada: { texto: "❌ Rechazada", clase: "rojo" },
  cancelada: { texto: "Cancelada", clase: "gris" },
};

/** Qué pasó con la emisión, en español simple (para quien no es programador). */
export const EXPLICACION_ESTADO = {
  autorizada: "ARCA la aprobó. Ya tiene CAE.",
  rechazada:
    'ARCA la rechazó: el número no se usó y la venta sigue sin facturar. Mirá abajo qué dijo ARCA, corregí lo que haga falta y tocá "Reintentar".',
  a_confirmar:
    'ARCA no respondió. Tocá "Reintentar": no se va a facturar dos veces (primero se le pregunta a ARCA si la aprobó).',
  preparada:
    'No se llegó a enviar a ARCA (por ejemplo, no hay internet). La venta sigue sin facturar: cuando vuelva la conexión tocá "Reintentar".',
  enviando: "Se está enviando a ARCA. Esperá unos segundos y actualizá.",
  cancelada: "Se canceló: no se envió a ARCA.",
};

export function describirEstado(estado) {
  return ESTADOS[estado] ?? { texto: estado ?? "—", clase: "gris" };
}

/** Estados en los que tiene sentido "Reintentar". */
export function sePuedeReintentar(emision) {
  return ["rechazada", "a_confirmar", "preparada"].includes(emision?.estado);
}

/** Lista de errores/observaciones de ARCA "tal cual" como líneas de texto. */
export function lineasArca(lista) {
  if (!lista) return [];
  const items = Array.isArray(lista) ? lista : [lista];
  return items.map((it) => {
    if (typeof it === "string") return it;
    const codigo = it.Code ?? it.code ?? it.codigo ?? it.Codigo;
    const mensaje = it.Msg ?? it.msg ?? it.mensaje ?? it.Mensaje ?? it.message;
    if (codigo !== undefined || mensaje !== undefined)
      return `${codigo ?? ""}${codigo !== undefined ? ": " : ""}${mensaje ?? ""}`;
    return JSON.stringify(it);
  });
}

/**
 * Tarjeta con el resultado de una emisión.
 * @param {object} emision
 * @param {{ alImprimir?: (e) => void, alReintentar?: (e) => void }} acciones
 */
export function vistaEmision(emision, { alImprimir, alReintentar } = {}) {
  const estado = describirEstado(emision.estado);
  const errores = lineasArca(emision.errores);
  const observaciones = lineasArca(emision.observaciones);
  const autorizada = emision.estado === "autorizada";
  return h(
    "article",
    { class: `resultado ${estado.clase}`, "data-estado": emision.estado },
    h("h3", {}, `${nombreComprobante(emision)} — ${estado.texto}`),
    h(
      "p",
      {},
      `Total ${pesos(emision.total)}`,
      emision.receptor?.nombre
        ? ` · ${emision.receptor.nombre}`
        : emision.receptor
          ? " · Consumidor Final"
          : "",
      emision.prueba ? " · Comprobante de prueba" : "",
    ),
    autorizada
      ? h("p", { class: "cae" }, `CAE ${emision.cae} · vence el ${fecha(emision.cae_vto)}`)
      : null,
    errores.length
      ? h(
          "div",
          { class: "arca-tal-cual" },
          h("strong", {}, "Errores de ARCA (tal cual):"),
          h(
            "ul",
            {},
            errores.map((l) => h("li", {}, l)),
          ),
        )
      : null,
    observaciones.length
      ? h(
          "div",
          { class: "arca-tal-cual" },
          h("strong", {}, "Observaciones de ARCA:"),
          h(
            "ul",
            {},
            observaciones.map((l) => h("li", {}, l)),
          ),
        )
      : null,
    EXPLICACION_ESTADO[emision.estado]
      ? h("p", { class: "que-paso" }, EXPLICACION_ESTADO[emision.estado])
      : null,
    emision.mensaje && !autorizada
      ? h("p", {}, h("strong", {}, "Detalle: "), emision.mensaje)
      : null,
    emision.explicacion
      ? h("p", { class: "explicacion" }, h("strong", {}, "Qué quiere decir: "), emision.explicacion)
      : null,
    h(
      "div",
      { class: "acciones" },
      autorizada && alImprimir
        ? h("button", { class: "boton", onclick: () => alImprimir(emision) }, "🖨️ Imprimir ticket")
        : null,
      sePuedeReintentar(emision) && alReintentar
        ? h(
            "button",
            { class: "boton primario", onclick: () => alReintentar(emision) },
            "Reintentar",
          )
        : null,
    ),
  );
}

/** Trae la emisión completa (con ítems, emisor y QR) y la imprime con la opción configurada. */
export async function imprimirPorId(ctx, id) {
  try {
    const emision = await ctx.api.get(`/api/emisiones/${encodeURIComponent(id)}`);
    const config = await ctx.configuracion();
    const { aviso } = await imprimirEmision(emision, config);
    if (aviso) notificar(aviso, "aviso");
  } catch (error) {
    notificar(`No se pudo imprimir: ${error.message}`, "error");
  }
}

/** Reintenta una emisión y devuelve la emisión actualizada (o lanza). */
export async function reintentar(ctx, emision) {
  const r = await ctx.api.post(`/api/emisiones/${encodeURIComponent(emision.id)}/reintentar`);
  return r.emision;
}
