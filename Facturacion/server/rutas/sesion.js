// Login con la clave publicable de Supabase; el navegador guarda los tokens en sessionStorage.
import { esErrorDeConexion, usuarioHabilitado } from "../auth.js";
import { ErrorHttp } from "../errores-http.js";
import { cuerpo } from "../validar.js";

function respuestaSesion(session, usuario) {
  return {
    access_token: session.access_token,
    refresh_token: session.refresh_token,
    expira_en: session.expires_at ?? null,
    usuario: { id: usuario.id, email: usuario.email, nombre: usuario.nombre, rol: usuario.rol },
  };
}

export function rutasSesion(router, { supabaseAnon, rpc, exigir }) {
  router.post("/api/sesion", async (req, res) => {
    const { email, password } = cuerpo(req);
    if (typeof email !== "string" || !email.trim() || typeof password !== "string" || !password) {
      throw new ErrorHttp(400, "Ingresá tu email y tu contraseña");
    }
    if (email.length > 320 || password.length > 200)
      throw new ErrorHttp(400, "Email o contraseña demasiado largos");
    const { data, error } = await supabaseAnon.auth.signInWithPassword({
      email: email.trim(),
      password,
    });
    if (error && error.status !== 400 && esErrorDeConexion(error)) {
      throw new ErrorHttp(
        500,
        "No hay conexión con la base de datos: probá de nuevo en unos segundos",
      );
    }
    if (error || !data?.session) throw new ErrorHttp(401, "Email o contraseña incorrectos");
    const usuario = await usuarioHabilitado({ rpc }, data.user);
    res.json(respuestaSesion(data.session, usuario));
  });

  router.post("/api/sesion/renovar", async (req, res) => {
    const { refresh_token: refresh } = cuerpo(req);
    if (typeof refresh !== "string" || !refresh) throw new ErrorHttp(400, "Falta el refresh_token");
    const { data, error } = await supabaseAnon.auth.refreshSession({ refresh_token: refresh });
    if (error && esErrorDeConexion(error) && error.status !== 400) {
      throw new ErrorHttp(
        500,
        "No hay conexión con la base de datos: probá de nuevo en unos segundos",
      );
    }
    if (error || !data?.session) throw new ErrorHttp(401, "Tu sesión venció. Ingresá de nuevo.");
    const usuario = await usuarioHabilitado({ rpc }, data.user);
    res.json(respuestaSesion(data.session, usuario));
  });

  router.get("/api/sesion", exigir, (req, res) => {
    res.json({
      usuario: {
        id: req.usuario.id,
        email: req.usuario.email,
        nombre: req.usuario.nombre,
        rol: req.usuario.rol,
      },
    });
  });
}
