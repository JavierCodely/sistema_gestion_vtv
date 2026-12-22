// Clientes y "Buscar en ARCA" (padrón).
import { buscarEnPadron } from "../arca/padron.js";
import { ErrorHttp } from "../errores-http.js";
import * as mapear from "../mapeos.js";
import { cuerpo, idEntero, idOpcional, limite } from "../validar.js";

const CAMPOS = [
  "nombre",
  "doc_tipo",
  "doc_nro",
  "condicion_iva_id",
  "domicilio",
  "email",
  "activo",
];

function datosCliente(body) {
  const datos = {};
  for (const [clave, valor] of Object.entries(body)) {
    if (["id", "condicion_iva", "creado_en", "actualizado_en"].includes(clave)) continue;
    if (!CAMPOS.includes(clave)) throw new ErrorHttp(400, `Dato del cliente desconocido: ${clave}`);
    datos[clave] = valor;
  }
  return datos;
}

export function rutasClientes(router, { rpc, exigir, obtenerArca }) {
  router.get("/api/clientes", exigir, async (req, res) => {
    const lim = limite(req.query.limite);
    const buscar = typeof req.query.buscar === "string" ? req.query.buscar.trim() : null;
    const filas =
      (await rpc("_facturacion_clientes", {
        p_buscar: buscar || null,
        p_cursor: idOpcional(req.query.cursor, "El cursor no es válido"),
        p_limite: lim,
      })) ?? [];
    res.json({ clientes: filas.map(mapear.cliente), siguiente: mapear.siguiente(filas, lim) });
  });

  router.post("/api/clientes", exigir, async (req, res) => {
    const fila = await rpc("_facturacion_guardar_cliente", {
      p_id: null,
      p_datos: datosCliente(cuerpo(req)),
      p_usuario_id: req.usuario.id,
    });
    res.status(201).json(mapear.cliente(fila));
  });

  router.put("/api/clientes/:id", exigir, async (req, res) => {
    const id = idEntero(req.params.id, "El cliente no existe");
    const fila = await rpc("_facturacion_guardar_cliente", {
      p_id: id,
      p_datos: datosCliente(cuerpo(req)),
      p_usuario_id: req.usuario.id,
    });
    res.json(mapear.cliente(fila));
  });

  router.get("/api/padron/:cuit", exigir, async (req, res) => {
    const cuit = String(req.params.cuit).replace(/\D/g, "");
    const config = await rpc("_facturacion_config");
    if (!config?.cuit)
      throw new ErrorHttp(
        409,
        "Cargá el CUIT del emisor en Configuración para poder consultar ARCA: mientras tanto cargá los datos a mano",
      );
    const arca = await obtenerArca(config, { origen: "Buscar en ARCA (cliente)" });
    res.json(await buscarEnPadron(arca, cuit));
  });
}
