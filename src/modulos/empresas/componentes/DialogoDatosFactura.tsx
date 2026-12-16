import { useState, type SubmitEvent } from "react";
import { toast } from "sonner";
import { Campo } from "@/compartido/componentes/Campo";
import { ErrorFormulario } from "@/compartido/componentes/ErrorFormulario";
import { propsError } from "@/compartido/lib/accesibilidad";
import { useEnvioUnico } from "@/compartido/lib/envio-unico";
import { mensajeDeError } from "@/compartido/lib/errores";
import { hoyEnArgentina } from "@/compartido/lib/formato";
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
import { useActualizarFacturaA, type FacturaA } from "../api/facturas";
import {
  FECHA_MINIMA_FACTURA,
  LARGO_MAXIMO_NUMERO_FACTURA,
  validarDatosFactura,
  type ErroresFactura,
  type FormularioDatosFactura,
} from "../lib/validaciones";

/** Fecha, número y nota de una factura A (`actualizar_factura_a`; también si ya está depositada). */
export function DialogoDatosFactura({
  factura,
  onCerrar,
}: {
  factura: Pick<FacturaA, "id" | "fecha" | "numero" | "nota">;
  onCerrar: () => void;
}) {
  const actualizar = useActualizarFacturaA();
  const [formulario, setFormulario] = useState<FormularioDatosFactura>({
    fecha: factura.fecha,
    numero: factura.numero ?? "",
    nota: factura.nota ?? "",
  });
  const [errores, setErrores] = useState<ErroresFactura>({});
  const [errorServidor, setErrorServidor] = useState<string | null>(null);
  const unaVez = useEnvioUnico();

  async function enviar(evento: SubmitEvent<HTMLFormElement>) {
    evento.preventDefault();
    const resultado = validarDatosFactura(formulario);
    setErrores(resultado.errores ?? {});
    if (!resultado.datos) return;
    setErrorServidor(null);
    try {
      await actualizar.mutateAsync({ facturaId: factura.id, ...resultado.datos });
      toast.success("Datos de la factura guardados.");
      onCerrar();
    } catch (e) {
      setErrorServidor(mensajeDeError(e));
    }
  }

  return (
    <Dialog
      open
      onOpenChange={(abierto) => {
        if (!abierto && !actualizar.isPending) onCerrar();
      }}
    >
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Datos de la factura</DialogTitle>
          <DialogDescription>Fecha, número y nota de la factura A.</DialogDescription>
        </DialogHeader>
        <form
          className="flex flex-col gap-4"
          noValidate
          onSubmit={(e) => {
            e.preventDefault();
            void unaVez(() => enviar(e));
          }}
        >
          <Campo id="datos-factura-fecha" etiqueta="Fecha de la factura" error={errores.fecha}>
            <Input
              id="datos-factura-fecha"
              type="date"
              min={FECHA_MINIMA_FACTURA}
              max={hoyEnArgentina()}
              value={formulario.fecha}
              onChange={(e) => {
                setFormulario((f) => ({ ...f, fecha: e.target.value }));
              }}
              {...propsError("datos-factura-fecha", errores.fecha)}
            />
          </Campo>
          <Campo id="datos-factura-numero" etiqueta="Número (opcional)" error={errores.numero}>
            <Input
              id="datos-factura-numero"
              autoComplete="off"
              maxLength={LARGO_MAXIMO_NUMERO_FACTURA}
              value={formulario.numero}
              onChange={(e) => {
                setFormulario((f) => ({ ...f, numero: e.target.value }));
              }}
              {...propsError("datos-factura-numero", errores.numero)}
            />
          </Campo>
          <Campo id="datos-factura-nota" etiqueta="Nota (opcional)" error={errores.nota}>
            <Input
              id="datos-factura-nota"
              autoComplete="off"
              maxLength={LARGO_MAXIMO_NOTA}
              value={formulario.nota}
              onChange={(e) => {
                setFormulario((f) => ({ ...f, nota: e.target.value }));
              }}
              {...propsError("datos-factura-nota", errores.nota)}
            />
          </Campo>
          <ErrorFormulario mensaje={errorServidor} />
          <DialogFooter>
            <Button type="submit" disabled={actualizar.isPending}>
              {actualizar.isPending ? "Guardando…" : "Guardar"}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
