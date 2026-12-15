import type { ReactNode } from "react";
import { esTextoLargo, LARGO_TEXTO_CORTO } from "@/compartido/lib/texto-largo";
import { cn } from "@/compartido/lib/utils";
import { Button } from "@/compartido/ui/button";
import {
  Dialog,
  DialogClose,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from "@/compartido/ui/dialog";

export interface DetalleTexto {
  etiqueta: string;
  valor: ReactNode;
}

/**
 * Texto libre de una tabla (nota, descripción, motivo). Corto: tal cual. Largo: una sola línea con
 * "…" que no agranda la fila; al tocarlo abre una ventana con el texto completo y, si se pasan,
 * los demás datos del movimiento (`detalles`). Sin texto: "—".
 */
export function TextoLargo({
  texto,
  titulo,
  detalles,
  className,
}: {
  texto: string | null | undefined;
  /** Título de la ventana, ej. "Nota del gasto". */
  titulo: string;
  detalles?: DetalleTexto[];
  className?: string;
}) {
  if (!texto) return <span className={className}>—</span>;
  if (!esTextoLargo(texto)) return <span className={cn("break-words", className)}>{texto}</span>;

  return (
    <Dialog>
      <DialogTrigger asChild>
        <button
          type="button"
          title={texto}
          aria-label={`${titulo}: ${texto.slice(0, LARGO_TEXTO_CORTO)}… (ver completo)`}
          className={cn(
            "block max-w-full cursor-pointer truncate text-left underline decoration-dotted underline-offset-4 hover:decoration-solid focus-visible:rounded-sm focus-visible:ring-2 focus-visible:ring-ring focus-visible:outline-none md:max-w-64",
            className,
          )}
        >
          {texto}
        </button>
      </DialogTrigger>
      {/* Un solo "Cerrar", grande y abajo (cómodo en el celular); Esc y tocar afuera también cierran. */}
      <DialogContent className="sm:max-w-lg" showCloseButton={false}>
        <DialogHeader>
          <DialogTitle>{titulo}</DialogTitle>
          <DialogDescription className="sr-only">Texto completo y detalle.</DialogDescription>
        </DialogHeader>
        {detalles && detalles.length > 0 && (
          <dl className="grid grid-cols-[auto_1fr] gap-x-4 gap-y-1 text-sm">
            {detalles.map((d) => (
              <div key={d.etiqueta} className="contents">
                <dt className="text-muted-foreground">{d.etiqueta}</dt>
                <dd className="min-w-0 break-words">{d.valor}</dd>
              </div>
            ))}
          </dl>
        )}
        <p
          className="max-h-[50svh] overflow-y-auto rounded-md border bg-muted/40 p-3 break-words whitespace-pre-wrap"
          data-testid="texto-completo"
        >
          {texto}
        </p>
        <DialogFooter>
          <DialogClose asChild>
            <Button variant="outline">Cerrar</Button>
          </DialogClose>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
