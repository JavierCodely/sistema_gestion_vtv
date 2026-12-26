import { useState, type SubmitEvent } from "react";
import { toast } from "sonner";
import { Campo } from "@/compartido/componentes/Campo";
import { ErrorFormulario } from "@/compartido/componentes/ErrorFormulario";
import { propsError } from "@/compartido/lib/accesibilidad";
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
import { useMovimientoFondos } from "../api/consultas";
import { useMovimientoEfectivo } from "../api/efectivo";
import {
  descripcionMovimiento,
  fraseCuenta,
  nombreMovimiento,
  type Cuenta,
  type Fondo,
  type TipoMovimientoManual,
} from "../lib/fondos";
import {
  validarMovimiento,
  type ErroresMovimiento,
  type FormularioMovimiento,
} from "../lib/validaciones";
import { useEnvioUnico } from "@/compartido/lib/envio-unico";

/**
 * Movimiento manual de una cuenta de un fondo (fondo/saldo inicial, ingreso o retiro). En el efectivo
 * del fondo general usa `movimiento_efectivo` (devuelve el saldo de la caja de cambio, que se muestra
 * al confirmar); en el resto, `movimiento_fondos` con el socio (migración 74). Los errores de la BD
 * (ej. "No alcanza el saldo…") se muestran en el diálogo.
 */
export function DialogoMovimientoFondos({
  cuenta,
  tipo,
  fondo,
  nombreSocio,
  onCerrar,
}: {
  cuenta: Cuenta;
  tipo: TipoMovimientoManual;
  /** `null` = el fondo general. */
  fondo: Fondo;
  /** Nombre del socio del fondo (`null` en el general). */
  nombreSocio: string | null;
  onCerrar: () => void;
}) {
  const moverEfectivo = useMovimientoEfectivo();
  const moverFondos = useMovimientoFondos();
  const guardando = moverEfectivo.isPending || moverFondos.isPending;
  const [formulario, setFormulario] = useState<FormularioMovimiento>({ monto: "", nota: "" });
  const [errores, setErrores] = useState<ErroresMovimiento>({});
  const [errorServidor, setErrorServidor] = useState<string | null>(null);
  const titulo =
    nombreSocio === null
      ? nombreMovimiento(cuenta, tipo)
      : `${nombreMovimiento(cuenta, tipo)} · ${nombreSocio}`;

  const unaVez = useEnvioUnico();

  async function enviar(evento: SubmitEvent<HTMLFormElement>) {
    evento.preventDefault();
    const resultado = validarMovimiento(formulario);
    setErrores(resultado.errores ?? {});
    if (!resultado.datos) return;
    setErrorServidor(null);
    try {
      if (cuenta === "efectivo" && fondo === null) {
        const movimiento = await moverEfectivo.mutateAsync({ tipo, ...resultado.datos });
        toast.success(
          `${titulo} registrado. Saldo: ${formatearMoneda(movimiento.saldo_resultante)}`,
        );
      } else {
        await moverFondos.mutateAsync({ cuenta, tipo, fondo, ...resultado.datos });
        toast.success(
          `${nombreMovimiento(cuenta, tipo)} registrado en ${fraseCuenta(cuenta, nombreSocio)}.`,
        );
      }
      onCerrar();
    } catch (e) {
      setErrorServidor(mensajeDeError(e));
    }
  }

  return (
    <Dialog
      open
      onOpenChange={(abierto) => {
        // Con la escritura en curso no se cierra (Esc, la X o clic afuera).
        if (!abierto && !guardando) onCerrar();
      }}
    >
      <DialogContent>
        <DialogHeader>
          <DialogTitle>{titulo}</DialogTitle>
          <DialogDescription>{descripcionMovimiento(cuenta, tipo, nombreSocio)}</DialogDescription>
        </DialogHeader>
        <form
          className="flex flex-col gap-4"
          onSubmit={(e) => {
            e.preventDefault();
            void unaVez(() => enviar(e));
          }}
          noValidate
        >
          <Campo id="movimiento-monto" etiqueta="Monto ($)" error={errores.monto}>
            <Input
              id="movimiento-monto"
              inputMode="decimal"
              autoComplete="off"
              autoFocus
              value={formulario.monto}
              onChange={(e) => {
                setFormulario((f) => ({ ...f, monto: e.target.value }));
              }}
              {...propsError("movimiento-monto", errores.monto)}
            />
          </Campo>
          <Campo id="movimiento-nota" etiqueta="Nota" error={errores.nota}>
            <Input
              id="movimiento-nota"
              autoComplete="off"
              maxLength={LARGO_MAXIMO_NOTA}
              value={formulario.nota}
              onChange={(e) => {
                setFormulario((f) => ({ ...f, nota: e.target.value }));
              }}
              {...propsError("movimiento-nota", errores.nota)}
            />
          </Campo>
          <ErrorFormulario mensaje={errorServidor} />
          <DialogFooter>
            <Button type="submit" disabled={guardando}>
              {guardando ? "Guardando…" : "Guardar"}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
