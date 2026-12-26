import { nombreFacturaA } from "@/compartido/lib/factura-a";
import type { ReactNode } from "react";
import { BotonArchivo } from "@/compartido/componentes/BotonArchivo";
import { Cargando } from "@/compartido/componentes/Cargando";
import { formatearCuit } from "@/compartido/lib/cuit";
import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearDia, formatearFechaHora, formatearMoneda } from "@/compartido/lib/formato";
import { cn } from "@/compartido/lib/utils";
import { Alert, AlertDescription } from "@/compartido/ui/alert";
import { Badge } from "@/compartido/ui/badge";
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
  useDetalleMovimiento,
  type DetalleMovimiento,
  type VentaDelMovimiento,
} from "../api/consultas";
import { nombreOrigen } from "../lib/fondos";
import { MontoConSigno } from "./MontoConSigno";

const NOMBRES_MEDIO: Record<string, string> = {
  efectivo: "Efectivo",
  qr: "QR/Móvil",
  transferencia: "Transferencia",
  mixto: "Mixto",
};

function Dato({ etiqueta, children }: { etiqueta: string; children: ReactNode }) {
  return (
    <div className="flex flex-col">
      <dt className="text-xs text-muted-foreground">{etiqueta}</dt>
      <dd className="font-medium break-words">{children}</dd>
    </div>
  );
}

function EstadoVenta({ venta, deposito }: { venta: VentaDelMovimiento; deposito: boolean }) {
  return (
    <div className="flex flex-wrap items-center justify-end gap-1 md:justify-start">
      {venta.anulada && <Badge variant="destructive">Anulada</Badge>}
      {deposito && venta.cobrada_en_este_deposito && (
        <Badge variant="secondary">Cobrada en este depósito</Badge>
      )}
      {deposito && !venta.cobrada_en_este_deposito && !venta.anulada && venta.cobrada_en && (
        <Badge variant="outline">Cobrada antes</Badge>
      )}
      {!venta.anulada && !deposito && "—"}
    </div>
  );
}

