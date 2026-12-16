import { formatearFechaHora, formatearMoneda } from "@/compartido/lib/formato";
import { cn } from "@/compartido/lib/utils";
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/compartido/ui/table";
import type { VentaDeEmpresa } from "../api/facturas";
import { EstadoCobro } from "./EstadoCobro";

/**
 * Ventas por transferencia de una empresa: patente, servicio, certificado, precio, fecha y hora,
 * caja, quién vendió y si se cobró. Las anuladas, tachadas.
 */
export function TablaVentasEmpresa({
  ventas,
  testId,
}: {
  ventas: VentaDeEmpresa[];
  testId: string;
}) {
  return (
    <div className="md:overflow-x-auto md:rounded-md md:border" data-testid={testId}>
      <Table apilada="grilla">
        <TableHeader>
          <TableRow>
            <TableHead>Fecha y hora</TableHead>
            <TableHead>Patente</TableHead>
            <TableHead>Servicio</TableHead>
            <TableHead>Certificado</TableHead>
            <TableHead>Caja · Vendió</TableHead>
            <TableHead className="text-right">Precio</TableHead>
            <TableHead>Cobro</TableHead>
          </TableRow>
        </TableHeader>
        <TableBody>
          {ventas.map((v) => {
            const tachada = cn(
              v.anulada && "text-muted-foreground line-through max-md:no-underline",
            );
            return (
              <TableRow key={v.id} data-testid={`venta-empresa-${String(v.id)}`}>
                <TableCell data-label="Fecha y hora" className={cn("whitespace-nowrap", tachada)}>
                  {v.creado_en ? formatearFechaHora(v.creado_en) : "—"}
                </TableCell>
                <TableCell data-label="Patente" className={cn("font-mono font-semibold", tachada)}>
                  {v.patente ?? "—"}
                </TableCell>
                <TableCell data-label="Servicio" className={cn("whitespace-normal", tachada)}>
                  {v.servicio_nombre}
                  {v.categoria_nombre && (
                    <span className="block text-xs text-muted-foreground">
                      {v.categoria_nombre}
                    </span>
                  )}
                </TableCell>
                <TableCell data-label="Certificado" className={cn("whitespace-normal", tachada)}>
                  {v.certificado_nombre ?? "—"}
                  {v.condicional && v.certificado_nombre && " (condicional)"}
                </TableCell>
                <TableCell data-label="Caja · Vendió" className={cn("whitespace-normal", tachada)}>
                  {v.caja_nombre ?? "—"}
                  <span className="block text-xs text-muted-foreground">
                    {v.usuario_nombre ?? "—"}
                  </span>
                </TableCell>
                <TableCell data-label="Precio" className={cn("text-right tabular-nums", tachada)}>
                  {formatearMoneda(v.precio)}
                </TableCell>
                <TableCell data-label="Cobro">
                  <EstadoCobro venta={v} />
                </TableCell>
              </TableRow>
            );
          })}
        </TableBody>
      </Table>
    </div>
  );
}
