// De las filas/JSON de las RPC _facturacion_* al contrato de la API (Facturacion/README.md §API).
// Solo cambia nombres y forma: ningún importe se calcula acá (los calcula la BD).
import { explicar } from "./arca/errores.js";

/** Nombres de la tabla de ARCA (CondicionIVAReceptorId), iguales a _facturacion_condicion_nombre. */
export const CONDICIONES_IVA = {
  1: "IVA Responsable Inscripto",
  4: "IVA Sujeto Exento",
  5: "Consumidor Final",
  6: "Responsable Monotributo",
  13: "Monotributista Social",
  15: "IVA No Alcanzado",
  16: "Monotributo Trabajador Independiente Promovido",
};

const CLASE_POR_TIPO = { 1: "A", 3: "A", 6: "B", 8: "B" };

function numero(valor) {
  return valor == null ? null : Number(valor);
}

function comprobanteDeVenta(v, prefijo) {
  if (!v[`${prefijo}_cae`]) return null;
  const tipo = numero(v[`${prefijo}_tipo`]);
  return {
    tipo,
    clase: v[`${prefijo}_clase`] ?? CLASE_POR_TIPO[tipo] ?? null,
    pto_vta: numero(v[`${prefijo}_pto_vta`]),
    numero: numero(v[`${prefijo}_numero`]),
    numero_formateado: v[`${prefijo}_numero_texto`] ?? null,
    cae: v[`${prefijo}_cae`],
    cae_vto: v[`${prefijo}_cae_vto`],
    fecha: v[`${prefijo}_fecha`],
    neto: numero(v[`${prefijo}_neto`]),
    iva: numero(v[`${prefijo}_iva`]),
    emision_id: numero(v[`${prefijo}_emision_id`]),
  };
}

export function venta(v) {
  return {
    id: numero(v.id),
    fecha: v.fecha,
    creado_en: v.creado_en,
    precio: numero(v.precio),
    servicio_nombre: v.servicio_nombre,
    patente: v.patente,
    vendedor_id: v.usuario_id,
    vendedor_nombre: v.vendedor,
    caja_nombre: v.caja_nombre,
    medio: v.medio,
    anulada: Boolean(v.anulada),
    anulada_en: v.anulada_en ?? null,
    anulada_motivo: v.anulada_motivo ?? null,
    factura: comprobanteDeVenta(v, "factura"),
    nc: comprobanteDeVenta(v, "nc"),
    emision_en_curso: v.emision_en_curso_id
      ? { id: numero(v.emision_en_curso_id), estado: v.emision_en_curso_estado }
      : null,
    // Transferencia de una empresa (migración 72): razón social y CUIT de la empresa que eligió o
    // creó el cajero, y el cliente de facturación con ese CUIT si ya existe (cliente_id).
    cliente_transferencia: v.cliente_transferencia ?? null,
    empresa: v.empresa_id
      ? {
          id: numero(v.empresa_id),
          razon_social: v.empresa_razon_social,
          cuit: v.empresa_cuit,
          cliente_id: numero(v.empresa_cliente_id),
        }
      : null,
    // La factura A del administrador donde está la venta (migración 73): la crea sola la base al
    // autorizarse la factura de una empresa, y ahí el administrador marca el depósito.
    factura_a: v.factura_a_id
      ? {
          id: numero(v.factura_a_id),
          numero: v.factura_a_numero ?? null,
          depositada: Boolean(v.factura_a_depositada),
        }
      : null,
  };
}

/** Factura A de una empresa, del jsonb `facturas` de _facturacion_empresas (migración 73). */
function facturaDeEmpresa(f) {
  return {
    id: numero(f.id),
    numero: f.numero ?? null,
    fecha: f.fecha,
    total: numero(f.total),
    pendiente: numero(f.pendiente),
    cantidad_ventas: numero(f.cantidad_ventas),
    estado: f.estado,
    depositada_en: f.depositada_en ?? null,
    emitida_en_arca: f.emision_id != null,
    homologacion: f.emision_ambiente === "homologacion",
  };
}

/** Empresa con su estado de facturación y cobro (_facturacion_empresas, migración 73). */
export function empresa(e) {
  return {
    id: numero(e.id),
    razon_social: e.razon_social,
    cuit: e.cuit,
    activa: Boolean(e.activa),
    cliente_id: numero(e.cliente_id),
    sin_facturar: {
      cantidad: numero(e.sin_facturar_cantidad),
      total: numero(e.sin_facturar_total),
    },
    pendientes: { cantidad: numero(e.pendientes_cantidad), total: numero(e.pendientes_total) },
    facturas_cantidad: numero(e.facturas_cantidad),
    ultima_venta: e.ultima_venta ?? null,
    facturas: Array.isArray(e.facturas) ? e.facturas.map(facturaDeEmpresa) : null,
  };
}

/**
 * Emision del contrato desde el EmisionJSON de _facturacion_emision o una fila de _facturacion_emisiones
 * (la fila no trae errores, observaciones, ítems ni emisor).
 */
