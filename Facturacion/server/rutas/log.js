// GET /api/log/vivo: el log en vivo como "server-sent events" (solo un admin). Se manda lo que pasa
// desde que se abre; nada de antes ni nada guardado. El navegador lo lee con fetch (lleva el token en
// Authorization: EventSource no deja mandar cabeceras y el token nunca va en la URL).
//
// La conexión dura lo que el token con el que se abrió: se cierra al vencer su `exp` y, mientras
// tanto, cada REVALIDAR_MS se vuelve a comprobar la sesión (getUser) y que siga siendo admin
// (`_facturacion_exigir_admin`); si algo falla, se cierra. Antes de cerrar se manda
// `{ tipo: "fin", motivo }` y el navegador se reconecta enseguida con la sesión renovada.
import { tokenDe, validarToken, vencimientoDe } from "../auth.js";
import { ErrorHttp } from "../errores-http.js";

/** Cada cuánto se manda un comentario para que ningún intermediario corte la conexión quieta. */
export const LATIDO_MS = 20_000;
/** Cada cuánto se revalida la sesión y el permiso de admin de una conexión abierta. */
export const REVALIDAR_MS = 60_000;
/** Pantallas de Log abiertas a la vez (en todo el servidor). */
export const MAXIMO_CONEXIONES_LOG = 5;
/** setTimeout no acepta más que esto (~24,8 días). */
const MAXIMO_TIMEOUT = 2 ** 31 - 1;

/**
 * @param {object} deps
 * @param {{ latidoMs?: number, revalidarMs?: number, maximo?: number, ahora?: () => number }} [deps.opcionesLog]
 */
export function rutasLog(router, { rpc, exigir, registro, supabaseAnon, opcionesLog = {} }) {
  const {
    latidoMs = LATIDO_MS,
    revalidarMs = REVALIDAR_MS,
    maximo = MAXIMO_CONEXIONES_LOG,
    ahora = () => Date.now(),
  } = opcionesLog;
  const abiertas = new Set();

  router.get("/api/log/vivo", exigir, async (req, res) => {
    await rpc("_facturacion_exigir_admin", { p_usuario_id: req.usuario.id });
    if (abiertas.size >= maximo) {
      throw new ErrorHttp(
        429,
        `Ya hay ${maximo} pantallas de Log abiertas: cerrá alguna (otra pestaña u otra ventana) y probá de nuevo`,
      );
    }
    const token = tokenDe(req);
    const exp = vencimientoDe(token);

    res.status(200).set({
      "Content-Type": "text/event-stream; charset=utf-8",
      "Cache-Control": "no-store",
      Connection: "keep-alive",
      "X-Accel-Buffering": "no",
    });
    res.flushHeaders?.();
    const enviar = (evento) => res.write(`data: ${JSON.stringify(evento)}\n\n`);
    enviar({ tipo: "inicio", hora: new Date().toISOString(), mensaje: "Log en vivo conectado" });

    const conexion = { usuario: req.usuario.id };
    abiertas.add(conexion);
    const dejar = registro.suscribir(enviar);
    let cerrada = false;
    let revalidando = false;
    const temporizadores = [];

    const liberar = () => {
      if (cerrada) return;
      cerrada = true;
      for (const t of temporizadores) clearTimeout(t);
      dejar();
      abiertas.delete(conexion);
    };
    const terminar = (motivo) => {
      if (cerrada) return;
      try {
        enviar({ tipo: "fin", motivo, hora: new Date().toISOString() });
      } catch {
        // La conexión ya no está: igual se libera.
      }
      liberar();
      res.end();
    };

    const latido = setInterval(() => res.write(": latido\n\n"), latidoMs);
    temporizadores.push(latido);
    // Sin `exp` legible (no debería pasar: getUser lo validó) la cierra la primera revalidación.
    const restante = exp == null ? revalidarMs : exp * 1000 - ahora();
    temporizadores.push(
      setTimeout(() => terminar("sesion_vencida"), Math.min(Math.max(restante, 0), MAXIMO_TIMEOUT)),
    );
    temporizadores.push(
      setInterval(async () => {
        if (revalidando || cerrada) return;
        revalidando = true;
        try {
          const usuario = await validarToken({ supabaseAnon, rpc }, token);
          await rpc("_facturacion_exigir_admin", { p_usuario_id: usuario.id });
        } catch {
          terminar("sin_permiso");
        } finally {
          revalidando = false;
        }
      }, revalidarMs),
    );
    for (const t of temporizadores) t.unref?.();

    req.on("close", liberar);
    res.on("error", liberar);
  });
}
