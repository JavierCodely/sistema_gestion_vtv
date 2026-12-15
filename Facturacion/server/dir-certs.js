// Carpeta privada de la app, FUERA de la carpeta del proyecto (que puede estar sincronizada con
// OneDrive u otra nube):
//   Windows: %LOCALAPPDATA%\FacturacionVTV      otros: ~/.facturacion-vtv
// Adentro: el .env (ver archivo-env.js) y certs/ (certificado, clave privada y tickets de ARCA; o la
// carpeta que diga FACTURACION_DIR_CERTS en el .env). Al crearlas en Windows se dejan con permisos
// solo para el usuario actual (icacls, sin herencia).
import { execFile } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

/** La carpeta vieja (dentro del proyecto). Solo se usa para avisar si quedaron archivos ahí. */
export const DIR_CERTS_ANTIGUO = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  "..",
  "certs",
);

/** Carpeta privada de la app (la del .env y, por defecto, la de los certificados). */
export function dirBase(env = process.env, plataforma = process.platform) {
  if (plataforma === "win32") {
    const local =
      String(env.LOCALAPPDATA ?? "").trim() || path.join(os.homedir(), "AppData", "Local");
    return path.win32.join(local, "FacturacionVTV");
  }
  return path.join(os.homedir(), ".facturacion-vtv");
}

/** Carpeta de certificados según el .env y el sistema operativo. */
export function dirCertsPorDefecto(env = process.env, plataforma = process.platform) {
  const configurada = String(env.FACTURACION_DIR_CERTS ?? "").trim();
  if (configurada) return path.resolve(configurada);
  const base = dirBase(env, plataforma);
  return plataforma === "win32" ? path.win32.join(base, "certs") : path.join(base, "certs");
}

/** Argumentos de icacls para dejar la carpeta solo para el usuario (sin herencia, control total). */
export function argumentosIcacls(dir, usuario) {
  return [dir, "/inheritance:r", "/grant:r", `${usuario}:(OI)(CI)F`];
}

/** Lo mismo para un archivo suelto (el .env): sin herencia, control total solo del usuario. */
export function argumentosIcaclsArchivo(archivo, usuario) {
  return [archivo, "/inheritance:r", "/grant:r", `${usuario}:F`];
}

export function icaclsReal(argumentos) {
  return new Promise((resolve, reject) => {
    execFile("icacls", argumentos, { windowsHide: true, timeout: 30000 }, (error, _out, stderr) => {
      if (error) reject(new Error(String(stderr || error.message).trim()));
      else resolve();
    });
  });
}

function archivosDe(dir) {
  const salida = [];
  if (!fs.existsSync(dir)) return salida;
  for (const entrada of fs.readdirSync(dir, { withFileTypes: true })) {
    const ruta = path.join(dir, entrada.name);
    if (entrada.isDirectory()) {
      for (const sub of archivosDe(ruta)) salida.push(path.join(entrada.name, sub));
    } else if (entrada.name !== "LEEME.md") salida.push(entrada.name);
  }
  return salida;
}

/**
 * Crea la carpeta si no existe, con permisos solo para el usuario (Windows: icacls sin herencia;
 * otros: 0700). Una carpeta que ya existía no se toca.
 * @returns {Promise<{creada: boolean, avisos: string[]}>}
 */
export async function prepararDirPrivado(
  dir,
  {
    plataforma = process.platform,
    usuario = process.env.USERNAME || os.userInfo().username,
    icacls = icaclsReal,
  } = {},
) {
  const avisos = [];
  const creada = !fs.existsSync(dir);
  if (creada) {
    fs.mkdirSync(dir, { recursive: true, mode: 0o700 });
    if (plataforma === "win32") {
      try {
        await icacls(argumentosIcacls(dir, usuario));
      } catch (error) {
        avisos.push(
          `No se pudieron dejar los permisos de ${dir} solo para el usuario ${usuario} (${error.message}). Hacelo a mano: icacls "${dir}" /inheritance:r /grant:r "${usuario}:(OI)(CI)F"`,
        );
      }
    }
  }
  return { creada, avisos };
}

/**
 * Crea la carpeta si no existe (en Windows con permisos solo para el usuario) y avisa si quedaron
 * certificados en la carpeta vieja del proyecto. Nunca mueve ni borra archivos sola.
 * @returns {Promise<{dir: string, creada: boolean, avisos: string[]}>}
 */
export async function prepararDirCerts(
  dir,
  {
    plataforma = process.platform,
    usuario = process.env.USERNAME || os.userInfo().username,
    icacls = icaclsReal,
    dirAntiguo = DIR_CERTS_ANTIGUO,
  } = {},
) {
  const { creada, avisos } = await prepararDirPrivado(dir, { plataforma, usuario, icacls });
  const viejos = path.resolve(dirAntiguo) === path.resolve(dir) ? [] : archivosDe(dirAntiguo);
  const faltan = viejos.filter((rel) => !fs.existsSync(path.join(dir, rel)));
  if (faltan.length > 0) {
    avisos.push(
      [
        `Hay certificados en la carpeta vieja ${dirAntiguo} (dentro del proyecto, puede estar sincronizada con OneDrive).`,
        `La app ahora los busca en ${dir}. Movelos a mano (no se mueven solos):`,
        `  1. Cerrá la app.`,
        `  2. Mové el contenido de ${dirAntiguo} (carpetas homologacion, produccion y tickets) a ${dir}.`,
        `  3. Borrá los archivos de la carpeta vieja (dejá solo LEEME.md) y, si estaba en OneDrive, también de la papelera de OneDrive.`,
        `Archivos que faltan en la carpeta nueva: ${faltan.join(", ")}`,
      ].join("\n"),
    );
  }
  return { dir, creada, avisos };
}