export function emision(e) {
  const errores = Array.isArray(e.errores) ? e.errores : [];
  const observaciones = Array.isArray(e.observaciones) ? e.observaciones : [];
  const conProblema = e.estado !== "autorizada" && (errores.length > 0 || e.mensaje);
  const condicion = numero(e.condicion_iva_id);
  return {
    id: numero(e.id),
    tipo: e.tipo,
    clase: e.clase ?? CLASE_POR_TIPO[e.cbte_tipo] ?? null,
    cbte_tipo: numero(e.cbte_tipo),
    estado: e.estado,
    ambiente: e.ambiente,
    cuit_emisor: e.cuit_emisor,
    pto_vta: numero(e.pto_vta),
    numero: numero(e.numero),
    numero_formateado: e.numero == null ? null : (e.numero_texto ?? null),
    fecha: e.fecha ?? null,
    total: numero(e.total),
    neto: numero(e.neto),
    iva: numero(e.iva),
    cae: e.cae ?? null,
    cae_vto: e.cae_vto ?? null,
    receptor: {
      doc_tipo: numero(e.doc_tipo),
      doc_nro: numero(e.doc_nro),
      nombre: e.receptor_nombre ?? null,
      condicion_iva_id: condicion,
      condicion_iva: e.condicion_iva ?? CONDICIONES_IVA[condicion] ?? null,
      domicilio: e.receptor_domicilio ?? null,
    },
    cliente_id: numero(e.cliente_id),
    venta_ids: (e.venta_ids ?? []).map(Number),
    asociada_id: numero(e.asociada_id ?? e.asociada?.id),
    prueba: Boolean(e.prueba),
    mensaje: e.mensaje ?? null,
    errores,
    observaciones,
    explicacion: conProblema ? explicar({ errores, observaciones, mensaje: e.mensaje }) : null,
    intentos: numero(e.intentos),
    usuario_nombre: e.usuario_nombre ?? null,
    creado_en: e.creado_en ?? null,
    actualizado_en: e.actualizado_en ?? null,
  };
}

/** Emision completa para el ticket: + ítems, emisor, asociada, fechas de servicio y QR. */
export function emisionDetalle(e, qrImagen = null) {
  return {
    ...emision(e),
    fecha_serv_desde: e.fecha_serv_desde ?? null,
    fecha_serv_hasta: e.fecha_serv_hasta ?? null,
    fecha_vto_pago: e.fecha_vto_pago ?? null,
    emisor: e.emisor
      ? {
          razon_social: e.emisor.razon_social,
          cuit: e.emisor.cuit,
          domicilio: e.emisor.domicilio,
          iibb: e.emisor.iibb,
          inicio_actividades: e.emisor.inicio_actividades,
          condicion_iva: e.emisor.condicion_iva,
        }
      : null,
    items: (e.items ?? []).map((i) => ({
      venta_id: numero(i.venta_id),
      servicio_nombre: i.servicio,
      patente: i.patente,
      fecha: i.fecha,
      precio: numero(i.precio),
    })),
    asociada: e.asociada
      ? {
          id: numero(e.asociada.id),
          cbte_tipo: numero(e.asociada.cbte_tipo),
          clase: CLASE_POR_TIPO[e.asociada.cbte_tipo] ?? null,
          pto_vta: numero(e.asociada.pto_vta),
          numero: numero(e.asociada.numero),
          numero_formateado: e.asociada.numero_texto ?? null,
          fecha: e.asociada.fecha,
          cuit: e.asociada.cuit,
        }
      : null,
    qr_url: e.qr_url ?? null,
    qr_imagen: qrImagen,
  };
}

export function cliente(c) {
  const condicion = numero(c.condicion_iva_id);
  return {
    id: numero(c.id),
    nombre: c.nombre,
    doc_tipo: numero(c.doc_tipo),
    doc_nro: numero(c.doc_nro),
    condicion_iva_id: condicion,
    condicion_iva: CONDICIONES_IVA[condicion] ?? null,
    domicilio: c.domicilio ?? null,
    email: c.email ?? null,
    activo: c.activo !== false,
    creado_en: c.creado_en ?? null,
    actualizado_en: c.actualizado_en ?? null,
  };
}

const CAMPOS_CONFIG = [
  "cuit",
  "razon_social",
  "domicilio",
  "iibb",
  "inicio_actividades",
  "condicion_iva",
  "punto_venta",
  "ambiente",
  "papel_mm",
  "logo",
  "impresora_modo",
  "agente_url",
  "impresora_nombre",
  "tope_identificacion",
  "actualizado_en",
  "actualizado_por_nombre",
  "completa",
  "faltan",
];

export function configuracion(c) {
  const salida = {};
  for (const campo of CAMPOS_CONFIG) salida[campo] = c?.[campo] ?? null;
  salida.punto_venta = numero(salida.punto_venta);
  salida.papel_mm = numero(salida.papel_mm);
  salida.tope_identificacion = numero(salida.tope_identificacion);
  salida.faltan = Array.isArray(salida.faltan) ? salida.faltan : [];
  salida.completa = Boolean(salida.completa);
  return salida;
}

/** Siguiente cursor: el último id si la página vino llena. */
export function siguiente(filas, limite) {
  return filas.length === limite && filas.length > 0 ? Number(filas[filas.length - 1].id) : null;
}
