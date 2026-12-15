// Ayudas mínimas para armar la pantalla sin innerHTML (todo texto va como texto: sin riesgo de XSS).

/** Documento actual (en los tests se asigna globalThis.document con happy-dom). */
function doc() {
  return globalThis.document;
}

/**
 * Crea un elemento: h("button", { class: "boton", onclick: fn }, "Guardar").
 * - Atributos `on…` con función → addEventListener.
 * - `class`, `for`, `aria-*`, `data-*` y el resto → setAttribute (false/null/undefined se omiten).
 * - `value`, `checked`, `disabled`, `selected`, `hidden` → propiedad.
 * - Hijos: texto, números, nodos, arrays (se aplanan), null/false se ignoran.
 */
export function h(etiqueta, atributos = {}, ...hijos) {
  const el = doc().createElement(etiqueta);
  for (const [clave, valor] of Object.entries(atributos ?? {})) {
    if (valor === undefined || valor === null || valor === false) continue;
    if (clave.startsWith("on") && typeof valor === "function") {
      el.addEventListener(clave.slice(2).toLowerCase(), valor);
    } else if (["value", "checked", "disabled", "selected", "hidden"].includes(clave)) {
      el[clave] = valor;
    } else {
      el.setAttribute(clave, valor === true ? "" : String(valor));
    }
  }
  agregar(el, hijos);
  return el;
}

/** Agrega hijos (texto o nodos, anidados en arrays) a un elemento. */
export function agregar(el, hijos) {
  for (const hijo of [hijos].flat(Infinity)) {
    if (hijo === null || hijo === undefined || hijo === false) continue;
    el.append(typeof hijo === "object" ? hijo : doc().createTextNode(String(hijo)));
  }
  return el;
}

/** Vacía un elemento y le pone los hijos nuevos. */
export function reemplazar(el, ...hijos) {
  el.replaceChildren();
  return agregar(el, hijos);
}

/** Convierte un SVG (texto generado por nosotros, no por el usuario) en nodo. */
export function nodoDesdeHtml(html) {
  const plantilla = doc().createElement("template");
  plantilla.innerHTML = html;
  return plantilla.content.firstElementChild;
}

export { escaparHtml } from "./formato.js";

let contadorIds = 0;
/** Id único para unir <label for> con su campo. */
export function idUnico(prefijo = "campo") {
  contadorIds += 1;
  return `${prefijo}-${contadorIds}`;
}

/** Campo con etiqueta: devuelve { fila, input }. */
export function campo(etiqueta, atributosInput = {}, ayuda = null) {
  const id = atributosInput.id ?? idUnico();
  const idAyuda = ayuda ? `${id}-ayuda` : undefined;
  const tag = atributosInput.etiqueta ?? "input";
  const resto = { ...atributosInput };
  const opciones = resto.opciones;
  delete resto.etiqueta;
  delete resto.opciones;
  const input =
    tag === "select"
      ? h(
          "select",
          { ...resto, id, "aria-describedby": idAyuda },
          (opciones ?? []).map(([valor, texto]) => h("option", { value: String(valor) }, texto)),
        )
      : h(tag, { ...resto, id, "aria-describedby": idAyuda });
  const fila = h(
    "div",
    { class: "campo" },
    h("label", { for: id }, etiqueta),
    input,
    ayuda ? h("p", { class: "ayuda", id: idAyuda }, ayuda) : null,
  );
  return { fila, input };
}
