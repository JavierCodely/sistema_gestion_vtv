import { formatearMoneda } from "@/compartido/lib/formato";
import { Card, CardContent, CardHeader, CardTitle } from "@/compartido/ui/card";

/** Totales ya calculados por la BD (`v_turnos` o `resumen_turnos`): acá solo se muestran. */
export interface ValoresTotales {
  ventas_efectivo: number | null;
  /** QR/Móvil (el "Transferencia" de antes de la migración 64). */
  ventas_qr: number | null;
  /** Transferencia bancaria cobrada (migración 67: sin lo pendiente). */
  ventas_transferencia: number | null;
  /** Transferencias de empresas que todavía no depositaron (aparte; no están en el neto). */
  ventas_transferencia_pendiente: number | null;
  ventas_total: number | null;
  gastos_total: number | null;
  neto: number | null;
}

/**
 * Tarjeta de totales por medio de pago (efectivo, QR/Móvil, transferencia cobrada y, aparte, lo
 * pendiente de cobro), gastos y neto. La BD ya los separa (migración 67): "Transferencia" no incluye
 * lo pendiente y el neto tampoco; "Total ventas" sí (es lo vendido). Acá no se resta nada. `prefijoTestId` arma los `data-testid`
 * (`<prefijo>-Efectivo`, …) para distinguir varias tarjetas en la misma pantalla.
 * `efectivoEnCaja` (turno abierto): el efectivo del cajón en vivo (`v_turnos.efectivo_en_caja`),
 * destacado al final (`<prefijo>-efectivo-en-caja`). `efectivoInicial`: con cuánto se inició la caja
 * (`<prefijo>-efectivo-inicial`), justo antes.
 */
export function TotalesVentas({
  titulo,
  valores,
  prefijoTestId = "total",
  efectivoInicial,
  efectivoEnCaja,
}: {
  titulo: string;
  valores: ValoresTotales;
  prefijoTestId?: string;
  efectivoInicial?: number | null;
  efectivoEnCaja?: number | null;
}) {
  const conCajon = efectivoEnCaja !== undefined && efectivoEnCaja !== null;
  const filas: [string, number | null][] = [
    ["Efectivo", valores.ventas_efectivo],
    ["QR/Móvil", valores.ventas_qr],
    ["Transferencia", valores.ventas_transferencia],
    ["Pendiente de cobro", valores.ventas_transferencia_pendiente],
    ["Total ventas", valores.ventas_total],
    ["Gastos", valores.gastos_total],
    ["Neto", valores.neto],
  ];
  return (
    <Card>
      <CardHeader>
        <CardTitle>
          <h2>{titulo}</h2>
        </CardTitle>
      </CardHeader>
      <CardContent>
        <dl
          className={`grid grid-cols-2 gap-x-6 gap-y-2 sm:grid-cols-3 ${conCajon ? "lg:grid-cols-9" : "lg:grid-cols-7"}`}
        >
          {filas.map(([etiqueta, valor]) => (
            <div key={etiqueta}>
              <dt className="text-xs text-muted-foreground">{etiqueta}</dt>
              <dd
                className={`font-medium tabular-nums ${claseValor(etiqueta, valor)}`}
                data-testid={`${prefijoTestId}-${etiqueta}`}
              >
                {formatearMoneda(valor)}
              </dd>
            </div>
          ))}
          {efectivoInicial !== undefined && efectivoInicial !== null && (
            <div>
              <dt className="text-xs text-muted-foreground">Efectivo inicial</dt>
              <dd
                className="font-medium tabular-nums"
                data-testid={`${prefijoTestId}-efectivo-inicial`}
              >
                {formatearMoneda(efectivoInicial)}
              </dd>
            </div>
          )}
          {conCajon && (
            <div className="rounded-md bg-primary/10 px-2 py-1">
              <dt className="text-xs font-medium text-primary">Efectivo en caja</dt>
              <dd
                className={`font-semibold tabular-nums ${efectivoEnCaja < 0 ? "text-destructive" : "text-primary"}`}
                data-testid={`${prefijoTestId}-efectivo-en-caja`}
              >
                {formatearMoneda(efectivoEnCaja)}
              </dd>
            </div>
          )}
        </dl>
        <p className="mt-3 text-xs text-muted-foreground">
          Lo pendiente de cobro (transferencias de empresas que todavía no depositaron) está en el
          total vendido, pero no en "Transferencia" ni en el neto.
        </p>
      </CardContent>
    </Card>
  );
}

function claseValor(etiqueta: string, valor: number | null): string {
  if ((valor ?? 0) < 0) return "text-destructive";
  if (etiqueta === "Pendiente de cobro" && (valor ?? 0) > 0) {
    return "text-amber-700 dark:text-amber-400";
  }
  return "";
}
