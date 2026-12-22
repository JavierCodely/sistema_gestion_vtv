// Teclado (public/lib/teclado.js) con happy-dom: filas de listas y tablas, menú, Alt+número y pestañas.
// El diseño y el teclado en un navegador real están en tests/server/navegador.test.js.
import { test, beforeEach, afterEach } from "node:test";
import assert from "node:assert/strict";
import { crearNavegador } from "./_dom.js";
import { h, reemplazar } from "../../public/lib/dom.js";
import { SALTO_PAGINA, instalarTeclado, pestanas } from "../../public/lib/teclado.js";

let nav;
beforeEach(() => {
  nav = crearNavegador();
  instalarTeclado(nav.document);
});
afterEach(async () => {
  await nav.cerrar();
});

const esperar = (ms = 0) => new Promise((r) => setTimeout(r, ms));

function tecla(el, key, extra = {}) {
  const ev = new nav.window.KeyboardEvent("keydown", {
    key,
    bubbles: true,
    cancelable: true,
    ...extra,
  });
  el.dispatchEvent(ev);
  return ev;
}

const activo = () => nav.document.activeElement;

/** Tabla de ventas como la de la pantalla: casilla por fila; al marcar se redibujan las filas. */
function tablaConCasillas(cantidad) {
  const marcadas = new Set();
  const tbody = h("tbody");
  function pintar() {
    reemplazar(
      tbody,
      Array.from({ length: cantidad }, (_, i) => {
        const casilla = h("input", { type: "checkbox", checked: marcadas.has(i) });
        casilla.addEventListener("change", () => {
          if (casilla.checked) marcadas.add(i);
          else marcadas.delete(i);
          pintar(); // como ventas.js: vuelve a dibujar todas las filas
        });
        return h("tr", { "data-i": String(i) }, h("td", {}, casilla), h("td", {}, `Venta ${i}`));
      }),
    );
  }
  pintar();
  nav.document.body.append(h("table", {}, tbody));
  return { tbody, marcadas, filas: () => [...tbody.children] };
}

test("una sola fila en el orden de Tab; ↑/↓, Inicio, Fin, RePág y AvPág", async () => {
  const { filas } = tablaConCasillas(25);
  await esperar();
  assert.deepEqual(
    filas()
      .map((f) => f.tabIndex)
      .filter((t) => t === 0).length,
    1,
  );
  filas()[0].focus();
  tecla(activo(), "ArrowDown");
  assert.equal(activo().dataset.i, "1");
  tecla(activo(), "ArrowUp");
  tecla(activo(), "ArrowUp"); // no pasa de la primera
  assert.equal(activo().dataset.i, "0");
  tecla(activo(), "PageDown");
  assert.equal(activo().dataset.i, String(SALTO_PAGINA));
  tecla(activo(), "End");
  assert.equal(activo().dataset.i, "24");
  tecla(activo(), "ArrowDown"); // no pasa de la última
  assert.equal(activo().dataset.i, "24");
  tecla(activo(), "PageUp");
  assert.equal(activo().dataset.i, String(24 - SALTO_PAGINA));
  tecla(activo(), "Home");
  assert.equal(activo().dataset.i, "0");
  // La fila con foco es la única en el orden de Tab.
  tecla(activo(), "ArrowDown");
  assert.deepEqual(
    filas()
      .filter((f) => f.tabIndex === 0)
      .map((f) => f.dataset.i),
    ["1"],
  );
});

test("Espacio marca la fila y, aunque la pantalla redibuje la tabla, el foco sigue en esa fila", async () => {
  const { marcadas, filas } = tablaConCasillas(5);
  filas()[2].focus();
  const ev = tecla(activo(), " ");
  assert.equal(ev.defaultPrevented, true, "no desplaza la página");
  assert.deepEqual([...marcadas], [2]);
  await esperar();
  assert.equal(activo().dataset.i, "2", "sigue en la misma fila después de redibujar");
  assert.notEqual(activo(), nav.document.body);
  tecla(activo(), " ");
  assert.deepEqual([...marcadas], []);
  // Enter en una fila sin botones también marca.
  tecla(activo(), "Enter");
  assert.deepEqual([...marcadas], [2]);
});

test("Enter hace la acción principal de la fila; en una casilla o un campo, las flechas no se tocan", () => {
  const hechas = [];
  const tbody = h(
    "tbody",
    {},
    h(
      "tr",
      {},
      h("td", {}, h("input", { type: "text", "data-campo": "" })),
      h("td", {}, h("button", { onclick: () => hechas.push("editar") }, "Editar")),
      h("td", {}, h("button", { "data-principal": "", onclick: () => hechas.push("ver") }, "Ver")),
    ),
    h("tr", {}, h("td", {}, "otra")),
  );
  nav.document.body.append(h("table", {}, tbody));
  const [fila] = tbody.children;
  fila.focus();
  tecla(fila, "Enter");
  assert.deepEqual(hechas, ["ver"], "usa [data-principal] antes que el primer botón");
  const campo = fila.querySelector("[data-campo]");
  campo.focus();
  const ev = tecla(campo, "ArrowDown");
  assert.equal(ev.defaultPrevented, false);
  assert.equal(activo(), campo, "en un campo de texto las flechas son del campo");
});

