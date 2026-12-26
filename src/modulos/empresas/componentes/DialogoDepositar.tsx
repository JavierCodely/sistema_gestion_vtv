import { nombreFacturaA } from "@/compartido/lib/factura-a";
import { useState } from "react";
import { toast } from "sonner";
import { Campo } from "@/compartido/componentes/Campo";
import { ErrorFormulario } from "@/compartido/componentes/ErrorFormulario";
import { propsError } from "@/compartido/lib/accesibilidad";
import { useEnvioUnico } from "@/compartido/lib/envio-unico";
import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearMoneda } from "@/compartido/lib/formato";
import { LARGO_MAXIMO_NOTA } from "@/compartido/lib/validaciones";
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
import { useMarcarFacturaADepositada, type FacturaA } from "../api/facturas";
import { validarNotaOpcional } from "../lib/validaciones";
import { CampoArchivo } from "./CampoArchivo";

/**
 * "Depositado" (`marcar_factura_a_depositada`): la empresa pagó la factura. Cobra sus ventas
 * pendientes (una fila "Depósito" en Fondos › Transferencia por lo que cobró). El comprobante es
 * opcional (se puede adjuntar después) y la nota también.
 */
export function DialogoDepositar({
  factura,
  onCerrar,
}: {
  factura: Pick<FacturaA, "id" | "empresa_id" | "numero" | "pendiente" | "cantidad_pendientes">;
  onCerrar: () => void;
}) {
  const depositar = useMarcarFacturaADepositada();
  const [comprobante, setComprobante] = useState<File | null>(null);
  const [nota, setNota] = useState("");
  const [errorNota, setErrorNota] = useState<string | undefined>();
  const [errorServidor, setErrorServidor] = useState<string | null>(null);
  const unaVez = useEnvioUnico();

  async function guardar() {
    const problema = validarNotaOpcional(nota);
    setErrorNota(problema);
    if (problema) return;
    setErrorServidor(null);
    try {
      await depositar.mutateAsync({
        factura,
        comprobante,
        nota: nota.trim() === "" ? null : nota.trim(),
      });
      toast.success(
        `${nombreFacturaA(factura.numero, factura.id)} depositada: el cobro quedó en Fondos › Transferencia.`,
      );
      onCerrar();
    } catch (e) {
      setErrorServidor(mensajeDeError(e));
    }
  }

  return (
    <Dialog
      open
      onOpenChange={(abierto) => {
        if (!abierto && !depositar.isPending) onCerrar();
      }}
    >
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Marcar como depositada</DialogTitle>
          <DialogDescription>
            {(factura.cantidad_pendientes ?? 0) > 0
              ? `Se cobran ${String(factura.cantidad_pendientes)} ventas pendientes por ${formatearMoneda(factura.pendiente)} y entran a Fondos › Transferencia.`
              : "Sus ventas ya estaban cobradas: se marca depositada sin movimiento de dinero."}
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
            etiqueta="Comprobante del depósito (opcional)"
            deshabilitado={depositar.isPending}
            onCambiar={setComprobante}
          />
          <Campo id="deposito-nota" etiqueta="Nota (opcional)" error={errorNota}>
            <Input
              id="deposito-nota"
              autoComplete="off"
              maxLength={LARGO_MAXIMO_NOTA}
              value={nota}
              onChange={(e) => {
                setNota(e.target.value);
              }}
              {...propsError("deposito-nota", errorNota)}
            />
          </Campo>
          <ErrorFormulario mensaje={errorServidor} />
          <DialogFooter>
            <Button type="submit" disabled={depositar.isPending}>
              {depositar.isPending ? "Guardando…" : "Depositado"}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
