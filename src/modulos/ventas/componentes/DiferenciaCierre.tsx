import { formatearMoneda } from "@/compartido/lib/formato";
import { cn } from "@/compartido/lib/utils";

/**
 * Resultado del conteo del cajón al cerrar un turno (migración 57). `diferencia` = contado − esperado,
 * calculada por la BD: negativa = faltante, positiva = sobrante. Los turnos cerrados antes del conteo
 * obligatorio no tienen conteo (`contado` NULL): no se dice que cuadraron.
 */
export function DiferenciaCierre({
  abierto,
  contado,
  diferencia,
  className,
  testId,
}: {
  abierto: boolean | null;
  contado: number | null;
  diferencia: number | null;
  className?: string;
  testId?: string;
}) {
  if (abierto) return <span data-testid={testId}>—</span>;
  if (contado === null || diferencia === null) {
    return (
      <span className={cn("text-muted-foreground", className)} data-testid={testId}>
        Sin conteo
      </span>
    );
  }
  if (diferencia === 0) {
    return (
      <span className={className} data-testid={testId}>
        Cuadra
      </span>
    );
  }
  return diferencia < 0 ? (
    <span className={cn("font-medium text-destructive", className)} data-testid={testId}>
      Faltan {formatearMoneda(-diferencia)}
    </span>
  ) : (
    <span
      className={cn("font-medium text-amber-600 dark:text-amber-400", className)}
      data-testid={testId}
    >
      Sobran {formatearMoneda(diferencia)}
    </span>
  );
}