test("lista navegable cuyos ítems son botones (el log): flechas sí, Enter y Espacio nativos", () => {
  const lista = h(
    "ol",
    { "data-navegable": "" },
    [0, 1, 2].map((i) =>
      h("li", {}, h("button", { "data-item": "", "data-i": String(i) }, `E${i}`)),
    ),
  );
  nav.document.body.append(lista);
  const botones = [...lista.querySelectorAll("button")];
  botones[0].focus();
  tecla(activo(), "ArrowDown");
  assert.equal(activo().dataset.i, "1");
  const ev = tecla(activo(), "Enter");
  assert.equal(ev.defaultPrevented, false, "el botón hace lo suyo");
});

test("menú: ←/→ con vuelta, Inicio/Fin; Alt+número va a la pantalla", () => {
  const menu = h(
    "nav",
    { "data-menu": "", "data-flechas": "" },
    ["ventas", "clientes", "historial"].map((r) => h("a", { href: `#/${r}`, "data-r": r }, r)),
    h("button", {}, "Tutorial"),
  );
  nav.document.body.append(menu);
  const enlaces = [...menu.querySelectorAll("a")];
  enlaces[0].focus();
  tecla(activo(), "ArrowRight");
  assert.equal(activo().dataset.r, "clientes");
  tecla(activo(), "End");
  assert.equal(activo().textContent, "Tutorial");
  tecla(activo(), "ArrowRight");
  assert.equal(activo().dataset.r, "ventas", "da la vuelta");
  tecla(activo(), "ArrowLeft");
  assert.equal(activo().textContent, "Tutorial");

  let clic = null;
  enlaces[2].addEventListener("click", (e) => {
    clic = "historial";
    e.preventDefault();
  });
  const ev = tecla(nav.document.body, "3", { altKey: true, code: "Digit3" });
  assert.equal(clic, "historial");
  assert.equal(ev.defaultPrevented, true);
  // Alt+número sin pantalla, o con Ctrl, no hace nada.
  assert.equal(
    tecla(nav.document.body, "9", { altKey: true, code: "Digit9" }).defaultPrevented,
    false,
  );
  assert.equal(
    tecla(nav.document.body, "1", { altKey: true, ctrlKey: true, code: "Digit1" }).defaultPrevented,
    false,
  );
});

test("pestañas: roles ARIA, ←/→ con vuelta, Inicio/Fin y aviso del cambio", () => {
  const cambios = [];
  const vista = pestanas(
    [
      { id: "a", titulo: "Uno", contenido: h("p", {}, "contenido uno") },
      { id: "b", titulo: "Dos", contenido: h("p", {}, "contenido dos") },
      { id: "c", titulo: "Tres", contenido: h("p", {}, "contenido tres") },
    ],
    { etiqueta: "Partes", inicial: "b", alCambiar: (id) => cambios.push(id) },
  );
  nav.document.body.append(vista.elemento);
  const tabs = [...vista.elemento.querySelectorAll("[role=tab]")];
  const paneles = [...vista.elemento.querySelectorAll("[role=tabpanel]")];
  assert.equal(vista.elemento.querySelector("[role=tablist]").getAttribute("aria-label"), "Partes");
  assert.equal(vista.actual(), "b");
  assert.deepEqual(
    tabs.map((t) => [t.getAttribute("aria-selected"), t.tabIndex]),
    [
      ["false", -1],
      ["true", 0],
      ["false", -1],
    ],
  );
  assert.deepEqual(
    paneles.map((p) => p.hidden),
    [true, false, true],
  );
  assert.equal(tabs[1].getAttribute("aria-controls"), paneles[1].id);
  assert.equal(paneles[1].getAttribute("aria-labelledby"), tabs[1].id);

  tabs[1].focus();
  tecla(tabs[1], "ArrowRight");
  assert.equal(vista.actual(), "c");
  assert.equal(activo(), tabs[2]);
  tecla(activo(), "ArrowRight");
  assert.equal(vista.actual(), "a", "da la vuelta");
  tecla(activo(), "End");
  assert.equal(vista.actual(), "c");
  tecla(activo(), "Home");
  assert.equal(vista.actual(), "a");
  tabs[1].click();
  assert.equal(vista.actual(), "b");
  assert.deepEqual(cambios, ["c", "a", "c", "a", "b"]);
  assert.equal(paneles[1].hidden, false);
  // Una pestaña que no existe (URL vieja) abre la primera.
  const otra = pestanas([{ id: "x", titulo: "X", contenido: h("p") }], { inicial: "no-existe" });
  assert.equal(otra.actual(), "x");
});
