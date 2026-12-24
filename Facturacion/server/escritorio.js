// Arranque de la APP DE ESCRITORIO (Tauri, carpeta escritorio/). La ventana de Windows corre este
// archivo con el Node que trae el instalador y espera la línea `FACTURACION_ESCRITORIO_LISTA <url>`
// en la salida para mostrar esa dirección.
//
// - Con el .env completo: el servidor de siempre (iniciar.js) y, en el mismo proceso, el agente de
//   impresión (print-agent/servicio.js) en http://localhost:9100, con la app como único origen
//   permitido. Así la impresora térmica funciona sin instalar ni abrir nada aparte (Configuración →
//   Impresora → opción B). Si ya hay un agente abierto en ese puerto, se usa ese.
// - Sin .env, o con uno incompleto o inválido: una pantalla de primera configuración
//   (escritorio/configurar.html) que pide la conexión, la prueba, guarda el .env en la carpeta
//   privada (permisos solo del usuario) y arranca la app en el mismo puerto.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import express from "express";
import pg from "pg";
import { crearServidorAgente } from "../print-agent/servicio.js";
import { DIR_PUBLIC, exigirHostLocal } from "./app.js";
import { cargarEnv, DIR_PROYECTO, rutaEnv } from "./archivo-env.js";
import { opcionesPool } from "./base-datos.js";
import { leerConfig, validarUrlBd } from "./config.js";
import { dirBase, prepararDirPrivado } from "./dir-certs.js";
import { escuchar, iniciarServidor } from "./iniciar.js";
import { completarEnv, prepararEnv } from "../scripts/configurar.js";

const AQUI = path.dirname(fileURLToPath(import.meta.url));
const DIR_PANTALLA = path.join(AQUI, "escritorio");

/** Línea que espera la ventana (escritorio/src-tauri/src/main.rs) para abrir la app. */
export const LINEA_LISTA = "FACTURACION_ESCRITORIO_LISTA";
/** Cabecera propia que exige el guardado (como X-Agente-VTV: fuerza la consulta previa CORS). */
export const CABECERA_CONFIGURAR = "X-Configurar-VTV";
export const PUERTO_AGENTE = 9100;
const PEM = /^-----BEGIN CERTIFICATE-----[\s\S]+-----END CERTIFICATE-----\s*$/;

/** Puerto de la app aunque el .env sea inválido (para la pantalla de configuración). */
export function puertoDe(env) {
  const n = Number(env.PUERTO ?? 3000);
  return Number.isInteger(n) && n >= 1 && n <= 65535 ? n : 3000;
}

/** Prueba la conexión con la base con el rol facturacion_app (una consulta trivial). */
export async function probarBdReal({ url, caTexto }) {
  const opciones = opcionesPool({ url, ca: caTexto ? "en-memoria" : null, leer: () => caTexto });
  const cliente = new pg.Client({ ...opciones, connectionTimeoutMillis: 10_000 });
  try {
    await cliente.connect();
    await cliente.query("select 1");
  } finally {
    await cliente.end().catch(() => {});
  }
}

/**
 * Revisa lo que mandó la pantalla de configuración. Devuelve los valores limpios o tira un Error con
 * un mensaje para mostrar.
 */
export function revisarConfiguracion(cuerpo) {
  const supabaseUrl = String(cuerpo?.supabase_url ?? "").trim();
  const anonKey = String(cuerpo?.anon_key ?? "").trim();
  const dbUrl = String(cuerpo?.db_url ?? "").trim();
  const ca = String(cuerpo?.ca ?? "").trim();
  let u;
  try {
    u = new URL(supabaseUrl);
  } catch {
    u = null;
  }
  if (!u || (u.protocol !== "https:" && u.protocol !== "http:")) {
    throw new Error(
      "La dirección de Supabase no es válida: es la Project URL (https://<proyecto>.supabase.co).",
    );
  }
  if (!anonKey || /\s/.test(anonKey)) {
    throw new Error("Pegá la clave publicable de Supabase (Project Settings → API).");
  }
  if (!dbUrl) throw new Error("Pegá la conexión con la base (FACTURACION_DB_URL).");
  const bd = validarUrlBd(dbUrl);
  if (ca && !PEM.test(ca)) {
    throw new Error(
      "El certificado SSL no es válido: pegá todo el archivo, de -----BEGIN CERTIFICATE----- a -----END CERTIFICATE-----.",
    );
  }
  if (!bd.local && !ca) {
    throw new Error(
      "Para la base en la nube falta el certificado SSL de Supabase (Dashboard → Database → SSL Configuration → Download certificate): abrilo con el Bloc de notas y pegalo entero.",
    );
  }
  return {
    valores: { SUPABASE_URL: supabaseUrl, SUPABASE_ANON_KEY: anonKey, FACTURACION_DB_URL: bd.url },
    ca: ca ? `${ca}\n` : null,
  };
}

