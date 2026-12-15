// App Express de la facturación. `crearApp(deps)` permite inyectar el cliente de Auth, el llamador
// de RPC (rol facturacion_app) y un ARCA falso en los tests (nunca ARCA real en los tests).
import { readdir } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";
import express from "express";
import { exigirSesion } from "./auth.js";
import { crearAccesoArca } from "./arca/acceso.js";
import { crearEmisor } from "./arca/emisor.js";
import { sanear } from "./arca/errores.js";
import { ErrorHttp } from "./errores-http.js";
import { rutasCertificados } from "./rutas/certificados.js";
import { rutasClientes } from "./rutas/clientes.js";
import { rutasConexion } from "./rutas/conexion.js";
import { rutasLog } from "./rutas/log.js";
import { crearRegistroVivo, datosDelPedido, pedidoEnCurso } from "./registro-vivo.js";
import { rutasConfiguracion } from "./rutas/configuracion.js";
import { rutasFacturas } from "./rutas/facturas.js";
import { rutasSesion } from "./rutas/sesion.js";
import { rutasVarias } from "./rutas/varias.js";
import { rutasVentas } from "./rutas/ventas.js";
import * as mapear from "./mapeos.js";

const AQUI = path.dirname(fileURLToPath(import.meta.url));
export const DIR_PUBLIC = path.resolve(AQUI, "..", "public");
export const AGENTE_POR_DEFECTO = "http://localhost:9100";

/** Origen (protocolo + host + puerto) de una URL http(s), o null. */
function origen(url) {
  try {
    const u = new URL(String(url));
    return u.protocol === "http:" || u.protocol === "https:" ? u.origin : null;
  } catch {
    return null;
  }
}

export function politicaSeguridad(agenteUrl) {
  const agentes = [...new Set([origen(AGENTE_POR_DEFECTO), origen(agenteUrl)].filter(Boolean))];
  return [
    "default-src 'self'",
    "script-src 'self'",
    "style-src 'self' 'unsafe-inline'",
    "img-src 'self' data: blob:",
    `connect-src 'self' ${agentes.join(" ")}`,
    "frame-src 'self' blob: about:",
    "frame-ancestors 'self'",
    "object-src 'none'",
    "base-uri 'self'",
    "form-action 'self'",
  ].join("; ");
}

/**
 * Middleware contra DNS rebinding: solo atiende pedidos dirigidos a esta PC por su nombre
 * (`localhost:<puerto>` o `127.0.0.1:<puerto>`, el puerto en el que escucha). Cualquier otro Host
 * (una página de internet que hizo apuntar su dominio a 127.0.0.1) recibe 403.
 */
export function exigirHostLocal(req, res, next) {
  const puerto = req.socket?.localPort;
  const host = String(req.headers.host ?? "").toLowerCase();
  if (host === `localhost:${puerto}` || host === `127.0.0.1:${puerto}`) {
    next();
    return;
  }
  res.status(403).type("text/plain; charset=utf-8").send("Host no permitido");
}

/**
 * @param {object} deps
 * @param {{timeoutArca?: number}} [deps.config]
 * @param {import("@supabase/supabase-js").SupabaseClient} deps.supabaseAnon clave publicable: login y getUser
 * @param {(nombre: string, args?: object) => Promise<any>} deps.rpc solo _facturacion_* (rol facturacion_app, base-datos.js)
 * @param {(o: {ambiente, cuit, cert, key}) => object} [deps.crearArca] por defecto, el SDK real
 * @param {string} deps.dirCerts carpeta de certificados (dir-certs.js)
 * @param {string} [deps.dirPublic]
 * @param {(texto: string) => void} [deps.log]
 * @param {() => string} [deps.hoy] fecha de los comprobantes (tests)
 * @param {object} [deps.opcionesLog] tiempos y tope del log en vivo (tests; ver rutas/log.js)
 */
