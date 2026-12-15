// Notas de crédito pendientes: ventas anuladas en el Sistema VTV que ya tenían factura.

import { h, reemplazar } from "../lib/dom.js";
import { consulta } from "../lib/api.js";
import { pesos, fechaHora, fecha, nombreComprobante } from "../lib/formato.js";
import { confirmar, notificar } from "../lib/dialogos.js";
import { vistaEmision, imprimirPorId, reintentar } from "../lib/emisiones.js";

export async function montar(contenedor, ctx) {
  const { api } = ctx;
  let ventas = [];
  let siguiente = null;
  const estadoLista = h("p", { role: "status" });
  const cuerpo = h("tbody");
  const verMas = h(
    "button",
    { class: "boton", hidden: true, onclick: () => cargar(false) },
    "Ver más",
  );
  const resultados = h("section", { class: "resultados", "aria-live": "polite" });

  contenedor.classList.add("ocupa-alto");
  reemplazar(
    contenedor,
    h(
      "p",
      { class: "intro" },
      "Cuando en el Sistema VTV se anula una venta que ya tenía factura, ARCA necesita una nota de crédito que la cancele. Acá aparecen las que faltan.",
    ),
    estadoLista,
    h(
      "div",
      { class: "contenedor-tabla llena" },
      h(
        "table",
        { class: "tabla apilada" },
        h(
          "thead",
          {},
          h(
            "tr",
            {},
            ["Venta", "Fecha", "Servicio", "Patente", "Importe", "Factura", ""].map((t) =>
              h("th", { scope: "col" }, t),
            ),
          ),
        ),
        cuerpo,
      ),
    ),
    verMas,
    resultados,
  );

  async function cargar(desdeCero) {
    if (desdeCero) {
      ventas = [];
      siguiente = null;
    }
    estadoLista.textContent = "Buscando…";
    try {
      const r = await api.get(
        `/api/ventas${consulta({ estado: "nc_pendiente", cursor: desdeCero ? "" : siguiente })}`,
      );
      ventas = ventas.concat(r.ventas ?? []);
      siguiente = r.siguiente ?? null;
      estadoLista.textContent = ventas.length
        ? `${ventas.length} ${ventas.length === 1 ? "nota de crédito pendiente" : "notas de crédito pendientes"}.`
        : "No hay notas de crédito pendientes. ✅";
    } catch (error) {
      estadoLista.textContent = `No se pudieron leer las ventas: ${error.message}`;
    }
    verMas.hidden = !siguiente;
    reemplazar(cuerpo, ventas.map(fila));
  }

  function fila(v) {
    const factura = v.factura
      ? nombreComprobante({ ...v.factura, cbte_tipo: v.factura.tipo })
      : "—";
    return h(
      "tr",
      {},
      h("td", { "data-label": "Venta" }, `#${v.id}`),
      h("td", { "data-label": "Fecha" }, v.creado_en ? fechaHora(v.creado_en) : fecha(v.fecha)),
      h("td", { "data-label": "Servicio" }, v.servicio_nombre ?? "—"),
      h("td", { "data-label": "Patente" }, v.patente ?? "—"),
      h("td", { "data-label": "Importe", class: "numero" }, pesos(v.precio)),
      h("td", { "data-label": "Factura" }, factura),
      h(
        "td",
        { "data-acciones": "" },
        h(
          "button",
          {
            class: "boton primario chico",
            onclick: async (ev) => {
              const boton = ev.currentTarget;
              const ok = await confirmar(
                [
                  `Se va a emitir la nota de crédito de la ${factura} por ${pesos(v.precio)} (venta #${v.id}).`,
                ],
                { titulo: "Emitir nota de crédito", si: "Sí, emitir" },
              );
              if (!ok) return;
              boton.disabled = true;
              boton.textContent = "Emitiendo…";
              try {
                const r = await api.post("/api/notas-credito", { venta_id: v.id });
                mostrar(r.emision);
                if (r.emision?.estado === "autorizada") await imprimirPorId(ctx, r.emision.id);
              } catch (error) {
                notificar(`No se pudo emitir la nota de crédito: ${error.message}`, "error");
              }
              await cargar(true);
            },
          },
          "Emitir nota de crédito",
        ),
      ),
    );
  }

  function mostrar(emision) {
    if (!emision) return;
    const tarjeta = vistaEmision(emision, {
      alImprimir: (e) => imprimirPorId(ctx, e.id),
      alReintentar: async (e) => {
        try {
          const nueva = await reintentar(ctx, e);
          tarjeta.remove();
          mostrar(nueva);
          if (nueva.estado === "autorizada") await imprimirPorId(ctx, nueva.id);
          await cargar(true);
        } catch (error) {
          notificar(`No se pudo reintentar: ${error.message}`, "error");
        }
      },
    });
    resultados.prepend(tarjeta);
  }

  await cargar(true);
}
