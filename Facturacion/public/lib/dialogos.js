// Diálogos accesibles (role="dialog", aria-modal, foco atrapado, Esc cierra).

import { h, idUnico } from "./dom.js";

function abrirModal(construir) {
  return new Promise((resolve) => {
    const anterior = globalThis.document.activeElement;
    const idTitulo = idUnico("dialogo-titulo");
    let terminado = false;

    const fondo = h("div", { class: "fondo-modal" });
    const cerrar = (valor) => {
      if (terminado) return;
      terminado = true;
      fondo.remove();
      anterior?.focus?.();
      resolve(valor);
    };
    const { titulo, cuerpo, botones, foco } = construir(cerrar);
    const caja = h(
      "div",
      { class: "modal", role: "dialog", "aria-modal": "true", "aria-labelledby": idTitulo },
      h("h2", { id: idTitulo }, titulo),
      cuerpo,
      h("div", { class: "acciones" }, botones),
    );
    fondo.append(caja);
    fondo.addEventListener("keydown", (ev) => {
      if (ev.key === "Escape") {
        ev.preventDefault();
        cerrar(null);
      } else if (ev.key === "Tab") {
        const enfocables = caja.querySelectorAll("button, input, select, textarea, a[href]");
        if (enfocables.length === 0) return;
        const primero = enfocables[0];
        const ultimo = enfocables[enfocables.length - 1];
        if (ev.shiftKey && globalThis.document.activeElement === primero) {
          ev.preventDefault();
          ultimo.focus();
        } else if (!ev.shiftKey && globalThis.document.activeElement === ultimo) {
          ev.preventDefault();
          primero.focus();
        }
      }
    });
    globalThis.document.body.append(fondo);
    (foco ?? caja.querySelector("button"))?.focus();
  });
}

/** Pregunta sí/no. Devuelve true solo si toca el botón de confirmar. */
export function confirmar(
  mensaje,
  { titulo = "¿Seguro?", si = "Sí, continuar", no = "Cancelar", peligro = false } = {},
) {
  return abrirModal((cerrar) => {
    const botonSi = h(
      "button",
      { class: peligro ? "boton peligro" : "boton primario", onclick: () => cerrar(true) },
      si,
    );
    return {
      titulo,
      cuerpo: [mensaje].flat().map((m) => (typeof m === "string" ? h("p", {}, m) : m)),
      botones: [h("button", { class: "boton", onclick: () => cerrar(false) }, no), botonSi],
      foco: botonSi,
    };
  }).then((v) => v === true);
}

/** Muestra un mensaje con un solo botón. */
export function avisar(mensaje, { titulo = "Aviso", boton = "Entendido" } = {}) {
  return abrirModal((cerrar) => ({
    titulo,
    cuerpo: [mensaje].flat().map((m) => (typeof m === "string" ? h("p", {}, m) : m)),
    botones: [h("button", { class: "boton primario", onclick: () => cerrar(true) }, boton)],
  }));
}

/**
 * Pide un texto. `validar(texto)` devuelve un mensaje de error o null.
 * Devuelve el texto o null si cancela.
 */
export function pedirTexto(
  mensaje,
  {
    titulo = "Completá",
    etiqueta = "Texto",
    si = "Aceptar",
    validar = () => null,
    valor = "",
    tipo = "text",
  } = {},
) {
  return abrirModal((cerrar) => {
    const id = idUnico("pedido");
    const input = h("input", {
      id,
      type: tipo,
      value: valor,
      autocomplete: "off",
      "aria-describedby": `${id}-error`,
    });
    const error = h("p", { class: "error", id: `${id}-error`, role: "alert" });
    const aceptar = () => {
      const problema = validar(input.value);
      if (problema) {
        error.textContent = problema;
        input.focus();
        return;
      }
      cerrar(input.value);
    };
    input.addEventListener("keydown", (ev) => {
      if (ev.key === "Enter") {
        ev.preventDefault();
        aceptar();
      }
    });
    return {
      titulo,
      cuerpo: [
        ...[mensaje].flat().map((m) => (typeof m === "string" ? h("p", {}, m) : m)),
        h("div", { class: "campo" }, h("label", { for: id }, etiqueta), input),
        error,
      ],
      botones: [
        h("button", { class: "boton", onclick: () => cerrar(null) }, "Cancelar"),
        h("button", { class: "boton primario", onclick: aceptar }, si),
      ],
      foco: input,
    };
  });
}

/** Aviso chico arriba de la pantalla (no bloquea). */
export function notificar(mensaje, tipo = "ok") {
  let zona = globalThis.document.getElementById("notificaciones");
  if (!zona) {
    zona = h("div", { id: "notificaciones", "aria-live": "polite" });
    globalThis.document.body.append(zona);
  }
  const nota = h(
    "div",
    { class: `notificacion ${tipo}`, role: tipo === "error" ? "alert" : "status" },
    mensaje,
  );
  zona.append(nota);
  setTimeout(() => nota.remove(), 7000);
}
