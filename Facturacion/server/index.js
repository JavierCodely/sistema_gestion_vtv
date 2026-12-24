// Arranque (`npm start`): lee el .env (fuera del proyecto, ver archivo-env.js), conecta con la base
// con el rol facturacion_app y escucha en http://localhost:PUERTO (solo esta PC). La app de
// escritorio arranca con escritorio.js.
import { cargarEnv } from "./archivo-env.js";
import { leerConfig } from "./config.js";
import { iniciarServidor } from "./iniciar.js";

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

try {
  const { url } = await iniciarServidor(config, { avisar, log: (t) => console.log(t) });
  console.log(`Facturación ARCA lista en ${url}`);
} catch (error) {
  console.error(error.message);
  process.exit(1);
}
