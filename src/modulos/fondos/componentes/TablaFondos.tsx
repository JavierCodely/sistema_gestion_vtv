import { Cargando } from "@/compartido/componentes/Cargando";
import { mensajeDeError } from "@/compartido/lib/errores";
import type { RangoFechas } from "@/compartido/lib/rango-fechas";
import { cn } from "@/compartido/lib/utils";
import { Alert, AlertDescription } from "@/compartido/ui/alert";
import { Badge } from "@/compartido/ui/badge";
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/compartido/ui/table";
import { useResumenFondos } from "../api/consultas";
import { parametroDeFondo, type Fondo } from "../lib/fondos";
import { Saldo } from "./Saldo";

/**
 * Saldos actuales de todos los fondos (el general y cada socio, migración 74), de `resumen_fondos`.
 * Tocar una fila (o su nombre, para el teclado) elige ese fondo para ver sus cuentas y su libro.
 * Ningún saldo se calcula acá: el total es la suma que ya viene de la BD por cuenta.
 */
export function TablaFondos({
  rango,
  elegido,
  onElegir,
}: {
  rango: RangoFechas | null;
  elegido: Fondo;
  onElegir: (fondo: Fondo) => void;
}) {
  const resumen = useResumenFondos(rango);

  if (rango === null) return null;
  if (resumen.isPending) return <Cargando texto="Cargando fondos…" />;
  if (resumen.isError) {
    return (
      <Alert variant="destructive">
        <AlertDescription>{mensajeDeError(resumen.error)}</AlertDescription>
      </Alert>
    );
  }

  return (
    <section aria-labelledby="titulo-fondos" className="flex flex-col gap-2">
      <h2 id="titulo-fondos" className="text-lg font-semibold">
        Saldos por fondo
      </h2>
      <div className="md:overflow-x-auto md:rounded-md md:border" data-testid="fondos-tabla">
        <Table apilada>
          <TableHeader>
            <TableRow>
              <TableHead>Fondo</TableHead>
              <TableHead className="text-right">Efectivo</TableHead>
              <TableHead className="text-right">Transferencia</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {resumen.data.map((f) => {
              const actual = f.fondo === elegido;
              return (
                <TableRow
                  key={parametroDeFondo(f.fondo)}
                  data-testid={`fondo-${parametroDeFondo(f.fondo)}`}
                  aria-current={actual ? "true" : undefined}
                  className={cn("cursor-pointer", actual && "bg-accent")}
                  onClick={() => {
                    onElegir(f.fondo);
                  }}
                >
                  <TableCell data-label="Fondo" className="font-medium">
                    <button
                      type="button"
                      className="text-left underline-offset-4 hover:underline"
                      onClick={(e) => {
                        e.stopPropagation();
                        onElegir(f.fondo);
                      }}
                    >
                      {f.nombre}
                    </button>
                    {!f.activo && (
                      <Badge variant="outline" className="ml-2">
                        Desactivado
                      </Badge>
                    )}
                  </TableCell>
                  <TableCell data-label="Efectivo" className="text-right">
                    {f.cuentas.efectivo ? <Saldo valor={f.cuentas.efectivo.saldo} /> : "—"}
                  </TableCell>
                  <TableCell data-label="Transferencia" className="text-right">
                    {f.cuentas.transferencia ? (
                      <Saldo valor={f.cuentas.transferencia.saldo} />
                    ) : (
                      "—"
                    )}
                  </TableCell>
                </TableRow>
              );
            })}
          </TableBody>
        </Table>
      </div>
    </section>
  );
}
