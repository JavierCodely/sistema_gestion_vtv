import { mensajeDeError } from "@/compartido/lib/errores";
import type { RangoFechas } from "@/compartido/lib/rango-fechas";
import { useResumenFondos } from "../api/consultas";
import { useSaldoEfectivo } from "../api/efectivo";
import type { Cuenta, Fondo } from "../lib/fondos";
import { Saldo } from "./Saldo";

/**
 * Saldo actual de una cuenta de un fondo. El efectivo del fondo general (la caja de cambio) se lee
 * solo con `useSaldoEfectivo`; el resto, de `resumen_fondos` (es de todos los tiempos: no depende del
 * rango, que solo es parte de la clave de la consulta compartida con las tarjetas).
 */
export function SaldoCuenta({
  cuenta,
  fondo,
  rango,
  testId,
}: {
  cuenta: Cuenta;
  fondo: Fondo;
  rango: RangoFechas | null;
  testId?: string;
}) {
  const cajaDeCambio = cuenta === "efectivo" && fondo === null;
  const efectivo = useSaldoEfectivo();
  const resumen = useResumenFondos(cajaDeCambio ? null : rango);

  if (cajaDeCambio) {
    if (efectivo.isPending) return <span className="text-sm text-muted-foreground">Cargando…</span>;
    if (efectivo.isError) {
      return <span className="text-sm text-destructive">{mensajeDeError(efectivo.error)}</span>;
    }
    return <Saldo valor={efectivo.data} testId={testId} />;
  }
  if (rango === null) return <span className="text-sm text-muted-foreground">—</span>;
  if (resumen.isPending) return <span className="text-sm text-muted-foreground">Cargando…</span>;
  if (resumen.isError) {
    return <span className="text-sm text-destructive">{mensajeDeError(resumen.error)}</span>;
  }
  const fila = resumen.data.find((f) => f.fondo === fondo)?.cuentas[cuenta];
  return fila ? <Saldo valor={fila.saldo} testId={testId} /> : <span>—</span>;
}
