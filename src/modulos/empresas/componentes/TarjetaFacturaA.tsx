import { useState } from "react";
import { BotonArchivo } from "@/compartido/componentes/BotonArchivo";
import { Cargando } from "@/compartido/componentes/Cargando";
import { mensajeDeError } from "@/compartido/lib/errores";
import { nombreFacturaA } from "@/compartido/lib/factura-a";
import {
  formatearDia,
  formatearFechaHora,
  formatearMoneda,
  formatearNumero,
} from "@/compartido/lib/formato";
import { cn } from "@/compartido/lib/utils";
import { Alert, AlertDescription } from "@/compartido/ui/alert";
import { Badge } from "@/compartido/ui/badge";
import { Button } from "@/compartido/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/compartido/ui/card";
import { useVentasDeFactura, type FacturaA, type VentaDeEmpresa } from "../api/facturas";
import { DialogoArchivoFactura } from "./DialogoArchivoFactura";
import { DialogoDatosFactura } from "./DialogoDatosFactura";
import { DialogoDepositar } from "./DialogoDepositar";
import { DialogoEliminarFactura } from "./DialogoEliminarFactura";
import { DialogoVentasFactura } from "./DialogoVentasFactura";
import { TablaVentasEmpresa } from "./TablaVentasEmpresa";

type Dialogo = "ventas" | "datos" | "archivo" | "comprobante" | "depositar" | "eliminar" | null;

function VentasDeLaFactura({ facturaId }: { facturaId: number }) {
  const ventas = useVentasDeFactura(facturaId);
  if (ventas.isPending) return <Cargando texto="Cargando ventas…" />;
  if (ventas.isError) {
    return (
      <Alert variant="destructive">
        <AlertDescription>{mensajeDeError(ventas.error)}</AlertDescription>
      </Alert>
    );
  }
  return <TablaVentasEmpresa ventas={ventas.data} testId={`ventas-factura-${String(facturaId)}`} />;
}

/**
 * Una factura A de la empresa: número, fecha, total (de `v_facturas_a`), ventas, si está depositada,
 * el archivo y el comprobante (ver o descargar) y sus acciones. Sin depositar: cambiar las ventas,
 * "Depositado" y eliminar; depositada: adjuntar el comprobante. Sin depositar y con todas sus ventas
 * anuladas (`estado = 'sin_ventas'`, migración 69) no hay nada que depositar: "Sin ventas (todas
 * anuladas)" y sin "Depositado" (se le pueden cambiar las ventas o eliminarla). Emitida en ARCA desde
 * la app `Facturacion/` (`emision_id`, migración 73): "Emitida en ARCA" con el CAE ("De prueba" en
 * homologación), sin cambiar ventas ni eliminar, y de sus datos solo la nota.
 */
