// Log en vivo (solo admin): cada llamada a ARCA con lo que se mandó y lo que devolvió (o el error),
// cada pedido a la API con su resultado y los mensajes del servidor, en homologación y producción.
// No se guarda nada: se ve lo que pasó desde que se abrió la app en esta pestaña (ctx.log junta los
// eventos en memoria); al cerrar la pestaña o salir, se borra.

import { h, reemplazar, campo } from "../lib/dom.js";
import { filtrarEventos, textoParaCopiar } from "../lib/log-vivo.js";
import { copiar } from "./configuracion.js";

const ESTADOS = {
  conectando: ["🟡", "Conectando…"],
  en_vivo: ["🟢", "En vivo"],
  reconectando: ["🟠", "Se cortó: reconectando…"],
  detenido: ["⚪", "Detenido"],
};
const TIPOS = { arca: "ARCA", api: "API", servidor: "Servidor" };
const AMBIENTES = { homologacion: "Homologación", produccion: "Producción" };

function hora(iso) {
  const d = new Date(iso);
  return Number.isNaN(d.getTime())
    ? ""
    : d.toLocaleTimeString("es-AR", { hour12: false, timeZone: "America/Argentina/Buenos_Aires" });
}

export async function montar(contenedor, ctx) {
  const colector = ctx.log;
  if (!colector) {
    reemplazar(
      contenedor,
      h("p", { class: "error", role: "alert" }, "El log en vivo es solo para administradores."),
    );
    return;
  }

  const filtros = { ambiente: "", soloErrores: false, tipo: "", texto: "" };
  const abiertos = new Set(); // ids de eventos con el detalle abierto
  let pausado = false;
  let ultimo = colector.estado();

  const estadoEl = h("p", { class: "log-estado", role: "status", "data-estado": "" });
  const contador = h("span", { class: "ayuda" });
  const lista = h("ol", { class: "log-lista llena", "aria-live": "off", "data-navegable": "" });

  const ambiente = campo("Ambiente", {
    etiqueta: "select",
    opciones: [
      ["", "Todos"],
      ["homologacion", "Homologación"],
      ["produccion", "Producción"],
    ],
    "data-filtro": "ambiente",
  });
  const tipo = campo("Tipo", {
    etiqueta: "select",
    opciones: [
      ["", "Todo"],
      ["arca", "Llamadas a ARCA"],
      ["api", "Pedidos a la API"],
      ["servidor", "Mensajes del servidor"],
    ],
    "data-filtro": "tipo",
  });
  const texto = campo("Buscar", {
    type: "search",
    placeholder: "CUIT, número, código de error…",
    "data-filtro": "texto",
  });
  const soloErrores = h("input", {
    type: "checkbox",
    id: "log-solo-errores",
    "data-filtro": "errores",
  });
  for (const [c, clave] of [
    [ambiente.input, "ambiente"],
    [tipo.input, "tipo"],
  ])
    c.addEventListener("change", () => {
      filtros[clave] = c.value;
      dibujar();
    });
  texto.input.addEventListener("input", () => {
    filtros.texto = texto.input.value;
    dibujar();
  });
  soloErrores.addEventListener("change", () => {
    filtros.soloErrores = soloErrores.checked;
    dibujar();
  });

  const botonPausa = h(
    "button",
    {
      type: "button",
      class: "boton",
      "data-accion": "pausar",
      onclick: () => {
        pausado = !pausado;
        botonPausa.textContent = pausado ? "▶ Seguir" : "⏸ Pausar";
        dibujar();
      },
    },
    "⏸ Pausar",
  );

  contenedor.classList.add("ocupa-alto");
  reemplazar(
    contenedor,
    h(
      "p",
      { class: "ayuda" },
      "Lo que pasa en vivo: cada llamada a ARCA (lo que se mandó y lo que devolvió), cada pedido a la API y los errores del servidor. ",
      h("strong", {}, "No se guarda nada"),
      ": ves lo que pasó desde que abriste la app en esta pestaña, aunque estés en otra pantalla. Al cerrar la pestaña o salir, se borra.",
    ),
    h("div", { class: "log-barra" }, estadoEl, contador),
    h(
      "div",
      { class: "log-filtros" },
      ambiente.fila,
      tipo.fila,
      texto.fila,
      h(
        "div",
        { class: "campo" },
        h("label", { for: "log-solo-errores" }, soloErrores, " Solo errores"),
      ),
    ),
    h(
      "div",
      { class: "acciones" },
      botonPausa,
      h(
        "button",
        {
          type: "button",
          class: "boton",
          "data-accion": "copiar-todo",
          onclick: () => copiar(textoParaCopiar(filtrarEventos(ultimo.eventos, filtros))),
        },
        "📋 Copiar lo que se ve",
      ),
      h(
        "button",
        {
          type: "button",
          class: "boton",
          "data-accion": "limpiar",
          onclick: () => {
            abiertos.clear();
            colector.limpiar();
          },
        },
        "🗑 Limpiar",
      ),
    ),
    lista,
  );

  function bloque(tituloTexto, det) {
    if (!det?.texto) return null;
    return h(
      "div",
      { class: "log-bloque" },
      h("h4", {}, tituloTexto, det.cortado ? " (cortado: era muy largo)" : ""),
      h("pre", { class: "codigo" }, det.texto),
    );
  }

  function fila(e) {
    const abierto = abiertos.has(e.id);
    const detalle = [
      e.error ? h("p", { class: "error" }, h("strong", {}, "Error: "), e.error) : null,
      e.mensaje ? h("p", {}, h("strong", {}, "Mensaje: "), e.mensaje) : null,
      e.origen || e.ruta ? h("p", {}, h("strong", {}, "Desde: "), e.origen ?? e.ruta) : null,
      e.cuit ? h("p", {}, h("strong", {}, "CUIT emisor: "), e.cuit) : null,
      e.emision_id ? h("p", {}, h("strong", {}, "Emisión: "), `#${e.emision_id}`) : null,
      bloque("Lo que se mandó", e.pedido),
      bloque(e.tipo === "arca" ? "Lo que devolvió ARCA" : "Respuesta", e.respuesta),
      h(
        "button",
        { type: "button", class: "boton chico", onclick: () => copiar(textoParaCopiar([e])) },
        "📋 Copiar este evento",
      ),
    ];
    const resumen = [
      h("span", { class: "log-hora" }, hora(e.hora)),
      h(
        "span",
        { class: "log-nivel", "aria-label": e.nivel === "error" ? "Error" : "Bien" },
        e.nivel === "error" ? "❌" : "✅",
      ),
      h("span", { class: "insignia gris" }, TIPOS[e.tipo] ?? e.tipo),
      e.ambiente
        ? h(
            "span",
            { class: `insignia ${e.ambiente === "produccion" ? "verde" : "amarillo"}` },
            AMBIENTES[e.ambiente] ?? e.ambiente,
          )
        : null,
      h("span", { class: "log-titulo" }, e.titulo ?? ""),
      e.status ? h("span", { class: "ayuda" }, String(e.status)) : null,
      e.duracion_ms != null ? h("span", { class: "ayuda" }, `${e.duracion_ms} ms`) : null,
      e.usuario ? h("span", { class: "ayuda" }, e.usuario) : null,
    ];
    return h(
      "li",
      {
        class: `log-evento ${e.nivel === "error" ? "mal" : ""}`,
        "data-tipo": e.tipo,
        "data-id": e.id,
      },
      h(
        "button",
        {
          type: "button",
          class: "log-resumen",
          "data-item": "",
          "aria-expanded": abierto ? "true" : "false",
          onclick: () => {
            if (abiertos.has(e.id)) abiertos.delete(e.id);
            else abiertos.add(e.id);
            dibujar(true);
          },
        },
        resumen,
      ),
      abierto ? h("div", { class: "log-detalle" }, detalle) : null,
    );
  }

  function dibujar(forzar = false) {
    const [icono, textoEstado] = ESTADOS[ultimo.estado] ?? ESTADOS.detenido;
    estadoEl.dataset.estado = ultimo.estado;
    reemplazar(
      estadoEl,
      `${icono} ${textoEstado}`,
      ultimo.error && ultimo.estado !== "en_vivo" ? ` · ${ultimo.error}` : "",
    );
    if (pausado && !forzar) return;
    // Al llegar eventos nuevos se redibuja: el que estaba elegido con el teclado sigue elegido.
    const doc = contenedor.ownerDocument;
    const enfocado = lista.contains(doc.activeElement)
      ? doc.activeElement.closest("[data-id]")?.dataset.id
      : null;
    const visibles = filtrarEventos(ultimo.eventos, filtros);
    contador.textContent = `${visibles.length} de ${ultimo.eventos.length} eventos${pausado ? " · pausado" : ""}`;
    reemplazar(
      lista,
      visibles.length === 0
        ? h(
            "li",
            { class: "ayuda", "data-vacio": "" },
            ultimo.eventos.length === 0
              ? "Todavía no pasó nada. Facturá, verificá o probá la conexión y lo vas a ver acá."
              : "Ningún evento coincide con los filtros.",
          )
        : visibles.map(fila),
    );
    if (enfocado)
      [...lista.querySelectorAll("[data-id]")]
        .find((li) => li.dataset.id === enfocado)
        ?.querySelector(".log-resumen")
        ?.focus({ preventScroll: true });
  }

  let dejar = null;
  dejar = colector.suscribir((s) => {
    // La pantalla ya no está (se fue a otra): se deja de dibujar; el colector sigue juntando.
    if (!contenedor.isConnected) {
      dejar?.();
      return;
    }
    ultimo = s;
    dibujar();
  });
}
