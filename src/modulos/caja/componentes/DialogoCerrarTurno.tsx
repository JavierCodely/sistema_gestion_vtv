import { useState } from "react";
import { toast } from "sonner";
import { Campo } from "@/compartido/componentes/Campo";
import { ErrorFormulario } from "@/compartido/componentes/ErrorFormulario";
import { propsError } from "@/compartido/lib/accesibilidad";
import { useEnvioUnico } from "@/compartido/lib/envio-unico";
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
import { Label } from "@/compartido/ui/label";
import { useCerrarTurno, useTotalesParaCierre, type TurnoAbiertoResumen } from "../api/consultas";
import { revisarConteo } from "../lib/conteo-cierre";
import { LARGO_MAXIMO_OBSERVACIONES, validarObservaciones } from "../lib/validaciones";
import { ElegirTurnoAbierto } from "./ElegirTurnoAbierto";
import { ControlTransferencias } from "./ControlTransferencias";
import { TotalesCierre } from "./TotalesCierre";
import { TransferenciasDelTurno } from "./TransferenciasDelTurno";

type Destino =
  /** Cierra ese turno (ej. "Cerrar este turno" en el detalle). */
  | { turnoId: number; turnos?: undefined }
  /** Elige cuál de los turnos abiertos cierra (si hay uno solo, ya queda elegido). */
  | { turnos: TurnoAbiertoResumen[]; turnoId?: undefined };

/** "Cuadra", "Faltan $ X" o "Sobran $ X" para una diferencia (contado − esperado). */
function textoDiferencia(diferencia: number): string {
  if (diferencia === 0) return "Cuadra";
  return diferencia < 0
    ? `Faltan ${formatearMoneda(-diferencia)}`
    : `Sobran ${formatearMoneda(diferencia)}`;
}

