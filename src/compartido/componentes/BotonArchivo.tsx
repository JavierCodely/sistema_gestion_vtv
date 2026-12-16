import { Download, ExternalLink } from "lucide-react";
import { useState } from "react";
import { toast } from "sonner";
import { urlFirmada } from "@/compartido/lib/archivos";
import { mensajeDeError } from "@/compartido/lib/errores";
import { Button } from "@/compartido/ui/button";

/**
 * "Ver" y "Descargar" de un archivo privado del bucket `facturas-a` (factura A o comprobante de
 * depósito): piden una URL firmada que vale unos minutos. "Ver" abre la ventana en el mismo clic
 * (si se abriera después de esperar la URL, el navegador la bloquearía) y le pone la dirección al
 * llegar. `nombre` arma el nombre accesible ("Ver la factura", "Descargar la factura").
 */
export function BotonArchivo({ path, nombre }: { path: string; nombre: string }) {
  const [abriendo, setAbriendo] = useState(false);

  async function ver() {
    const ventana = window.open("", "_blank");
    setAbriendo(true);
    try {
      const url = await urlFirmada(path);
      if (ventana) {
        ventana.opener = null;
        ventana.location.href = url;
      } else {
        toast.error(
          "El navegador bloqueó la ventana nueva: permití las ventanas emergentes de este sitio.",
        );
      }
    } catch (e) {
      ventana?.close();
      toast.error(mensajeDeError(e));
    } finally {
      setAbriendo(false);
    }
  }

  async function descargar() {
    setAbriendo(true);
    try {
      const url = await urlFirmada(path, { descargar: true });
      const enlace = document.createElement("a");
      enlace.href = url;
      enlace.rel = "noopener";
      document.body.append(enlace);
      enlace.click();
      enlace.remove();
    } catch (e) {
      toast.error(mensajeDeError(e));
    } finally {
      setAbriendo(false);
    }
  }

  return (
    <span className="inline-flex flex-wrap gap-1">
      <Button
        type="button"
        variant="outline"
        size="sm"
        disabled={abriendo}
        aria-label={`Ver ${nombre}`}
        onClick={() => void ver()}
      >
        <ExternalLink aria-hidden />
        Ver
      </Button>
      <Button
        type="button"
        variant="ghost"
        size="sm"
        disabled={abriendo}
        aria-label={`Descargar ${nombre}`}
        onClick={() => void descargar()}
      >
        <Download aria-hidden />
        Descargar
      </Button>
    </span>
  );
}
