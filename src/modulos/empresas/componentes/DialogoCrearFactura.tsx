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
import { useCrearFacturaA, type VentaDeEmpresa } from "../api/facturas";
import {
  FECHA_MINIMA_FACTURA,
  LARGO_MAXIMO_NUMERO_FACTURA,
  validarDatosFactura,
  type ErroresFactura,
  type FormularioDatosFactura,
} from "../lib/validaciones";
import { CampoArchivo } from "./CampoArchivo";
import { SelectorVentas } from "./SelectorVentas";

/**
 * Crear una factura A con varias ventas por transferencia de la empresa (sin factura todavía): fecha
 * (hoy por defecto), número y nota opcionales y el archivo (PDF o imagen) opcional. Con archivo,
 * primero se sube y después se registra; si la BD rechaza, el archivo se borra.
 */
export function DialogoCrearFactura({
  empresaId,
  razonSocial,
  ventas,
  onCerrar,
}: {
  empresaId: number;
  razonSocial: string;
  ventas: VentaDeEmpresa[];
  onCerrar: () => void;
}) {
  const crear = useCrearFacturaA();
  const [elegidas, setElegidas] = useState<Set<number>>(
    () => new Set(ventas.filter((v) => !v.anulada).map((v) => v.id)),
  );
  const [formulario, setFormulario] = useState<FormularioDatosFactura>(() => ({
    fecha: hoyEnArgentina(),
    numero: "",
    nota: "",
  }));
  const [archivo, setArchivo] = useState<File | null>(null);
  const [errores, setErrores] = useState<ErroresFactura>({});
  const [errorServidor, setErrorServidor] = useState<string | null>(null);
  const unaVez = useEnvioUnico();

  async function enviar(evento: SubmitEvent<HTMLFormElement>) {
    evento.preventDefault();
    const resultado = validarDatosFactura(formulario);
    const nuevos: ErroresFactura = { ...resultado.errores };
    if (elegidas.size === 0) nuevos.ventas = "Elegí al menos una venta para la factura.";
    setErrores(nuevos);
    if (!resultado.datos || elegidas.size === 0) return;
    setErrorServidor(null);
    try {
      const factura = await crear.mutateAsync({
        empresaId,
        ventaIds: [...elegidas],
        archivo,
        ...resultado.datos,
      });
      toast.success(`Factura A ${factura.numero ?? `#${String(factura.id)}`} creada.`);
      onCerrar();
    } catch (e) {
      setErrorServidor(mensajeDeError(e));
    }
  }

  return (
    <Dialog
      open
      onOpenChange={(abierto) => {
        if (!abierto && !crear.isPending) onCerrar();
      }}
    >
      <DialogContent className="max-h-[90svh] overflow-y-auto sm:max-w-2xl">
        <DialogHeader>
          <DialogTitle>Nueva factura A</DialogTitle>
          <DialogDescription>
            {razonSocial}: elegí las ventas que entran en la factura.
          </DialogDescription>
        </DialogHeader>
        <form
          className="flex flex-col gap-4"
          noValidate
          onSubmit={(e) => {
            e.preventDefault();
            void unaVez(() => enviar(e));
          }}
        >
          <SelectorVentas
            idBase="crear-factura"
            ventas={ventas}
            elegidas={elegidas}
            onCambiar={(nuevas) => {
              setElegidas(nuevas);
              setErrores((e) => ({ ...e, ventas: undefined }));
            }}
          />
          {errores.ventas && (
            <p role="alert" className="text-sm text-destructive">
              {errores.ventas}
            </p>
          )}
          <div className="grid gap-4 sm:grid-cols-2">
            <Campo id="factura-fecha" etiqueta="Fecha de la factura" error={errores.fecha}>
              <Input
                id="factura-fecha"
                type="date"
                min={FECHA_MINIMA_FACTURA}
                max={hoyEnArgentina()}
                value={formulario.fecha}
                onChange={(e) => {
                  setFormulario((f) => ({ ...f, fecha: e.target.value }));
                }}
                {...propsError("factura-fecha", errores.fecha)}
              />
            </Campo>
            <Campo id="factura-numero" etiqueta="Número (opcional)" error={errores.numero}>
              <Input
                id="factura-numero"
                autoComplete="off"
                maxLength={LARGO_MAXIMO_NUMERO_FACTURA}
                placeholder="00003-00000123"
                value={formulario.numero}
                onChange={(e) => {
                  setFormulario((f) => ({ ...f, numero: e.target.value }));
                }}
                {...propsError("factura-numero", errores.numero)}
              />
            </Campo>
          </div>
          <Campo id="factura-nota" etiqueta="Nota (opcional)" error={errores.nota}>
            <Input
              id="factura-nota"
              autoComplete="off"
              maxLength={LARGO_MAXIMO_NOTA}
              value={formulario.nota}
              onChange={(e) => {
                setFormulario((f) => ({ ...f, nota: e.target.value }));
              }}
              {...propsError("factura-nota", errores.nota)}
            />
          </Campo>
          <CampoArchivo
            etiqueta="Archivo de la factura (opcional)"
            deshabilitado={crear.isPending}
            onCambiar={setArchivo}
          />
          <ErrorFormulario mensaje={errorServidor} />
          <DialogFooter>
            <Button type="submit" disabled={crear.isPending || ventas.length === 0}>
              {crear.isPending ? (archivo ? "Subiendo…" : "Guardando…") : "Crear factura"}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
