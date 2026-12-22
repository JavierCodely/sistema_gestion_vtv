// Navegador de mentira (happy-dom) para los tests de la interfaz.
import { Window } from "happy-dom";

/** Crea una ventana nueva y la deja como document/window globales. Devuelve { window, document, cerrar }. */
export function crearNavegador() {
  const window = new Window({ url: "http://localhost:3000/" });
  const anteriores = {
    document: globalThis.document,
    window: globalThis.window,
    CustomEvent: globalThis.CustomEvent,
  };
  globalThis.window = window;
  globalThis.document = window.document;
  return {
    window,
    document: window.document,
    async cerrar() {
      globalThis.document = anteriores.document;
      globalThis.window = anteriores.window;
      await window.happyDOM.abort();
      window.close();
    },
  };
}

/** Almacenamiento en memoria (como sessionStorage/localStorage). */
export function almacenEnMemoria(inicial = {}) {
  const datos = new Map(Object.entries(inicial));
  return {
    getItem: (k) => (datos.has(k) ? datos.get(k) : null),
    setItem: (k, v) => datos.set(k, String(v)),
    removeItem: (k) => datos.delete(k),
    datos,
  };
}

/** Respuesta HTTP de mentira. */
export function respuesta(status, cuerpo, tipo = "application/json") {
  return {
    status,
    ok: status >= 200 && status < 300,
    headers: { get: (h) => (h.toLowerCase() === "content-type" ? tipo : null) },
    json: async () => cuerpo,
    blob: async () => cuerpo,
  };
}
