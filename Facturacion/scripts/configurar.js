// npm run configurar — prepara el .env de la app FUERA del proyecto (ver server/archivo-env.js):
// crea la carpeta privada (en Windows, permisos solo para tu usuario) y copia .env.example como .env
// si todavía no existe. Nunca pisa un .env que ya está ni mueve el viejo del proyecto (avisa).
//   npm run configurar -- --local   además completa la conexión con el Supabase LOCAL del proyecto
//                                    (npx supabase status), para desarrollo y pruebas.
import { execSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { cargarEnv, DIR_PROYECTO, rutaEnv } from "../server/archivo-env.js";
import { argumentosIcaclsArchivo, icaclsReal, prepararDirPrivado } from "../server/dir-certs.js";

/** Conexión local: la contraseña de facturacion_app la pone supabase/seed.sql (solo local). */
export const URL_BD_LOCAL =
  "postgresql://facturacion_app:facturacion_local@127.0.0.1:54322/postgres";

/** Reemplaza en el texto del .env los valores de las claves dadas (`CLAVE=valor`). */
export function completarEnv(texto, valores) {
  let salida = texto;
  for (const [clave, valor] of Object.entries(valores)) {
    const linea = new RegExp(`^${clave}=.*$`, "m");
    salida = linea.test(salida)
      ? salida.replace(linea, () => `${clave}=${valor}`)
      : `${salida.trimEnd()}\n${clave}=${valor}\n`;
  }
  return salida;
}

/**
 * Crea el .env en `ruta` a partir de `ejemplo` (con `valores` completados) si no existe. La carpeta
 * y el archivo quedan solo para el usuario (Windows: icacls; otros: 0700 / 0600).
 * @returns {Promise<{ creado: boolean, avisos: string[] }>}
 */
export async function prepararEnv({
  ruta,
  ejemplo,
  valores = {},
  plataforma = process.platform,
  usuario = process.env.USERNAME || os.userInfo().username,
  icacls = icaclsReal,
}) {
  const { avisos } = await prepararDirPrivado(path.dirname(ruta), { plataforma, usuario, icacls });
  if (fs.existsSync(ruta)) return { creado: false, avisos };
  fs.writeFileSync(ruta, completarEnv(fs.readFileSync(ejemplo, "utf8"), valores), {
    mode: 0o600,
    flag: "wx",
  });
  if (plataforma === "win32") {
    try {
      await icacls(argumentosIcaclsArchivo(ruta, usuario));
    } catch (error) {
      avisos.push(
        `No se pudieron dejar los permisos de ${ruta} solo para el usuario ${usuario} (${error.message}). Hacelo a mano: icacls "${ruta}" /inheritance:r /grant:r "${usuario}:F"`,
      );
    }
  }
  return { creado: true, avisos };
}

/** Valores del Supabase local del proyecto (nunca la nube). */
export function valoresLocales(raizRepo = path.resolve(DIR_PROYECTO, "..")) {
  const salida = execSync("npx supabase status -o json", {
    cwd: raizRepo,
    encoding: "utf8",
    stdio: ["ignore", "pipe", "ignore"],
  });
  const st = JSON.parse(salida.slice(salida.indexOf("{"), salida.lastIndexOf("}") + 1));
  if (!/^http:\/\/(127\.0\.0\.1|localhost)/.test(st.API_URL))
    throw new Error("--local es solo para el Supabase local del proyecto");
  return {
    SUPABASE_URL: st.API_URL,
    SUPABASE_ANON_KEY: st.ANON_KEY || st.PUBLISHABLE_KEY,
    FACTURACION_DB_URL: URL_BD_LOCAL,
  };
}

async function principal() {
  const local = process.argv.includes("--local");
  const ruta = rutaEnv();
  const { avisos: avisosEnv } = cargarEnv({ env: { ...process.env } });
  const { creado, avisos } = await prepararEnv({
    ruta,
    ejemplo: path.join(DIR_PROYECTO, ".env.example"),
    valores: local ? valoresLocales() : {},
  });
  for (const aviso of [...avisosEnv, ...avisos]) console.warn(`\n⚠ ${aviso}\n`);
  if (creado) {
    console.log(`\n✔ Se creó ${ruta}${local ? " con la conexión al Supabase local" : ""}.`);
    if (!local) console.log("  Abrilo con el Bloc de notas y completalo (ver el README).");
  } else {
    console.log(`\nYa existe ${ruta}: no se tocó. Editalo con el Bloc de notas si hace falta.`);
  }
  console.log("  Después: npm start\n");
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  principal().catch((error) => {
    console.error(`\n✖ ${error?.message ?? error}\n`);
    process.exit(1);
  });
}
