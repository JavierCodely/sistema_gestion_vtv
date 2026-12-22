import { TriangleAlert } from "lucide-react";
import { Link } from "react-router";
import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearFechaHora, formatearMoneda } from "@/compartido/lib/formato";
import { Alert, AlertDescription, AlertTitle } from "@/compartido/ui/alert";
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/compartido/ui/table";
import { useVentasVencidas } from "../api/facturas";

/**
 * Ventas de empresas con 7 días o más sin cobrar (`ventas_empresa_vencidas`, la regla la pone la
 * BD). Sin ninguna no muestra nada.
 */
export function AvisoVencidas() {
  const vencidas = useVentasVencidas();
  if (vencidas.isPending) return null;
  if (vencidas.isError) {
    return (
      <Alert variant="destructive">
        <AlertDescription>{mensajeDeError(vencidas.error)}</AlertDescription>
      </Alert>
    );
  }
  if (vencidas.data.length === 0) return null;
  const cantidad = vencidas.data.length;
  return (
    <Alert
      className="border-destructive/60 bg-destructive/5"
      data-testid="aviso-vencidas"
      aria-labelledby="titulo-vencidas"
    >
      <TriangleAlert className="text-destructive" aria-hidden />
      <AlertTitle id="titulo-vencidas" className="text-destructive">
        {cantidad === 1
          ? "1 venta lleva 7 días o más sin cobrar"
          : `${String(cantidad)} ventas llevan 7 días o más sin cobrar`}
      </AlertTitle>
      <AlertDescription className="w-full">
        <div className="mt-2 w-full md:overflow-x-auto md:rounded-md md:border">
          <Table apilada>
            <TableHeader>
              <TableRow>
                <TableHead>Empresa</TableHead>
                <TableHead>Patente</TableHead>
                <TableHead>Servicio</TableHead>
                <TableHead>Fecha</TableHead>
                <TableHead className="text-right">Días</TableHead>
                <TableHead className="text-right">Precio</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {vencidas.data.map((v) => (
                <TableRow key={v.venta_id} data-testid={`vencida-${String(v.venta_id)}`}>
                  <TableCell data-label="Empresa" className="whitespace-normal">
                    <Link
                      to={`/admin/facturas-a/empresas/${String(v.empresa_id)}`}
                      className="font-medium underline-offset-4 hover:underline"
                    >
                      {v.empresa_razon_social}
                    </Link>
                  </TableCell>
                  <TableCell data-label="Patente" className="font-mono font-semibold">
                    {v.patente ?? "—"}
                  </TableCell>
                  <TableCell data-label="Servicio" className="whitespace-normal">
                    {v.servicio_nombre}
                  </TableCell>
                  <TableCell data-label="Fecha" className="whitespace-nowrap">
                    {formatearFechaHora(v.creado_en)}
                  </TableCell>
                  <TableCell data-label="Días" className="text-right tabular-nums font-semibold">
                    {v.dias}
                  </TableCell>
                  <TableCell data-label="Precio" className="text-right tabular-nums">
                    {formatearMoneda(v.precio)}
                  </TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        </div>
      </AlertDescription>
    </Alert>
  );
}
