import { useState, type SubmitEvent } from "react";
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
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/compartido/ui/select";
import { useTraspasoFondos } from "../api/consultas";
import type { Socio } from "../api/socios";
import {
  NOMBRE_CUENTA,
  NOMBRE_FONDO_GENERAL,
  tituloTraspaso,
  type Cuenta,
  type Fondo,
  type SentidoTraspaso,
} from "../lib/fondos";
import { validarMovimiento, type ErroresMovimiento } from "../lib/validaciones";

/**
 * Traspaso entre el fondo de un socio y el fondo general (`traspaso_fondos`, migración 74), en la
 * cuenta de la pestaña (efectivo o transferencia). Desde un socio: "Pasar al fondo general" o "Recibir
 * del fondo general"; desde el general se elige el socio. Si el origen no alcanza, la BD lo rechaza
 * (con el saldo) y se muestra acá.
 */
export function DialogoTraspaso({
  cuenta,
  fondo,
  nombreSocio,
  sentido,
  socios,
  onCerrar,
}: {
  cuenta: Cuenta;
  /** El fondo de la pantalla: `null` = el general (entonces se elige el socio). */
  fondo: Fondo;
  nombreSocio: string | null;
  sentido: SentidoTraspaso;
  /** Socios para elegir cuando el fondo es el general. */
  socios: Socio[];
  onCerrar: () => void;
}) {
  const traspasar = useTraspasoFondos();
  const [socioElegido, setSocioElegido] = useState("");
  const [monto, setMonto] = useState("");
  const [nota, setNota] = useState("");
  const [errores, setErrores] = useState<ErroresMovimiento & { socio?: string }>({});
  const [errorServidor, setErrorServidor] = useState<string | null>(null);
  const unaVez = useEnvioUnico();
  const titulo = tituloTraspaso(fondo, sentido);
  const cuentaTexto = NOMBRE_CUENTA[cuenta].toLowerCase();

  async function enviar() {
    const resultado = validarMovimiento({ monto, nota });
    const socio = fondo ?? (socioElegido === "" ? null : Number(socioElegido));
    const nuevos: ErroresMovimiento & { socio?: string } = { ...(resultado.errores ?? {}) };
    if (socio === null) nuevos.socio = "Elegí el socio.";
    setErrores(nuevos);
    if (!resultado.datos || socio === null) return;
    setErrorServidor(null);
    // Desde el socio "enviar" va al general; desde el general "enviar" va al socio.
    const haciaElGeneral = (fondo !== null) === (sentido === "enviar");
    try {
      await traspasar.mutateAsync({
        cuenta,
        ...resultado.datos,
        desde: haciaElGeneral ? socio : null,
        hacia: haciaElGeneral ? null : socio,
      });
      const nombre = nombreSocio ?? socios.find((s) => s.id === socio)?.nombre ?? "el socio";
      toast.success(
        haciaElGeneral
          ? `${nombre} pasó ${formatearMoneda(resultado.datos.monto)} de ${cuentaTexto} al ${NOMBRE_FONDO_GENERAL.toLowerCase()}.`
          : `El ${NOMBRE_FONDO_GENERAL.toLowerCase()} pasó ${formatearMoneda(resultado.datos.monto)} de ${cuentaTexto} a ${nombre}.`,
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
        // Con la escritura en curso no se cierra (Esc, la X o clic afuera).
        if (!abierto && !traspasar.isPending) onCerrar();
      }}
    >
      <DialogContent>
        <DialogHeader>
          <DialogTitle>
            {titulo} · {NOMBRE_CUENTA[cuenta]}
          </DialogTitle>
          <DialogDescription>
            Sale de {cuentaTexto} del origen y entra a {cuentaTexto} del destino. El origen no puede
            quedar en negativo.
          </DialogDescription>
        </DialogHeader>
        <form
          className="flex flex-col gap-4"
          noValidate
          onSubmit={(e: SubmitEvent<HTMLFormElement>) => {
            e.preventDefault();
            void unaVez(enviar);
          }}
        >
          {fondo === null && (
            <Campo id="traspaso-socio" etiqueta="Socio" error={errores.socio}>
              <Select value={socioElegido} onValueChange={setSocioElegido}>
                <SelectTrigger
                  id="traspaso-socio"
                  className="w-full"
                  {...propsError("traspaso-socio", errores.socio)}
                >
                  <SelectValue placeholder="Elegí el socio" />
                </SelectTrigger>
                <SelectContent>
                  {socios.map((s) => (
                    <SelectItem key={s.id} value={String(s.id)}>
                      {s.nombre}
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </Campo>
          )}
          <Campo id="traspaso-monto" etiqueta="Monto ($)" error={errores.monto}>
            <Input
              id="traspaso-monto"
              inputMode="decimal"
              autoComplete="off"
              autoFocus={fondo !== null}
              value={monto}
              onChange={(e) => {
                setMonto(e.target.value);
              }}
              {...propsError("traspaso-monto", errores.monto)}
            />
          </Campo>
          <Campo id="traspaso-nota" etiqueta="Nota" error={errores.nota}>
            <Input
              id="traspaso-nota"
              autoComplete="off"
              maxLength={LARGO_MAXIMO_NOTA}
              value={nota}
              onChange={(e) => {
                setNota(e.target.value);
              }}
              {...propsError("traspaso-nota", errores.nota)}
            />
          </Campo>
          <ErrorFormulario mensaje={errorServidor} />
          <DialogFooter>
            <Button type="submit" disabled={traspasar.isPending}>
              {traspasar.isPending ? "Guardando…" : titulo}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
