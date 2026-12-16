import type { KeyboardEvent } from "react";
import { formatearMoneda } from "@/compartido/lib/formato";
import { cn } from "@/compartido/lib/utils";
import { Button } from "@/compartido/ui/button";
import { BotonVolverPaso } from "./BotonVolverPaso";

/**
 * Último paso de toda venta: la patente en grande para verificarla, con el servicio, lo que se cobra y
 * cómo. Enter (o el botón) registra; Esc vuelve al paso anterior.
 */
export function PasoConfirmarVenta({
  patente,
  servicio,
  precio,
  medio,
  detalle,
  destacado = null,
  ocupado,
  onConfirmar,
  onVolver,
}: {
  patente: string;
  servicio: string;
  precio: number;
  /** "Efectivo", "QR/Móvil", "Transferencia · …", "Mixto: …" o "Sin cargo". */
  medio: string;
  /** Datos extra (vuelto, condicional al 50%, vuelta de condicional). */
  detalle: string[];
  /**
   * Aviso en grande (transferencia de una empresa): "Pendiente de cobro" en ámbar o "Pagado (ya
   * depositó)" en verde, para que se vea antes de confirmar.
   */
  destacado?: { texto: string; pendiente: boolean } | null;
  ocupado: boolean;
  onConfirmar: () => void;
  onVolver: () => void;
}) {
  return (
    <form
      className="flex flex-col gap-4"
      noValidate
      data-testid="paso-confirmar"
      onSubmit={(e) => {
        e.preventDefault();
        if (!ocupado) onConfirmar();
      }}
      onKeyDown={(e: KeyboardEvent<HTMLFormElement>) => {
        if (e.key === "Escape" && !ocupado) {
          e.preventDefault();
          onVolver();
        }
      }}
    >
      <BotonVolverPaso onVolver={onVolver} />
      <h2 className="text-2xl font-semibold md:text-3xl">Confirmá la venta</h2>
      <p className="text-base text-muted-foreground">Revisá la patente antes de confirmar.</p>
      <p
        className="self-start rounded-lg border-4 border-foreground px-6 py-3 font-mono text-6xl font-bold tracking-widest md:text-8xl"
        data-testid="patente-a-confirmar"
      >
        {patente}
      </p>
      <dl className="grid gap-1 text-2xl">
        <div className="flex flex-wrap gap-x-2">
          <dt className="text-muted-foreground">Servicio:</dt>
          <dd className="font-semibold">{servicio}</dd>
        </div>
        <div className="flex flex-wrap gap-x-2">
          <dt className="text-muted-foreground">Cobra:</dt>
          <dd className="font-semibold tabular-nums">{formatearMoneda(precio)}</dd>
        </div>
        <div className="flex flex-wrap gap-x-2">
          <dt className="text-muted-foreground">Medio:</dt>
          <dd className="font-semibold">{medio}</dd>
        </div>
      </dl>
      {destacado && (
        <p
          className={cn(
            "self-start rounded-lg border-4 px-6 py-3 text-3xl font-bold md:text-4xl",
            destacado.pendiente
              ? "border-amber-500 bg-amber-100 text-amber-950 dark:bg-amber-950 dark:text-amber-100"
              : "border-primary bg-primary/10 text-primary",
          )}
          data-testid="pago-transferencia"
        >
          {destacado.texto}
        </p>
      )}
      {detalle.map((linea) => (
        <p key={linea} className="text-xl">
          {linea}
        </p>
      ))}
      <p className="text-base text-muted-foreground">Enter para confirmar · Esc para volver</p>
      <Button
        type="submit"
        size="lg"
        className="h-14 self-start px-8 text-xl"
        disabled={ocupado}
        autoFocus
      >
        {ocupado ? "Registrando…" : "Confirmar venta"}
      </Button>
    </form>
  );
}
