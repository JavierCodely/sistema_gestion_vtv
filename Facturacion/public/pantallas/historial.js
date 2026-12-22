// Historial: comprobantes emitidos (facturas y NC) con su estado, "Reimprimir" y "Reintentar";
// y la vista de ventas facturadas.

import { h, reemplazar, campo } from "../lib/dom.js";
import { consulta } from "../lib/api.js";
import { pesos, fecha, fechaHora, nombreComprobante } from "../lib/formato.js";
import { notificar, avisar } from "../lib/dialogos.js";
import {
  describirEstado,
  sePuedeReintentar,
  imprimirPorId,
  reintentar,
  vistaEmision,
} from "../lib/emisiones.js";

export async function montar(contenedor, ctx) {
  const { api } = ctx;
  let vista = "comprobantes";
  let filas = [];
  let siguiente = null;

  const estado = campo("Estado", {
    etiqueta: "select",
    opciones: [
      ["", "Todos"],
      ["autorizada", "✅ Aprobados"],
      ["rechazada", "❌ Rechazados"],
      ["a_confirmar", "⏳ A confirmar"],
    ],
  });
  estado.input.addEventListener("change", () => cargar(true));

  const botonComprobantes = h(
    "button",
    { class: "boton pestana", "aria-pressed": "true", onclick: () => cambiarVista("comprobantes") },
    "Comprobantes",
  );
  const botonVentas = h(
    "button",
    { class: "boton pestana", "aria-pressed": "false", onclick: () => cambiarVista("ventas") },
    "Ventas facturadas",
  );
  const estadoLista = h("p", { role: "status" });
  const lista = h("div", { class: "contenedor-tabla llena" });
  const verMas = h(
    "button",
    { class: "boton", hidden: true, onclick: () => cargar(false) },
    "Ver más",
  );

  contenedor.classList.add("ocupa-alto");
  reemplazar(
    contenedor,
    h(
      "p",
      { class: "intro" },
      "Todo lo que se mandó a ARCA. Desde acá reimprimís un ticket o reintentás una factura que no salió.",
    ),
    h(
      "div",
      { class: "pestanas", role: "group", "aria-label": "Qué ver", "data-flechas": "" },
      botonComprobantes,
      botonVentas,
    ),
    h("div", { class: "filtros tarjeta" }, estado.fila),
    estadoLista,
    lista,
    verMas,
  );

  function cambiarVista(nueva) {
    vista = nueva;
    botonComprobantes.setAttribute("aria-pressed", String(nueva === "comprobantes"));
    botonVentas.setAttribute("aria-pressed", String(nueva === "ventas"));
    estado.fila.hidden = nueva !== "comprobantes";
    cargar(true);
  }

  async function cargar(desdeCero) {
    if (desdeCero) {
      filas = [];
      siguiente = null;
    }
    estadoLista.textContent = "Buscando…";
    try {
      if (vista === "comprobantes") {
        const r = await api.get(
          `/api/emisiones${consulta({ estado: estado.input.value, cursor: desdeCero ? "" : siguiente })}`,
        );
        filas = filas.concat(r.emisiones ?? []);
        siguiente = r.siguiente ?? null;
      } else {
        const r = await api.get(
          `/api/ventas${consulta({ estado: "facturadas", cursor: desdeCero ? "" : siguiente })}`,
        );
        filas = filas.concat(r.ventas ?? []);
        siguiente = r.siguiente ?? null;
      }
      estadoLista.textContent = filas.length ? "" : "Todavía no hay nada para mostrar.";
    } catch (error) {
      estadoLista.textContent = `No se pudo leer el historial: ${error.message}`;
    }
    verMas.hidden = !siguiente;
    pintar();
  }

  function pintar() {
    if (vista === "comprobantes") {
      reemplazar(
        lista,
        h(
          "table",
          { class: "tabla apilada" },
          h(
            "thead",
            {},
            h(
              "tr",
              {},
              ["Fecha", "Comprobante", "Cliente", "Total", "Estado", ""].map((t) =>
                h("th", { scope: "col" }, t),
              ),
            ),
          ),
          h("tbody", {}, filas.map(filaEmision)),
        ),
      );
    } else {
      reemplazar(
        lista,
        h(
          "table",
          { class: "tabla apilada" },
          h(
            "thead",
            {},
            h(
              "tr",
              {},
              ["Venta", "Fecha", "Servicio", "Patente", "Precio", "Factura", ""].map((t) =>
                h("th", { scope: "col" }, t),
              ),
            ),
          ),
          h("tbody", {}, filas.map(filaVenta)),
        ),
      );
    }
  }

  function filaEmision(em) {
    const est = describirEstado(em.estado);
    return h(
      "tr",
      {},
      h("td", { "data-label": "Fecha" }, em.fecha ? fecha(em.fecha) : fechaHora(em.creado_en)),
      h(
        "td",
        { "data-label": "Comprobante" },
        nombreComprobante(em),
        em.prueba ? h("span", { class: "etiqueta" }, "prueba") : null,
      ),
      h("td", { "data-label": "Cliente" }, em.receptor?.nombre || "Consumidor Final"),
      h("td", { "data-label": "Total", class: "numero" }, pesos(em.total)),
      h("td", { "data-label": "Estado" }, h("span", { class: `insignia ${est.clase}` }, est.texto)),
      h(
        "td",
        { "data-acciones": "" },
        em.estado === "autorizada"
          ? h(
              "button",
              { class: "boton chico", onclick: () => imprimirPorId(ctx, em.id) },
              "🖨️ Reimprimir",
            )
          : null,
        sePuedeReintentar(em)
          ? h(
              "button",
              {
                class: "boton chico primario",
                onclick: async (ev) => {
                  ev.currentTarget.disabled = true;
                  try {
                    const nueva = await reintentar(ctx, em);
                    await avisar(vistaEmision(nueva, {}), { titulo: "Resultado del reintento" });
                    if (nueva.estado === "autorizada") await imprimirPorId(ctx, nueva.id);
                  } catch (error) {
                    notificar(`No se pudo reintentar: ${error.message}`, "error");
                  }
                  await cargar(true);
                },
              },
              "Reintentar",
            )
          : null,
        em.estado !== "autorizada" && (em.errores || em.mensaje || em.explicacion)
          ? h(
              "button",
              {
                class: "boton chico",
                onclick: () => avisar(vistaEmision(em, {}), { titulo: "Detalle" }),
              },
              "Ver detalle",
            )
          : null,
      ),
    );
  }

  function filaVenta(v) {
    return h(
      "tr",
      {},
      h("td", { "data-label": "Venta" }, `#${v.id}`),
      h("td", { "data-label": "Fecha" }, v.creado_en ? fechaHora(v.creado_en) : fecha(v.fecha)),
      h("td", { "data-label": "Servicio" }, v.servicio_nombre ?? "—"),
      h("td", { "data-label": "Patente" }, v.patente ?? "—"),
      h("td", { "data-label": "Precio", class: "numero" }, pesos(v.precio)),
      h(
        "td",
        { "data-label": "Factura" },
        v.factura ? nombreComprobante({ ...v.factura, cbte_tipo: v.factura.tipo }) : "—",
        v.factura?.cae ? h("div", { class: "chico" }, `CAE ${v.factura.cae}`) : null,
      ),
      h(
        "td",
        { "data-acciones": "" },
        v.factura?.emision_id
          ? h(
              "button",
              { class: "boton chico", onclick: () => imprimirPorId(ctx, v.factura.emision_id) },
              "🖨️ Reimprimir",
            )
          : null,
      ),
    );
  }

  await cargar(true);
}