/**
 * Cierra el turno de una caja (solo admin): uno dado o uno elegido de la lista de turnos abiertos.
 * Al elegirlo se ven sus totales en vivo y el efectivo que debería haber en el cajón; el conteo es
 * obligatorio y, mientras se escribe, se ve en grande si cuadra, falta o sobra (vista previa). En la
 * caja de cambio queda lo contado y la BD registra el faltante o sobrante (migraciones 57 y 58).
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
  const [mostrarErrorContado, setMostrarErrorContado] = useState(false);
  const [error, setError] = useState<string | undefined>();
  const [errorTurno, setErrorTurno] = useState<string | undefined>();
  const [errorServidor, setErrorServidor] = useState<string | null>(null);

  // El elegido tiene que seguir en la lista (otro pudo cerrarlo mientras tanto).
  const turnoElegido = turnos?.find((t) => t.id === elegido);
  const turnoId = turnos ? turnoElegido?.id : destino.turnoId;
  const totales = useTotalesParaCierre(turnoId);
  const esperado = totales.data?.efectivo_en_caja ?? null;
  const revision = revisarConteo(contado, esperado);
  const errorContado = mostrarErrorContado ? (revision.error ?? undefined) : undefined;

  const unaVez = useEnvioUnico();

  async function enviar() {
    const problema = validarObservaciones(observaciones);
    const faltaTurno =
      turnos && turnoId === undefined ? "Elegí el turno que querés cerrar." : undefined;
    setError(problema);
    setErrorTurno(faltaTurno);
    setMostrarErrorContado(true);
    if (problema || faltaTurno || turnoId === undefined || revision.contado === null) return;
    setErrorServidor(null);
    try {
      const turno = await cerrar.mutateAsync({
        observaciones: observaciones.trim(),
        turnoId,
        efectivoContado: revision.contado,
      });
      const titulo = turnoElegido
        ? `Turno de ${turnoElegido.caja_nombre} cerrado`
        : "Turno cerrado";
      // La diferencia del aviso es la que registró la BD, no la vista previa.
      const diferencia = turno.diferencia_cierre ?? 0;
      if (diferencia === 0) toast.success(`${titulo}: el efectivo cuadra`);
      else toast.warning(`${titulo}: ${textoDiferencia(diferencia).toLowerCase()}`);
      onCerrado?.();
      onCerrar();
    } catch (e) {
      setErrorServidor(mensajeDeError(e));
    }
  }

  const diferencia = revision.diferencia;

  return (
    <Dialog
      open
      onOpenChange={(abierto) => {
        // Mientras cierra no se descarta: el resultado (o el error) se tiene que ver.
        if (!abierto && !cerrar.isPending) onCerrar();
      }}
    >
      {/* Ocupa toda la pantalla y reparte en dos columnas para que todo entre sin scroll (en el celular,
          una columna: ahí sí puede hacer falta). */}
      <DialogContent className="flex h-[calc(100svh-2rem)] flex-col gap-4 sm:max-w-[calc(100%-2rem)] md:p-6 max-md:overflow-y-auto">
        <DialogHeader>
          <DialogTitle className="text-2xl">Cerrar turno</DialogTitle>
          <DialogDescription>{descripcion}</DialogDescription>
        </DialogHeader>
        <form
          className="flex min-h-0 flex-1 flex-col gap-4"
          onSubmit={(e) => {
            e.preventDefault();
            void unaVez(enviar);
          }}
          noValidate
        >
          <div className="grid min-h-0 flex-1 gap-6 md:grid-cols-2">
            <div className="flex min-h-0 flex-col gap-4">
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
              {turnoId !== undefined && (
                <TotalesCierre
                  totales={totales.data}
                  cargando={totales.isPending}
                  error={totales.error}
                />
              )}
              {turnoId !== undefined && <TransferenciasDelTurno turnoId={turnoId} compacto />}
              {turnoId !== undefined && <ControlTransferencias turnoId={turnoId} boton />}
            </div>
            <div className="flex flex-col gap-4">
              {turnoId === undefined ? (
                <p className="rounded-lg border border-dashed p-6 text-center text-lg text-muted-foreground">
                  Elegí la caja para ver sus totales y contar el efectivo.
                </p>
              ) : (
                <>
                  <div className="flex flex-col gap-2">
                    <Label htmlFor="cierre-efectivo-contado" className="text-xl font-semibold">
                      Efectivo contado en la caja ($)
                    </Label>
                    <Input
                      id="cierre-efectivo-contado"
                      inputMode="decimal"
                      autoComplete="off"
                      autoFocus
                      maxLength={16}
                      placeholder="0"
                      className="h-16 text-4xl font-semibold tabular-nums md:h-20 md:text-5xl"
                      value={contado}
                      onChange={(e) => {
                        setContado(e.target.value);
                      }}
                      {...propsError("cierre-efectivo-contado", errorContado)}
                    />
                    {errorContado && (
                      <p
                        id="cierre-efectivo-contado-error"
                        className="text-base font-medium text-destructive"
                      >
                        {errorContado}
                      </p>
                    )}
                  </div>
                  <div
                    className={cn(
                      "rounded-lg border-2 p-4",
                      diferencia === null && "border-border",
                      diferencia === 0 && "border-primary",
                      diferencia !== null && diferencia < 0 && "border-destructive",
                      diferencia !== null && diferencia > 0 && "border-amber-500",
                    )}
                    aria-live="polite"
                  >
                    <p className="text-base text-muted-foreground">Diferencia con lo esperado</p>
                    <p
                      className={cn(
                        "text-4xl font-bold tabular-nums md:text-5xl",
                        diferencia === 0 && "text-primary",
                        diferencia !== null && diferencia < 0 && "text-destructive",
                        diferencia !== null &&
                          diferencia > 0 &&
                          "text-amber-600 dark:text-amber-400",
                      )}
                      data-testid="cierre-diferencia"
                    >
                      {diferencia === null ? "—" : textoDiferencia(diferencia)}
                    </p>
                    <p className="text-xs text-muted-foreground">
                      En la caja de cambio queda lo contado; el faltante o sobrante queda registrado
                      aparte.
                    </p>
                  </div>
                  <Campo
                    id="cierre-observaciones"
                    etiqueta="Observaciones (opcional)"
                    error={error}
                  >
                    <textarea
                      id="cierre-observaciones"
                      rows={2}
                      maxLength={LARGO_MAXIMO_OBSERVACIONES}
                      className="rounded-md border bg-transparent px-3 py-2 text-sm shadow-xs outline-none focus-visible:ring-[3px] focus-visible:ring-ring/50"
                      value={observaciones}
                      onChange={(e) => {
                        setObservaciones(e.target.value);
                      }}
                      {...propsError("cierre-observaciones", error)}
                    />
                  </Campo>
                </>
              )}
            </div>
          </div>
          <ErrorFormulario mensaje={errorServidor} />
          <DialogFooter>
            <Button
              type="submit"
              size="lg"
              className="h-12 px-8 text-lg"
              disabled={cerrar.isPending || turnos?.length === 0}
            >
              {cerrar.isPending ? "Cerrando…" : "Cerrar turno"}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
