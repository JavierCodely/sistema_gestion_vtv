import { useState } from "react";
import { Cargando } from "@/compartido/componentes/Cargando";
import { TextoLargo, type DetalleTexto } from "@/compartido/componentes/TextoLargo";
import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearDia, formatearFechaHora, formatearMoneda } from "@/compartido/lib/formato";
import type { RangoFechas } from "@/compartido/lib/rango-fechas";
import { Alert, AlertDescription } from "@/compartido/ui/alert";
import { Badge } from "@/compartido/ui/badge";
import { cn } from "@/compartido/lib/utils";
import { Button } from "@/compartido/ui/button";
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/compartido/ui/table";
import { useLibroFondos, type MovimientoFondos } from "../api/consultas";
import { esReverso, NOMBRE_CUENTA, nombreOrigen, type Cuenta, type Fondo } from "../lib/fondos";
import { DialogoDetalleMovimiento } from "./DialogoDetalleMovimiento";
import { MontoConSigno } from "./MontoConSigno";

/** Datos del movimiento para la ventana del texto completo (descripción o nota largas). */
function detallesMovimiento(m: MovimientoFondos): DetalleTexto[] {
  return [
    { etiqueta: "Fecha", valor: formatearFechaHora(m.fecha) },
    {
      etiqueta: "Origen",
      valor: esReverso(m.origen)
        ? `${nombreOrigen(m.origen, m.clave)} (reverso)`
        : nombreOrigen(m.origen, m.clave),
    },
    { etiqueta: "Caja", valor: m.caja_nombre ?? "—" },
    { etiqueta: "Quién", valor: m.usuario_nombre ?? "—" },
    { etiqueta: "Monto", valor: <MontoConSigno monto={m.monto} /> },
  ];
}

/**
 * Libro de una cuenta en el rango elegido (`v_movimientos_fondos`), del más nuevo al más viejo, con
 * "Ver más". Ingresos en verde, egresos en rojo; los reversos de anulaciones y las ventas mixtas se
 * marcan. En efectivo muestra además el saldo del fondo (la caja de cambio en el general, el efectivo
 * del socio en el suyo) después de cada movimiento.
 * En Transferencia cada fila se abre (clic en cualquier parte o el botón "Ver") y muestra de qué es:
 * las ventas QR de un cierre, la factura A y las ventas de un depósito, o la venta.
 */
