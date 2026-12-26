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
import { revisarConteo, revisarConteoQr } from "../lib/conteo-cierre";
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

/** Un conteo del cierre: el campo grande y, al lado, si cuadra, falta o sobra (vista previa). */
function BloqueConteo({
  id,
  etiqueta,
  ayuda,
  valor,
  onCambiar,
  error,
  diferencia,
  testIdDiferencia,
  autoFocus = false,
}: {
  id: string;
  etiqueta: string;
  ayuda: string;
  valor: string;
  onCambiar: (valor: string) => void;
  error: string | undefined;
  diferencia: number | null;
  testIdDiferencia: string;
  autoFocus?: boolean;
}) {
  return (
    <div
      className={cn(
        "flex flex-col gap-2 rounded-lg border-2 p-3",
        diferencia === null && "border-border",
        diferencia === 0 && "border-primary",
        diferencia !== null && diferencia < 0 && "border-destructive",
        diferencia !== null && diferencia > 0 && "border-amber-500",
      )}
    >
      <Label htmlFor={id} className="text-lg font-semibold">
        {etiqueta}
      </Label>
      <div className="grid items-center gap-3 sm:grid-cols-2">
        <Input
          id={id}
          inputMode="decimal"
          autoComplete="off"
          autoFocus={autoFocus}
          maxLength={16}
          placeholder="0"
          className="h-14 text-3xl font-semibold tabular-nums md:h-16 md:text-4xl"
          value={valor}
          onChange={(e) => {
            onCambiar(e.target.value);
          }}
          {...propsError(id, error)}
        />
        <p
          aria-live="polite"
          className={cn(
            "text-3xl font-bold tabular-nums md:text-4xl",
            diferencia === 0 && "text-primary",
            diferencia !== null && diferencia < 0 && "text-destructive",
            diferencia !== null && diferencia > 0 && "text-amber-600 dark:text-amber-400",
          )}
          data-testid={testIdDiferencia}
        >
          {diferencia === null ? "—" : textoDiferencia(diferencia)}
        </p>
      </div>
      {error && (
        <p id={`${id}-error`} className="text-base font-medium text-destructive">
          {error}
        </p>
      )}
      <p className="text-xs text-muted-foreground">{ayuda}</p>
    </div>
  );
}

/** Aviso final con lo que registró la BD (no la vista previa). */
function avisoCierre(titulo: string, efectivo: number, qr: number) {
  if (efectivo === 0 && qr === 0) {
    toast.success(`${titulo}: el efectivo y el QR/Móvil cuadran`);
    return;
  }
  const partes = [
    `efectivo: ${textoDiferencia(efectivo).toLowerCase()}`,
    `QR/Móvil: ${textoDiferencia(qr).toLowerCase()}`,
  ];
  toast.warning(`${titulo} · ${partes.join(" · ")}`);
}

/**
 * Cierra el turno de una caja (solo admin): uno dado o uno elegido de la lista de turnos abiertos.
 * Al elegirlo se ven sus totales en vivo y lo que el sistema espera. Hay dos conteos obligatorios:
 * el **efectivo** del cajón (migraciones 57 y 58: al efectivo del socio del turno —migración 74— va
 * lo contado) y lo que entró por **QR/Móvil** (migración 71: a la transferencia del socio entra lo
 * esperado y, aparte, el faltante o sobrante). Mientras se escribe se ve en grande si cada uno cuadra, falta o sobra (vista previa).
 * La transferencia bancaria no se cuenta: se controla por cliente y depósito.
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
  const [qrContado, setQrContado] = useState("");
  const [mostrarErroresConteo, setMostrarErroresConteo] = useState(false);
  const [error, setError] = useState<string | undefined>();
  const [errorTurno, setErrorTurno] = useState<string | undefined>();
  const [errorServidor, setErrorServidor] = useState<string | null>(null);

  // El elegido tiene que seguir en la lista (otro pudo cerrarlo mientras tanto).
  const turnoElegido = turnos?.find((t) => t.id === elegido);
  const turnoId = turnos ? turnoElegido?.id : destino.turnoId;
  const totales = useTotalesParaCierre(turnoId);
  const revision = revisarConteo(contado, totales.data?.efectivo_en_caja ?? null);
  const revisionQr = revisarConteoQr(qrContado, totales.data?.ventas_qr ?? null);
  const errorContado = mostrarErroresConteo ? (revision.error ?? undefined) : undefined;
  const errorQr = mostrarErroresConteo ? (revisionQr.error ?? undefined) : undefined;

  const unaVez = useEnvioUnico();

  async function enviar() {
    const problema = validarObservaciones(observaciones);
    const faltaTurno =
      turnos && turnoId === undefined ? "Elegí el turno que querés cerrar." : undefined;
    setError(problema);
    setErrorTurno(faltaTurno);
    setMostrarErroresConteo(true);
    if (
      problema ||
      faltaTurno ||
      turnoId === undefined ||
      revision.contado === null ||
      revisionQr.contado === null
    ) {
      return;
    }
    setErrorServidor(null);
    try {
      const turno = await cerrar.mutateAsync({
        observaciones: observaciones.trim(),
        turnoId,
        efectivoContado: revision.contado,
        qrContado: revisionQr.contado,
      });
      const titulo = turnoElegido
        ? `Turno de ${turnoElegido.caja_nombre} cerrado`
        : "Turno cerrado";
      avisoCierre(titulo, turno.diferencia_cierre ?? 0, turno.diferencia_qr ?? 0);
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
            <div className="flex flex-col gap-3">
              {turnoId === undefined ? (
                <p className="rounded-lg border border-dashed p-6 text-center text-lg text-muted-foreground">
                  Elegí la caja para ver sus totales y contar el efectivo y el QR/Móvil.
                </p>
              ) : (
                <>
                  <BloqueConteo
                    id="cierre-efectivo-contado"
                    etiqueta="Efectivo contado en la caja ($)"
                    ayuda="Al efectivo del socio del turno va lo contado; el faltante o sobrante queda registrado aparte."
                    valor={contado}
                    onCambiar={setContado}
                    error={errorContado}
                    diferencia={revision.diferencia}
                    testIdDiferencia="cierre-diferencia"
                    autoFocus
                  />
                  <BloqueConteo
                    id="cierre-qr-contado"
                    etiqueta="Entró por QR/Móvil ($)"
                    ayuda={`Lo que muestra la app del banco o la billetera (0 si no hubo). ${
                      totales.data
                        ? `El sistema espera ${formatearMoneda(totales.data.ventas_qr)}`
                        : "Cargando lo que espera el sistema…"
                    }: a la transferencia del socio entra lo esperado y, aparte, el faltante o sobrante.`}
                    valor={qrContado}
                    onCambiar={setQrContado}
                    error={errorQr}
                    diferencia={revisionQr.diferencia}
                    testIdDiferencia="cierre-diferencia-qr"
                  />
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
