// Entorno de integración: Supabase LOCAL del proyecto (nunca la nube) + ARCA falso (nunca ARCA real).
// La URL y la clave publicable salen de `npx supabase status -o json` en la raíz del repo; la app
// entra a la base con el rol facturacion_app (contraseña local de supabase/seed.sql), igual que en
// producción. Los datos de prueba se crean con las RPC del sistema de ventas como admin del seed,
// los usuarios con la Edge Function admin-usuarios (como admin), y lo que ninguna de las dos puede
// hacer, con `npx supabase db query` (como postgres, solo local). Nunca con la service_role.
import { execSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { createClient } from "@supabase/supabase-js";
import { crearApp } from "../../server/app.js";
import { crearPoolBd, crearRpc } from "../../server/base-datos.js";
import { URL_BD_LOCAL } from "../../scripts/configurar.js";
import { crearArcaFalso } from "./_arca-falso.js";

export { URL_BD_LOCAL };

const AQUI = path.dirname(fileURLToPath(import.meta.url));
export const RAIZ_REPO = path.resolve(AQUI, "..", "..", "..");

export function supabaseLocal() {
  const salida = execSync("npx supabase status -o json", {
    cwd: RAIZ_REPO,
    encoding: "utf8",
    stdio: ["ignore", "pipe", "ignore"],
  });
  const env = JSON.parse(salida.slice(salida.indexOf("{"), salida.lastIndexOf("}") + 1));
  if (!/^http:\/\/(127\.0\.0\.1|localhost)/.test(env.API_URL))
    throw new Error("Los tests corren solo contra el Supabase local");
  return { url: env.API_URL, anon: env.ANON_KEY };
}

/** SQL contra la BD local (como postgres). Devuelve las filas. */
export function sqlLocal(sql) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "sql-"));
  const archivo = path.join(dir, "q.sql");
  fs.writeFileSync(archivo, sql);
  try {
    const salida = execSync(`npx supabase db query -f "${archivo}" -o json`, {
      cwd: RAIZ_REPO,
      encoding: "utf8",
      stdio: ["ignore", "pipe", "pipe"],
    });
    const inicio = salida.indexOf("{");
    return inicio < 0
      ? []
      : (JSON.parse(salida.slice(inicio, salida.lastIndexOf("}") + 1)).rows ?? []);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
}

function procesoVivo(pid) {
  try {
    process.kill(pid, 0);
    return true;
  } catch (e) {
    return e.code === "EPERM";
  }
}

/**
 * Los tests de la API cambian la configuración del emisor (fila única de `facturacion_configuracion`:
 * CUIT, punto de venta, ambiente) y al terminar la restauran. Dos corridas a la vez contra la misma
 * base local se pisan esa fila (una factura con el CUIT de la otra, o la encuentra vacía) y fallan
 * en cadena. Por eso una sola corrida por base: la segunda se corta al empezar, con el motivo.
 * El candado es un archivo con el PID del dueño; si ese proceso ya no existe, se toma.
 * @returns {() => void} libera el candado
 */
export function reservarBaseLocal(sb) {
  const puerto = new URL(sb.url).port || "80";
  const archivo = path.join(os.tmpdir(), `vtv-facturacion-tests-${puerto}.lock`);
  for (;;) {
    try {
      fs.writeFileSync(archivo, String(process.pid), { flag: "wx" });
      break;
    } catch (e) {
      if (e.code !== "EEXIST") throw e;
      const pid = Number(fs.readFileSync(archivo, "utf8"));
      if (Number.isInteger(pid) && pid > 0 && procesoVivo(pid)) {
        throw new Error(
          `Otra corrida de los tests de Facturacion (PID ${pid}) está usando la base local ${sb.url}: ` +
            "esperá a que termine (comparten la configuración del emisor). " +
            `Si ese proceso no existe más, borrá ${archivo}.`,
          { cause: e },
        );
      }
      // Quedó de una corrida que se cortó: se borra y se vuelve a intentar tomarlo.
      fs.rmSync(archivo, { force: true });
    }
  }
  return () => {
    try {
      if (fs.readFileSync(archivo, "utf8") === String(process.pid)) fs.rmSync(archivo);
    } catch {
      // Ya no está: nada que liberar.
    }
  };
}