export function LibroCuenta({
  cuenta,
  fondo,
  rango,
}: {
  cuenta: Cuenta;
  /** `null` = el fondo general; si no, el socio (migración 74). */
  fondo: Fondo;
  rango: RangoFechas;
}) {
  const libro = useLibroFondos(cuenta, fondo, rango);
  const conSaldo = cuenta === "efectivo";
  const conDetalle = cuenta === "transferencia";
  const [abierto, setAbierto] = useState<MovimientoFondos | null>(null);
  const idTitulo = `titulo-libro-${cuenta}`;
  const periodo = `Del ${formatearDia(rango.desde)} al ${formatearDia(rango.hasta)}`;

  return (
    <section aria-labelledby={idTitulo} className="flex flex-col gap-3">
      <div>
        <h3 id={idTitulo} className="text-lg font-semibold">
          Movimientos de {NOMBRE_CUENTA[cuenta]}
        </h3>
        <p className="text-sm text-muted-foreground" data-testid={`periodo-libro-${cuenta}`}>
          {periodo}
        </p>
      </div>
      {libro.isPending ? (
        <Cargando texto="Cargando movimientos…" />
      ) : libro.isError ? (
        <Alert variant="destructive">
          <AlertDescription>{mensajeDeError(libro.error)}</AlertDescription>
        </Alert>
      ) : libro.data.pages.flat().length === 0 ? (
        <p className="rounded-md border p-6 text-center text-muted-foreground">
          No hay movimientos en este período.
        </p>
      ) : (
        <>
          <div className="md:overflow-x-auto md:rounded-md md:border">
            <Table apilada>
              <TableHeader>
                <TableRow>
                  <TableHead>Fecha</TableHead>
                  <TableHead>Origen</TableHead>
                  <TableHead>Descripción</TableHead>
                  <TableHead>Caja</TableHead>
                  <TableHead>Quién</TableHead>
                  <TableHead className="text-right">Monto</TableHead>
                  {conSaldo && <TableHead className="text-right">Saldo</TableHead>}
                  {conDetalle && <TableHead className="text-right">Detalle</TableHead>}
                </TableRow>
              </TableHeader>
              <TableBody>
                {libro.data.pages.flat().map((m) => (
                  <TableRow
                    key={m.clave}
                    data-testid={`movimiento-${m.clave}`}
                    className={cn(conDetalle && "cursor-pointer hover:bg-muted/60")}
                    onClick={
                      conDetalle
                        ? (e) => {
                            // Los botones de la fila (texto largo, "Ver") ya hacen lo suyo.
                            if ((e.target as HTMLElement).closest("a, button")) return;
                            setAbierto(m);
                          }
                        : undefined
                    }
                  >
                    <TableCell data-label="Fecha" className="whitespace-nowrap">
                      {formatearFechaHora(m.fecha)}
                    </TableCell>
                    <TableCell data-label="Origen">
                      <div className="flex flex-wrap items-center gap-1">
                        <span className="whitespace-nowrap">{nombreOrigen(m.origen, m.clave)}</span>
                        {esReverso(m.origen) && <Badge variant="outline">Reverso</Badge>}
                        {m.pago_mixto && <Badge variant="secondary">Mixto</Badge>}
                        {m.venta_pasada && <Badge variant="outline">Fecha pasada</Badge>}
                      </div>
                    </TableCell>
                    <TableCell data-label="Descripción" className="max-w-xs">
                      <div className="flex min-w-0 flex-col gap-0.5">
                        <TextoLargo
                          texto={m.descripcion}
                          titulo="Descripción del movimiento"
                          detalles={[
                            ...detallesMovimiento(m),
                            ...(m.nota ? [{ etiqueta: "Nota", valor: m.nota }] : []),
                          ]}
                        />
                        {m.nota && (
                          <TextoLargo
                            texto={m.nota}
                            titulo="Nota del movimiento"
                            detalles={[
                              ...detallesMovimiento(m),
                              { etiqueta: "Descripción", valor: m.descripcion ?? "—" },
                            ]}
                            className="text-xs text-muted-foreground"
                          />
                        )}
                      </div>
                    </TableCell>
                    <TableCell data-label="Caja">{m.caja_nombre ?? "—"}</TableCell>
                    <TableCell data-label="Quién">{m.usuario_nombre ?? "—"}</TableCell>
                    <TableCell data-label="Monto" className="text-right whitespace-nowrap">
                      <MontoConSigno monto={m.monto} />
                    </TableCell>
                    {conSaldo && (
                      <TableCell
                        data-label="Saldo"
                        className="text-right whitespace-nowrap tabular-nums"
                      >
                        {m.saldo_resultante === null ? "—" : formatearMoneda(m.saldo_resultante)}
                      </TableCell>
                    )}
                    {conDetalle && (
                      <TableCell data-acciones="" className="text-right">
                        <Button
                          type="button"
                          variant="ghost"
                          size="sm"
                          aria-label={`Ver de qué es: ${m.descripcion ?? nombreOrigen(m.origen, m.clave)}`}
                          onClick={() => {
                            setAbierto(m);
                          }}
                        >
                          Ver
                        </Button>
                      </TableCell>
                    )}
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          </div>
          {libro.hasNextPage && (
            <Button
              variant="outline"
              className="self-center"
              disabled={libro.isFetchingNextPage}
              onClick={() => void libro.fetchNextPage()}
            >
              {libro.isFetchingNextPage ? "Cargando…" : "Ver más movimientos"}
            </Button>
          )}
        </>
      )}
      {abierto && (
        <DialogoDetalleMovimiento
          clave={abierto.clave}
          titulo={`${nombreOrigen(abierto.origen, abierto.clave)} · ${formatearFechaHora(abierto.fecha)}`}
          onCerrar={() => {
            setAbierto(null);
          }}
        />
      )}
    </section>
  );
}
