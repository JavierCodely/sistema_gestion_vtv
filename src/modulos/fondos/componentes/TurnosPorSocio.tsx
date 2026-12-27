import { useState } from "react";
import { Link } from "react-router";
import { Cargando } from "@/compartido/componentes/Cargando";
import { DiferenciaCierre } from "@/compartido/componentes/DiferenciaCierre";
import { FiltroPeriodo } from "@/compartido/componentes/FiltroPeriodo";
import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearDia } from "@/compartido/lib/formato";
import { periodoActual, rangoDePeriodo, type Periodo } from "@/compartido/lib/periodo";
import type { RangoFechas } from "@/compartido/lib/rango-fechas";
import { Alert, AlertDescription } from "@/compartido/ui/alert";
import { Badge } from "@/compartido/ui/badge";
import { Button } from "@/compartido/ui/button";
import { Label } from "@/compartido/ui/label";
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/compartido/ui/select";
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/compartido/ui/table";
import { useTurnosDeSocios, type Socio, type TurnoDeSocio } from "../api/socios";
import { horaArgentina, nombreDelDia } from "../lib/fondos";

const TODOS = "todos";

/**
 * Importe sin el signo "$" (el encabezado dice "($)"): así entran dos tablas por fila. Solo visual:
 * los montos ya vienen calculados por la BD.
 */
const importe = new Intl.NumberFormat("es-AR", {
  minimumFractionDigits: 2,
  maximumFractionDigits: 2,
});

/** Un monto que puede no estar (turno abierto, cierre anterior al conteo): "—". */
function Monto({ valor }: { valor: number | null }) {
  return <>{valor === null ? "—" : importe.format(valor)}</>;
}

/** Celdas compactas: dos tablas tienen que entrar una al lado de la otra sin desplazarse. */
const CELDA = "px-1 py-1.5 text-[11px] leading-tight";
// Los montos no se parten; la diferencia ("Faltan $ 500,00") sí baja de renglón.
const NUMERO = `${CELDA} text-right tabular-nums whitespace-normal`;
const ENCABEZADO = "h-auto px-1 py-1.5 text-[11px] leading-tight whitespace-normal";

function FilaTurno({ turno }: { turno: TurnoDeSocio }) {
  const abierto = turno.abierto === true;
  const id = turno.id;
  const pendiente = abierto
    ? turno.ventas_transferencia_pendiente
    : turno.total_transferencia_pendiente;
  return (
    <TableRow data-testid={`turno-socio-${String(id)}`}>
      <TableCell data-label="Fecha" className={CELDA}>
        <Link
          to={`/admin/ventas/turnos/${String(id)}`}
          aria-label={`Ver el turno #${String(id)} de ${turno.caja_nombre}`}
          className="font-medium underline-offset-4 hover:underline"
        >
          {turno.fecha_apertura ? (
            <>
              <span className="block">{nombreDelDia(turno.fecha_apertura)}</span>
              <span className="block text-muted-foreground">
                {formatearDia(turno.fecha_apertura)}
              </span>
            </>
          ) : (
            "—"
          )}
        </Link>
      </TableCell>
      <TableCell data-label="Apertura" className={CELDA}>
        {turno.abierto_en ? horaArgentina(turno.abierto_en) : "—"}
        {abierto && <span className="block text-muted-foreground">Abierto</span>}
      </TableCell>
      <TableCell data-label="Efectivo esperado ($)" className={NUMERO}>
        <Monto valor={abierto ? turno.efectivo_en_caja : turno.efectivo_esperado} />
        {abierto && <span className="block text-muted-foreground">en vivo</span>}
      </TableCell>
      <TableCell
        data-label="Efectivo contado ($)"
        className={NUMERO}
        data-testid={`turno-socio-contado-${String(id)}`}
      >
        <Monto valor={abierto ? null : turno.efectivo_contado} />
        <span className="block">
          <DiferenciaCierre
            abierto={abierto}
            contado={turno.efectivo_contado}
            diferencia={turno.diferencia_cierre}
            testId={`turno-socio-diferencia-${String(id)}`}
          />
        </span>
      </TableCell>
      <TableCell data-label="QR/Móvil esperado ($)" className={NUMERO}>
        <Monto valor={abierto ? turno.ventas_qr : turno.total_qr} />
        {abierto && <span className="block text-muted-foreground">en vivo</span>}
      </TableCell>
      <TableCell
        data-label="QR/Móvil anotado ($)"
        className={NUMERO}
        data-testid={`turno-socio-qr-${String(id)}`}
      >
        <Monto valor={abierto ? null : turno.qr_contado} />
        <span className="block">
          <DiferenciaCierre
            abierto={abierto}
            contado={turno.qr_contado}
            diferencia={turno.diferencia_qr}
            testId={`turno-socio-diferencia-qr-${String(id)}`}
          />
        </span>
      </TableCell>
      <TableCell
        data-label="Gastos ($)"
        className={NUMERO}
        data-testid={`turno-socio-gastos-${String(id)}`}
      >
        <Monto valor={turno.gastos_total} />
      </TableCell>
      <TableCell
        data-label="Transferencia ($)"
        className={NUMERO}
        data-testid={`turno-socio-transferencia-${String(id)}`}
      >
        <Monto valor={abierto ? turno.ventas_transferencia : turno.total_transferencia} />
        {pendiente ? (
          <span className="block text-muted-foreground">Pend. {importe.format(pendiente)}</span>
        ) : null}
      </TableCell>
    </TableRow>
  );
}

