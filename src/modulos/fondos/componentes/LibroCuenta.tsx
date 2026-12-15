import { Cargando } from "@/compartido/componentes/Cargando";
import { TextoLargo, type DetalleTexto } from "@/compartido/componentes/TextoLargo";
import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearDia, formatearFechaHora, formatearMoneda } from "@/compartido/lib/formato";
import type { RangoFechas } from "@/compartido/lib/rango-fechas";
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
import { useLibroFondos, type MovimientoFondos } from "../api/consultas";
import { esReverso, NOMBRE_CUENTA, nombreOrigen, type Cuenta } from "../lib/fondos";
import { MontoConSigno } from "./MontoConSigno";

/** Datos del movimiento para la ventana del texto completo (descripción o nota largas). */
function detallesMovimiento(m: MovimientoFondos): DetalleTexto[] {
  return [
    { etiqueta: "Fecha", valor: formatearFechaHora(m.fecha) },
    {
      etiqueta: "Origen",
      valor: esReverso(m.origen) ? `${nombreOrigen(m.origen)} (reverso)` : nombreOrigen(m.origen),
    },
    { etiqueta: "Caja", valor: m.caja_nombre ?? "—" },
    { etiqueta: "Quién", valor: m.usuario_nombre ?? "—" },
    { etiqueta: "Monto", valor: <MontoConSigno monto={m.monto} /> },
  ];
}

/**
 * Libro de una cuenta en el rango elegido (`v_movimientos_fondos`), del más nuevo al más viejo, con
 * "Ver más". Ingresos en verde, egresos en rojo; los reversos de anulaciones y las ventas mixtas se
 * marcan. En efectivo muestra además el saldo de la caja de cambio después de cada movimiento.
 */
export function LibroCuenta({ cuenta, rango }: { cuenta: Cuenta; rango: RangoFechas }) {
  const libro = useLibroFondos(cuenta, rango);
  const conSaldo = cuenta === "efectivo";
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
                </TableRow>
              </TableHeader>
              <TableBody>
                {libro.data.pages.flat().map((m) => (
                  <TableRow key={m.clave} data-testid={`movimiento-${m.clave}`}>
                    <TableCell data-label="Fecha" className="whitespace-nowrap">
                      {formatearFechaHora(m.fecha)}
                    </TableCell>
                    <TableCell data-label="Origen">
                      <div className="flex flex-wrap items-center gap-1">
                        <span className="whitespace-nowrap">{nombreOrigen(m.origen)}</span>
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
    </section>
  );
}
