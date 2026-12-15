// Asistente "Conectar con ARCA": probar la conexión con el certificado cargado (solo un admin, como
// toda la configuración: migración 61).
import { probarConexion } from "../arca/conexion.js";
import { ErrorHttp } from "../errores-http.js";

export function rutasConexion(router, { rpc, exigir, obtenerArca }) {
  router.post("/api/conexion/probar", exigir, async (req, res) => {
    await rpc("_facturacion_exigir_admin", { p_usuario_id: req.usuario.id });
    const config = await rpc("_facturacion_config");
    if (!config?.cuit)
      throw new ErrorHttp(409, "Primero cargá el CUIT del emisor (paso 1 del asistente)");
    // 409 con el motivo si falta el certificado, venció o es de otro CUIT.
    const arca = await obtenerArca(config, { origen: "Conectar con ARCA" });
    res.json(await probarConexion({ arca, cuit: config.cuit, ambiente: config.ambiente }));
  });
}
