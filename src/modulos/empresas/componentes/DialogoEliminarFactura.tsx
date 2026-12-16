import { useState } from "react";
import { toast } from "sonner";
import { ErrorFormulario } from "@/compartido/componentes/ErrorFormulario";
import { useEnvioUnico } from "@/compartido/lib/envio-unico";
import { mensajeDeError } from "@/compartido/lib/errores";
import { Button } from "@/compartido/ui/button";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/compartido/ui/dialog";
import { useEliminarFacturaA, type FacturaA } from "../api/facturas";

/**
 * Eliminar una factura A sin depositar (`eliminar_factura_a`): sus ventas vuelven a quedar sin
 * factura y el archivo se borra del almacenamiento.
 */
export function DialogoEliminarFactura({
  factura,
  onCerrar,
}: {
  factura: Pick<FacturaA, "id" | "numero">;
  onCerrar: () => void;
}) {
  const eliminar = useEliminarFacturaA();
  const [error, setError] = useState<string | null>(null);
  const unaVez = useEnvioUnico();
  const nombre = factura.numero ?? `#${String(factura.id)}`;

  async function confirmar() {
    setError(null);
    try {
      const { archivosSinBorrar } = await eliminar.mutateAsync(factura.id);
      if (archivosSinBorrar) {
        toast.warning(
          `Factura ${nombre} eliminada, pero su archivo no se pudo borrar del almacenamiento.`,
        );
      } else {
        toast.success(`Factura ${nombre} eliminada: sus ventas quedan sin factura.`);
      }
      onCerrar();
    } catch (e) {
      setError(mensajeDeError(e));
    }
  }

  return (
    <Dialog
      open
      onOpenChange={(abierto) => {
        if (!abierto && !eliminar.isPending) onCerrar();
      }}
    >
      <DialogContent>
        <DialogHeader>
          <DialogTitle>¿Eliminar la factura {nombre}?</DialogTitle>
          <DialogDescription>
            Sus ventas quedan sin factura (siguen pendientes o cobradas como estaban) y el archivo
            se borra.
          </DialogDescription>
        </DialogHeader>
        <ErrorFormulario mensaje={error} />
        <DialogFooter>
          <Button variant="outline" onClick={onCerrar} disabled={eliminar.isPending}>
            Cancelar
          </Button>
          <Button
            variant="destructive"
            disabled={eliminar.isPending}
            onClick={() => void unaVez(confirmar)}
          >
            {eliminar.isPending ? "Eliminando…" : "Eliminar factura"}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
