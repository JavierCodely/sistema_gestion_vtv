import type { Venta } from "../api/consultas";

/** Clase de la factura según el código de ARCA (1 = Factura A, 6 = Factura B). */
const CLASE_POR_TIPO: Partial<Record<number, string>> = { 1: "A", 6: "B" };

/** Lo que la lista de ventas muestra de la factura de una venta (la emite la app `Facturacion/`). */
export interface EstadoFactura {
  /** "Factura B 00003-00000012". */
  numero: string;
  /** Nota de crédito de una venta anulada: pendiente (sin `nc_cae`) o emitida. */
  notaCredito: "pendiente" | "emitida" | null;
  /**
   * La facturación está en homologación (`facturacion_en_homologacion`, migración 62): la factura es
   * de prueba, sin validez fiscal.
   */
  homologacion: boolean;
}

/** Texto para la factura en avisos: "Factura B 00003-00000012" o "… (de prueba, homologación)". */
export function textoFactura(factura: EstadoFactura): string {
  return factura.homologacion ? `${factura.numero} (de prueba, homologación)` : factura.numero;
}

/** Número de comprobante con el punto de venta en 5 dígitos y el número en 8: "00003-00000012". */
export function numeroComprobante(puntoVenta: number, numero: number): string {
  return `${String(puntoVenta).padStart(5, "0")}-${String(numero).padStart(8, "0")}`;
}

/**
 * Estado de la factura de una venta, o `null` si no está facturada. Solo se muestra: la factura y la
 * nota de crédito las emite la app `Facturacion/` (migración 60). Una venta anulada con factura y sin
 * `nc_cae` tiene la nota de crédito pendiente. `enHomologacion`: la facturación está en homologación
 * (solo marca la factura como de prueba; sin factura sigue siendo `null`).
 */
export function estadoFactura(
  venta: Pick<Venta, "anulada" | "factura_tipo" | "factura_pto_vta" | "factura_numero" | "nc_cae">,
  enHomologacion = false,
): EstadoFactura | null {
  const { factura_tipo: tipo, factura_pto_vta: puntoVenta, factura_numero: numero } = venta;
  if (tipo === null || puntoVenta === null || numero === null) return null;
  const clase = CLASE_POR_TIPO[tipo];
  const nombre = clase === undefined ? "Factura" : `Factura ${clase}`;
  return {
    numero: `${nombre} ${numeroComprobante(puntoVenta, numero)}`,
    notaCredito: venta.nc_cae !== null ? "emitida" : venta.anulada ? "pendiente" : null,
    homologacion: enHomologacion,
  };
}
