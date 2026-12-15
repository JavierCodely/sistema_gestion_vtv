// Colector del log en vivo (solo admin): escucha GET /api/log/vivo desde que se abre la app y junta
// los eventos EN MEMORIA de esta pestaña. Nada se guarda: al cerrar la pestaña, recargar o salir, se
// borra todo (decisión 2026-12-10). Si la conexión se corta, reintenta sola. El servidor cierra la
// conexión cuando vence el token con el que se abrió (o si la sesión deja de ser válida) y lo avisa
// con `{ tipo: "fin" }`: entonces se reconecta enseguida, y `api.escuchar` renueva la sesión ante el
// 401 y abre con el token nuevo.

/** Máximo de eventos en memoria: los más viejos se descartan. */
export const MAXIMO_EVENTOS = 1000;

/**
 * @param {object} deps
 * @param {{ escuchar: (ruta: string, o: { alEvento: Function, senal: AbortSignal }) => Promise<void> }} deps.api
 * @param {(fn: Function, ms: number) => any} [deps.esperar] setTimeout (tests)
 * @param {number} [deps.reintentoMs]
 */
export function crearColectorLog({
  api,
  esperar = (fn, ms) => setTimeout(fn, ms),
  reintentoMs = 3000,
}) {
  let eventos = [];
  let estado = "detenido"; // "conectando" | "en_vivo" | "reconectando" | "detenido"
  let error = null;
  let control = null;
  let finAvisado = false;
  const oyentes = new Set();

  function avisar() {
    for (const o of oyentes) {
      try {
        o({ eventos, estado, error });
      } catch {
        // Una pantalla rota no frena el colector.
      }
    }
  }

  function agregar(evento) {
    if (evento?.tipo === "fin") {
      finAvisado = true;
      return;
    }
    if (evento?.tipo === "inicio") {
      estado = "en_vivo";
      error = null;
      avisar();
      return;
    }
    eventos = [evento, ...eventos].slice(0, MAXIMO_EVENTOS);
    avisar();
  }

  async function bucle(miControl) {
    while (!miControl.signal.aborted) {
      finAvisado = false;
      try {
        await api.escuchar("/api/log/vivo", { alEvento: agregar, senal: miControl.signal });
        if (miControl.signal.aborted) return;
        // Cierre avisado (venció el token): se reconecta ya, sin mostrar un error.
        if (finAvisado) {
          estado = "conectando";
          avisar();
          continue;
        }
        error = "Se cortó la conexión con el servidor.";
      } catch (e) {
        if (miControl.signal.aborted) return;
        // 401/403: no tiene sentido insistir (sesión vencida o no es admin).
        if (e?.status === 401 || e?.status === 403) {
          estado = "detenido";
          error = e.message;
          avisar();
          return;
        }
        error = e?.message ?? "Se cortó la conexión con el servidor.";
      }
      estado = "reconectando";
      avisar();
      await new Promise((r) => esperar(r, reintentoMs));
    }
  }

  return {
    iniciar() {
      if (control) return;
      control = new AbortController();
      estado = "conectando";
      avisar();
      bucle(control);
    },
    /** Corta la conexión y BORRA lo juntado (al salir de la sesión). */
    detener() {
      control?.abort();
      control = null;
      eventos = [];
      estado = "detenido";
      error = null;
      avisar();
    },
    limpiar() {
      eventos = [];
      avisar();
    },
    estado: () => ({ eventos, estado, error }),
    /** Devuelve la función para dejar de escuchar; llama enseguida con el estado actual. */
    suscribir(oyente) {
      oyentes.add(oyente);
      oyente({ eventos, estado, error });
      return () => oyentes.delete(oyente);
    },
  };
}

/** Filtros de la pantalla: ambiente, solo errores, tipo y texto libre. */
export function filtrarEventos(
  eventos,
  { ambiente = "", soloErrores = false, tipo = "", texto = "" } = {},
) {
  const buscado = texto.trim().toLowerCase();
  return eventos.filter((e) => {
    if (soloErrores && e.nivel !== "error") return false;
    if (tipo && e.tipo !== tipo) return false;
    if (ambiente && e.ambiente && e.ambiente !== ambiente) return false;
    if (ambiente && !e.ambiente && e.tipo === "arca") return false;
    if (buscado && !JSON.stringify(e).toLowerCase().includes(buscado)) return false;
    return true;
  });
}

/** Texto para copiar y mandar a soporte (lo que se ve, del más viejo al más nuevo). */
export function textoParaCopiar(eventos) {
  return [...eventos]
    .reverse()
    .map((e) => {
      const partes = [
        `[${e.hora}] ${e.nivel === "error" ? "ERROR" : "ok"} · ${e.tipo}${e.ambiente ? ` · ${e.ambiente}` : ""} · ${e.titulo ?? ""}`,
      ];
      for (const [clave, valor] of [
        ["Origen", e.origen ?? e.ruta],
        ["Usuario", e.usuario],
        ["Estado HTTP", e.status],
        ["Duración", e.duracion_ms != null ? `${e.duracion_ms} ms` : null],
        ["Error", e.error],
        ["Mensaje", e.mensaje],
      ]) {
        if (valor != null && valor !== "") partes.push(`${clave}: ${valor}`);
      }
      if (e.pedido?.texto) partes.push(`Se mandó:\n${e.pedido.texto}`);
      if (e.respuesta?.texto) partes.push(`ARCA devolvió:\n${e.respuesta.texto}`);
      return partes.join("\n");
    })
    .join("\n\n");
}
