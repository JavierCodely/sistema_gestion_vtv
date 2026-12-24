// Arranque del servidor, compartido por `npm start` (index.js) y la app de escritorio
// (escritorio.js): con la configuración ya validada, conecta con la base con el rol facturacion_app y
// escucha en http://localhost:PUERTO (solo esta PC).
import { crearApp } from "./app.js";
import { crearClienteAuth, crearPoolBd, crearRpc } from "./base-datos.js";
import { prepararDirCerts } from "./dir-certs.js";

/**
 * @param {ReturnType<import("./config.js").leerConfig>} config
 * @param {{ avisar?: (texto: string) => void, log?: (texto: string) => void }} [opciones]
 * @returns {Promise<{ servidor: import("node:http").Server, url: string, pool: import("pg").Pool }>}
 */
export async function iniciarServidor(config, { avisar = () => {}, log = () => {} } = {}) {
  const { avisos } = await prepararDirCerts(config.dirCerts);
  avisos.forEach(avisar);
  log(`Certificados de ARCA en ${config.dirCerts}`);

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
  const servidor = await escuchar(app, config.puerto);
  return { servidor, url: `http://localhost:${config.puerto}`, pool };
}

/** Escucha solo en esta PC (127.0.0.1); rechaza si el puerto está ocupado. */
export function escuchar(app, puerto) {
  return new Promise((resolve, reject) => {
    const servidor = app.listen(puerto, "127.0.0.1");
    servidor.once("listening", () => resolve(servidor));
    servidor.once("error", (error) => {
      reject(
        error?.code === "EADDRINUSE"
          ? Object.assign(
              new Error(
                `El puerto ${puerto} ya está en uso: puede que la facturación ya esté abierta (o otro programa use ese puerto). Cerrala, o cambiá PUERTO en el .env.`,
              ),
              { code: "EADDRINUSE" },
            )
          : error,
      );
    });
  });
}
