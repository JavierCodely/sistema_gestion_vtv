// Cliente de la API del servidor de facturación (contrato en Facturacion/README.md §API).
// Los tokens viven en sessionStorage. Ante un 401 se renueva la sesión UNA sola vez y se repite el
// pedido; si vuelve a dar 401 (o no se puede renovar) se cierra la sesión.

export const CLAVE_SESION = "facturacion-sesion";

export class ErrorApi extends Error {
  constructor(status, mensaje, datos = null) {
    super(mensaje);
    this.name = "ErrorApi";
    this.status = status;
    this.datos = datos;
  }
}

function leerJson(almacen, clave) {
  try {
    const texto = almacen?.getItem(clave);
    return texto ? JSON.parse(texto) : null;
  } catch {
    return null;
  }
}

function escribirJson(almacen, clave, valor) {
  try {
    if (valor === null) almacen?.removeItem(clave);
    else almacen?.setItem(clave, JSON.stringify(valor));
  } catch {
    // Sin almacenamiento (modo privado): la sesión dura lo que la pestaña.
  }
}

/**
 * @param {object} opciones
 * @param {typeof fetch} [opciones.fetch]
 * @param {Storage} [opciones.almacen] sessionStorage
 * @param {() => void} [opciones.alExpirar] se llama cuando la sesión venció y no se pudo renovar
 * @param {string} [opciones.base] prefijo de las rutas ("" = mismo origen)
 */
