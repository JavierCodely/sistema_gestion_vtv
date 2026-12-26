import { useState } from "react";
import { Cargando } from "@/compartido/componentes/Cargando";
import { SelectorRango } from "@/compartido/componentes/SelectorRango";
import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearMoneda } from "@/compartido/lib/formato";
import { mesActual, revisarRango } from "@/compartido/lib/rango-fechas";
import { Alert, AlertDescription } from "@/compartido/ui/alert";
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/compartido/ui/table";
import { useResumenGastosSocios } from "@/modulos/fondos/api/consultas";

/**
 * Gastos sin anular de cada socio en el período (`resumen_gastos_socios`, migración 74): los del
 * turno de sus cajas, del cajón o por transferencia. El fondo general junta los del admin sin turno,
 * las compras de certificados y los de turnos anteriores a los socios. Los totales los suma la BD.
 */
export function GastosPorSocio() {
  const [valorRango, setValorRango] = useState(() => mesActual());
  const { rango, error } = revisarRango(valorRango);
  const resumen = useResumenGastosSocios(rango);

  return (
    <section aria-labelledby="titulo-gastos-socios" className="flex flex-col gap-3">
      <div className="flex flex-wrap items-end justify-between gap-3">
        <h2 id="titulo-gastos-socios" className="text-lg font-semibold">
          Gastos por socio
        </h2>
        <SelectorRango id="gastos-socios" valor={valorRango} onCambiar={setValorRango} />
      </div>
      {error ? (
        <p role="alert" className="text-sm text-destructive">
          {error}
        </p>
      ) : !rango ? (
        <p className="text-sm text-muted-foreground">Elegí las dos fechas del período.</p>
      ) : resumen.isPending ? (
        <Cargando texto="Cargando gastos por socio…" />
      ) : resumen.isError ? (
        <Alert variant="destructive">
          <AlertDescription>{mensajeDeError(resumen.error)}</AlertDescription>
        </Alert>
      ) : (
        <div className="md:overflow-x-auto md:rounded-md md:border">
          <Table apilada>
            <TableHeader>
              <TableRow>
                <TableHead>Fondo</TableHead>
                <TableHead className="text-right">Gastos</TableHead>
                <TableHead className="text-right">En efectivo</TableHead>
                <TableHead className="text-right">Por transferencia</TableHead>
                <TableHead className="text-right">Total</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {resumen.data.map((fila) => (
                <TableRow
                  key={fila.socio_id ?? "general"}
                  data-testid={`gastos-socio-${fila.socio_id === null ? "general" : String(fila.socio_id)}`}
                >
                  <TableCell data-label="Fondo" className="font-medium">
                    {fila.socio_nombre}
                  </TableCell>
                  <TableCell data-label="Gastos" className="text-right tabular-nums">
                    {fila.cantidad}
                  </TableCell>
                  <TableCell data-label="En efectivo" className="text-right tabular-nums">
                    {formatearMoneda(fila.total_efectivo)}
                  </TableCell>
                  <TableCell data-label="Por transferencia" className="text-right tabular-nums">
                    {formatearMoneda(fila.total_transferencia)}
                  </TableCell>
                  <TableCell data-label="Total" className="text-right font-semibold tabular-nums">
                    {formatearMoneda(fila.total)}
                  </TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        </div>
      )}
    </section>
  );
}
