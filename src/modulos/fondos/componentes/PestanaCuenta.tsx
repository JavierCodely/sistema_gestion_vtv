import {
  ArrowDownToLine,
  ArrowLeftRight,
  ArrowUpFromLine,
  PiggyBank,
  type LucideIcon,
} from "lucide-react";
import { useState } from "react";
import type { RangoFechas } from "@/compartido/lib/rango-fechas";
import { Button } from "@/compartido/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/compartido/ui/card";
import type { Socio } from "../api/socios";
import {
  NOMBRE_CUENTA,
  nombreMovimiento,
  type Cuenta,
  tituloTraspaso,
  type Fondo,
  type SentidoTraspaso,
  type TipoMovimientoManual,
} from "../lib/fondos";
import { DialogoMovimientoFondos } from "./DialogoMovimientoFondos";
import { DialogoTraspaso } from "./DialogoTraspaso";
import { LibroCuenta } from "./LibroCuenta";
import { SaldoCuenta } from "./SaldoCuenta";

const BOTONES: readonly { tipo: TipoMovimientoManual; icono: LucideIcon }[] = [
  { tipo: "fondo_inicial", icono: PiggyBank },
  { tipo: "ingreso", icono: ArrowDownToLine },
  { tipo: "retiro", icono: ArrowUpFromLine },
];

const SENTIDOS: readonly SentidoTraspaso[] = ["enviar", "recibir"];

/**
 * Pestaña de una cuenta del fondo elegido: saldo actual, movimientos manuales, traspasos con el fondo
 * general (migración 74) y el libro del rango. En el efectivo del general es la caja de cambio de
 * siempre (fondo inicial, ingreso, retiro y el saldo después de cada movimiento).
 */
export function PestanaCuenta({
  cuenta,
  rango,
  fondo,
  nombreSocio,
  socios,
}: {
  cuenta: Cuenta;
  rango: RangoFechas | null;
  /** `null` = el fondo general. */
  fondo: Fondo;
  nombreSocio: string | null;
  /** Socios activos (para los traspasos desde el general). */
  socios: Socio[];
}) {
  const [tipo, setTipo] = useState<TipoMovimientoManual | null>(null);
  const [traspaso, setTraspaso] = useState<SentidoTraspaso | null>(null);
  // Sin socios no hay con quién traspasar desde el general.
  const conTraspasos = fondo !== null || socios.length > 0;

  return (
    <div className="flex flex-col gap-6">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <Card className="w-full max-w-sm">
          <CardHeader>
            <CardTitle className="text-sm font-medium text-muted-foreground">
              {cuenta === "efectivo" && fondo === null
                ? "Saldo disponible para cambio"
                : `Saldo de ${NOMBRE_CUENTA[cuenta]}${nombreSocio === null ? "" : ` · ${nombreSocio}`}`}
            </CardTitle>
          </CardHeader>
          <CardContent className="text-3xl font-semibold">
            <SaldoCuenta cuenta={cuenta} fondo={fondo} rango={rango} testId={`saldo-${cuenta}`} />
          </CardContent>
        </Card>
        <div className="flex flex-wrap gap-2">
          {BOTONES.map(({ tipo: t, icono: Icono }) => (
            <Button
              key={t}
              variant="outline"
              onClick={() => {
                setTipo(t);
              }}
            >
              <Icono aria-hidden />
              {nombreMovimiento(cuenta, t)}
            </Button>
          ))}
          {conTraspasos &&
            SENTIDOS.map((sentido) => (
              <Button
                key={sentido}
                variant="outline"
                onClick={() => {
                  setTraspaso(sentido);
                }}
              >
                <ArrowLeftRight aria-hidden />
                {tituloTraspaso(fondo, sentido)}
              </Button>
            ))}
        </div>
      </div>

      {rango ? (
        <LibroCuenta cuenta={cuenta} fondo={fondo} rango={rango} />
      ) : (
        <p className="text-sm text-muted-foreground">
          Elegí un período válido para ver los movimientos.
        </p>
      )}

      {tipo && (
        <DialogoMovimientoFondos
          cuenta={cuenta}
          tipo={tipo}
          fondo={fondo}
          nombreSocio={nombreSocio}
          onCerrar={() => {
            setTipo(null);
          }}
        />
      )}
      {traspaso && (
        <DialogoTraspaso
          cuenta={cuenta}
          fondo={fondo}
          nombreSocio={nombreSocio}
          sentido={traspaso}
          socios={socios}
          onCerrar={() => {
            setTraspaso(null);
          }}
        />
      )}
    </div>
  );
}
