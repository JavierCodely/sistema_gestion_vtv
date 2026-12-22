// Verificación, tutorial y tabla de errores comunes.
import { tablaErrores } from "../arca/errores.js";
import { verificarTodo } from "../arca/verificacion.js";
import { ErrorHttp } from "../errores-http.js";
import { cuerpo, objetoPlano } from "../validar.js";

function progreso(fila) {
  const f = (Array.isArray(fila) ? fila[0] : fila) ?? {};
  return {
    paso: Number(f.paso ?? 0),
    hechos: objetoPlano(f.hechos) ? f.hechos : {},
    terminado: Boolean(f.terminado),
    actualizado_en: f.actualizado_en ?? null,
  };
}

export function rutasVarias(router, { rpc, exigir, dirCerts, crearArca }) {
  router.post("/api/verificacion", exigir, async (_req, res) => {
    const config = await rpc("_facturacion_config");
    res.json({ chequeos: await verificarTodo({ config, dirCerts, crearArca, rpc }) });
  });

  router.get("/api/tutorial", exigir, async (req, res) => {
    res.json(progreso(await rpc("_facturacion_tutorial_leer", { p_usuario_id: req.usuario.id })));
  });

  router.put("/api/tutorial", exigir, async (req, res) => {
    const { paso, hechos = {}, terminado = false } = cuerpo(req);
    if (!Number.isInteger(paso) || paso < 0 || paso > 1000)
      throw new ErrorHttp(400, "El paso del tutorial no es válido");
    if (!objetoPlano(hechos))
      throw new ErrorHttp(400, "La lista de verificación del tutorial no es válida");
    if (typeof terminado !== "boolean")
      throw new ErrorHttp(400, "Indicá si el tutorial está terminado (sí o no)");
    res.json(
      progreso(
        await rpc("_facturacion_tutorial_guardar", {
          p_usuario_id: req.usuario.id,
          p_paso: paso,
          p_hechos: hechos,
          p_terminado: terminado,
        }),
      ),
    );
  });

  router.get("/api/errores-arca", exigir, (_req, res) => {
    res.json(tablaErrores());
  });
}
