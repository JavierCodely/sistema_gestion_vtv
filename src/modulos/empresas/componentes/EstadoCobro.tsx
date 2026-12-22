import { formatearFechaHora } from "@/compartido/lib/formato";
import { cn } from "@/compartido/lib/utils";
import { Badge } from "@/compartido/ui/badge";
import type { VentaDeEmpresa } from "../api/facturas";

/** Cobrada / Pendiente (con los días si ya pasaron 7) / Anulada. */
export function EstadoCobro({ venta }: { venta: VentaDeEmpresa }) {
  if (venta.anulada) return <Badge variant="destructive">Anulada</Badge>;
  if (venta.pendiente) {
    return (
      <Badge
        variant="outline"
        className={cn(
          "border-amber-500 text-amber-700 dark:text-amber-400",
          venta.vencida && "border-destructive text-destructive dark:text-destructive",
        )}
      >
        {venta.vencida ? `Pendiente · ${String(venta.dias_sin_cobrar ?? 0)} días` : "Pendiente"}
      </Badge>
    );
  }
  return (
    <Badge
      variant="secondary"
      title={venta.cobrada_en ? formatearFechaHora(venta.cobrada_en) : undefined}
    >
      Cobrada
    </Badge>
  );
}
