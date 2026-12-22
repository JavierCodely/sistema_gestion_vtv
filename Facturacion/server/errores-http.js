// Errores que el servidor devuelve como { error } con su código HTTP.
import { sanear } from "./arca/errores.js";

export class ErrorHttp extends Error {
  /**
   * @param {number} status 400 dato, 401 sesión, 403 permiso, 404, 409 regla o ARCA, 500
   * @param {string} mensaje en español, listo para mostrar
   * @param {object} [extra] campos adicionales de la respuesta (ej. explicacion)
   */
  constructor(status, mensaje, extra = undefined) {
    super(mensaje);
    this.name = "ErrorHttp";
    this.status = status;
    this.extra = extra;
  }
}

const POR_SQLSTATE = { 22023: 400, P0001: 409, 42501: 403 };

/** Errores de red o de la conexión con Postgres (códigos de Node y clases 08/57 de SQLSTATE). */
const SIN_CONEXION = new Set([
  "ECONNREFUSED",
  "ECONNRESET",
  "ENOTFOUND",
  "ETIMEDOUT",
  "EAI_AGAIN",
  "EHOSTUNREACH",
  "ENETUNREACH",
  "EPIPE",
  "57P01",
  "57P02",
  "57P03",
]);
const SSL = new Set([
  "SELF_SIGNED_CERT_IN_CHAIN",
  "DEPTH_ZERO_SELF_SIGNED_CERT",
  "UNABLE_TO_VERIFY_LEAF_SIGNATURE",
  "UNABLE_TO_GET_ISSUER_CERT_LOCALLY",
  "CERT_HAS_EXPIRED",
  "ERR_TLS_CERT_ALTNAME_INVALID",
]);

export const MENSAJE_SIN_CONEXION =
  "No hay conexión con la base de datos: revisá internet y probá de nuevo en unos segundos.";
export const MENSAJE_BD_CREDENCIALES =
  "No se pudo entrar a la base de datos: revisá FACTURACION_DB_URL en el .env (usuario facturacion_app y su contraseña).";
export const MENSAJE_BD_SSL =
  "No se pudo verificar el certificado SSL de la base: descargá el certificado de Supabase (Dashboard → Database → SSL Configuration) y poné su ruta en FACTURACION_DB_CA (ver el README).";

function mensajeDeConexion(error) {
  const codigo = String(error?.code ?? "");
  const texto = String(error?.message ?? "");
  if (codigo === "28P01" || codigo === "28000") return MENSAJE_BD_CREDENCIALES;
  if (SSL.has(codigo) || /certificate|self.signed/i.test(texto)) return MENSAJE_BD_SSL;
  if (
    SIN_CONEXION.has(codigo) ||
    codigo.startsWith("08") ||
    /timeout|timed out|Connection terminated|connect ETIMEDOUT/i.test(texto)
  )
    return MENSAJE_SIN_CONEXION;
  return null;
}

/**
 * Traduce un error de una RPC (Postgres) a ErrorHttp. Los mensajes de la BD ya están en español
 * (22023 dato, P0001 regla, 42501 permiso); los de conexión, con qué revisar; cualquier otro es un
 * error interno y no se muestra crudo (queda en el log del servidor, saneado).
 */
export function errorDeRpc(error, nombreRpc = "") {
  const status = POR_SQLSTATE[error?.code];
  if (status) return new ErrorHttp(status, error.message);
  const interno = new ErrorHttp(
    500,
    mensajeDeConexion(error) ??
      "Hubo un problema con la base de datos. Probá de nuevo en unos segundos.",
  );
  interno.detalleInterno = `${nombreRpc}: ${error?.code ?? ""} ${sanear(error?.message ?? error)}`;
  return interno;
}