export function crearApi({ fetch: f, almacen, alExpirar = () => {}, base = "" } = {}) {
  const pedirRed = f ?? ((...a) => globalThis.fetch(...a));
  const guardado = almacen ?? globalThis.sessionStorage;
  let sesionEnMemoria = leerJson(guardado, CLAVE_SESION);
  let renovando = null;

  function sesion() {
    return sesionEnMemoria;
  }

  function guardarSesion(s) {
    sesionEnMemoria = s;
    escribirJson(guardado, CLAVE_SESION, s);
  }

  async function llamar(metodo, ruta, cuerpo, conToken) {
    const encabezados = { Accept: "application/json" };
    if (cuerpo !== undefined) encabezados["Content-Type"] = "application/json";
    if (conToken && sesionEnMemoria?.access_token) {
      encabezados.Authorization = `Bearer ${sesionEnMemoria.access_token}`;
    }
    let respuesta;
    try {
      respuesta = await pedirRed(base + ruta, {
        method: metodo,
        headers: encabezados,
        body: cuerpo === undefined ? undefined : JSON.stringify(cuerpo),
      });
    } catch {
      throw new ErrorApi(
        0,
        "No hay conexión con el programa de facturación. Revisá que esté abierto (npm start) y probá de nuevo.",
      );
    }
    return respuesta;
  }

  async function interpretar(respuesta) {
    let datos = null;
    const tipo = respuesta.headers?.get?.("content-type") ?? "";
    if (tipo.includes("application/json")) {
      try {
        datos = await respuesta.json();
      } catch {
        datos = null;
      }
    }
    if (!respuesta.ok) {
      const mensaje =
        datos?.error ??
        (respuesta.status === 401
          ? "Tu sesión venció. Ingresá de nuevo."
          : `El servidor respondió con un error (${respuesta.status}).`);
      throw new ErrorApi(respuesta.status, mensaje, datos);
    }
    return datos;
  }

  async function renovar() {
    const refresh = sesionEnMemoria?.refresh_token;
    if (!refresh) return false;
    if (!renovando) {
      renovando = (async () => {
        try {
          const r = await llamar("POST", "/api/sesion/renovar", { refresh_token: refresh }, false);
          const datos = await interpretar(r);
          guardarSesion(datos);
          return true;
        } catch {
          return false;
        } finally {
          // Se libera en el siguiente ciclo: los pedidos que esperaban ya tienen el resultado.
          setTimeout(() => {
            renovando = null;
          }, 0);
        }
      })();
    }
    return renovando;
  }

  function expirar() {
    guardarSesion(null);
    alExpirar();
  }

  /** Pedido autenticado con renovación (una sola vez) ante 401. */
  async function pedir(metodo, ruta, cuerpo) {
    const tokenUsado = sesionEnMemoria?.access_token;
    let r = await llamar(metodo, ruta, cuerpo, true);
    if (r.status === 401) {
      // Si otro pedido ya renovó mientras tanto, se repite con el token nuevo sin renovar otra vez.
      const ok =
        Boolean(sesionEnMemoria) &&
        (sesionEnMemoria.access_token !== tokenUsado || (await renovar()));
      if (!ok) {
        expirar();
        return interpretar(r);
      }
      if (sesionEnMemoria?.access_token === tokenUsado) {
        // La renovación no cambió el token: no tiene sentido repetir.
        expirar();
        return interpretar(r);
      }
      r = await llamar(metodo, ruta, cuerpo, true);
      if (r.status === 401) expirar();
    }
    return interpretar(r);
  }

  /** Descarga un archivo autenticado (CSR / clave) y devuelve { blob, nombre }. */
  async function descargar(ruta, nombre) {
    let r = await llamar("GET", ruta, undefined, true);
    if (r.status === 401 && (await renovar())) r = await llamar("GET", ruta, undefined, true);
    if (!r.ok) await interpretar(r);
    return { blob: await r.blob(), nombre };
  }

  /**
   * Escucha un flujo de eventos (text/event-stream) autenticado, como el log en vivo. Llama a
   * `alEvento` con cada objeto JSON que llega. Termina cuando el servidor cierra o se aborta `senal`.
   * Ante un 401 renueva la sesión una vez. Se usa fetch (no EventSource) para mandar el token en la
   * cabecera: nunca en la URL.
   */
  async function escuchar(ruta, { alEvento, senal } = {}) {
    const abrir = () =>
      pedirRed(base + ruta, {
        method: "GET",
        headers: {
          Accept: "text/event-stream",
          Authorization: `Bearer ${sesionEnMemoria?.access_token ?? ""}`,
        },
        signal: senal,
      });
    let r;
    try {
      r = await abrir();
      if (r.status === 401 && (await renovar())) r = await abrir();
    } catch (error) {
      if (error?.name === "AbortError") return;
      throw new ErrorApi(
        0,
        "No hay conexión con el programa de facturación. Revisá que esté abierto (npm start) y probá de nuevo.",
      );
    }
    if (!r.ok) await interpretar(r);
    const lector = r.body.getReader();
    const decodificador = new TextDecoder();
    let pendiente = "";
    try {
      for (;;) {
        const { value, done } = await lector.read();
        if (done) break;
        pendiente += decodificador.decode(value, { stream: true });
        const { eventos, resto } = separarEventos(pendiente);
        pendiente = resto;
        for (const e of eventos) alEvento?.(e);
      }
    } catch (error) {
      if (error?.name !== "AbortError") throw error;
    }
  }

  return {
    sesion,
    escuchar,
    usuario: () => sesionEnMemoria?.usuario ?? null,
    async iniciarSesion(email, password) {
      const r = await llamar("POST", "/api/sesion", { email, password }, false);
      const datos = await interpretar(r);
      guardarSesion(datos);
      return datos;
    },
    salir() {
      guardarSesion(null);
    },
    pedir,
    descargar,
    get: (ruta) => pedir("GET", ruta),
    post: (ruta, cuerpo = {}) => pedir("POST", ruta, cuerpo),
    put: (ruta, cuerpo = {}) => pedir("PUT", ruta, cuerpo),
  };
}

/** Arma "?a=1&b=2" sin los valores vacíos. */
export function consulta(parametros) {
  const p = new URLSearchParams();
  for (const [k, v] of Object.entries(parametros)) {
    if (v !== undefined && v !== null && v !== "") p.set(k, String(v));
  }
  const texto = p.toString();
  return texto ? `?${texto}` : "";
}

/**
 * Separa los eventos completos de un texto text/event-stream (bloques terminados en una línea vacía).
 * Devuelve los objetos de las líneas `data:` (los comentarios ": latido" y lo que no es JSON se
 * ignoran) y el resto incompleto, para juntarlo con lo que llegue después.
 */
export function separarEventos(texto) {
  const bloques = texto.replace(/\r\n/g, "\n").split("\n\n");
  const resto = bloques.pop() ?? "";
  const eventos = [];
  for (const bloque of bloques) {
    const datos = bloque
      .split("\n")
      .filter((l) => l.startsWith("data:"))
      .map((l) => l.slice(5).replace(/^ /, ""))
      .join("\n");
    if (!datos) continue;
    try {
      eventos.push(JSON.parse(datos));
    } catch {
      // Un bloque que no es JSON no corta el log.
    }
  }
  return { eventos, resto };
}
