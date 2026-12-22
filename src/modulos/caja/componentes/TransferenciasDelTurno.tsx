import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearMoneda, formatearNumero } from "@/compartido/lib/formato";
import { cn } from "@/compartido/lib/utils";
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
  useTransferenciasDeTurno,
  type TransferenciaDelTurno,
} from "../api/consultas";

/** "2 · $ 30.000,00" (el admin) o "2" (el cajero: la BD le manda los montos en null). */
function cantidadYMonto(cantidad: number, total: number | null): string {
  return total === null
    ? formatearNumero(cantidad)
    : `${formatearNumero(cantidad)} · ${formatearMoneda(total)}`;
}

function nombreCliente(fila: TransferenciaDelTurno): string {
  return fila.cliente === "empresa"
    ? (fila.empresa_razon_social ?? CLIENTES_TRANSFERENCIA.empresa)
    : CLIENTES_TRANSFERENCIA.consumidor_final;
}

/**
 * Bloque "Transferencias del turno" (`transferencias_de_turno`, migración 65): las transferencias
 * bancarias sin anular por cliente —consumidor final y cada empresa— con cuántas se cobraron y
 * cuántas quedaron pendientes de cobro. Los montos los ve solo el admin; el cajero, las cantidades.
 * `compacto`: para el cierre de caja (letra chica, la lista se desplaza si hay muchas empresas).
 */
export function TransferenciasDelTurno({
  turnoId,
  compacto = false,
}: {
  turnoId: number;
  compacto?: boolean;
}) {
  const datos = useTransferenciasDeTurno(turnoId);
  const titulo = (
    <h3 id={`titulo-transferencias-${String(turnoId)}`} className="text-base font-semibold">
      Transferencias del turno
    </h3>
  );
  return (
    <section
      aria-labelledby={`titulo-transferencias-${String(turnoId)}`}
      className={cn("flex min-h-0 flex-col gap-2", compacto && "rounded-lg border p-3")}
      data-testid="transferencias-del-turno"
    >
      {titulo}
      {datos.isPending ? (
        <p className="text-sm text-muted-foreground">Cargando transferencias…</p>
      ) : datos.isError ? (
        <p className="text-sm text-destructive">{mensajeDeError(datos.error)}</p>
      ) : datos.data.length === 0 ? (
        <p className="text-sm text-muted-foreground">
          No hubo transferencias bancarias en este turno.
        </p>
      ) : (
        <div
          className={cn(
            "md:rounded-md md:border",
            compacto ? "min-h-0 overflow-y-auto" : "md:overflow-x-auto",
          )}
        >
          <Table apilada className={cn(compacto && "text-xs")}>
            <TableHeader>
              <TableRow>
                <TableHead>Cliente</TableHead>
                <TableHead className="text-right">Cobradas</TableHead>
                <TableHead className="text-right">Pendientes</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {datos.data.map((fila) => (
                <TableRow
                  key={fila.empresa_id ?? "consumidor-final"}
                  data-testid={`transferencias-${fila.empresa_id === null ? "consumidor-final" : String(fila.empresa_id)}`}
                >
                  <TableCell data-label="Cliente" className="font-medium whitespace-normal">
                    {nombreCliente(fila)}
                  </TableCell>
                  <TableCell data-label="Cobradas" className="text-right tabular-nums">
                    {cantidadYMonto(fila.cobradas_cantidad, fila.cobradas_total)}
                  </TableCell>
                  <TableCell
                    data-label="Pendientes"
                    className={cn(
                      "text-right tabular-nums",
                      fila.pendientes_cantidad > 0 &&
                        "font-semibold text-amber-700 dark:text-amber-400",
                    )}
                  >
                    {cantidadYMonto(fila.pendientes_cantidad, fila.pendientes_total)}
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