const OPCIONES = {
  auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
};

export async function clienteComo(sb, email, password) {
  const cliente = createClient(sb.url, sb.anon, OPCIONES);
  const { error } = await cliente.auth.signInWithPassword({ email, password });
  if (error) throw new Error(`No se pudo ingresar como ${email}: ${error.message}`);
  return cliente;
}

export async function rpcOk(cliente, nombre, args) {
  const { data, error } = await cliente.rpc(nombre, args);
  if (error) throw new Error(`${nombre}: ${error.message}`);
  return data;
}

/** Access token de un cliente de Supabase con sesión. */
export async function tokenDe(cliente) {
  const { data } = await cliente.auth.getSession();
  return data.session.access_token;
}

/**
 * Edge Function admin-usuarios (local) con el token de un admin: crear, actualizar (ej.
 * `puede_facturar`), activar. Devuelve el usuario o tira el error.
 */
export async function adminUsuarios(sb, tokenAdmin, cuerpo) {
  const r = await fetch(`${sb.url}/functions/v1/admin-usuarios`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${tokenAdmin}`,
      apikey: sb.anon,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(cuerpo),
  });
  const texto = await r.text();
  let json = null;
  try {
    json = JSON.parse(texto);
  } catch {
    // Respuesta vacía o no JSON (ej. 503 del runtime local): va al mensaje.
  }
  if (!r.ok || !json?.usuario)
    throw new Error(`admin-usuarios ${cuerpo.accion}: ${r.status} ${json?.error ?? texto}`);
  return json.usuario;
}

/** Pool y RPC con el rol facturacion_app contra la base local (como la app). */
export function rpcLocal() {
  const pool = crearPoolBd({ url: URL_BD_LOCAL });
  return { pool, rpc: crearRpc(pool) };
}

/**
 * Levanta la app en un puerto libre con el ARCA falso.
 * @returns {Promise<{url, falso, dirCerts, rpc, cerrar, pedir}>}
 */
export async function levantarApp({ sb, hoy, opcionesLog, config = {} }) {
  const dirCerts = fs.mkdtempSync(path.join(os.tmpdir(), "certs-fact-"));
  const falso = crearArcaFalso();
  const logs = [];
  const { pool, rpc } = rpcLocal();
  const app = crearApp({
    config,
    supabaseAnon: createClient(sb.url, sb.anon, OPCIONES),
    rpc,
    crearArca: () => falso,
    dirCerts,
    log: (t) => logs.push(t),
    ...(hoy ? { hoy } : {}),
    ...(opcionesLog ? { opcionesLog } : {}),
  });
  await app.locals.listo;
  const servidor = await new Promise((resolve) => {
    const s = app.listen(0, "127.0.0.1", () => resolve(s));
  });
  const url = `http://127.0.0.1:${servidor.address().port}`;

  /** fetch a la API: devuelve { status, body, headers, texto }. */
  async function pedir(metodo, ruta, { token, body, headers = {} } = {}) {
    const r = await fetch(url + ruta, {
      method: metodo,
      headers: {
        ...(body !== undefined ? { "Content-Type": "application/json" } : {}),
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
        ...headers,
      },
      body: body === undefined ? undefined : typeof body === "string" ? body : JSON.stringify(body),
    });
    const texto = metodo === "HEAD" ? "" : await r.text();
    let json;
    try {
      json = texto ? JSON.parse(texto) : null;
    } catch {
      json = null;
    }
    return { status: r.status, body: json, texto, headers: r.headers };
  }

  return {
    url,
    falso,
    dirCerts,
    logs,
    rpc,
    pedir,
    cerrar: async () => {
      servidor.closeAllConnections?.();
      await new Promise((r) => servidor.close(r));
      await pool.end();
      fs.rmSync(dirCerts, { recursive: true, force: true });
    },
  };
}