export function TarjetaFacturaA({
  factura,
  sinFactura,
}: {
  factura: FacturaA;
  sinFactura: VentaDeEmpresa[];
}) {
  const [dialogo, setDialogo] = useState<Dialogo>(null);
  const [verVentas, setVerVentas] = useState(false);
  const nombre = nombreFacturaA(factura.numero, factura.id);
  const emitidaEnArca = typeof factura.emision_id === "number";
  const numeroCorto = nombre.replace(/^Factura [AB] /, "");
  const depositada = factura.depositada === true;
  const sinVentas = !depositada && factura.estado === "sin_ventas";
  const cerrar = () => {
    setDialogo(null);
  };

  return (
    <Card
      data-testid={`factura-a-${String(factura.id)}`}
      className={cn(!depositada && !sinVentas && "border-amber-500/70")}
    >
      <CardHeader className="pb-2">
        <CardTitle className="flex flex-wrap items-center gap-2 text-base">
          {nombre}
          {emitidaEnArca && (
            <Badge variant="outline" data-testid={`factura-arca-${String(factura.id)}`}>
              Emitida en ARCA
            </Badge>
          )}
          {factura.emision_ambiente === "homologacion" && (
            <Badge variant="outline" className="border-sky-500 text-sky-700 dark:text-sky-400">
              De prueba (homologación)
            </Badge>
          )}
          {depositada ? (
            <Badge variant="secondary">Depositada</Badge>
          ) : sinVentas ? (
            <Badge variant="outline" data-testid={`factura-sin-ventas-${String(factura.id)}`}>
              Sin ventas (todas anuladas)
            </Badge>
          ) : (
            <Badge
              variant="outline"
              className="border-amber-500 text-amber-700 dark:text-amber-400"
            >
              Sin depositar
            </Badge>
          )}
        </CardTitle>
        <p className="text-sm text-muted-foreground">
          Fecha {factura.fecha ? formatearDia(factura.fecha) : "—"}
          {factura.nota && ` · ${factura.nota}`}
        </p>
        {emitidaEnArca && (
          <p className="text-xs text-muted-foreground">
            La emitió la facturación{factura.emision_cae && ` · CAE ${factura.emision_cae}`}. Sus
            ventas no se cambian: para anularla, la nota de crédito se emite desde la facturación.
          </p>
        )}
      </CardHeader>
      <CardContent className="flex flex-col gap-3">
        <dl className="grid grid-cols-2 gap-x-6 gap-y-2 sm:grid-cols-4">
          <div>
            <dt className="text-xs text-muted-foreground">Total</dt>
            <dd
              className="text-lg font-semibold tabular-nums"
              data-testid={`factura-total-${String(factura.id)}`}
            >
              {formatearMoneda(factura.total)}
            </dd>
          </div>
          <div>
            <dt className="text-xs text-muted-foreground">Ventas</dt>
            <dd className="tabular-nums">
              {formatearNumero(factura.cantidad_ventas ?? 0)}
              {(factura.cantidad_anuladas ?? 0) > 0 &&
                ` (${formatearNumero(factura.cantidad_anuladas ?? 0)} anuladas)`}
            </dd>
          </div>
          <div>
            <dt className="text-xs text-muted-foreground">Pendiente</dt>
            <dd
              className={cn(
                "tabular-nums",
                (factura.pendiente ?? 0) > 0 && "font-semibold text-amber-700 dark:text-amber-400",
              )}
            >
              {formatearMoneda(factura.pendiente)}
            </dd>
          </div>
          <div>
            <dt className="text-xs text-muted-foreground">Depositada</dt>
            <dd>
              {factura.depositada_en ? formatearFechaHora(factura.depositada_en) : "—"}
              {factura.depositada_por_nombre && (
                <span className="block text-xs text-muted-foreground">
                  {factura.depositada_por_nombre}
                </span>
              )}
            </dd>
          </div>
        </dl>
        {factura.deposito_nota && (
          <p className="text-sm">
            <span className="text-muted-foreground">Nota del depósito: </span>
            {factura.deposito_nota}
          </p>
        )}
        <div className="flex flex-wrap gap-x-6 gap-y-2 text-sm">
          <div className="flex flex-wrap items-center gap-2">
            <span className="text-muted-foreground">Factura:</span>
            {factura.archivo_path ? (
              <BotonArchivo path={factura.archivo_path} nombre={`la factura ${numeroCorto}`} />
            ) : (
              <span>Sin archivo</span>
            )}
          </div>
          {depositada && (
            <div className="flex flex-wrap items-center gap-2">
              <span className="text-muted-foreground">Comprobante:</span>
              {factura.comprobante_path ? (
                <BotonArchivo
                  path={factura.comprobante_path}
                  nombre={`el comprobante de la factura ${numeroCorto}`}
                />
              ) : (
                <span>Sin comprobante</span>
              )}
            </div>
          )}
        </div>
        <div className="flex flex-wrap gap-2">
          {!depositada && !sinVentas && (
            <Button
              size="sm"
              onClick={() => {
                setDialogo("depositar");
              }}
            >
              Depositado
            </Button>
          )}
          <Button
            size="sm"
            variant="outline"
            aria-expanded={verVentas}
            onClick={() => {
              setVerVentas((v) => !v);
            }}
          >
            {verVentas ? "Ocultar ventas" : "Ver ventas"}
          </Button>
          {!depositada && !emitidaEnArca && (
            <Button
              size="sm"
              variant="outline"
              onClick={() => {
                setDialogo("ventas");
              }}
            >
              Cambiar ventas
            </Button>
          )}
          <Button
            size="sm"
            variant="outline"
            onClick={() => {
              setDialogo("datos");
            }}
          >
            Editar datos
          </Button>
          <Button
            size="sm"
            variant="outline"
            onClick={() => {
              setDialogo("archivo");
            }}
          >
            {factura.archivo_path ? "Reemplazar archivo" : "Adjuntar archivo"}
          </Button>
          {depositada && (
            <Button
              size="sm"
              variant="outline"
              onClick={() => {
                setDialogo("comprobante");
              }}
            >
              {factura.comprobante_path ? "Reemplazar comprobante" : "Adjuntar comprobante"}
            </Button>
          )}
          {!depositada && !emitidaEnArca && (
            <Button
              size="sm"
              variant="ghost"
              className="text-destructive"
              onClick={() => {
                setDialogo("eliminar");
              }}
            >
              Eliminar
            </Button>
          )}
        </div>
        {verVentas && <VentasDeLaFactura facturaId={factura.id} />}
      </CardContent>
      {dialogo === "ventas" && (
        <DialogoVentasFactura factura={factura} sinFactura={sinFactura} onCerrar={cerrar} />
      )}
      {dialogo === "datos" && (
        <DialogoDatosFactura
          factura={{
            id: factura.id,
            fecha: factura.fecha,
            numero: factura.numero,
            nota: factura.nota,
          }}
          soloNota={emitidaEnArca}
          onCerrar={cerrar}
        />
      )}
      {(dialogo === "archivo" || dialogo === "comprobante") && (
        <DialogoArchivoFactura
          factura={factura}
          que={dialogo === "archivo" ? "factura" : "comprobante"}
          onCerrar={cerrar}
        />
      )}
      {dialogo === "depositar" && <DialogoDepositar factura={factura} onCerrar={cerrar} />}
      {dialogo === "eliminar" && <DialogoEliminarFactura factura={factura} onCerrar={cerrar} />}
    </Card>
  );
}
