// Ventas (sin facturar, facturadas, NC pendiente), vendedores, total de la selección y empresas.
import { ErrorHttp } from "../errores-http.js";
import * as mapear from "../mapeos.js";
import {
  cuerpo,
  fechaOpcional,
  idEntero,
  idOpcional,
  limite,
  listaIds,
  uuidOpcional,
} from "../validar.js";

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
        p_empresa_id: idOpcional(req.query.empresa, "La empresa elegida no es válida"),
      })) ?? [];
    res.json({ ventas: filas.map(mapear.venta), siguiente: mapear.siguiente(filas, lim) });
  });

  // Empresas con su estado (migración 73): ventas sin facturar, sin cobrar y sus facturas A.
  router.get("/api/empresas", exigir, async (req, res) => {
    const buscar = req.query.buscar ? String(req.query.buscar).trim() : "";
    if (buscar.length > 200)
      throw new ErrorHttp(400, "La búsqueda no puede superar los 200 caracteres");
    const filas = (await rpc("_facturacion_empresas", { p_buscar: buscar || null })) ?? [];
    res.json({ empresas: filas.map(mapear.empresa) });
  });

  router.get("/api/empresas/:id", exigir, async (req, res) => {
    const id = idEntero(req.params.id, "La empresa elegida no es válida");
    const filas = (await rpc("_facturacion_empresas", { p_empresa_id: id })) ?? [];
    if (!filas.length) throw new ErrorHttp(404, "La empresa no existe");
    res.json(mapear.empresa(filas[0]));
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
