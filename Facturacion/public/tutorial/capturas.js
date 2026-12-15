// ¿Existe la captura real tutorial/capturas/NN-nombre.png? Se pide UNA vez la lista de las que hay
// (tutorial/capturas/indice.json, la arma el servidor) y se recuerda. Así no se pregunta por cada
// captura que todavía no se cargó (cada una era un 404 en la consola del navegador).

export const CARPETA_CAPTURAS = "tutorial/capturas/";
export const INDICE_CAPTURAS = `${CARPETA_CAPTURAS}indice.json`;

/** Crea un verificador con su propio fetch (para los tests); pide el índice una sola vez. */
export function crearVerificadorCapturas({ fetch: f } = {}) {
  const pedir = f ?? ((...a) => globalThis.fetch(...a));
  let disponibles = null;
  function leerIndice() {
    disponibles ??= (async () => {
      try {
        const r = await pedir(INDICE_CAPTURAS, { headers: { Accept: "application/json" } });
        const tipo = r.headers?.get?.("content-type") ?? "";
        if (!r.ok || !tipo.includes("json")) return new Set();
        const lista = await r.json();
        return new Set(Array.isArray(lista) ? lista.filter((n) => typeof n === "string") : []);
      } catch {
        return new Set(); // Sin índice: se usan las ilustraciones.
      }
    })();
    return disponibles;
  }
  return async function existeCaptura(nombre) {
    return (await leerIndice()).has(nombre);
  };
}

export const existeCaptura = crearVerificadorCapturas();
