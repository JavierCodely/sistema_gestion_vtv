import { formatearCuit } from "@/compartido/lib/cuit";
import type { EmpresaEncontrada } from "@/modulos/empresas/api/empresas";
import { CLIENTES_TRANSFERENCIA, type ClienteDeTransferencia, type Venta } from "../api/consultas";

/** Lo elegido en la ventana de transferencia: el cliente y, si es una empresa, sus datos. */
export interface EleccionTransferencia {
  cliente: ClienteDeTransferencia;
  empresa: EmpresaEncontrada | null;
}

/** "Pendiente de cobro" / "Pagado (ya depositó)", como lo muestran la ventana y la confirmación. */
export function textoPago(pagada: boolean): string {
  return pagada ? "Pagado (ya depositó)" : "Pendiente de cobro";
}

/**
 * Medio de una venta por transferencia en la confirmación y en "Última venta":
 * "Transferencia · Consumidor final" o "Transferencia · Empresa SA (CUIT 30-…) · Pendiente de cobro".
 */
export function textoMedioTransferencia(eleccion: EleccionTransferencia): string {
  const { cliente, empresa } = eleccion;
  if (cliente.cliente === "consumidor_final") return "Transferencia · Consumidor final";
  const nombre = empresa
    ? `${empresa.razon_social} (CUIT ${formatearCuit(empresa.cuit)})`
    : CLIENTES_TRANSFERENCIA.empresa;
  return `Transferencia · ${nombre} · ${cliente.pagada ? "Pagado" : "Pendiente de cobro"}`;
}

/**
 * Detalle de una venta por transferencia en las listas: el cliente ("Consumidor final" o "Empresa"),
 * la empresa (`empresaId`, null en consumidor final: la razón social la busca `NombreEmpresa`, y
 * "Empresa" queda si no se puede mostrar) y si está pendiente de cobro (`cobrada_en` NULL y sin
 * anular: una anulada ya no se cobra, aunque nunca se haya depositado). null si la venta no es por
 * transferencia.
 */
export function detalleTransferencia(
  venta: Pick<
    Venta,
    "medio_pago" | "cliente_transferencia" | "cobrada_en" | "empresa_id" | "anulada"
  >,
): { cliente: string; empresaId: number | null; pendiente: boolean } | null {
  if (venta.medio_pago !== "transferencia" || venta.cliente_transferencia === null) return null;
  const empresaId = venta.cliente_transferencia === "empresa" ? venta.empresa_id : null;
  return {
    cliente: CLIENTES_TRANSFERENCIA[venta.cliente_transferencia],
    empresaId,
    pendiente: venta.cobrada_en === null && !venta.anulada,
  };
}
