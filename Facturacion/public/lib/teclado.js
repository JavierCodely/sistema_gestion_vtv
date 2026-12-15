// Manejo con el teclado (decisión 2026-12-10): listas y tablas con flechas, menú con ←/→ y Alt+número,
// y pestañas con flechas. Todo por delegación sobre el documento: las pantallas solo dibujan tablas
// normales (o marcan una lista con data-navegable y sus ítems con data-item) y ya funcionan.
//
// Listas y tablas (cada fila de un <tbody>, o cada [data-item] dentro de [data-navegable]):
//   ↑/↓ fila anterior/siguiente · Inicio/Fin primera/última · RePág/AvPág de a 10
//   Espacio marca/desmarca la fila (su casilla) · Enter hace la acción principal de la fila
//   ([data-principal], si no el primer botón o enlace; si no hay, marca la casilla).
// Cada lista tiene una sola fila en el orden de Tab (tabindex 0, "tabindex itinerante"): Tab entra a
// la lista y sale de ella sin recorrer fila por fila.

import { h } from "./dom.js";

export const SALTO_PAGINA = 10;

/** Filas de una tabla (hijas del <tbody>) o ítems de una lista navegable. */
const FILAS = ":scope > tr:not([data-vacio]):not([hidden])";
const ITEMS = "[data-item]:not([hidden])";

/** Controles que usan las flechas por su cuenta: ahí las flechas no mueven la fila. */
function usaFlechas(el) {
  if (!el?.matches) return false;
  if (el.matches("textarea, select, [contenteditable='true'], [role='tab']")) return true;
  if (el.matches("input")) return !["checkbox", "button", "submit", "reset"].includes(el.type);
  return false;
}

/** El ítem (fila) que contiene al elemento y su contenedor, o null. */
export function itemDe(el) {
  const fila = el?.closest?.("tbody > tr, [data-navegable] [data-item]");
  if (!fila || fila.matches("[data-vacio]")) return null;
  const contenedor = fila.matches("[data-item]")
    ? fila.closest("[data-navegable]")
    : fila.parentElement;
  return contenedor ? { fila, contenedor } : null;
}

export function itemsDe(contenedor) {
  return [...contenedor.querySelectorAll(contenedor.matches("tbody") ? FILAS : ITEMS)];
}

/** Deja una sola fila en el orden de Tab: la activa (o la primera). */
export function prepararLista(contenedor, activa = null) {
  const items = itemsDe(contenedor);
  if (items.length === 0) return;
  const elegida =
    activa && items.includes(activa) ? activa : (items.find((i) => i.tabIndex === 0) ?? items[0]);
  for (const i of items) i.tabIndex = i === elegida ? 0 : -1;
}

function enfocar(contenedor, item) {
  prepararLista(contenedor, item);
  item.focus({ preventScroll: true });
  item.scrollIntoView?.({ block: "nearest" });
}

/** Acción principal de una fila (Enter). */
function accionPrincipal(fila) {
  const principal =
    fila.querySelector("[data-principal]:not(:disabled)") ??
    fila.querySelector("button:not(:disabled), a[href]");
  if (principal) return principal.click();
  fila.querySelector("input[type='checkbox']:not(:disabled)")?.click();
}

/** Tras marcar o actuar, la pantalla puede volver a dibujar la lista: se vuelve a la misma fila. */
function volverA(contenedor, indice) {
  const doc = contenedor.ownerDocument;
  const recuperar = () => {
    const actual = doc.activeElement;
    if (contenedor.isConnected && actual && actual !== doc.body) return;
    const items = itemsDe(contenedor);
    const item = items[Math.min(indice, items.length - 1)];
    if (item) enfocar(contenedor, item);
  };
  recuperar();
  setTimeout(recuperar, 0);
}

function teclaEnLista(ev) {
  const encontrado = itemDe(ev.target);
  if (!encontrado || usaFlechas(ev.target)) return;
  const { fila, contenedor } = encontrado;
  const items = itemsDe(contenedor);
  const i = items.indexOf(fila);
  if (i < 0) return;
  const destino = {
    ArrowDown: Math.min(i + 1, items.length - 1),
    ArrowUp: Math.max(i - 1, 0),
    Home: 0,
    End: items.length - 1,
    PageDown: Math.min(i + SALTO_PAGINA, items.length - 1),
    PageUp: Math.max(i - SALTO_PAGINA, 0),
  }[ev.key];
  if (destino !== undefined) {
    ev.preventDefault();
    enfocar(contenedor, items[destino]);
    return;
  }
  // Espacio y Enter solo sobre la fila misma (en un botón o casilla hacen lo suyo; si la fila es
  // un botón, como en el log, también).
  if (ev.target !== fila || fila.matches("button, a[href]")) return;
  if (ev.altKey || ev.ctrlKey || ev.metaKey) return;
  if (ev.key === " ") {
    const casilla = fila.querySelector("input[type='checkbox']:not(:disabled)");
    if (!casilla) return;
    ev.preventDefault();
    casilla.click();
    volverA(contenedor, i);
  } else if (ev.key === "Enter") {
    ev.preventDefault();
    accionPrincipal(fila);
    volverA(contenedor, i);
  }
}

