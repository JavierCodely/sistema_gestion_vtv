import { useLayoutEffect, useRef, useState, type SubmitEvent } from "react";
import { toast } from "sonner";
import { Campo } from "@/compartido/componentes/Campo";
import { Cargando } from "@/compartido/componentes/Cargando";
import { ErrorFormulario } from "@/compartido/componentes/ErrorFormulario";
import { propsError } from "@/compartido/lib/accesibilidad";
import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearMoneda } from "@/compartido/lib/formato";
import { cn } from "@/compartido/lib/utils";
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
import { useSocios } from "@/modulos/fondos/api/socios";
import { useAbrirTurno, useCajasParaTurno } from "../api/consultas";
import { CAMPO_GRANDE } from "../lib/estilos";
import {
  validarAperturaTurno,
  type ErroresAperturaTurno,
  type FormularioAperturaTurno,
} from "../lib/validaciones";
import { conPuntosDeMiles } from "../lib/vuelto";

/** Opciones de las listas de caja y cuenta: grandes como el resto del modal. */
const OPCION_GRANDE = "py-3 pl-3 text-lg";

/**
 * Apertura de turno (solo admin): una caja libre, el **socio** al que va la plata del turno (migración
 * 74) y el efectivo inicial para cambio, que sale del efectivo de ese socio. No se elige quién atiende:
 * el turno es de la caja y cualquier usuario activo trabaja en ella (migración 33). Ya queda elegida
 * la primera caja libre (orden de `cajas_para_turno`) y, si hay un solo socio activo, ese socio; se
 * pueden cambiar. Después de abrir se queda donde está. El efectivo inicial acepta solo dígitos (pesos
 * enteros) y pone el punto de miles mientras se escribe.
 */
