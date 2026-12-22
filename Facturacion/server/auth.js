// Sesión: token Bearer → getUser (clave publicable) → _facturacion_usuario (usuario activo y
// habilitado para facturar: admin o `perfiles.puede_facturar`, migración 62). La BD vuelve a validar
// el usuario en cada RPC que recibe p_usuario_id.
import { ErrorHttp } from "./errores-http.js";

/**
 * Usuario activo y habilitado para facturar. Si no, la BD responde 42501 con el motivo en español
 * ("…desactivado…" o "…no está habilitado para facturar…"), que llega como 403.
 * @returns {Promise<{ id: string, email: string, nombre: string, rol: string }>}
 */
export async function usuarioHabilitado({ rpc }, usuarioAuth) {
  if (!usuarioAuth?.id) throw new ErrorHttp(401, "Tu sesión venció. Ingresá de nuevo.");
  const filas = await rpc("_facturacion_usuario", { p_usuario_id: usuarioAuth.id });
  const perfil = Array.isArray(filas) ? filas[0] : filas;
  if (!perfil?.puede_facturar) {
    throw new ErrorHttp(
      403,
      "Tu usuario no está habilitado para facturar: pedile al administrador que lo habilite en Usuarios",
    );
  }
  return {
    id: perfil.id,
    email: String(perfil.email ?? usuarioAuth.email ?? "").toLowerCase(),
    nombre: perfil.nombre_completo,
    rol: perfil.rol,
  };
}

/** Un error de red o del servidor de auth no es "sesión vencida": no hay que cerrar la sesión. */
export function esErrorDeConexion(error) {
  return error?.name === "AuthRetryableFetchError" || !error?.status || error.status >= 500;
}

export function tokenDe(req) {
  const cabecera = String(req.get("authorization") ?? "");
  const m = cabecera.match(/^Bearer\s+(\S+)$/i);
  return m ? m[1] : null;
}

/** Vencimiento (`exp`, en segundos) de un JWT ya validado por getUser, o null si no se puede leer. */
export function vencimientoDe(token) {
  try {
    const carga = JSON.parse(
      Buffer.from(String(token).split(".")[1], "base64url").toString("utf8"),
    );
    return Number.isFinite(carga?.exp) ? carga.exp : null;
  } catch {
    return null;
  }
}

/** getUser + usuario habilitado. Tira ErrorHttp 401/403/500 como el middleware. */
export async function validarToken({ supabaseAnon, rpc }, token) {
  if (!token) throw new ErrorHttp(401, "Iniciá sesión para continuar");
  const { data, error } = await supabaseAnon.auth.getUser(token);
  if (error && esErrorDeConexion(error)) {
    throw new ErrorHttp(
      500,
      "No se pudo verificar la sesión: no hay conexión con la base de datos. Probá de nuevo en unos segundos.",
    );
  }
  if (error || !data?.user) throw new ErrorHttp(401, "Tu sesión venció. Ingresá de nuevo.");
  return usuarioHabilitado({ rpc }, data.user);
}

/** Middleware: deja en req.usuario el usuario habilitado o responde 401/403. */
export function exigirSesion({ supabaseAnon, rpc }) {
  return async function sesion(req, _res, next) {
    try {
      req.usuario = await validarToken({ supabaseAnon, rpc }, tokenDe(req));
      next();
    } catch (error) {
      next(error);
    }
  };
}