/** Grupos horizontales ([data-flechas]: el menú, "Qué ver"): ←/→ (e Inicio/Fin) entre opciones. */
function teclaEnMenu(ev) {
  const menu = ev.target.closest?.("[data-flechas]");
  if (!menu) return;
  const opciones = [...menu.querySelectorAll("a[href], button:not(:disabled)")];
  const i = opciones.indexOf(ev.target);
  if (i < 0) return;
  const destino = {
    ArrowRight: (i + 1) % opciones.length,
    ArrowLeft: (i - 1 + opciones.length) % opciones.length,
    Home: 0,
    End: opciones.length - 1,
  }[ev.key];
  if (destino === undefined) return;
  ev.preventDefault();
  opciones[destino].focus();
}

/** Alt+1…9: ir directo a la pantalla N del menú. */
function atajoDePantalla(ev) {
  if (!ev.altKey || ev.ctrlKey || ev.metaKey || ev.shiftKey) return;
  const numero = /^Digit([1-9])$/.exec(ev.code)?.[1];
  if (!numero) return;
  const enlace = document.querySelectorAll("[data-menu] a[href]")[Number(numero) - 1];
  if (!enlace) return;
  ev.preventDefault();
  enlace.click();
}

/**
 * Instala el teclado en el documento (una sola vez): delegación de teclas y un observador que deja
 * cada lista nueva con una sola fila en el orden de Tab.
 */
export function instalarTeclado(doc = globalThis.document) {
  if (doc.__tecladoInstalado) return;
  doc.__tecladoInstalado = true;
  doc.addEventListener("keydown", (ev) => {
    if (ev.defaultPrevented) return;
    atajoDePantalla(ev);
    if (ev.defaultPrevented) return;
    teclaEnMenu(ev);
    if (ev.defaultPrevented) return;
    teclaEnLista(ev);
  });
  doc.addEventListener("focusin", (ev) => {
    const encontrado = itemDe(ev.target);
    if (encontrado) prepararLista(encontrado.contenedor, encontrado.fila);
  });
  const preparar = () => {
    for (const c of doc.querySelectorAll("tbody, [data-navegable]")) prepararLista(c);
  };
  const Observador = doc.defaultView?.MutationObserver ?? globalThis.MutationObserver;
  if (Observador) new Observador(preparar).observe(doc.body, { childList: true, subtree: true });
  preparar();
}

/**
 * Pestañas accesibles (role=tablist): ←/→, Inicio y Fin cambian de pestaña; solo la elegida está en
 * el orden de Tab. Devuelve { elemento, elegir(id), actual() }.
 * @param {Array<{ id: string, titulo: string, contenido: Node }>} lista
 * @param {{ etiqueta: string, inicial?: string, alCambiar?: (id: string) => void }} opciones
 */
export function pestanas(lista, { etiqueta, inicial, alCambiar } = {}) {
  const base = `pestana-${Math.random().toString(36).slice(2, 8)}`;
  const botones = new Map();
  const paneles = new Map();
  let actual = null;

  function elegir(id, { enfocar: conFoco = false, avisar = true } = {}) {
    if (!botones.has(id)) id = lista[0].id;
    actual = id;
    for (const [clave, boton] of botones) {
      const si = clave === id;
      boton.setAttribute("aria-selected", si ? "true" : "false");
      boton.tabIndex = si ? 0 : -1;
      paneles.get(clave).hidden = !si;
    }
    if (conFoco) botones.get(id).focus();
    if (avisar) alCambiar?.(id);
  }

  const tablist = h(
    "div",
    {
      class: "pestanas-barra",
      role: "tablist",
      "aria-label": etiqueta,
      onkeydown: (ev) => {
        const ids = lista.map((p) => p.id);
        const i = ids.indexOf(actual);
        const destino = {
          ArrowRight: (i + 1) % ids.length,
          ArrowLeft: (i - 1 + ids.length) % ids.length,
          Home: 0,
          End: ids.length - 1,
        }[ev.key];
        if (destino === undefined) return;
        ev.preventDefault();
        elegir(ids[destino], { enfocar: true });
      },
    },
    lista.map((p) => {
      const boton = h(
        "button",
        {
          type: "button",
          role: "tab",
          id: `${base}-${p.id}`,
          "aria-controls": `${base}-${p.id}-panel`,
          "data-pestana": p.id,
          onclick: () => elegir(p.id),
        },
        p.titulo,
      );
      botones.set(p.id, boton);
      return boton;
    }),
  );
  const contenedorPaneles = lista.map((p) => {
    const panel = h(
      "div",
      {
        role: "tabpanel",
        class: "pestana-panel",
        id: `${base}-${p.id}-panel`,
        "aria-labelledby": `${base}-${p.id}`,
        tabindex: "0",
      },
      p.contenido,
    );
    paneles.set(p.id, panel);
    return panel;
  });
  const elemento = h("div", { class: "pestanas-contenedor" }, tablist, contenedorPaneles);
  elegir(inicial ?? lista[0].id, { avisar: false });
  return { elemento, elegir, actual: () => actual };
}

/** Pestaña guardada en la URL (#/pantalla?pestana=x) sin volver a dibujar la pantalla. */
export function pestanaDeLaUrl() {
  const consulta = globalThis.location?.hash.split("?")[1] ?? "";
  return new URLSearchParams(consulta).get("pestana");
}

export function recordarPestana(id) {
  const loc = globalThis.location;
  if (!loc) return;
  const [ruta] = loc.hash.split("?");
  // replaceState no dispara "hashchange": la pantalla no se vuelve a montar.
  globalThis.history?.replaceState(null, "", `${ruta}?pestana=${encodeURIComponent(id)}`);
}