/** Guarda el .env (crea o completa) y el certificado SSL en la carpeta privada. */
export async function guardarConfiguracion({ ruta, valores, ca, env, ejemplo }) {
  if (fs.existsSync(ruta)) {
    fs.writeFileSync(ruta, completarEnv(fs.readFileSync(ruta, "utf8"), valores), { mode: 0o600 });
  } else {
    await prepararEnv({ ruta, ejemplo, valores });
  }
  if (ca) {
    const dir = dirBase(env);
    await prepararDirPrivado(dir);
    fs.writeFileSync(path.join(dir, "supabase-ca.crt"), ca, { mode: 0o600 });
  }
}

/**
 * Servidor de la pantalla de primera configuración.
 * @param {object} deps
 * @param {string} deps.motivo por qué hace falta configurar (se muestra arriba)
 * @param {{ supabase_url?: string, anon_key?: string }} deps.actuales lo que ya está en el .env
 * @param {(datos: { valores: object, ca: string|null }) => Promise<void>} deps.guardar prueba y guarda
 * @param {() => void} deps.alGuardar cuando se guardó (cierra este servidor y arranca la app)
 */
export function crearAppConfigurar({ motivo, actuales, ruta, guardar, alGuardar }) {
  const app = express();
  app.disable("x-powered-by");
  app.set("etag", false);
  app.use(exigirHostLocal);
  app.use((_req, res, next) => {
    res.set({
      "Content-Security-Policy":
        "default-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; frame-ancestors 'none'; form-action 'none'; base-uri 'none'",
      "X-Content-Type-Options": "nosniff",
      "X-Frame-Options": "DENY",
      "Referrer-Policy": "no-referrer",
      "Cache-Control": "no-store",
    });
    next();
  });
  app.get("/", (_req, res) => res.sendFile(path.join(DIR_PANTALLA, "configurar.html")));
  app.get("/configurar.js", (_req, res) => res.sendFile(path.join(DIR_PANTALLA, "configurar.js")));
  app.get("/estilos.css", (_req, res) => res.sendFile(path.join(DIR_PUBLIC, "estilos.css")));
  // La pantalla pregunta hasta que arranque la app de verdad (que responde { ok: true }).
  app.get("/api/salud", (_req, res) => res.status(503).json({ ok: false, configurando: true }));
  app.get("/api/escritorio/estado", (_req, res) => res.json({ motivo, actuales, ruta }));
  app.post("/api/escritorio/configurar", express.json({ limit: "64kb" }), async (req, res) => {
    if (req.get(CABECERA_CONFIGURAR) !== "1") {
      res.status(403).json({ error: `Falta la cabecera ${CABECERA_CONFIGURAR}` });
      return;
    }
    let datos;
    try {
      datos = revisarConfiguracion(req.body);
    } catch (error) {
      res.status(400).json({ error: error.message });
      return;
    }
    try {
      await guardar(datos);
    } catch (error) {
      res.status(400).json({ error: error.message });
      return;
    }
    // Recién cuando la respuesta salió entera se cierra esta pantalla y arranca la app.
    res.on("finish", alGuardar);
    res.json({ ok: true });
  });
  app.use((_req, res) => res.status(404).json({ error: "No existe" }));
  return app;
}

/** Arranca el agente de impresión integrado. Nunca tira: si no puede, devuelve el aviso. */
export function arrancarAgente(
  urlApp,
  { crear = crearServidorAgente, log = () => {}, puerto = PUERTO_AGENTE } = {},
) {
  const u = new URL(urlApp);
  const origenes = [`http://localhost:${u.port}`, `http://127.0.0.1:${u.port}`];
  const { servidor } = crear({ puerto, host: "127.0.0.1", origenes }, { log });
  return new Promise((resolve) => {
    servidor.once("listening", () => resolve({ servidor, aviso: null }));
    servidor.once("error", (error) => {
      resolve({
        servidor: null,
        aviso:
          error?.code === "EADDRINUSE"
            ? `El puerto ${puerto} ya está en uso: si es el agente de impresión de antes (print-agent), la app usa ese. Si no imprime, cerralo y volvé a abrir la facturación.`
            : `No se pudo arrancar la impresión integrada: ${error?.message ?? error}. Los tickets salen por el navegador.`,
      });
    });
    servidor.listen(puerto, "127.0.0.1");
  });
}

