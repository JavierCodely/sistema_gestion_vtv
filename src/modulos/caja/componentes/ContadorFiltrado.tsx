import { formatearNumero } from "@/compartido/lib/formato";
import { cn } from "@/compartido/lib/utils";

const PALABRAS = {
  venta: { una: "venta", varias: "ventas", anulada: "anulada", anuladas: "anuladas" },
  gasto: { una: "gasto", varias: "gastos", anulada: "anulado", anuladas: "anulados" },
} as const;

/**
 * Cuántas filas quedan con los filtros puestos ("Con estos filtros: 5 ventas de 23 · 1 anulada").
 * Solo cuenta filas de la lista que ya se ve, sin montos (el cajero no ve totales). Se anuncia a los
 * lectores de pantalla al cambiar (`role="status"`). Sin filtros no se muestra.
 */
export function ContadorFiltrado({
  tipo,
  filtradas,
  total,
  hayFiltros,
  grande = false,
  testId,
}: {
  tipo: keyof typeof PALABRAS;
  filtradas: readonly { anulada: boolean | null }[];
  total: number;
  hayFiltros: boolean;
  grande?: boolean;
  testId?: string;
}) {
  if (!hayFiltros) return null;
  const p = PALABRAS[tipo];
  const cantidad = filtradas.length;
  const anuladas = filtradas.filter((f) => f.anulada === true).length;
  return (
    <p
      role="status"
      data-testid={testId ?? `contador-${p.varias}`}
      className={cn(
        "w-fit rounded-md border bg-muted/50 px-3 py-1.5",
        grande ? "text-lg" : "text-sm",
      )}
    >
      Con estos filtros:{" "}
      <span className="font-semibold tabular-nums">
        {formatearNumero(cantidad)} {cantidad === 1 ? p.una : p.varias}
      </span>{" "}
      de {formatearNumero(total)}
      {anuladas > 0 && (
        <span className="text-muted-foreground">
          {" "}
          · {formatearNumero(anuladas)} {anuladas === 1 ? p.anulada : p.anuladas}
        </span>
      )}
    </p>
  );
}
