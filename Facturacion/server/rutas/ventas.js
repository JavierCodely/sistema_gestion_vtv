// Ventas (sin facturar, facturadas, NC pendiente), vendedores y total de la selección.
import { ErrorHttp } from "../errores-http.js";
import * as mapear from "../mapeos.js";
import { cuerpo, fechaOpcional, idOpcional, limite, listaIds, uuidOpcional } from "../validar.js";

const ESTADOS = ["sin_facturar", "facturadas", "nc_pendiente"];

export function rutasVentas(router, { rpc, exigir }) {
  router.get("/api/vendedores", exigir, async (_req, res) => {
    const filas = (await rpc("_facturacion_vendedores")) ?? [];
    res.json(filas.map((f) => ({ id: f.id, nombre: f.nombre })));
  });

  router.get("/api/ventas", exigir, async (req, res) => {
    const estado = req.query.estado ? String(req.query.estado) : "sin_facturar";
    if (!ESTADOS.includes(estado)) {
      throw new ErrorHttp(
        400,
        "Elegí qué ventas ver: sin facturar, facturadas o con nota de crédito pendiente",
      );
    }
    const lim = limite(req.query.limite);
    const filas =
      (await rpc("_facturacion_ventas", {
        p_estado: estado,
        p_desde: fechaOpcional(req.query.desde, "desde"),
        p_hasta: fechaOpcional(req.query.hasta, "hasta"),
        p_vendedor: uuidOpcional(req.query.vendedor, "El vendedor elegido no es válido"),
        p_cursor: idOpcional(req.query.cursor, "El cursor no es válido"),
        p_limite: lim,
      })) ?? [];
    res.json({ ventas: filas.map(mapear.venta), siguiente: mapear.siguiente(filas, lim) });
  });

  router.post("/api/ventas/total", exigir, async (req, res) => {
    const { venta_ids: ventaIds } = cuerpo(req);
    const ids =
      Array.isArray(ventaIds) && ventaIds.length === 0
        ? []
        : listaIds(ventaIds, {
            maximo: 500,
            mensajeVacio: "Elegí al menos una venta",
            mensajeMaximo: "Elegiste demasiadas ventas: hasta 500",
          });
    const filas = await rpc("_facturacion_total_seleccion", { p_venta_ids: ids });
    const t = (Array.isArray(filas) ? filas[0] : filas) ?? {};
    res.json({
      cantidad: Number(t.cantidad ?? 0),
      total: Number(t.total ?? 0),
      neto: Number(t.neto ?? 0),
      iva: Number(t.iva ?? 0),
      no_facturables: (t.no_facturables ?? []).map(Number),
    });
  });
}
