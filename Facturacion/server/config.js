import fs from "node:fs";
import path from "node:path";
import { dirBase, dirCertsPorDefecto } from "./dir-certs.js";

// Configuración del proceso (solo conexión, puerto y carpetas). Los datos del emisor, el papel, la
// impresora y el ambiente viven en la base (facturacion_configuracion); quién puede facturar, en
// `perfiles.puede_facturar` (lo prende el admin en Usuarios del Sistema VTV).

/** Variables que ya no se usan: si siguen en el .env, se avisa al arrancar. */
export const VARIABLES_VIEJAS = {
  SUPABASE_SERVICE_ROLE_KEY:
    "SUPABASE_SERVICE_ROLE_KEY ya no se usa: la app entra a la base con el rol facturacion_app (FACTURACION_DB_URL). Borrala del .env: es la clave con más permisos del proyecto y no conviene tenerla en esta PC.",
  FACTURADOR_EMAILS:
    "FACTURADOR_EMAILS ya no se usa: quién puede facturar lo habilita el administrador en Usuarios del Sistema VTV (los administradores facturan siempre). Borrala del .env.",
};

/** Usuario de Postgres de la app (con el pooler de Supabase lleva el ref: facturacion_app.<ref>). */
export const ROL_BD = "facturacion_app";

const HOSTS_LOCALES = new Set(["localhost", "127.0.0.1", "::1", "[::1]"]);

/** ¿La base está en esta PC (Supabase local)? Ahí no hay SSL. */
export function esHostLocal(host) {
  return HOSTS_LOCALES.has(String(host ?? "").toLowerCase());
}

/**
 * Valida FACTURACION_DB_URL: postgres(ql)://facturacion_app[.<ref>]:<contraseña>@host:puerto/base.
 * Devuelve { url, local } o tira un Error con el motivo (sin mostrar la contraseña).
 */
export function validarUrlBd(texto) {
  let u;
  try {
    u = new URL(String(texto).trim());
  } catch {
    throw new Error(
      "FACTURACION_DB_URL no es una dirección válida: tiene que ser postgresql://facturacion_app:<contraseña>@<servidor>:<puerto>/postgres",
    );
  }
  if (u.protocol !== "postgresql:" && u.protocol !== "postgres:") {
    throw new Error("FACTURACION_DB_URL tiene que empezar con postgresql://");
  }
  const usuario = decodeURIComponent(u.username);
  if (usuario !== ROL_BD && !usuario.startsWith(`${ROL_BD}.`)) {
    throw new Error(
      `FACTURACION_DB_URL tiene que usar el usuario ${ROL_BD} (en la nube, ${ROL_BD}.<ref del proyecto>), que solo puede ejecutar las funciones de facturación. No uses postgres ni otro usuario con más permisos.`,
    );
  }
  if (!u.password)
    throw new Error("A FACTURACION_DB_URL le falta la contraseña de facturacion_app");
  if (!u.hostname) throw new Error("A FACTURACION_DB_URL le falta el servidor");
  const local = esHostLocal(u.hostname);
  const sslmode = u.searchParams.get("sslmode");
  if (!local && sslmode === "disable") {
    throw new Error(
      "FACTURACION_DB_URL: la conexión con la base en la nube tiene que ir cifrada (sacá sslmode=disable)",
    );
  }
  return { url: u.toString(), local };
}

/** Lee y valida las variables de entorno. Tira un Error con un mensaje claro si falta algo. */
export function leerConfig(env = process.env, { archivo = ".env" } = {}) {
  const faltan = ["SUPABASE_URL", "SUPABASE_ANON_KEY", "FACTURACION_DB_URL"].filter(
    (clave) => !String(env[clave] ?? "").trim(),
  );
  if (faltan.length > 0) {
    throw new Error(
      `Falta completar en el archivo ${archivo}: ${faltan.join(", ")} (corré "npm run configurar" y mirá .env.example)`,
    );
  }
  const puerto = Number(env.PUERTO ?? 3000);
  if (!Number.isInteger(puerto) || puerto < 1 || puerto > 65535) {
    throw new Error("PUERTO en el .env tiene que ser un número entre 1 y 65535");
  }
  const timeoutArca = Number(env.ARCA_TIMEOUT_MS ?? 90_000);
  if (!Number.isInteger(timeoutArca) || timeoutArca < 1000 || timeoutArca > 600_000) {
    throw new Error(
      "ARCA_TIMEOUT_MS en el .env tiene que ser un número entre 1000 y 600000 (milisegundos)",
    );
  }
  const bd = validarUrlBd(env.FACTURACION_DB_URL);
  // Certificado de la autoridad que firma el SSL de Supabase (Dashboard → Database → SSL
  // Configuration → Download certificate). Por defecto, supabase-ca.crt en la carpeta privada.
  const caConfigurado = String(env.FACTURACION_DB_CA ?? "").trim();
  let dbCa = null;
  if (caConfigurado) {
    dbCa = path.resolve(caConfigurado);
    if (!fs.existsSync(dbCa)) {
      throw new Error(`FACTURACION_DB_CA apunta a ${dbCa}, que no existe`);
    }
  } else {
    const porDefecto = path.join(dirBase(env), "supabase-ca.crt");
    if (fs.existsSync(porDefecto)) dbCa = porDefecto;
  }
  return {
    supabaseUrl: env.SUPABASE_URL.trim(),
    anonKey: env.SUPABASE_ANON_KEY.trim(),
    dbUrl: bd.url,
    dbCa,
    puerto,
    timeoutArca,
    dirCerts: dirCertsPorDefecto(env),
    avisos: avisosDeVariablesViejas(env),
  };
}

/** Avisos por variables que ya no se usan y siguen definidas. */
export function avisosDeVariablesViejas(env = process.env) {
  return Object.entries(VARIABLES_VIEJAS)
    .filter(([clave]) => env[clave] !== undefined)
    .map(([, aviso]) => aviso);
}
