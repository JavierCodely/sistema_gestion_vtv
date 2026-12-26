import type { ReactNode } from "react";
import { TextoLargo, type DetalleTexto } from "@/compartido/componentes/TextoLargo";
import { formatearFechaHora, formatearMoneda } from "@/compartido/lib/formato";
import { cn } from "@/compartido/lib/utils";
import { Badge } from "@/compartido/ui/badge";
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/compartido/ui/table";
import { FUENTES, type FuenteFondos, type Gasto } from "../api/consultas";

function nombreFuente(medio: string | null): string {
  return medio && medio in FUENTES ? FUENTES[medio as FuenteFondos] : "—";
}

function estadoGasto(gasto: Gasto): string | null {
  if (gasto.anulada) return gasto.reemplazado_por !== null ? "Corregido" : "Anulado";
  if (gasto.corrige_a !== null) return "Corrección";
  return null;
}

/** Datos del gasto para la ventana del texto completo (nota o motivo largos). */
/**
 * De qué fondo es el gasto (migración 74): el socio del turno; sin turno (el admin, las compras) o de
 * un turno anterior a los socios, el fondo general.
 */
function socioDelGasto(gasto: Gasto): string {
  return gasto.socio_nombre ?? "Fondo general";
}

function detallesGasto(gasto: Gasto, conUsuario: boolean, completo: boolean): DetalleTexto[] {
  const estado = estadoGasto(gasto);
  return [
    { etiqueta: "Fecha", valor: gasto.fecha ? formatearFechaHora(gasto.fecha) : "—" },
    {
      etiqueta: "Categoría",
      valor: gasto.detalle ? `${gasto.concepto ?? ""} › ${gasto.detalle}` : (gasto.concepto ?? "—"),
    },
    { etiqueta: "Pagado con", valor: nombreFuente(gasto.medio) },
    ...(conUsuario ? [{ etiqueta: "Cargó", valor: gasto.usuario_nombre ?? "—" }] : []),
    ...(completo
      ? [
          { etiqueta: "Caja", valor: gasto.caja_nombre ?? "—" },
          { etiqueta: "Socio", valor: socioDelGasto(gasto) },
        ]
      : []),
    { etiqueta: "Monto", valor: formatearMoneda(Math.abs(gasto.monto ?? 0)) },
    ...(estado ? [{ etiqueta: "Estado", valor: estado }] : []),
    ...(gasto.anulada && gasto.motivo_anulacion
      ? [{ etiqueta: "Motivo", valor: gasto.motivo_anulacion }]
      : []),
    ...(gasto.nota ? [{ etiqueta: "Nota", valor: gasto.nota }] : []),
  ];
}

/**
 * Lista de gastos, sin totales (el cajero no los ve). `conUsuario` agrega quién lo cargó (los gastos
 * de una caja compartida); `completo`, quién y en qué caja (pantalla del admin); `acciones`, una
 * columna por gasto (ej. anular).
 */
export function TablaGastos({
  gastos,
  completo = false,
  conUsuario = completo,
  vacio,
  acciones,
}: {
  gastos: Gasto[];
  completo?: boolean;
  conUsuario?: boolean;
  vacio: string;
  acciones?: (gasto: Gasto) => ReactNode;
}) {
  if (gastos.length === 0) {
    return <p className="rounded-md border p-6 text-center text-muted-foreground">{vacio}</p>;
  }

  return (
    <div className="md:overflow-x-auto md:rounded-md md:border">
      <Table apilada>
        <TableHeader>
          <TableRow>
            <TableHead>Fecha</TableHead>
            <TableHead>Categoría</TableHead>
            <TableHead>Nota</TableHead>
            <TableHead>Pagado con</TableHead>
            {conUsuario && <TableHead>Cargó</TableHead>}
            {completo && <TableHead>Caja</TableHead>}
            {completo && <TableHead>Socio</TableHead>}
            <TableHead className="text-right">Monto</TableHead>
            <TableHead>Estado</TableHead>
            {acciones && <TableHead className="text-right">Acciones</TableHead>}
          </TableRow>
        </TableHeader>
        <TableBody>
          {gastos.map((gasto) => {
            const tachado = cn(
              gasto.anulada && "text-muted-foreground line-through max-md:no-underline",
            );
            return (
              <TableRow key={gasto.id} data-testid={`gasto-${String(gasto.id)}`}>
                <TableCell data-label="Fecha" className={cn("whitespace-nowrap", tachado)}>
                  {gasto.fecha ? formatearFechaHora(gasto.fecha) : "—"}
                </TableCell>
                <TableCell data-label="Categoría" className={tachado}>
                  {gasto.concepto}
                  {gasto.detalle && (
                    <div className="text-xs text-muted-foreground">{gasto.detalle}</div>
                  )}
                </TableCell>
                <TableCell data-label="Nota" className={cn("max-w-xs", tachado)}>
                  <TextoLargo
                    texto={gasto.nota}
                    titulo="Nota del gasto"
                    detalles={detallesGasto(gasto, conUsuario, completo).filter(
                      (d) => d.etiqueta !== "Nota",
                    )}
                  />
                </TableCell>
                <TableCell data-label="Pagado con" className={tachado}>
                  {nombreFuente(gasto.medio)}
                </TableCell>
                {conUsuario && (
                  <TableCell data-label="Cargó" className={tachado}>
                    {gasto.usuario_nombre ?? "—"}
                  </TableCell>
                )}
                {completo && (
                  <TableCell data-label="Caja" className={tachado}>
                    {gasto.caja_nombre ?? "—"}
                  </TableCell>
                )}
                {completo && (
                  <TableCell data-label="Socio" className={tachado}>
                    {socioDelGasto(gasto)}
                  </TableCell>
                )}
                <TableCell data-label="Monto" className={cn("text-right tabular-nums", tachado)}>
                  {formatearMoneda(Math.abs(gasto.monto ?? 0))}
                </TableCell>
                <TableCell data-label="Estado">
                  {gasto.anulada &&
                    (gasto.reemplazado_por !== null ? (
                      <Badge variant="outline">Corregido</Badge>
                    ) : (
                      <Badge variant="destructive">Anulado</Badge>
                    ))}
                  {!gasto.anulada && gasto.corrige_a !== null && (
                    <Badge variant="secondary">Corrección</Badge>
                  )}
                  {gasto.anulada && gasto.motivo_anulacion && (
                    <div className="mt-1">
                      <TextoLargo
                        texto={gasto.motivo_anulacion}
                        titulo="Motivo de la anulación"
                        detalles={detallesGasto(gasto, conUsuario, completo).filter(
                          (d) => d.etiqueta !== "Motivo",
                        )}
                        className="text-xs text-muted-foreground"
                      />
                    </div>
                  )}
                </TableCell>
                {acciones && (
                  <TableCell data-acciones="" className="text-right">
                    {acciones(gasto)}
                  </TableCell>
                )}
              </TableRow>
            );
          })}
        </TableBody>
      </Table>
    </div>
  );
}
