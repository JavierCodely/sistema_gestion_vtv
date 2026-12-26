import { useState } from "react";
import { Link, useNavigate } from "react-router";
import { Cargando } from "@/compartido/componentes/Cargando";
import { SelectorRango } from "@/compartido/componentes/SelectorRango";
import { mensajeDeError } from "@/compartido/lib/errores";
import {
  formatearDia,
  formatearFechaHora,
  formatearMoneda,
  formatearNumero,
} from "@/compartido/lib/formato";
import { mesActual, revisarRango, type RangoFechas } from "@/compartido/lib/rango-fechas";
import { Alert, AlertDescription } from "@/compartido/ui/alert";
import { Badge } from "@/compartido/ui/badge";
import { Button } from "@/compartido/ui/button";
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/compartido/ui/table";
import { useResumenTurnos, useTurnos } from "../api/consultas";
import { TotalesVentas } from "./TotalesVentas";
import { DiferenciaCierre } from "@/compartido/componentes/DiferenciaCierre";

/** Totales de los turnos abiertos en el rango: los suma la BD (`resumen_turnos`). */
function ResumenDelRango({ rango }: { rango: RangoFechas }) {
  const resumen = useResumenTurnos(rango);
  if (resumen.isPending) return <Cargando texto="Calculando totales…" />;
  if (resumen.isError) {
    return (
      <Alert variant="destructive">
        <AlertDescription>{mensajeDeError(resumen.error)}</AlertDescription>
      </Alert>
    );
  }
  const r = resumen.data;
  if (!r) return null;
  const periodo =
    rango.desde === rango.hasta
      ? `del ${formatearDia(rango.desde)}`
      : `del ${formatearDia(rango.desde)} al ${formatearDia(rango.hasta)}`;
  return (
    <TotalesVentas
      titulo={`Totales de los turnos abiertos ${periodo}: ${formatearNumero(r.cantidad_turnos)} turnos (${formatearNumero(r.turnos_abiertos)} abiertos), ${formatearNumero(r.ventas_cantidad)} ventas, sin anuladas`}
      valores={r}
      prefijoTestId="rango"
    />
  );
}

/**
 * Toda la fila lleva al detalle del turno (clic en cualquier parte). El nombre de la caja y "Ver" son
 * enlaces de verdad, para el teclado y los lectores de pantalla; un clic sobre ellos navega una vez.
 */
