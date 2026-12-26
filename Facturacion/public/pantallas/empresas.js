// Empresas (migración 73): las empresas que cargan el administrador (Facturas A) y los cajeros (desde la
// caja) con su estado: ventas por transferencia sin facturar, lo que falta cobrar y sus facturas A.
// "Facturar sus ventas" abre Ventas con las de esa empresa elegidas; al autorizarse, la base guarda la
// factura en "Facturas A" del Sistema VTV y ahí el administrador marca el depósito.

import { h, reemplazar, campo } from "../lib/dom.js";
import { consulta } from "../lib/api.js";
import { pesos, fecha, nombreFacturaA } from "../lib/formato.js";
import { formatearCuit } from "../lib/cuit.js";

/** Insignia del estado de una factura A (el mismo criterio que v_facturas_a). */
export function estadoFacturaA(f) {
  if (f.estado === "pendiente") {
    return { texto: `Pendiente de depósito · ${pesos(f.pendiente)}`, color: "amarillo" };
  }
  if (f.estado === "sin_ventas") return { texto: "Sin ventas (todas anuladas)", color: "gris" };
  return { texto: f.depositada_en ? "Depositada" : "Cobrada", color: "verde" };
}

/** "3 ventas · $ 36.300,00" o "—". */
export function cantidadYTotal({ cantidad, total }) {
  if (!cantidad) return "—";
  return `${cantidad} ${cantidad === 1 ? "venta" : "ventas"} · ${pesos(total)}`;
}

