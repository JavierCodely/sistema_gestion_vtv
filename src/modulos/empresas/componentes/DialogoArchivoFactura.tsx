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
import {
  useAdjuntarArchivoFacturaA,
  useAdjuntarComprobanteFacturaA,
  type FacturaA,
} from "../api/facturas";
import { CampoArchivo } from "./CampoArchivo";

/**
 * Adjuntar o reemplazar el archivo de una factura A (`que = "factura"`) o el comprobante de su
 * depósito (`que = "comprobante"`, solo si ya está depositada). Se sube el archivo nuevo, se registra
 * y después se borra el anterior; si el anterior no se pudo borrar, lo avisa.
 */
export function DialogoArchivoFactura({
  factura,
  que,
  onCerrar,
}: {
  factura: Pick<FacturaA, "id" | "empresa_id" | "archivo_path" | "comprobante_path">;
  que: "factura" | "comprobante";
  onCerrar: () => void;
}) {
  const adjuntarArchivo = useAdjuntarArchivoFacturaA();
  const adjuntarComprobante = useAdjuntarComprobanteFacturaA();
  const pendiente = adjuntarArchivo.isPending || adjuntarComprobante.isPending;
  const [archivo, setArchivo] = useState<File | null>(null);
  const [error, setError] = useState<string | null>(null);
  const unaVez = useEnvioUnico();
  const yaTiene =
    que === "factura" ? factura.archivo_path !== null : factura.comprobante_path !== null;
  const nombre = que === "factura" ? "la factura" : "el comprobante del depósito";

  async function guardar() {
    if (archivo === null) {
      setError("Elegí el archivo (PDF, JPG, PNG o WEBP, hasta 10 MB).");
      return;
    }
    setError(null);
    try {
      const resultado =
        que === "factura"
          ? await adjuntarArchivo.mutateAsync({ factura, archivo })
          : await adjuntarComprobante.mutateAsync({ factura, comprobante: archivo });
      if (resultado.anteriorSinBorrar) {
        toast.warning(
          `Se guardó ${nombre}, pero el archivo anterior no se pudo borrar del almacenamiento.`,
        );
      } else {
        toast.success(`Se guardó ${nombre}.`);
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
        if (!abierto && !pendiente) onCerrar();
      }}
    >
      <DialogContent>
        <DialogHeader>
          <DialogTitle>
            {yaTiene ? "Reemplazar" : "Adjuntar"} {que === "factura" ? "factura" : "comprobante"}
          </DialogTitle>
          <DialogDescription>
            {yaTiene
              ? `El archivo nuevo reemplaza al anterior de ${nombre}.`
              : `Subí el archivo de ${nombre}.`}
          </DialogDescription>
        </DialogHeader>
        <form
          className="flex flex-col gap-4"
          noValidate
          onSubmit={(e) => {
            e.preventDefault();
            void unaVez(guardar);
          }}
        >
          <CampoArchivo
            etiqueta={que === "factura" ? "Archivo de la factura" : "Comprobante del depósito"}
            deshabilitado={pendiente}
            onCambiar={(nuevo) => {
              setArchivo(nuevo);
              setError(null);
            }}
          />
          <ErrorFormulario mensaje={error} />
          <DialogFooter>
            <Button type="submit" disabled={pendiente}>
              {pendiente ? "Subiendo…" : "Guardar"}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