function TablaTurnos({ rango }: { rango: RangoFechas }) {
  const turnos = useTurnos(rango);
  const navegar = useNavigate();
  return (
    <>
      {turnos.isPending ? (
        <Cargando texto="Cargando turnos…" />
      ) : turnos.isError ? (
        <Alert variant="destructive">
          <AlertDescription>{mensajeDeError(turnos.error)}</AlertDescription>
        </Alert>
      ) : turnos.data.pages.flat().length === 0 ? (
        <p className="rounded-md border p-6 text-center text-muted-foreground">
          No se abrió ningún turno en esas fechas.
        </p>
      ) : (
        <div className="flex flex-col gap-2">
          <div className="md:overflow-x-auto md:rounded-md md:border">
            <Table apilada="grilla">
              <TableHeader>
                <TableRow>
                  <TableHead>Caja</TableHead>
                  <TableHead>Apertura</TableHead>
                  <TableHead>Cierre</TableHead>
                  <TableHead className="text-right">Efectivo en caja</TableHead>
                  <TableHead className="text-right">QR/Móvil</TableHead>
                  <TableHead className="text-right">Transferencia</TableHead>
                  <TableHead className="text-right">Gastos</TableHead>
                  <TableHead className="text-right">Conteo</TableHead>
                  <TableHead className="text-right">Detalle</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {turnos.data.pages.flat().map((t) => (
                  <TableRow
                    key={t.id}
                    data-testid={`turno-${String(t.id)}`}
                    className="cursor-pointer hover:bg-muted/60"
                    onClick={(e) => {
                      // Los enlaces de la fila ya navegan solos.
                      if ((e.target as HTMLElement).closest("a, button")) return;
                      void navegar(`turnos/${String(t.id)}`);
                    }}
                  >
                    <TableCell
                      data-label="Caja"
                      className="font-medium max-md:col-span-2 max-md:text-base"
                    >
                      <Link
                        to={`turnos/${String(t.id)}`}
                        className="underline-offset-4 hover:underline focus-visible:underline"
                      >
                        {t.caja_nombre}
                      </Link>
                      {t.socio_nombre && (
                        <span className="block text-xs font-normal text-muted-foreground">
                          {t.socio_nombre}
                        </span>
                      )}
                    </TableCell>
                    <TableCell data-label="Apertura" className="whitespace-nowrap">
                      {formatearFechaHora(t.abierto_en)}
                    </TableCell>
                    <TableCell
                      data-label="Cierre"
                      className="whitespace-nowrap"
                      data-testid={`cierre-${String(t.id)}`}
                    >
                      {t.abierto || !t.cerrado_en ? (
                        <Badge>Abierto</Badge>
                      ) : (
                        formatearFechaHora(t.cerrado_en)
                      )}
                    </TableCell>
                    <TableCell
                      data-label="Efectivo en caja"
                      className="text-right font-medium tabular-nums max-md:text-base"
                    >
                      {t.efectivo_en_caja === null ? "—" : formatearMoneda(t.efectivo_en_caja)}
                    </TableCell>
                    <TableCell data-label="QR/Móvil" className="text-right tabular-nums">
                      {formatearMoneda(t.ventas_qr)}
                    </TableCell>
                    <TableCell data-label="Transferencia" className="text-right tabular-nums">
                      <div>{formatearMoneda(t.ventas_transferencia)}</div>
                      {(t.ventas_transferencia_pendiente ?? 0) > 0 && (
                        <div className="text-xs text-amber-700 dark:text-amber-400">
                          Pendiente de cobro {formatearMoneda(t.ventas_transferencia_pendiente)}
                        </div>
                      )}
                    </TableCell>
                    <TableCell data-label="Gastos" className="text-right tabular-nums">
                      {formatearMoneda(t.gastos_total)}
                    </TableCell>
                    <TableCell data-label="Conteo" className="text-right tabular-nums">
                      <DiferenciaCierre
                        abierto={t.abierto}
                        contado={t.efectivo_contado}
                        diferencia={t.diferencia_cierre}
                        testId={`conteo-${String(t.id)}`}
                      />
                      {!t.abierto && t.qr_contado !== null && (
                        <div className="text-xs">
                          <span className="text-muted-foreground">QR: </span>
                          <DiferenciaCierre
                            abierto={false}
                            contado={t.qr_contado}
                            diferencia={t.diferencia_qr}
                            testId={`conteo-qr-${String(t.id)}`}
                          />
                        </div>
                      )}
                    </TableCell>
                    <TableCell data-acciones="" className="text-right">
                      <Button asChild variant="ghost" size="sm">
                        <Link
                          to={`turnos/${String(t.id)}`}
                          aria-label={`Ver turno de ${t.caja_nombre} del ${formatearFechaHora(t.abierto_en)}`}
                        >
                          Ver
                        </Link>
                      </Button>
                    </TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          </div>
          {turnos.hasNextPage && (
            <Button
              variant="outline"
              className="self-center"
              disabled={turnos.isFetchingNextPage}
              onClick={() => void turnos.fetchNextPage()}
            >
              {turnos.isFetchingNextPage ? "Cargando…" : "Ver más turnos"}
            </Button>
          )}
        </div>
      )}
    </>
  );
}

/**
 * Historial de turnos filtrado por fecha de apertura (día de negocio, hora AR; por defecto el mes
 * actual), con los totales del período y la lista con los totales de cada turno.
 */
export function HistorialTurnos() {
  const [valorRango, setValorRango] = useState(() => mesActual());
  const { rango, error } = revisarRango(valorRango);

  return (
    <section aria-labelledby="titulo-historial" className="flex flex-col gap-4">
      <div className="flex flex-wrap items-end justify-between gap-3">
        <div>
          <h2 id="titulo-historial" className="text-lg font-semibold">
            Historial de turnos
          </h2>
          <p className="text-sm text-muted-foreground">
            Filtrá por fecha de apertura del turno. Tocá una caja para ver su detalle.
          </p>
        </div>
        <SelectorRango id="turnos-apertura" valor={valorRango} onCambiar={setValorRango} />
      </div>
      {error ? (
        <p role="alert" className="text-sm text-destructive">
          {error}
        </p>
      ) : !rango ? (
        <p className="text-sm text-muted-foreground">Elegí las dos fechas del período.</p>
      ) : (
        <>
          <ResumenDelRango rango={rango} />
          <TablaTurnos rango={rango} />
        </>
      )}
    </section>
  );
}
