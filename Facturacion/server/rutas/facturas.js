// Facturar (una por venta o agrupada), facturas de prueba, notas de crédito, reintentos e historial.
import QRCode from "qrcode";
import { cuitValido } from "../arca/padron.js";
import { ErrorHttp } from "../errores-http.js";
import * as mapear from "../mapeos.js";
import {
  clase as leerClase,
  cuerpo,
  idEntero,
  idOpcional,
  limite,
  listaIds,
  objetoPlano,
} from "../validar.js";

const MAXIMO_VENTAS = 50;
const ESTADOS_EMISION = [
  "preparada",
  "enviando",
  "a_confirmar",
  "autorizada",
  "rechazada",
  "cancelada",
  "en_curso",
];

/** Imagen PNG (data URL) del QR de ARCA; el texto lo arma la BD (RG 4892). */
export async function imagenQr(url) {
  if (!url) return null;
  return QRCode.toDataURL(url, { errorCorrectionLevel: "M", margin: 1, width: 320 });
}

export function rutasFacturas(router, { rpc, exigir, emisor }) {
  async function prepararYEmitir(nombre, args, usuarioId) {
    const preparada = await rpc(nombre, { ...args, p_usuario_id: usuarioId });
    return emisor.emitir(Number(preparada.id), usuarioId);
  }

  router.post("/api/facturas", exigir, async (req, res) => {
    const body = cuerpo(req);
    const ids = listaIds(body.venta_ids, {
      maximo: MAXIMO_VENTAS,
      mensajeVacio: "Elegí al menos una venta para facturar",
      mensajeMaximo: `Elegí hasta ${MAXIMO_VENTAS} ventas por vez`,
    });
    const clienteId = idOpcional(body.cliente_id, "El cliente elegido no es válido");
    const claseElegida = leerClase(body.clase);
    if (body.agrupar != null && typeof body.agrupar !== "boolean")
      throw new ErrorHttp(400, "Indicá si se agrupan las ventas (sí o no)");
    const usuarioId = req.usuario.id;
    const args = (ventaIds) => ({
      p_venta_ids: ventaIds,
      p_cliente_id: clienteId,
      p_clase: claseElegida,
    });

    if (body.agrupar || ids.length === 1) {
      const e = await prepararYEmitir("_facturacion_preparar", args(ids), usuarioId);
      res.json({ emisiones: [mapear.emision(e)] });
      return;
    }

    // Una por venta, en serie. Se frena en la primera que no se autoriza (las demás quedan sin facturar).
    const emisiones = [];
    let error = null;
    for (const [i, id] of ids.entries()) {
      try {
        const e = await prepararYEmitir("_facturacion_preparar", args([id]), usuarioId);
        emisiones.push(mapear.emision(e));
        if (e.estado !== "autorizada") {
          const resto = ids.length - i - 1;
          if (resto > 0)
            error = `Se frenó en la venta N° ${id}: ${resto === 1 ? "queda 1 venta" : `quedan ${resto} ventas`} sin facturar. Revisá el motivo y volvé a facturarlas.`;
          break;
        }
      } catch (e) {
        if (emisiones.length === 0) throw e;
        const resto = ids.length - i;
        error = `Venta N° ${id}: ${e.message}. ${resto === 1 ? "Quedó 1 venta" : `Quedaron ${resto} ventas`} sin facturar.`;
        break;
      }
    }
    res.json(error ? { emisiones, error } : { emisiones });
  });

  router.post("/api/facturas/prueba", exigir, async (req, res) => {
    const body = cuerpo(req);
    const c = leerClase(body.clase);
    if (!c) throw new ErrorHttp(400, "La factura de prueba tiene que ser A o B");
    let cliente = null;
    if (c === "A") {
      if (!objetoPlano(body.cliente))
        throw new ErrorHttp(400, "Para la Factura A de prueba ingresá el CUIT del cliente");
      const cuit = String(body.cliente.doc_nro ?? body.cliente.cuit ?? "").replace(/\D/g, "");
      if (!cuitValido(cuit))
        throw new ErrorHttp(
          400,
          "El CUIT del cliente de prueba no es válido: revisá los 11 números",
        );
      cliente = { cuit, nombre: body.cliente.nombre ?? null };
      if (body.cliente.condicion_iva_id != null)
        cliente.condicion_iva_id = body.cliente.condicion_iva_id;
    }
    const e = await prepararYEmitir(
      "_facturacion_preparar_prueba",
      { p_clase: c, p_cliente: cliente },
      req.usuario.id,
    );
    res.json({ emision: mapear.emision(e) });
  });

  router.post("/api/notas-credito", exigir, async (req, res) => {
    const { venta_id: ventaId } = cuerpo(req);
    const id = idEntero(ventaId, "Elegí la venta anulada");
    const e = await prepararYEmitir("_facturacion_preparar_nc", { p_venta_id: id }, req.usuario.id);
    res.json({ emision: mapear.emision(e) });
  });

  router.post("/api/emisiones/:id/reintentar", exigir, async (req, res) => {
    const id = idEntero(req.params.id, "La emisión no existe");
    const usuarioId = req.usuario.id;
    const e = await rpc("_facturacion_emision", { p_id: id });
    let final;
    if (e.estado === "autorizada") {
      final = e;
    } else if (e.estado === "cancelada") {
      throw new ErrorHttp(
        409,
        `La emisión N° ${id} está cancelada: prepará la factura de nuevo desde Ventas`,
      );
    } else if (e.estado === "rechazada") {
      // ARCA no usó el número: se prepara de nuevo con los mismos datos y se manda.
      if (e.tipo === "nota_credito") {
        final = await prepararYEmitir(
          "_facturacion_preparar_nc",
          { p_venta_id: Number(e.venta_ids[0]) },
          usuarioId,
        );
      } else if (e.prueba) {
        const cliente =
          e.clase === "A"
            ? {
                cuit: String(e.doc_nro).padStart(11, "0"),
                nombre: e.receptor_nombre,
                condicion_iva_id: e.condicion_iva_id,
              }
            : null;
        final = await prepararYEmitir(
          "_facturacion_preparar_prueba",
          { p_clase: e.clase, p_cliente: cliente },
          usuarioId,
        );
      } else {
        final = await prepararYEmitir(
          "_facturacion_preparar",
          {
            p_venta_ids: e.venta_ids.map(Number),
            p_cliente_id: e.cliente_id ?? null,
            p_clase: e.clase,
          },
          usuarioId,
        );
      }
    } else {
      final = await emisor.emitir(id, usuarioId);
    }
    res.json({ emision: mapear.emision(final) });
  });

  router.get("/api/emisiones", exigir, async (req, res) => {
    const estado = req.query.estado ? String(req.query.estado) : null;
    if (estado && !ESTADOS_EMISION.includes(estado))
      throw new ErrorHttp(400, "Estado de emisión desconocido");
    const lim = limite(req.query.limite);
    const filas =
      (await rpc("_facturacion_emisiones", {
        p_estado: estado,
        p_cursor: idOpcional(req.query.cursor, "El cursor no es válido"),
        p_limite: lim,
      })) ?? [];
    res.json({ emisiones: filas.map(mapear.emision), siguiente: mapear.siguiente(filas, lim) });
  });

  router.get("/api/emisiones/:id", exigir, async (req, res) => {
    const id = idEntero(req.params.id, "La emisión no existe");
    const e = await rpc("_facturacion_emision", { p_id: id });
    res.json(mapear.emisionDetalle(e, await imagenQr(e.qr_url)));
  });
}