/** Los turnos de un socio en el período, en su propia tarjeta (con "Ver más" si hay muchos). */
function TablaTurnosDeSocio({ socio, rango }: { socio: Socio; rango: RangoFechas }) {
  const turnos = useTurnosDeSocios(socio.id, rango);
  const filas = turnos.data?.pages.flat() ?? [];
  const idTitulo = `titulo-turnos-socio-${String(socio.id)}`;

  return (
    <section
      aria-labelledby={idTitulo}
      className="flex min-w-0 flex-col gap-2 rounded-md border p-3"
      data-testid={`turnos-socio-${String(socio.id)}`}
    >
      <h3 id={idTitulo} className="flex items-center gap-2 font-semibold">
        {socio.nombre}
        {!socio.activo && <Badge variant="outline">Desactivado</Badge>}
      </h3>
      {turnos.isPending ? (
        <Cargando texto="Cargando turnos…" />
      ) : turnos.isError ? (
        <Alert variant="destructive">
          <AlertDescription>{mensajeDeError(turnos.error)}</AlertDescription>
        </Alert>
      ) : filas.length === 0 ? (
        <p className="py-4 text-center text-sm text-muted-foreground">
          Sin turnos en este período.
        </p>
      ) : (
        <>
          <div
            className="md:overflow-x-auto"
            data-testid={`turnos-socio-tabla-${String(socio.id)}`}
          >
            <Table apilada="grilla">
              <TableHeader>
                <TableRow>
                  <TableHead className={ENCABEZADO}>Fecha</TableHead>
                  <TableHead className={ENCABEZADO}>Apertura</TableHead>
                  <TableHead className={`${ENCABEZADO} text-right`}>
                    Efectivo esperado ($)
                  </TableHead>
                  <TableHead className={`${ENCABEZADO} text-right`}>Efectivo contado ($)</TableHead>
                  <TableHead className={`${ENCABEZADO} text-right`}>
                    QR/Móvil esperado ($)
                  </TableHead>
                  <TableHead className={`${ENCABEZADO} text-right`}>QR/Móvil anotado ($)</TableHead>
                  <TableHead className={`${ENCABEZADO} text-right`}>Gastos ($)</TableHead>
                  <TableHead className={`${ENCABEZADO} text-right`}>Transferencia ($)</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {filas.map((t) => (
                  <FilaTurno key={t.id} turno={t} />
                ))}
              </TableBody>
            </Table>
          </div>
          {turnos.hasNextPage && (
            <Button
              variant="outline"
              size="sm"
              disabled={turnos.isFetchingNextPage}
              onClick={() => void turnos.fetchNextPage()}
            >
              {turnos.isFetchingNextPage ? "Cargando…" : "Ver más turnos"}
            </Button>
          )}
        </>
      )}
    </section>
  );
}

/**
 * Turnos de cada socio en el mes (o el año) elegido y cómo cerraron (migraciones 57, 71 y 74): una
 * tabla por socio, de a dos por fila para compararlos. Cada turno: fecha (con el nombre del día; lleva
 * al detalle), hora de apertura, efectivo esperado y **contado** (con la diferencia), QR/Móvil esperado
 * y **anotado** (con la diferencia), gastos (sin anulados) y transferencia cobrada (+ pendiente). Todo
 * lo calcula la BD (`v_turnos`): los turnos abiertos muestran lo de ahora ("en vivo") y todavía no
 * tienen conteo.
 */
export function TurnosPorSocio({ socios }: { socios: Socio[] }) {
  const [socio, setSocio] = useState(TODOS);
  const [periodo, setPeriodo] = useState<Periodo>(() => periodoActual());
  const rango = rangoDePeriodo(periodo);
  const elegidos = socio === TODOS ? socios : socios.filter((s) => String(s.id) === socio);

  return (
    <section aria-labelledby="titulo-turnos-socios" className="flex flex-col gap-3">
      <h2 id="titulo-turnos-socios" className="text-lg font-semibold">
        Turnos por socio
      </h2>
      <div className="flex flex-col gap-3 rounded-md border p-3 md:flex-row md:items-start">
        <div className="flex flex-col gap-2 md:w-48">
          <Label htmlFor="turnos-socio">Socio</Label>
          <Select value={socio} onValueChange={setSocio}>
            <SelectTrigger id="turnos-socio" className="w-full">
              <SelectValue />
            </SelectTrigger>
            <SelectContent>
              <SelectItem value={TODOS}>Todos los socios</SelectItem>
              {socios.map((s) => (
                <SelectItem key={s.id} value={String(s.id)}>
                  {s.nombre}
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
        </div>
        <div className="flex-1">
          <FiltroPeriodo idBase="turnos-socios" periodo={periodo} onPeriodo={setPeriodo} />
        </div>
      </div>
      <div className="grid items-start gap-4 min-[1440px]:grid-cols-2" data-testid="turnos-socios">
        {elegidos.map((s) => (
          <TablaTurnosDeSocio key={s.id} socio={s} rango={rango} />
        ))}
      </div>
    </section>
  );
}
