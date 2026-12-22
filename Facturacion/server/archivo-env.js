// El .env de la app vive FUERA del proyecto (la carpeta del proyecto puede estar sincronizada con
// OneDrive u otra nube, y el .env tiene la contraseña de la base):
//   FACTURACION_ENV (variable del sistema) o, por defecto, <carpeta privada>/.env
//   Windows: %LOCALAPPDATA%\FacturacionVTV\.env      otros: ~/.facturacion-vtv/.env
// Un `Facturacion/.env` dentro del proyecto NO se lee (seguro por defecto): al arrancar se avisa que
// hay que moverlo. Las variables que ya están definidas en el sistema ganan sobre las del archivo.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import dotenv from "dotenv";
import { dirBase } from "./dir-certs.js";

/** Carpeta del proyecto Facturacion/. */
export const DIR_PROYECTO = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");

/** El .env viejo, dentro del proyecto: solo se usa para avisar que hay que moverlo. */
export const ENV_EN_PROYECTO = path.join(DIR_PROYECTO, ".env");

/** Ruta del .env: FACTURACION_ENV o el de la carpeta privada. */
export function rutaEnv(env = process.env, plataforma = process.platform) {
  const configurada = String(env.FACTURACION_ENV ?? "").trim();
  if (configurada) return path.resolve(configurada);
  const base = dirBase(env, plataforma);
  return plataforma === "win32" ? path.win32.join(base, ".env") : path.join(base, ".env");
}

function dentroDe(dir, ruta) {
  const relativa = path.relative(path.resolve(dir), path.resolve(ruta));
  return relativa === "" || (!relativa.startsWith("..") && !path.isAbsolute(relativa));
}

/**
 * Lee el .env (si existe) y completa `env` con lo que falte. Nunca lee el .env del proyecto.
 * @returns {{ ruta: string, cargado: boolean, avisos: string[] }}
 */
export function cargarEnv({
  env = process.env,
  plataforma = process.platform,
  envEnProyecto = ENV_EN_PROYECTO,
  dirProyecto = DIR_PROYECTO,
} = {}) {
  const ruta = rutaEnv(env, plataforma);
  const avisos = [];
  let cargado = false;
  if (fs.existsSync(ruta)) {
    const valores = dotenv.parse(fs.readFileSync(ruta));
    for (const [clave, valor] of Object.entries(valores)) {
      if (env[clave] === undefined) env[clave] = valor;
    }
    cargado = true;
  }
  if (path.resolve(envEnProyecto) !== path.resolve(ruta) && fs.existsSync(envEnProyecto)) {
    avisos.push(
      [
        `Hay un archivo .env dentro del proyecto (${envEnProyecto}), que puede estar sincronizado con OneDrive: la app YA NO LO LEE.`,
        `La app lee el .env de ${ruta}. Movelo a mano (no se mueve solo):`,
        `  1. Cerrá la app.`,
        `  2. Mové el archivo: move "${envEnProyecto}" "${ruta}"   (o corré "npm run configurar" y copiá los valores)`,
        `  3. Si estaba en OneDrive, borralo también de la papelera de OneDrive.`,
        `  4. En el .env nuevo borrá SUPABASE_SERVICE_ROLE_KEY y FACTURADOR_EMAILS (ya no se usan) y completá FACTURACION_DB_URL (ver .env.example).`,
      ].join("\n"),
    );
  } else if (dentroDe(dirProyecto, ruta)) {
    avisos.push(
      `El .env (${ruta}) está dentro de la carpeta del proyecto, que puede estar sincronizada con OneDrive. Conviene dejarlo en ${rutaEnv({ ...env, FACTURACION_ENV: "" }, plataforma)} (sin FACTURACION_ENV).`,
    );
  }
  return { ruta, cargado, avisos };
}
