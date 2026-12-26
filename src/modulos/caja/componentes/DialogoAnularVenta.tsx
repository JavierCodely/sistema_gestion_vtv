import { useState, type SubmitEvent } from "react";
import { toast } from "sonner";
import { Campo } from "@/compartido/componentes/Campo";
import { ErrorFormulario } from "@/compartido/componentes/ErrorFormulario";
import { propsError } from "@/compartido/lib/accesibilidad";
import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearMoneda } from "@/compartido/lib/formato";
import { LARGO_MAXIMO_NOTA, validarMotivo } from "@/compartido/lib/validaciones";
import { Alert, AlertDescription } from "@/compartido/ui/alert";
import { Button } from "@/compartido/ui/button";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/compartido/ui/dialog";
import { Input } from "@/compartido/ui/input";
import {
  useAnularVenta,
  useFacturacionEnHomologacion,
  useFacturaDeVenta,
  type Venta,
} from "../api/consultas";
import { estadoFactura, textoFactura } from "../lib/factura";
import { detallePagos, parteEnEfectivo } from "../lib/pagos";

/** De dónde sale el efectivo al anular: todo el monto, o solo la parte en efectivo de un pago mixto. */
function avisoEfectivo(venta: Venta): string | null {
  const desde =
    venta.turno_id === null
      ? "sale de la caja de cambio."
      : "sale de la caja del turno si sigue abierto o, si ya cerró, del efectivo del socio del turno.";
  if (venta.medio_pago === "efectivo") return ` Como fue en efectivo, el monto ${desde}`;
  const efectivo = venta.medio_pago === null ? parteEnEfectivo(venta) : 0;
  if (efectivo > 0) {
    return ` Fue un pago mixto (${detallePagos(venta.venta_pagos)}): la parte en efectivo (${formatearMoneda(efectivo)}) ${desde}`;
  }
  return null;
}

/**
 * Anula una venta con motivo (queda quién, cuándo y por qué). El admin, cualquiera; el cajero, solo
 * las suyas de un turno abierto (lo controla la RPC, migración 47). La hoja no vuelve al stock; el
 * efectivo sale del turno abierto o de la caja de cambio (siempre de la caja de cambio en una venta con
 * fecha pasada, que no tiene turno). Si estaba facturada, la nota de crédito queda pendiente y se
 * emite desde la app de facturación (`Facturacion/`): acá solo se avisa. El estado de la factura se
 * vuelve a leer al abrir (`useFacturaDeVenta`) y no se puede confirmar hasta tenerlo: el aviso nunca
 * sale de una lista vieja (la venta pudo facturarse mientras se miraba).
 */
export function DialogoAnularVenta({ venta, onCerrar }: { venta: Venta; onCerrar: () => void }) {
  const anular = useAnularVenta();
  const [motivo, setMotivo] = useState("");
  const [error, setError] = useState<string | undefined>();
  const [errorServidor, setErrorServidor] = useState<string | null>(null);
  const facturaActual = useFacturaDeVenta(venta.id);
  const homologacion = useFacturacionEnHomologacion().data === true;
  // Si la venta ya no se puede leer (null), queda lo de la lista: la anulación la rechaza la BD.
  const factura = facturaActual.isSuccess
    ? estadoFactura(facturaActual.data ?? venta, homologacion)
    : null;
  const revisandoFactura = !facturaActual.isSuccess;

  async function enviar(evento: SubmitEvent<HTMLFormElement>) {
    evento.preventDefault();
    const problema = validarMotivo(motivo);
    setError(problema);
    if (problema || revisandoFactura) return;
    setErrorServidor(null);
    try {
      await anular.mutateAsync({ ventaId: venta.id, motivo: motivo.trim() });
    } catch (e) {
      setErrorServidor(mensajeDeError(e));
      return;
    }
    toast.success(`Venta N° ${String(venta.id)} anulada`);
    if (factura) {
      toast.info(
        `La nota de crédito de la ${textoFactura(factura)} quedó pendiente: se emite desde la app de facturación.`,
      );
    }
    onCerrar();
  }

  return (
    <Dialog
      open
      onOpenChange={(abierto) => {
        if (!abierto && !anular.isPending) onCerrar();
      }}
    >
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Anular venta N° {venta.id}</DialogTitle>
          <DialogDescription>
            {venta.servicio_nombre} · {formatearMoneda(venta.precio)}. Deja de sumar en los totales
            y la hoja de certificado no vuelve al stock.
            {avisoEfectivo(venta)}
            {factura &&
              ` Está facturada (${textoFactura(factura)}): la nota de crédito queda pendiente y se emite desde la app de facturación.`}
          </DialogDescription>
        </DialogHeader>
        <form className="flex flex-col gap-4" onSubmit={(e) => void enviar(e)} noValidate>
          <Campo id="anular-motivo" etiqueta="Motivo" error={error}>
            <Input
              id="anular-motivo"
              autoComplete="off"
              autoFocus
              maxLength={LARGO_MAXIMO_NOTA}
              placeholder="Ej. Se cargó un servicio equivocado"
              value={motivo}
              onChange={(e) => {
                setMotivo(e.target.value);
              }}
              {...propsError("anular-motivo", error)}
            />
          </Campo>
          {facturaActual.isPending && (
            <p className="text-sm text-muted-foreground" role="status">
              Revisando si la venta está facturada…
            </p>
          )}
          {facturaActual.isError && (
            <Alert variant="destructive">
              <AlertDescription className="flex flex-wrap items-center gap-2">
                <span>
                  No se pudo revisar si la venta está facturada:{" "}
                  {mensajeDeError(facturaActual.error)}
                </span>
                <Button
                  type="button"
                  variant="outline"
                  size="sm"
                  disabled={facturaActual.isFetching}
                  onClick={() => void facturaActual.refetch()}
                >
                  Reintentar
                </Button>
              </AlertDescription>
            </Alert>
          )}
          <ErrorFormulario mensaje={errorServidor} />
          <DialogFooter>
            <Button
              type="submit"
              variant="destructive"
              disabled={anular.isPending || revisandoFactura}
            >
              {anular.isPending ? "Anulando…" : "Anular venta"}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