export function DialogoAbrirTurno({ onCerrar }: { onCerrar: () => void }) {
  const cajas = useCajasParaTurno();
  const socios = useSocios();
  const abrir = useAbrirTurno();
  const [formulario, setFormulario] = useState<FormularioAperturaTurno>({
    cajaId: "",
    socioId: "",
    efectivoInicial: "",
  });
  const [errores, setErrores] = useState<ErroresAperturaTurno>({});
  const [errorServidor, setErrorServidor] = useState<string | null>(null);
  const campoEfectivo = useRef<HTMLInputElement>(null);
  // Cuántos dígitos quedaban a la izquierda del cursor: al poner o sacar puntos, el cursor no salta.
  const digitosAntesDelCursor = useRef<number | null>(null);

  useLayoutEffect(() => {
    const campo = campoEfectivo.current;
    const digitos = digitosAntesDelCursor.current;
    if (!campo || digitos === null || document.activeElement !== campo) return;
    digitosAntesDelCursor.current = null;
    let posicion = 0;
    for (let vistos = 0; posicion < campo.value.length && vistos < digitos; posicion++) {
      if (/\d/.test(campo.value.charAt(posicion))) vistos++;
    }
    campo.setSelectionRange(posicion, posicion);
  }, [formulario.efectivoInicial]);

  function cambiar<K extends keyof FormularioAperturaTurno>(
    clave: K,
    valor: FormularioAperturaTurno[K],
  ) {
    setFormulario((actual) => ({ ...actual, [clave]: valor }));
  }

  const cajasLibres = cajas.data?.filter((c) => !c.ocupada) ?? [];
  // Queda elegida la primera caja libre, salvo que se haya elegido otra que siga libre (si la
  // elegida se ocupó mientras tanto, vuelve a la primera libre).
  const cajaId = cajasLibres.some((c) => String(c.id) === formulario.cajaId)
    ? formulario.cajaId
    : (cajasLibres[0]?.id.toString() ?? "");
  const sinCajas = cajasLibres.length === 0;
  const sociosActivos = socios.data?.filter((s) => s.activo) ?? [];
  // Con un solo socio activo ya queda elegido; si el elegido se desactivó, hay que elegir de nuevo.
  const socioId = sociosActivos.some((s) => String(s.id) === formulario.socioId)
    ? formulario.socioId
    : sociosActivos.length === 1 && sociosActivos[0]
      ? String(sociosActivos[0].id)
      : "";
  const socioElegido = sociosActivos.find((s) => String(s.id) === socioId);
  const sinSocios = socios.isSuccess && sociosActivos.length === 0;

  async function enviar(evento: SubmitEvent<HTMLFormElement>) {
    evento.preventDefault();
    const resultado = validarAperturaTurno({ ...formulario, cajaId, socioId });
    setErrores(resultado.errores ?? {});
    if (!resultado.datos) return;
    setErrorServidor(null);
    try {
      const datos = resultado.datos;
      await abrir.mutateAsync(datos);
      const nombreCaja = cajas.data?.find((c) => c.id === datos.cajaId)?.nombre ?? "";
      const nombreSocio = socios.data?.find((s) => s.id === datos.socioId)?.nombre ?? "";
      toast.success(
        `Turno abierto en “${nombreCaja}” para ${nombreSocio} con ${formatearMoneda(datos.efectivoInicial)} de efectivo inicial`,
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
        if (!abierto) onCerrar();
      }}
    >
      <DialogContent className="gap-6 p-6 sm:max-w-2xl">
        <DialogHeader>
          <DialogTitle className="text-2xl">Abrir turno</DialogTitle>
          <DialogDescription className="text-base">
            Cualquier cajero o administrador va a poder vender en la caja abierta. Toda la plata del
            turno va al socio elegido. El efectivo inicial es el dinero para cambio con el que
            arranca: sale del efectivo del socio y, al cerrar el turno, vuelve a él con las ventas
            en efectivo menos los gastos en efectivo.
          </DialogDescription>
        </DialogHeader>
        {cajas.isPending || socios.isPending ? (
          <Cargando texto="Cargando cajas y socios…" />
        ) : cajas.isError ? (
          <ErrorFormulario mensaje={mensajeDeError(cajas.error)} />
        ) : socios.isError ? (
          <ErrorFormulario mensaje={mensajeDeError(socios.error)} />
        ) : (
          <form
            className="flex flex-col gap-5 text-base [&_label]:text-lg"
            onSubmit={(e) => void enviar(e)}
            noValidate
          >
            <Campo
              id="turno-caja"
              etiqueta="Caja"
              error={
                errores.cajaId ??
                (sinCajas
                  ? "No hay cajas libres: todas tienen un turno abierto o no hay cajas activas. Cerrá un turno o activá una caja en Cajas."
                  : undefined)
              }
            >
              <Select
                disabled={sinCajas}
                value={cajaId}
                onValueChange={(valor) => {
                  cambiar("cajaId", valor);
                }}
              >
                <SelectTrigger
                  id="turno-caja"
                  className="h-14! w-full text-lg"
                  {...propsError("turno-caja", errores.cajaId)}
                >
                  <SelectValue placeholder={sinCajas ? "No hay cajas libres" : "Elegí una caja"} />
                </SelectTrigger>
                <SelectContent>
                  {cajasLibres.map((c) => (
                    <SelectItem key={c.id} value={String(c.id)} className={OPCION_GRANDE}>
                      {c.nombre}
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </Campo>
            <Campo
              id="turno-socio"
              etiqueta="¿Qué cuenta?"
              error={
                errores.socioId ??
                (sinSocios
                  ? "No hay socios activos: creá uno en Socios y cargale el efectivo en Fondos."
                  : undefined)
              }
            >
              <Select
                disabled={sinSocios}
                value={socioId}
                onValueChange={(valor) => {
                  cambiar("socioId", valor);
                }}
              >
                <SelectTrigger
                  id="turno-socio"
                  className="h-14! w-full text-lg"
                  {...propsError("turno-socio", errores.socioId)}
                >
                  <SelectValue
                    placeholder={sinSocios ? "No hay socios activos" : "Elegí la cuenta"}
                  />
                </SelectTrigger>
                <SelectContent>
                  {sociosActivos.map((s) => (
                    <SelectItem key={s.id} value={String(s.id)} className={OPCION_GRANDE}>
                      {s.nombre}
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </Campo>
            {socioElegido && (
              <p className="-mt-2 text-base text-muted-foreground" data-testid="efectivo-socio">
                Efectivo de {socioElegido.nombre}: {formatearMoneda(socioElegido.saldo_efectivo)}
              </p>
            )}
            <Campo
              id="turno-efectivo"
              etiqueta="Efectivo inicial ($)"
              error={errores.efectivoInicial}
            >
              <Input
                ref={campoEfectivo}
                id="turno-efectivo"
                inputMode="numeric"
                autoComplete="off"
                autoFocus
                maxLength={15}
                placeholder="50.000"
                className={cn(CAMPO_GRANDE, "tabular-nums")}
                value={formulario.efectivoInicial}
                onChange={(e) => {
                  const { value, selectionStart } = e.target;
                  digitosAntesDelCursor.current = value
                    .slice(0, selectionStart ?? value.length)
                    .replace(/\D/g, "").length;
                  cambiar("efectivoInicial", conPuntosDeMiles(value));
                }}
                {...propsError("turno-efectivo", errores.efectivoInicial)}
              />
            </Campo>
            <ErrorFormulario mensaje={errorServidor} />
            <DialogFooter>
              <Button
                type="submit"
                size="lg"
                className="h-12 px-8 text-lg"
                disabled={abrir.isPending || sinCajas || sinSocios}
              >
                {abrir.isPending ? "Abriendo…" : "Abrir turno"}
              </Button>
            </DialogFooter>
          </form>
        )}
      </DialogContent>
    </Dialog>
  );
}