export function crearApp({
  config = {},
  supabaseAnon,
  rpc,
  crearArca,
  dirCerts,
  dirPublic = DIR_PUBLIC,
  log = (t) => console.log(t),
  hoy,
  opcionesLog,
}) {
  if (typeof rpc !== "function") throw new Error("crearApp: falta rpc (base-datos.js)");
  if (!dirCerts) throw new Error("crearApp: falta dirCerts (dir-certs.js)");
  // Log en vivo: no guarda nada; solo lo ven las pantallas "Log" abiertas (ver registro-vivo.js).
  const registro = crearRegistroVivo();
  const logConsola = log;
  log = (texto) => {
    logConsola(texto);
    registro.publicar({
      tipo: "servidor",
      nivel: "error",
      titulo: "Mensaje del servidor",
      mensaje: sanear(texto),
      ...datosDelPedido(),
    });
  };
  const { fabricaArca, obtenerArca } = crearAccesoArca({
    dirCerts,
    crearArca,
    registro,
    timeoutMs: config.timeoutArca,
  });

  const emisor = crearEmisor({
    rpc,
    obtenerArca,
    log: (t) => log(sanear(t)),
    ...(hoy ? { hoy } : {}),
  });
  // El `connect-src` de la CSP lleva el agente de impresión configurado en la base: se lee al
  // arrancar (antes de responder el primer pedido) y se actualiza cada vez que se lee o se guarda la
  // configuración. Si la base no responde al arrancar, queda el agente por defecto hasta la próxima
  // lectura.
  let agenteUrl = AGENTE_POR_DEFECTO;
  const recordarAgente = (url) => {
    agenteUrl = url || AGENTE_POR_DEFECTO;
  };
  const listo = rpc("_facturacion_config").then(
    (c) => {
      recordarAgente(mapear.configuracion(c).agente_url);
      return { ok: true };
    },
    (error) => {
      log(
        `No se pudo leer la configuración al arrancar: ${sanear(error?.detalleInterno ?? error?.message ?? error)}`,
      );
      return { ok: false, error };
    },
  );

  const app = express();
  app.disable("x-powered-by");
  app.set("etag", false);
  /** Resuelve cuando se leyó (o no se pudo leer) la configuración inicial: { ok, error? }. */
  app.locals.listo = listo;

  app.use(exigirHostLocal);

  // Cabeceras básicas de seguridad.
  app.use(async (req, res, next) => {
    await listo;
    res.set({
      "Content-Security-Policy": politicaSeguridad(agenteUrl),
      "X-Content-Type-Options": "nosniff",
      "X-Frame-Options": "SAMEORIGIN",
      "Referrer-Policy": "no-referrer",
      "Cross-Origin-Opener-Policy": "same-origin",
      "Permissions-Policy": "camera=(), microphone=(), geolocation=()",
    });
    if (req.path.startsWith("/api/")) res.set("Cache-Control", "no-store");
    next();
  });

  // Cada pedido a la API: el contexto (quién, qué ruta) para el log y, al terminar, un evento con el
  // resultado. El propio log en vivo y la salud no se registran (serían ruido).
  app.use("/api", (req, res, next) => {
    const inicio = Date.now();
    const ruta = `${req.method} ${req.originalUrl.split("?")[0]}`;
    if (!/^GET \/api\/(log\/vivo|salud)$/.test(ruta)) {
      res.on("finish", () => {
        registro.publicar({
          tipo: "api",
          nivel: res.statusCode >= 400 ? "error" : "info",
          titulo: ruta,
          ruta,
          status: res.statusCode,
          duracion_ms: Date.now() - inicio,
          usuario: req.usuario?.nombre || req.usuario?.email || null,
          mensaje: res.locals.mensajeError ?? null,
        });
      });
    }
    pedidoEnCurso.run(req, next);
  });
  app.use("/api", express.json({ limit: "1mb" }));

  const exigir = exigirSesion({ supabaseAnon, rpc });
  const deps = {
    rpc,
    supabaseAnon,
    exigir,
    dirCerts,
    crearArca: fabricaArca,
    obtenerArca,
    emisor,
    recordarAgente,
    registro,
    opcionesLog,
  };
  const router = express.Router();
  router.get("/api/salud", (_req, res) => res.json({ ok: true }));
  rutasSesion(router, deps);
  rutasConfiguracion(router, deps);
  rutasCertificados(router, deps);
  rutasConexion(router, deps);
  rutasClientes(router, deps);
  rutasVentas(router, deps);
  rutasFacturas(router, deps);
  rutasVarias(router, deps);
  rutasLog(router, deps);
  app.use(router);

  app.use("/api", (_req, _res, next) => next(new ErrorHttp(404, "Esa ruta de la API no existe")));

  // Capturas reales del tutorial que existen (el navegador pide la lista una vez en vez de preguntar
  // por cada una: sin 404 en la consola por las que todavía no se cargaron). Público, como los
  // estáticos: son solo nombres de archivo.
  app.get("/tutorial/capturas/indice.json", async (_req, res) => {
    res.set("Cache-Control", "no-store").json(await capturasDisponibles(dirPublic));
  });

  // Estáticos (GET y HEAD); un archivo inexistente da 404, sin volver a index.html.
  // "no-cache": el navegador revalida cada archivo (Last-Modified → 304 si no cambió). Sin esto
  // guardaba los módulos JS por su cuenta y, tras actualizar la app, mezclaba módulos viejos con
  // nuevos: un import que la versión vieja no tiene rompe todo y la página queda en blanco.
  app.use(
    express.static(dirPublic, {
      index: "index.html",
      dotfiles: "ignore",
      fallthrough: true,
      setHeaders: (res) => res.set("Cache-Control", "no-cache"),
    }),
  );
  app.use((req, res) => {
    res.status(404).type("text/plain; charset=utf-8").send("No existe");
  });

  // Errores → { error } en español. Nunca se devuelve ni se registra un certificado, clave o token.
  // eslint-disable-next-line no-unused-vars
  app.use((error, req, res, _next) => {
    if (error?.type === "entity.too.large") {
      res.locals.mensajeError = "Los datos son demasiado grandes (máximo 1 MB)";
      res.status(400).json({ error: "Los datos son demasiado grandes (máximo 1 MB)" });
      return;
    }
    if (error?.type === "entity.parse.failed") {
      res.status(400).json({ error: "Los datos no son un JSON válido" });
      return;
    }
    res.locals.mensajeError = sanear(error?.message ?? String(error));
    if (error instanceof ErrorHttp) {
      if (error.status >= 500)
        log(`${req.method} ${req.path}: ${sanear(error.detalleInterno ?? error.message)}`);
      res.status(error.status).json({ error: error.message, ...(error.extra ?? {}) });
      return;
    }
    log(`${req.method} ${req.path}: error inesperado: ${sanear(error?.stack ?? error)}`);
    res.status(500).json({ error: "Ocurrió un error inesperado en el servidor. Probá de nuevo." });
  });

  return app;
}

/** Capturas NN-nombre.png que hay en public/tutorial/capturas/ (lista vacía si no hay carpeta). */
export async function capturasDisponibles(dirPublic) {
  try {
    const nombres = await readdir(path.join(dirPublic, "tutorial", "capturas"));
    return nombres.filter((n) => /^\d{2}-[a-z0-9-]+\.png$/.test(n)).sort();
  } catch {
    return [];
  }
}
