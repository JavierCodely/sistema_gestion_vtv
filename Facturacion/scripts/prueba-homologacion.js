// npm run prueba:homologacion — emite una Factura B de $ 121 a consumidor final en HOMOLOGACIÓN (sin
// validez fiscal) con el ARCA real de pruebas y muestra el CAE. Usa el .env de la app (fuera del
// proyecto, ver server/archivo-env.js), la configuración de la base y el certificado de homologación
// de la carpeta de certificados. Pide el email y la contraseña de un usuario habilitado para facturar
// (el mismo login de la app). Nunca corre en producción.
import path from "node:path";
import readline from "node:readline";
import { fileURLToPath } from "node:url";
import { crearAccesoArca } from "../server/arca/acceso.js";
import { crearEmisor } from "../server/arca/emisor.js";
import { explicar, sanear } from "../server/arca/errores.js";
import { cargarEnv } from "../server/archivo-env.js";
import { usuarioHabilitado } from "../server/auth.js";
import { crearClienteAuth, crearPoolBd, crearRpc } from "../server/base-datos.js";
import { leerConfig } from "../server/config.js";

function salir(mensaje) {
  console.error(`\n✖ ${mensaje}\n`);
  process.exit(1);
}

/**
 * Núcleo del script (lo usan los tests con un ARCA falso). Ingresa con email y contraseña (Supabase
 * Auth, clave publicable), exige un usuario habilitado para facturar y devuelve el EmisionJSON final
 * o tira un Error con un mensaje para el usuario.
 */
export async function emitirFacturaPrueba({
  rpc,
  supabaseAnon,
  email,
  password,
  obtenerArca,
  log = () => {},
}) {
  const conf = await rpc("_facturacion_config");
  if (conf.ambiente !== "homologacion") {
    throw new Error(
      "La configuración está en PRODUCCIÓN: este script emite solo en homologación. Volvé a homologación desde la app.",
    );
  }
  if (!conf.completa)
    throw new Error(
      `Completá la configuración del emisor en la app: falta ${conf.faltan.join(", ")}.`,
    );

  const { data, error } = await supabaseAnon.auth.signInWithPassword({
    email: String(email ?? "").trim(),
    password: String(password ?? ""),
  });
  if (error || !data?.user) throw new Error("Email o contraseña incorrectos.");
  let usuario;
  try {
    usuario = await usuarioHabilitado({ rpc }, data.user);
  } finally {
    await supabaseAnon.auth.signOut({ scope: "local" }).catch(() => {});
  }

  const emisor = crearEmisor({ rpc, obtenerArca, log });
  log(
    `Emitiendo Factura B de prueba ($ 121) en HOMOLOGACIÓN — CUIT ${conf.cuit}, punto de venta ${conf.punto_venta}…`,
  );
  const preparada = await rpc("_facturacion_preparar_prueba", {
    p_clase: "B",
    p_cliente: null,
    p_usuario_id: usuario.id,
  });
  return emisor.emitir(Number(preparada.id), usuario.id);
}

/** Pregunta por consola; con `oculto` no muestra lo que se escribe (contraseña). */
function preguntar(texto, { oculto = false } = {}) {
  return new Promise((resolve) => {
    const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
    if (oculto) {
      rl._writeToOutput = (s) => {
        if (s.startsWith(texto)) rl.output.write(texto);
        else if (s.includes("\n") || s.includes("\r")) rl.output.write("\n");
      };
    }
    rl.question(texto, (respuesta) => {
      rl.close();
      resolve(respuesta);
    });
  });
}

async function principal() {
  const env = cargarEnv();
  for (const aviso of env.avisos) console.warn(`\n⚠ ${aviso}\n`);
  const config = leerConfig(process.env, { archivo: env.ruta });
  const pool = crearPoolBd({ url: config.dbUrl, ca: config.dbCa });
  try {
    const { obtenerArca } = crearAccesoArca({
      dirCerts: config.dirCerts,
      timeoutMs: config.timeoutArca,
    });
    const email = await preguntar("Email (usuario habilitado para facturar): ");
    const password = await preguntar("Contraseña: ", { oculto: true });
    const e = await emitirFacturaPrueba({
      rpc: crearRpc(pool),
      supabaseAnon: crearClienteAuth(config),
      email,
      password,
      obtenerArca,
      log: (t) => console.log(sanear(t)),
    });
    if (e.estado === "autorizada") {
      console.log(`\n✔ Autorizada: Factura B ${e.numero_texto}`);
      console.log(`  CAE ${e.cae} (vence ${e.cae_vto})`);
      console.log(`  Emisión N° ${e.id}: reimprimila desde el Historial de la app.\n`);
      return;
    }
    console.error(`\n✖ La factura quedó "${e.estado}" (emisión N° ${e.id}).`);
    if (e.mensaje) console.error(`  ARCA / detalle: ${e.mensaje}`);
    const explicacion = explicar({
      errores: e.errores,
      observaciones: e.observaciones,
      mensaje: e.mensaje,
    });
    if (explicacion) console.error(`  Qué quiere decir: ${explicacion}`);
    process.exitCode = 1;
  } finally {
    await pool.end();
  }
}

// Solo al ejecutarlo (npm run prueba:homologacion), no al importarlo en los tests.
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  principal().catch((error) => salir(sanear(error?.message ?? error)));
}
