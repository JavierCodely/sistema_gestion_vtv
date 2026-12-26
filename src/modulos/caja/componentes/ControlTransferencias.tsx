import { nombreFacturaA } from "@/compartido/lib/factura-a";
import { ListChecks } from "lucide-react";
import { useState } from "react";
import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearFechaHora, formatearMoneda } from "@/compartido/lib/formato";
import { cn } from "@/compartido/lib/utils";
import { Badge } from "@/compartido/ui/badge";
import { Button } from "@/compartido/ui/button";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from "@/compartido/ui/dialog";
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/compartido/ui/table";
import {
  CLIENTES_TRANSFERENCIA,
  useVentasTransferenciaDeTurno,
  type VentaTransferenciaDeTurno,
} from "../api/consultas";

const EXPLICACION =
  "Cada venta cargada como transferencia, con quién la registró: revisá que no se haya cobrado en efectivo.";

function nombreCliente(fila: VentaTransferenciaDeTurno): string {
  return fila.cliente === "empresa"
    ? (fila.empresa_razon_social ?? CLIENTES_TRANSFERENCIA.empresa)
    : CLIENTES_TRANSFERENCIA.consumidor_final;
}

function EstadoCobro({ fila }: { fila: VentaTransferenciaDeTurno }) {
  if (fila.anulada) return <Badge variant="destructive">Anulada</Badge>;
  return fila.pendiente ? (
    <Badge variant="outline" className="border-amber-500 text-amber-700 dark:text-amber-400">
      Pendiente
    </Badge>
  ) : (
    <Badge variant="secondary">Pagado</Badge>
  );
}

function FacturaA({ fila }: { fila: VentaTransferenciaDeTurno }) {
  if (fila.factura_a_id === null) return <span className="text-muted-foreground">—</span>;
  return (
    <span className="flex flex-col">
      <span>{nombreFacturaA(fila.factura_numero, fila.factura_a_id)}</span>
      <span className="text-xs text-muted-foreground">
        {fila.factura_depositada ? "Depositada" : "Sin depositar"}
      </span>
    </span>
  );
}

/** La tabla (también la que se abre desde el cierre de caja). Un error no tapa el resto de la pantalla. */
function TablaControl({ turnoId, habilitada }: { turnoId: number; habilitada: boolean }) {
  const datos = useVentasTransferenciaDeTurno(turnoId, habilitada);
  if (datos.isPending) {
    return <p className="text-sm text-muted-foreground">Cargando las transferencias…</p>;
  }
  if (datos.isError) {
    return (
      <p role="alert" className="text-sm text-destructive">
        {mensajeDeError(datos.error)}
      </p>
    );
  }
  if (datos.data.length === 0) {
    return (
      <p className="text-sm text-muted-foreground">
        No hubo ventas por transferencia en este turno.
      </p>
    );
  }
  return (
    <div className="md:overflow-x-auto md:rounded-md md:border">
      <Table apilada>
        <TableHeader>
          <TableRow>
            <TableHead>Hora</TableHead>
            <TableHead>Patente</TableHead>
            <TableHead>Servicio</TableHead>
            <TableHead className="text-right">Precio</TableHead>
            <TableHead>Cliente</TableHead>
            <TableHead>Cobro</TableHead>
            <TableHead>Registró</TableHead>
            <TableHead>Factura A</TableHead>
          </TableRow>
        </TableHeader>
        <TableBody>
          {datos.data.map((fila) => {
            const tachada =
              fila.anulada && "line-through text-muted-foreground max-md:no-underline";
            const cobroAjeno =
              fila.cobrada_por !== null &&
              fila.cobrada_por !== fila.usuario_id &&
              fila.cobrada_por_nombre !== null;
            return (
              <TableRow key={fila.id} data-testid={`control-transferencia-${String(fila.id)}`}>
                <TableCell data-label="Hora" className={cn("tabular-nums", tachada)}>
                  {formatearFechaHora(fila.creado_en)}
                </TableCell>
                <TableCell data-label="Patente" className={cn("font-medium", tachada)}>
                  {fila.patente ?? "—"}
                </TableCell>
                <TableCell data-label="Servicio" className={cn("whitespace-normal", tachada)}>
                  {fila.servicio_nombre}
                </TableCell>
                <TableCell data-label="Precio" className={cn("text-right tabular-nums", tachada)}>
                  {formatearMoneda(fila.precio)}
                </TableCell>
                <TableCell data-label="Cliente" className={cn("whitespace-normal", tachada)}>
                  {nombreCliente(fila)}
                </TableCell>
                <TableCell data-label="Cobro">
                  <span className="flex flex-col items-end gap-1 md:items-start">
                    <EstadoCobro fila={fila} />
                    {cobroAjeno && (
                      <span className="text-xs text-muted-foreground">
                        Cobró: {fila.cobrada_por_nombre}
                      </span>
                    )}
                  </span>
                </TableCell>
                <TableCell data-label="Registró" className="whitespace-normal">
                  {fila.usuario_nombre ?? "—"}
                </TableCell>
                <TableCell data-label="Factura A">
                  <FacturaA fila={fila} />
                </TableCell>
              </TableRow>
            );
          })}
        </TableBody>
      </Table>
    </div>
  );
}

/**
 * Control de las transferencias del turno (decisión del usuario, migración 68; solo admin): cada
 * venta por transferencia con hora, patente, servicio, precio, cliente, Pagado / Pendiente, quién la
 * registró (y quién la cobró si fue otro), anuladas tachadas y su factura A. Lo calcula
 * `ventas_transferencia_de_turno`.
 * - `boton` (cierre de caja, que no tiene scroll): un botón que abre la lista en una ventana y recién
 *   ahí la consulta.
 * - Si no: una sección con la lista (detalle del turno, abierto o cerrado).
 */
export function ControlTransferencias({
  turnoId,
  boton = false,
}: {
  turnoId: number;
  boton?: boolean;
}) {
  const [abierta, setAbierta] = useState(false);
  const idTitulo = `titulo-control-transferencias-${String(turnoId)}`;
  if (!boton) {
    return (
      <section aria-labelledby={idTitulo} className="flex flex-col gap-2">
        <h2 id={idTitulo} className="text-lg font-semibold">
          Control de las transferencias
        </h2>
        <p className="text-sm text-muted-foreground">{EXPLICACION}</p>
        <TablaControl turnoId={turnoId} habilitada />
      </section>
    );
  }
  return (
    <>
      <Button
        type="button"
        variant="outline"
        size="sm"
        className="self-start"
        onClick={() => {
          setAbierta(true);
        }}
      >
        <ListChecks aria-hidden />
        Ver el detalle de las transferencias
      </Button>
      <Dialog open={abierta} onOpenChange={setAbierta}>
        <DialogContent className="max-h-[90svh] overflow-y-auto sm:max-w-5xl">
          <DialogHeader>
            <DialogTitle>Control de las transferencias</DialogTitle>
            <DialogDescription>{EXPLICACION}</DialogDescription>
          </DialogHeader>
          <TablaControl turnoId={turnoId} habilitada={abierta} />
        </DialogContent>
      </Dialog>
    </>
  );
}
