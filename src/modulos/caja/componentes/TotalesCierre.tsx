import { Cargando } from "@/compartido/componentes/Cargando";
import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearMoneda, formatearNumero } from "@/compartido/lib/formato";
import { Alert, AlertDescription } from "@/compartido/ui/alert";
import type { TotalesParaCierre } from "../api/consultas";

type Fila = [etiqueta: string, testId: string, valor: number | null];

/**
 * Totales en vivo del turno que se va a cerrar (solo admin, de `v_turnos`): con qué se inició la caja,
 * lo vendido por medio (efectivo, QR/Móvil y transferencia bancaria, con lo pendiente de cobro de las
 * empresas aparte: ya está incluido en la transferencia), los gastos en efectivo y, destacado, el
 * efectivo que el sistema espera en el cajón. Ningún número se calcula acá.
 */
export function TotalesCierre({
  totales,
  cargando,
  error,
}: {
  totales: TotalesParaCierre | null | undefined;
  cargando: boolean;
  error: unknown;
}) {
  if (cargando) return <Cargando texto="Cargando los totales del turno…" />;
  if (error) {
    return (
      <Alert variant="destructive">
        <AlertDescription>{mensajeDeError(error)}</AlertDescription>
      </Alert>
    );
  }
  if (!totales) return null;

  const filas: Fila[] = [
    ["Efectivo inicial", "cierre-efectivo-inicial", totales.efectivo_inicial],
    ["Ventas en efectivo", "cierre-ventas-efectivo", totales.ventas_efectivo],
    ["Gastos en efectivo", "cierre-gastos-efectivo", totales.gastos_efectivo],
    ["Ventas por QR/Móvil", "cierre-ventas-qr", totales.ventas_qr],
    ["Ventas por transferencia", "cierre-ventas-transferencia", totales.ventas_transferencia],
    [
      "Transferencias pendientes de cobro",
      "cierre-transferencia-pendiente",
      totales.ventas_transferencia_pendiente,
    ],
  ];

  return (
    <section
      aria-label={`Totales de ${totales.caja_nombre}`}
      className="flex flex-col gap-3 rounded-lg border p-4"
    >
      <div className="flex flex-wrap items-baseline justify-between gap-2">
        <h3 className="text-lg font-semibold">Totales de {totales.caja_nombre}</h3>
        <p className="text-sm text-muted-foreground" data-testid="cierre-ventas-total">
          {formatearNumero(totales.ventas_cantidad ?? 0)}{" "}
          {totales.ventas_cantidad === 1 ? "venta" : "ventas"} ·{" "}
          {formatearMoneda(totales.ventas_total)} vendido
        </p>
      </div>
      <dl className="grid grid-cols-2 gap-x-6 gap-y-3 sm:grid-cols-3">
        {filas.map(([etiqueta, testId, valor]) => (
          <div key={testId}>
            <dt className="text-sm text-muted-foreground">{etiqueta}</dt>
            <dd className="text-lg font-semibold tabular-nums md:text-xl" data-testid={testId}>
              {valor === null ? "—" : formatearMoneda(valor)}
            </dd>
          </div>
        ))}
      </dl>
      <div className="rounded-md bg-muted p-3">
        <p className="text-base text-muted-foreground">Efectivo que debería haber en la caja</p>
        <p
          className="text-4xl font-bold tabular-nums md:text-5xl"
          data-testid="cierre-efectivo-esperado"
        >
          {formatearMoneda(totales.efectivo_en_caja)}
        </p>
        <p className="text-xs text-muted-foreground">
          Efectivo inicial + ventas en efectivo − gastos en efectivo. Se actualiza solo si se sigue
          vendiendo.
        </p>
      </div>
    </section>
  );
}
