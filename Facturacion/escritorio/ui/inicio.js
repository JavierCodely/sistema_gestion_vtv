// Pantalla local de la app de escritorio: se ve mientras arranca el servidor de la facturación (y
// si no arranca). Pregunta el estado a la ventana (comando estado_servidor de src-tauri/src/main.rs);
// cuando el servidor está listo, la ventana pasa sola a la app.

export const CADA_MS = 400;

/** Qué mostrar según el estado del servidor. */
export function vista(estado) {
  if (estado?.etapa === "error") {
    return {
      mensaje: "La facturación no pudo arrancar.",
      error: estado.error ?? "Error desconocido.",
      salida: (estado.salida ?? []).join("\n"),
    };
  }
  return { mensaje: "Abriendo la facturación…", error: null };
}

/** @returns {() => void} detiene las consultas (para los tests) */
export function montar(documento = document, invocar = globalThis.__TAURI__?.core?.invoke) {
  const $ = (id) => documento.getElementById(id);
  const pintar = (estado) => {
    const v = vista(estado);
    $("mensaje").textContent = v.mensaje;
    $("error").hidden = !v.error;
    if (v.error) {
      $("texto-error").textContent = v.error;
      $("salida").textContent = v.salida || "(sin mensajes del servidor)";
      $("reintentar").disabled = false;
    }
  };
  if (!invocar) {
    pintar({
      etapa: "error",
      error: "Esta pantalla solo funciona dentro de la app de escritorio.",
    });
    return () => {};
  }
  const consultar = async () => {
    try {
      pintar(await invocar("estado_servidor"));
    } catch (e) {
      pintar({ etapa: "error", error: String(e?.message ?? e) });
    }
  };
  $("reintentar").addEventListener("click", async () => {
    $("reintentar").disabled = true;
    $("error").hidden = true;
    $("mensaje").textContent = "Abriendo la facturación…";
    try {
      await invocar("reintentar");
    } catch (e) {
      pintar({ etapa: "error", error: String(e?.message ?? e) });
    }
  });
  consultar();
  const reloj = setInterval(consultar, CADA_MS);
  return () => clearInterval(reloj);
}

if (typeof document !== "undefined" && document.getElementById("mensaje")) montar();
