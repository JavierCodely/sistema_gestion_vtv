// Arranque: lee el .env (fuera del proyecto, ver archivo-env.js), conecta con la base con el rol
// facturacion_app y escucha en http://localhost:PUERTO (solo esta PC).
import { crearApp } from "./app.js";
import { cargarEnv } from "./archivo-env.js";
import { crearClienteAuth, crearPoolBd, crearRpc } from "./base-datos.js";
import { leerConfig } from "./config.js";
import { prepararDirCerts } from "./dir-certs.js";

const avisar = (aviso) => console.warn(`\n⚠ ${aviso}\n`);

const env = cargarEnv();
env.avisos.forEach(avisar);
if (env.cargado) console.log(`Configuración leída de ${env.ruta}`);

let config;
try {
  config = leerConfig(process.env, { archivo: env.ruta });
} catch (error) {
  console.error(error.message);
  if (!env.cargado) {
    console.error(
      `No existe ${env.ruta}: corré "npm run configurar" (lo crea con permisos solo para tu usuario) y completalo.`,
    );
  }
  process.exit(1);
}
config.avisos.forEach(avisar);

const { avisos } = await prepararDirCerts(config.dirCerts);
avisos.forEach(avisar);
console.log(`Certificados de ARCA en ${config.dirCerts}`);

const pool = crearPoolBd({ url: config.dbUrl, ca: config.dbCa });
const app = crearApp({
  config,
  supabaseAnon: crearClienteAuth(config),
  rpc: crearRpc(pool),
  dirCerts: config.dirCerts,
});
const inicio = await app.locals.listo;
if (!inicio.ok) {
  avisar(
    `No se pudo conectar con la base de datos: ${inicio.error?.message ?? inicio.error}. La app arranca igual y vuelve a intentar en cada pedido.`,
  );
}
// Solo en esta PC: no se publica en la red.
app.listen(config.puerto, "127.0.0.1", () => {
  console.log(`Facturación ARCA lista en http://localhost:${config.puerto}`);
});