/** Las ventas que explican la fila: patente, servicio, certificado, precio, fecha y hora, caja. */
function TablaVentasMovimiento({
  ventas,
  deposito,
  cierreQr,
}: {
  ventas: VentaDelMovimiento[];
  deposito: boolean;
  cierreQr: boolean;
}) {
  if (ventas.length === 0) return null;
  return (
    <section aria-labelledby="titulo-ventas-movimiento" className="flex flex-col gap-2">
      <h3 id="titulo-ventas-movimiento" className="font-semibold">
        {ventas.length === 1 ? "Venta" : `Ventas (${String(ventas.length)})`}
      </h3>
      <div className="md:overflow-x-auto md:rounded-md md:border">
        <Table apilada="grilla">
          <TableHeader>
            <TableRow>
              <TableHead>N°</TableHead>
              <TableHead>Fecha y hora</TableHead>
              <TableHead>Patente</TableHead>
              <TableHead>Servicio</TableHead>
              <TableHead>Certificado</TableHead>
              <TableHead>Caja · Vendió</TableHead>
              <TableHead>Medio</TableHead>
              <TableHead className="text-right">{cierreQr ? "En QR" : "Precio"}</TableHead>
              <TableHead>Estado</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {ventas.map((v) => {
              const tachada = cn(
                v.anulada && "text-muted-foreground line-through max-md:no-underline",
              );
              return (
                <TableRow key={v.id} data-testid={`venta-movimiento-${String(v.id)}`}>
                  <TableCell data-label="N°" className="tabular-nums">
                    {v.id}
                  </TableCell>
                  <TableCell data-label="Fecha y hora" className={cn("whitespace-nowrap", tachada)}>
                    {formatearFechaHora(v.creado_en)}
                  </TableCell>
                  <TableCell
                    data-label="Patente"
                    className={cn("font-mono font-semibold", tachada)}
                  >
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
                  <TableCell
                    data-label="Caja · Vendió"
                    className={cn("whitespace-normal", tachada)}
                  >
                    {v.caja_nombre ?? "—"}
                    <span className="block text-xs text-muted-foreground">
                      {v.usuario_nombre ?? "—"}
                    </span>
                  </TableCell>
                  <TableCell data-label="Medio" className={tachada}>
                    {NOMBRES_MEDIO[v.medio] ?? v.medio}
                    {v.empresa_razon_social && (
                      <span className="block text-xs text-muted-foreground">
                        {v.empresa_razon_social}
                      </span>
                    )}
                  </TableCell>
                  <TableCell
                    data-label={cierreQr ? "En QR" : "Precio"}
                    className={cn("text-right tabular-nums", tachada)}
                  >
                    {formatearMoneda(cierreQr ? (v.monto ?? 0) : v.precio)}
                  </TableCell>
                  <TableCell data-label="Estado">
                    <EstadoVenta venta={v} deposito={deposito} />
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

function Contenido({ detalle }: { detalle: DetalleMovimiento }) {
  const { turno, factura } = detalle;
  const cierreQr = detalle.clave.startsWith("cierre_qr:");
  const deposito = detalle.origen === "deposito";
  return (
    <div className="flex flex-col gap-5">
      <dl className="grid grid-cols-2 gap-x-6 gap-y-3 sm:grid-cols-4">
        <Dato etiqueta="Fecha">{formatearFechaHora(detalle.fecha)}</Dato>
        <Dato etiqueta="Origen">{nombreOrigen(detalle.origen, detalle.clave)}</Dato>
        <Dato etiqueta="Quién">{detalle.usuario_nombre ?? "—"}</Dato>
        <Dato etiqueta="Monto">
          <MontoConSigno monto={detalle.monto} />
        </Dato>
      </dl>
      {detalle.descripcion && <p className="text-base">{detalle.descripcion}</p>}
      {detalle.nota && (
        <p className="text-sm">
          <span className="text-muted-foreground">Nota: </span>
          {detalle.nota}
        </p>
      )}

      {turno && (
        <section aria-labelledby="titulo-turno-movimiento" className="flex flex-col gap-2">
          <h3 id="titulo-turno-movimiento" className="font-semibold">
            Turno de {turno.caja_nombre}
          </h3>
          <dl className="grid grid-cols-2 gap-x-6 gap-y-3 sm:grid-cols-4">
            <Dato etiqueta="Apertura">{formatearFechaHora(turno.abierto_en)}</Dato>
            <Dato etiqueta="Cierre">
              {turno.cerrado_en ? formatearFechaHora(turno.cerrado_en) : "Abierto"}
            </Dato>
            {cierreQr && (
              <Dato etiqueta="QR/Móvil al cerrar">{formatearMoneda(turno.total_qr)}</Dato>
            )}
          </dl>
          {cierreQr && (
            <p className="text-xs text-muted-foreground">
              Las ventas por QR/Móvil del turno entran a Transferencia juntas, con el cierre de la
              caja. Las anuladas después del cierre se ven tachadas: salen con su propio reverso.
            </p>
          )}
        </section>
      )}

      {factura && (
        <section aria-labelledby="titulo-factura-movimiento" className="flex flex-col gap-3">
          <h3 id="titulo-factura-movimiento" className="font-semibold">
            {nombreFacturaA(factura.numero, factura.id)} · {factura.empresa_razon_social}
          </h3>
          <dl className="grid grid-cols-2 gap-x-6 gap-y-3 sm:grid-cols-4">
            <Dato etiqueta="Empresa">{factura.empresa_razon_social}</Dato>
            <Dato etiqueta="CUIT">{formatearCuit(factura.empresa_cuit)}</Dato>
            <Dato etiqueta="Fecha de la factura">{formatearDia(factura.fecha)}</Dato>
            <Dato etiqueta="Depositada">
              {factura.depositada_en ? formatearFechaHora(factura.depositada_en) : "—"}
              {factura.depositada_por_nombre && (
                <span className="block text-xs text-muted-foreground">
                  {factura.depositada_por_nombre}
                </span>
              )}
            </Dato>
          </dl>
          {factura.nota && (
            <p className="text-sm">
              <span className="text-muted-foreground">Nota de la factura: </span>
              {factura.nota}
            </p>
          )}
          {factura.deposito_nota && (
            <p className="text-sm">
              <span className="text-muted-foreground">Nota del depósito: </span>
              {factura.deposito_nota}
            </p>
          )}
          <div className="flex flex-wrap gap-x-6 gap-y-2">
            <div className="flex flex-wrap items-center gap-2">
              <span className="text-sm text-muted-foreground">Factura:</span>
              {factura.archivo_path ? (
                <BotonArchivo path={factura.archivo_path} nombre="la factura" />
              ) : (
                <span className="text-sm">Sin archivo</span>
              )}
            </div>
            <div className="flex flex-wrap items-center gap-2">
              <span className="text-sm text-muted-foreground">Comprobante:</span>
              {factura.comprobante_path ? (
                <BotonArchivo path={factura.comprobante_path} nombre="el comprobante" />
              ) : (
                <span className="text-sm">Sin comprobante</span>
              )}
            </div>
          </div>
        </section>
      )}

      <TablaVentasMovimiento ventas={detalle.ventas} deposito={deposito} cierreQr={cierreQr} />
    </div>
  );
}

/**
 * Detalle de una fila del libro de Fondos (`detalle_movimiento_fondos`, migración 65): en un cierre
 * de QR, las ventas QR del turno; en un depósito, la empresa, la factura con su archivo y su
 * comprobante y sus ventas; en una venta, sus datos. Todo lo arma la BD.
 */
export function DialogoDetalleMovimiento({
  clave,
  titulo,
  onCerrar,
}: {
  clave: string;
  titulo: string;
  onCerrar: () => void;
}) {
  const detalle = useDetalleMovimiento(clave);
  return (
    <Dialog
      open
      onOpenChange={(abierto) => {
        if (!abierto) onCerrar();
      }}
    >
      <DialogContent
        className="max-h-[90svh] overflow-y-auto sm:max-w-5xl"
        data-testid="detalle-movimiento"
      >
        <DialogHeader>
          <DialogTitle>{titulo}</DialogTitle>
          <DialogDescription>De qué es este movimiento de Transferencia.</DialogDescription>
        </DialogHeader>
        {detalle.isPending ? (
          <Cargando texto="Cargando el detalle…" />
        ) : detalle.isError ? (
          <Alert variant="destructive">
            <AlertDescription>{mensajeDeError(detalle.error)}</AlertDescription>
          </Alert>
        ) : (
          <Contenido detalle={detalle.data} />
        )}
      </DialogContent>
    </Dialog>
  );
}
