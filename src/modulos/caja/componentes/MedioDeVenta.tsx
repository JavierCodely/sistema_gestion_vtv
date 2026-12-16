import { Badge } from "@/compartido/ui/badge";
import type { Venta } from "../api/consultas";
import { describirMedio } from "../lib/pagos";
import { detalleTransferencia } from "../lib/transferencia";
import { NombreEmpresa } from "./NombreEmpresa";

/**
 * Medio de pago de una venta en una lista: el medio, o "Mixto" con el detalle por medio debajo. Una
 * transferencia bancaria muestra quién pagó (consumidor final o la razón social de la empresa, con
 * `NombreEmpresa`) y "Pendiente" si la empresa todavía no depositó (nunca en una anulada).
 */
export function MedioDeVenta({
  venta,
}: {
  venta: Pick<
    Venta,
    "medio_pago" | "venta_pagos" | "cliente_transferencia" | "cobrada_en" | "empresa_id" | "anulada"
  >;
}) {
  const { etiqueta, detalle } = describirMedio(venta);
  const transferencia = detalleTransferencia(venta);
  return (
    <>
      <div>{etiqueta}</div>
      {detalle && <div className="text-xs whitespace-nowrap text-muted-foreground">{detalle}</div>}
      {transferencia && (
        <div className="flex flex-wrap items-center justify-end gap-1 md:justify-start">
          <span className="text-xs text-muted-foreground">
            {transferencia.empresaId === null ? (
              transferencia.cliente
            ) : (
              <NombreEmpresa empresaId={transferencia.empresaId} />
            )}
          </span>
          {transferencia.pendiente && (
            <Badge
              variant="outline"
              className="border-amber-500 text-amber-700 dark:text-amber-400"
              title="La empresa todavía no depositó: se cobra con el depósito de su factura A."
            >
              Pendiente
            </Badge>
          )}
        </div>
      )}
    </>
  );
}
