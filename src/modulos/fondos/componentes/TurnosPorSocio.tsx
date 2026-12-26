import { useState } from "react";
import { Link } from "react-router";
import { Cargando } from "@/compartido/componentes/Cargando";
import { DiferenciaCierre } from "@/compartido/componentes/DiferenciaCierre";
import { FiltroPeriodo } from "@/compartido/componentes/FiltroPeriodo";
import { mensajeDeError } from "@/compartido/lib/errores";
import { formatearDia, formatearFechaHora, formatearMoneda } from "@/compartido/lib/formato";
import { periodoActual, rangoDePeriodo, type Periodo } from "@/compartido/lib/periodo";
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

const TODOS = "todos";

/** Celda de un monto que puede no estar (turno abierto, cierre anterior al conteo): "—". */
function Monto({ valor }: { valor: number | null }) {
  return <>{valor === null ? "—" : formatearMoneda(valor)}</>;
}

function FilaTurno({ turno }: { turno: TurnoDeSocio }) {
  const abierto = turno.abierto === true;
  const id = turno.id;
  return (
    <TableRow data-testid={`turno-socio-${String(id)}`}>
      <TableCell data-label="Fecha" className="font-medium whitespace-nowrap">
        {turno.fecha_apertura ? formatearDia(turno.fecha_apertura) : "—"}
      </TableCell>
      <TableCell data-label="Turno" className="max-md:col-span-2">
        <Link
          to={`/admin/ventas/turnos/${String(id)}`}
          className="font-medium underline-offset-4 hover:underline"
        >
          {turno.caja_nombre} · turno #{id}
        </Link>
      </TableCell>
      <TableCell data-label="Socio" className="font-medium">
        {turno.socio_nombre}
      </TableCell>
      <TableCell data-label="Apertura">
        {turno.abierto_en ? formatearFechaHora(turno.abierto_en) : "—"}
      </TableCell>
      <TableCell data-label="Cierre">
        {abierto || !turno.cerrado_en ? (
          <Badge variant="secondary">Abierto</Badge>
        ) : (
          formatearFechaHora(turno.cerrado_en)
        )}
      </TableCell>
      <TableCell data-label="Efectivo esperado" className="text-right tabular-nums">
        <Monto valor={abierto ? turno.efectivo_en_caja : turno.efectivo_esperado} />
        {abierto && <div className="text-xs text-muted-foreground">en vivo</div>}
      </TableCell>
      <TableCell
        data-label="Efectivo contado"
        className="text-right tabular-nums"
        data-testid={`turno-socio-contado-${String(id)}`}
      >
        <Monto valor={abierto ? null : turno.efectivo_contado} />
        <div className="text-xs">
          <DiferenciaCierre
            abierto={abierto}
            contado={turno.efectivo_contado}
            diferencia={turno.diferencia_cierre}
            testId={`turno-socio-diferencia-${String(id)}`}
          />
        </div>
      </TableCell>
      <TableCell data-label="QR/Móvil esperado" className="text-right tabular-nums">
        <Monto valor={abierto ? turno.ventas_qr : turno.total_qr} />
        {abierto && <div className="text-xs text-muted-foreground">en vivo</div>}
      </TableCell>
      <TableCell
        data-label="QR/Móvil anotado"
        className="text-right tabular-nums"
        data-testid={`turno-socio-qr-${String(id)}`}
      >
        <Monto valor={abierto ? null : turno.qr_contado} />
        <div className="text-xs">
          <DiferenciaCierre
            abierto={abierto}
            contado={turno.qr_contado}
            diferencia={turno.diferencia_qr}
            testId={`turno-socio-diferencia-qr-${String(id)}`}
          />
        </div>
      </TableCell>
      <TableCell
        data-label="Gastos"
        className="text-right tabular-nums"
        data-testid={`turno-socio-gastos-${String(id)}`}
      >
        <Monto valor={turno.gastos_total} />
        {turno.gastos_efectivo ? (
          <div className="text-xs text-muted-foreground">
            En efectivo {formatearMoneda(turno.gastos_efectivo)}
          </div>
        ) : null}
      </TableCell>
      <TableCell
        data-label="Transferencia"
        className="text-right tabular-nums"
        data-testid={`turno-socio-transferencia-${String(id)}`}
      >
        <Monto valor={abierto ? turno.ventas_transferencia : turno.total_transferencia} />
        {(abierto ? turno.ventas_transferencia_pendiente : turno.total_transferencia_pendiente) ? (
          <div className="text-xs text-muted-foreground">
            Pendiente{" "}
            {formatearMoneda(
              abierto ? turno.ventas_transferencia_pendiente : turno.total_transferencia_pendiente,
            )}
          </div>
        ) : null}
      </TableCell>
    </TableRow>
  );
}

/**
 * Turnos de cada socio en el mes (o el año) elegido y cómo cerraron (migraciones 57, 71 y 74): en
 * efectivo lo esperado, lo contado (obligatorio al cerrar) y la diferencia; en QR/Móvil lo esperado, lo
 * anotado y la diferencia; los gastos del turno (sin anulados; los del cajón aparte) y la transferencia
 * cobrada y la pendiente. Con "Todos los socios" sirve para comparar los turnos de cada uno. Todo lo calcula la BD (`v_turnos`):
 * los turnos abiertos muestran lo de ahora ("en vivo") y todavía no tienen conteo.
 */
export function TurnosPorSocio({ socios }: { socios: Socio[] }) {
  const [socio, setSocio] = useState(TODOS);
  const [periodo, setPeriodo] = useState<Periodo>(() => periodoActual());
  const socioId = socio === TODOS ? null : Number(socio);
  const turnos = useTurnosDeSocios(socioId, rangoDePeriodo(periodo));
  const filas = turnos.data?.pages.flat() ?? [];

  return (
    <section aria-labelledby="titulo-turnos-socios" className="flex flex-col gap-3">
      <h2 id="titulo-turnos-socios" className="text-lg font-semibold">
        Turnos por socio
      </h2>
      <div className="flex flex-col gap-3 rounded-md border p-4 md:flex-row md:items-start">
        <div className="flex flex-col gap-2 md:w-56">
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

      {turnos.isPending ? (
        <Cargando texto="Cargando turnos…" />
      ) : turnos.isError ? (
        <Alert variant="destructive">
          <AlertDescription>{mensajeDeError(turnos.error)}</AlertDescription>
        </Alert>
      ) : filas.length === 0 ? (
        <p className="rounded-md border p-6 text-center text-muted-foreground">
          No hay turnos {socioId === null ? "de los socios" : "de este socio"} en este período.
        </p>
      ) : (
        <>
          <div
            className="md:overflow-x-auto md:rounded-md md:border"
            data-testid="turnos-socios-tabla"
          >
            <Table apilada="grilla">
              <TableHeader>
                <TableRow>
                  <TableHead>Fecha</TableHead>
                  <TableHead>Turno</TableHead>
                  <TableHead>Socio</TableHead>
                  <TableHead>Apertura</TableHead>
                  <TableHead>Cierre</TableHead>
                  <TableHead className="text-right">Efectivo esperado</TableHead>
                  <TableHead className="text-right">Efectivo contado</TableHead>
                  <TableHead className="text-right">QR/Móvil esperado</TableHead>
                  <TableHead className="text-right">QR/Móvil anotado</TableHead>
                  <TableHead className="text-right">Gastos</TableHead>
                  <TableHead className="text-right">Transferencia</TableHead>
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
