import { useState } from "react";
import { toast } from "sonner";
import { Campo } from "@/compartido/componentes/Campo";
import { ErrorFormulario } from "@/compartido/componentes/ErrorFormulario";
import { propsError } from "@/compartido/lib/accesibilidad";
import { useEnvioUnico } from "@/compartido/lib/envio-unico";
import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearMoneda } from "@/compartido/lib/formato";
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
import { useCerrarTurno, type TurnoAbiertoResumen } from "../api/consultas";
import {
  LARGO_MAXIMO_OBSERVACIONES,
  validarEfectivoContado,
  validarObservaciones,
} from "../lib/validaciones";
import { ElegirTurnoAbierto } from "./ElegirTurnoAbierto";

type Destino =
  /** Cierra ese turno (ej. "Cerrar este turno" en el detalle). */
  | { turnoId: number; turnos?: undefined }
  /** Elige cuál de los turnos abiertos cierra (si hay uno solo, ya queda elegido). */
  | { turnos: TurnoAbiertoResumen[]; turnoId?: undefined };

/** Resultado del conteo para el aviso: la diferencia la calcula la BD (contado − esperado). */
function avisoDeConteo(diferencia: number | null): { texto: string; faltaOSobra: boolean } {
  if (diferencia === null || diferencia === 0)
    return { texto: "el efectivo cuadra", faltaOSobra: false };
  return diferencia < 0
    ? { texto: `faltan ${formatearMoneda(-diferencia)}`, faltaOSobra: true }
    : { texto: `sobran ${formatearMoneda(diferencia)}`, faltaOSobra: true };
}

/**
 * Cierra el turno de una caja (solo admin): uno dado o uno elegido de la lista de turnos abiertos.
 * El conteo del cajón es obligatorio y a ciegas (no se muestra lo esperado): lo contado vuelve a la
 * caja de cambio y la BD guarda el faltante o sobrante (migración 57).
 */
export function DialogoCerrarTurno({
  descripcion,
  onCerrado,
  onCerrar,
  ...destino
}: Destino & {
  descripcion: string;
  onCerrado?: () => void;
  onCerrar: () => void;
}) {
  const cerrar = useCerrarTurno();
  const turnos = destino.turnos;
  const [elegido, setElegido] = useState<number | null>(() =>
    turnos?.length === 1 && turnos[0] ? turnos[0].id : null,
  );
  const [observaciones, setObservaciones] = useState("");
  const [contado, setContado] = useState("");
  const [errorContado, setErrorContado] = useState<string | undefined>();
  const [error, setError] = useState<string | undefined>();
  const [errorTurno, setErrorTurno] = useState<string | undefined>();
  const [errorServidor, setErrorServidor] = useState<string | null>(null);

  // El elegido tiene que seguir en la lista (otro pudo cerrarlo mientras tanto).
  const turnoElegido = turnos?.find((t) => t.id === elegido);
  const turnoId = turnos ? turnoElegido?.id : destino.turnoId;

  const unaVez = useEnvioUnico();

  async function enviar() {
    const problema = validarObservaciones(observaciones);
    const conteo = validarEfectivoContado(contado);
    const faltaTurno =
      turnos && turnoId === undefined ? "Elegí el turno que querés cerrar." : undefined;
    setError(problema);
    setErrorContado(conteo.error);
    setErrorTurno(faltaTurno);
    if (problema || faltaTurno || turnoId === undefined || conteo.valor === undefined) return;
    setErrorServidor(null);
    try {
      const turno = await cerrar.mutateAsync({
        observaciones: observaciones.trim(),
        turnoId,
        efectivoContado: conteo.valor,
      });
      const titulo = turnoElegido
        ? `Turno de ${turnoElegido.caja_nombre} cerrado`
        : "Turno cerrado";
      const aviso = avisoDeConteo(turno.diferencia_cierre);
      if (aviso.faltaOSobra) toast.warning(`${titulo}: ${aviso.texto}`);
      else toast.success(`${titulo}: ${aviso.texto}`);
      onCerrado?.();
      onCerrar();
    } catch (e) {
      setErrorServidor(mensajeDeError(e));
    }
  }

  return (
    <Dialog
      open
      onOpenChange={(abierto) => {
        // Mientras cierra no se descarta: el resultado (o el error) se tiene que ver.
        if (!abierto && !cerrar.isPending) onCerrar();
      }}
    >
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Cerrar turno</DialogTitle>
          <DialogDescription>{descripcion}</DialogDescription>
        </DialogHeader>
        <form
          className="flex flex-col gap-4"
          onSubmit={(e) => {
            e.preventDefault();
            void unaVez(enviar);
          }}
          noValidate
        >
          {turnos && (
            <ElegirTurnoAbierto
              turnos={turnos}
              elegido={turnoElegido?.id ?? null}
              error={errorTurno}
              onElegir={(id) => {
                setElegido(id);
                setErrorTurno(undefined);
              }}
            />
          )}
          <Campo
            id="cierre-efectivo-contado"
            etiqueta="Efectivo contado en la caja ($)"
            error={errorContado}
          >
            <Input
              id="cierre-efectivo-contado"
              inputMode="decimal"
              autoComplete="off"
              autoFocus={!turnos || turnos.length <= 1}
              placeholder="Ej. 50.000"
              value={contado}
              onChange={(e) => {
                setContado(e.target.value);
              }}
              {...propsError("cierre-efectivo-contado", errorContado)}
            />
            <p className="text-xs text-muted-foreground">
              Contá la plata del cajón y escribí cuánto hay: eso vuelve a la caja de cambio. Si no
              coincide con lo que espera el sistema, queda registrado el faltante o el sobrante.
            </p>
          </Campo>
          <Campo id="cierre-observaciones" etiqueta="Observaciones (opcional)" error={error}>
            <textarea
              id="cierre-observaciones"
              rows={3}
              maxLength={LARGO_MAXIMO_OBSERVACIONES}
              className="rounded-md border bg-transparent px-3 py-2 text-sm shadow-xs outline-none focus-visible:ring-[3px] focus-visible:ring-ring/50"
              value={observaciones}
              onChange={(e) => {
                setObservaciones(e.target.value);
              }}
              {...propsError("cierre-observaciones", error)}
            />
          </Campo>
          <ErrorFormulario mensaje={errorServidor} />
          <DialogFooter>
            <Button type="submit" disabled={cerrar.isPending || turnos?.length === 0}>
              {cerrar.isPending ? "Cerrando…" : "Cerrar turno"}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