/**
 * Arranque completo. Devuelve cómo cerrar todo (para los tests).
 * @param {object} [deps] todo inyectable en los tests (nunca ARCA real ni la base de la nube)
 */
export async function arrancarEscritorio({
  env = process.env,
  anunciar = (url) => console.log(`${LINEA_LISTA} ${url}`),
  avisar = (t) => console.warn(`\n⚠ ${t}\n`),
  log = (t) => console.log(t),
  iniciar = iniciarServidor,
  agente = arrancarAgente,
  probarBd = probarBdReal,
  ejemplo = path.join(DIR_PROYECTO, ".env.example"),
  puertoConfigurar = puertoDe(env),
} = {}) {
  const abiertos = [];
  const cerrar = async () => {
    await Promise.all(
      abiertos.splice(0).map((s) => new Promise((r) => (s.close ? s.close(() => r()) : r()))),
    );
  };

  async function arrancarApp(config) {
    const { servidor, url } = await iniciar(config, { avisar, log });
    abiertos.push(servidor);
    const impresion = await agente(url, { log });
    if (impresion.servidor) {
      abiertos.push(impresion.servidor);
      log(`Impresión integrada en http://localhost:${impresion.servidor.address().port}`);
    } else avisar(impresion.aviso);
    anunciar(url);
    return url;
  }

  const archivo = cargarEnv({ env });
  archivo.avisos.forEach(avisar);
  let config;
  let motivo = null;
  try {
    config = leerConfig(env, { archivo: archivo.ruta });
  } catch (error) {
    motivo = archivo.cargado
      ? error.message
      : "Es la primera vez que se abre la facturación en esta PC: cargá la conexión con el Sistema VTV.";
  }
  if (config) {
    config.avisos.forEach(avisar);
    const url = await arrancarApp(config);
    return { url, cerrar, configurando: false };
  }

  // Pantalla de primera configuración, en el mismo puerto que va a usar la app.
  const ruta = archivo.ruta ?? rutaEnv(env);
  let listo;
  const appListo = new Promise((resolve) => {
    listo = resolve;
  });
  let servidorConfigurar;
  const app = crearAppConfigurar({
    motivo,
    ruta,
    actuales: {
      supabase_url: String(env.SUPABASE_URL ?? "").trim(),
      anon_key: String(env.SUPABASE_ANON_KEY ?? "").trim(),
    },
    async guardar({ valores, ca }) {
      try {
        await probarBd({ url: valores.FACTURACION_DB_URL, caTexto: ca });
      } catch (error) {
        throw new Error(
          `No se pudo conectar con la base: ${error?.message ?? error}. Revisá la conexión (usuario facturacion_app, contraseña y servidor) y el certificado SSL.`,
          { cause: error },
        );
      }
      await guardarConfiguracion({ ruta, valores, ca, env, ejemplo });
      Object.assign(env, valores);
    },
    alGuardar() {
      // Cierra la pantalla de configuración y arranca la app de verdad en el mismo puerto.
      servidorConfigurar.close(async () => {
        abiertos.splice(abiertos.indexOf(servidorConfigurar), 1);
        try {
          const nuevo = cargarEnv({ env });
          const cfg = leerConfig(env, { archivo: nuevo.ruta });
          listo(await arrancarApp(cfg));
        } catch (error) {
          avisar(error.message);
          listo(null);
        }
      });
      servidorConfigurar.closeAllConnections?.();
    },
  });
  servidorConfigurar = await escuchar(app, puertoConfigurar);
  abiertos.push(servidorConfigurar);
  const url = `http://localhost:${servidorConfigurar.address().port}`;
  anunciar(url);
  return { url, cerrar, configurando: true, appListo };
}

/**
 * La ventana deja abierta la entrada estándar de este proceso: si la ventana se cierra (o Windows la
 * termina de golpe), la entrada se corta y el servidor se cierra solo, así nunca queda un servidor
 * huérfano ocupando el puerto.
 */
export function vigilarVentana(entrada = process.stdin, salir = () => process.exit(0)) {
  entrada.on("end", salir);
  entrada.on("close", salir);
  entrada.on("error", salir);
  entrada.resume();
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  if (process.env.FACTURACION_ESCRITORIO_VIGILAR === "1") vigilarVentana();
  arrancarEscritorio().catch((error) => {
    console.error(error?.message ?? error);
    process.exit(1);
  });
}