export async function montar(contenedor, ctx) {
  const { api } = ctx;
  let empresas = [];
  let elegida = null; // id
  let pedidoDetalle = 0;

  const buscar = campo("Buscar por razón social o CUIT", { type: "search", autocomplete: "off" });
  const estadoLista = h("p", { class: "estado-lista", role: "status" });
  const cuerpo = h("tbody");
  const detalle = h("section", {
    class: "tarjeta panel-empresa",
    "aria-live": "polite",
    "aria-label": "Empresa elegida",
  });
  let temporizador = null;
  buscar.input.addEventListener("input", () => {
    clearTimeout(temporizador);
    temporizador = setTimeout(cargar, 300);
  });

  contenedor.classList.add("ocupa-alto");
  reemplazar(
    contenedor,
    h(
      "p",
      { class: "intro" },
      'Las empresas del Sistema VTV (las carga el administrador en "Facturas A" o el cajero desde la caja). Elegí una para facturar sus transferencias: la factura queda guardada en "Facturas A" y el administrador marca el depósito cuando se acredita.',
    ),
    h("div", { class: "filtros tarjeta" }, buscar.fila),
    h(
      "div",
      { class: "dos-columnas llena" },
      h(
        "section",
        { class: "lista columna-lista", "aria-label": "Empresas" },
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
                ["Empresa", "Sin facturar", "Sin cobrar", "Facturas"].map((t) =>
                  h("th", { scope: "col" }, t),
                ),
              ),
            ),
            cuerpo,
          ),
        ),
      ),
      detalle,
    ),
  );
  pintarDetalleVacio();

  async function cargar() {
    estadoLista.textContent = "Buscando empresas…";
    try {
      const r = await api.get(`/api/empresas${consulta({ buscar: buscar.input.value.trim() })}`);
      empresas = r.empresas ?? [];
      const conVentas = empresas.filter((e) => e.sin_facturar.cantidad > 0).length;
      estadoLista.textContent = empresas.length
        ? `${empresas.length} ${empresas.length === 1 ? "empresa" : "empresas"}${
            conVentas ? ` · ${conVentas} con ventas sin facturar` : ""
          }.`
        : "No hay empresas con esa búsqueda.";
    } catch (error) {
      empresas = [];
      estadoLista.textContent = `No se pudieron leer las empresas: ${error.message}`;
    }
    pintarFilas();
  }

  function pintarFilas() {
    reemplazar(
      cuerpo,
      empresas.map((e) =>
        h(
          "tr",
          {
            class: e.id === elegida ? "elegida" : "",
            "data-empresa": e.id,
            tabindex: "0",
            "data-principal": "",
            onclick: () => elegir(e.id),
            onkeydown: (ev) => {
              if (ev.key === "Enter") elegir(e.id);
            },
          },
          h(
            "td",
            { "data-label": "Empresa" },
            h("strong", {}, e.razon_social),
            h("span", { class: "chico bloque" }, `CUIT ${formatearCuit(e.cuit)}`),
            e.activa ? null : h("span", { class: "etiqueta" }, "Desactivada"),
          ),
          h(
            "td",
            { "data-label": "Sin facturar", class: e.sin_facturar.cantidad ? "destacado" : "" },
            cantidadYTotal(e.sin_facturar),
          ),
          h("td", { "data-label": "Sin cobrar" }, cantidadYTotal(e.pendientes)),
          h("td", { "data-label": "Facturas", class: "numero" }, String(e.facturas_cantidad)),
        ),
      ),
    );
  }

  function pintarDetalleVacio() {
    reemplazar(
      detalle,
      h("h2", {}, "Empresa"),
      h("p", { class: "ayuda" }, "Elegí una empresa de la lista para ver su estado y facturarla."),
    );
  }

  async function elegir(id) {
    elegida = id;
    pintarFilas();
    const numero = ++pedidoDetalle;
    reemplazar(detalle, h("p", { role: "status" }, "Leyendo la empresa…"));
    try {
      const e = await api.get(`/api/empresas/${id}`);
      if (numero !== pedidoDetalle) return; // eligió otra mientras tanto
      pintarDetalle(e);
    } catch (error) {
      if (numero !== pedidoDetalle) return;
      reemplazar(
        detalle,
        h("p", { class: "error", role: "alert" }, `No se pudo leer la empresa: ${error.message}`),
      );
    }
  }

  function pintarDetalle(e) {
    const facturas = e.facturas ?? [];
    reemplazar(
      detalle,
      h("h2", {}, e.razon_social),
      h(
        "p",
        { class: "chico" },
        `CUIT ${formatearCuit(e.cuit)} · `,
        e.cliente_id
          ? "ya es cliente de facturación"
          : "todavía no es cliente de facturación (se carga al facturar)",
      ),
      h(
        "dl",
        { class: "datos-empresa" },
        h("dt", {}, "Ventas sin facturar"),
        h("dd", {}, cantidadYTotal(e.sin_facturar)),
        h("dt", {}, "Sin cobrar (transferencias pendientes)"),
        h("dd", {}, cantidadYTotal(e.pendientes)),
      ),
      e.sin_facturar.cantidad
        ? h(
            "button",
            {
              class: "boton primario grande",
              "data-principal": "",
              onclick: () => ctx.irA(`ventas?empresa=${e.id}`),
            },
            `Facturar sus ${e.sin_facturar.cantidad === 1 ? "venta" : `${e.sin_facturar.cantidad} ventas`}`,
          )
        : h("p", { class: "ayuda" }, "No tiene ventas sin facturar. 🎉"),
      h("h3", {}, "Facturas A"),
      facturas.length
        ? h(
            "ul",
            { class: "facturas-empresa", "data-navegable": "" },
            facturas.map((f) => {
              const estado = estadoFacturaA(f);
              return h(
                "li",
                { "data-item": "", "data-factura": f.id, tabindex: "-1" },
                h(
                  "div",
                  { class: "factura-empresa-titulo" },
                  h("strong", {}, nombreFacturaA(f.numero, f.id)),
                  f.homologacion
                    ? h("span", { class: "etiqueta" }, "De prueba (homologación)")
                    : null,
                  h("span", { class: `insignia ${estado.color}` }, estado.texto),
                ),
                h(
                  "span",
                  { class: "chico" },
                  `${fecha(f.fecha)} · ${f.cantidad_ventas} ${f.cantidad_ventas === 1 ? "venta" : "ventas"} · ${pesos(f.total)} · `,
                  f.emitida_en_arca ? "emitida desde esta app" : "cargada por el administrador",
                ),
              );
            }),
          )
        : h("p", { class: "ayuda" }, "Todavía no tiene facturas A."),
      h(
        "p",
        { class: "ayuda" },
        'El depósito lo marca el administrador en el Sistema VTV → "Facturas A" → la empresa → "Depositado".',
      ),
    );
  }

  await cargar();
}
