import { formatearFechaHora, formatearMoneda } from "@/compartido/lib/formato";
import { cn } from "@/compartido/lib/utils";
import type { VentaDeEmpresa } from "../api/facturas";
import { EstadoCobro } from "./EstadoCobro";

/**
 * Lista de ventas para elegir con casillas (crear una factura A o cambiar sus ventas). Las anuladas
 * no se pueden elegir salvo que ya estén en la factura (la BD deja que sigan). Abajo, cuántas se
 * eligieron y su suma como vista previa (el total real lo calcula `v_facturas_a`, sin anuladas).
 */
export function SelectorVentas({
  ventas,
  elegidas,
  onCambiar,
  idBase,
}: {
  ventas: VentaDeEmpresa[];
  elegidas: ReadonlySet<number>;
  onCambiar: (elegidas: Set<number>) => void;
  idBase: string;
}) {
  const elegibles = ventas.filter((v) => !v.anulada || elegidas.has(v.id));
  const todas = elegibles.length > 0 && elegibles.every((v) => elegidas.has(v.id));
  if (ventas.length === 0) {
    return (
      <p className="rounded-md border p-4 text-center text-sm text-muted-foreground">
        No hay ventas por transferencia de esta empresa sin factura.
      </p>
    );
  }
  return (
    <fieldset className="flex flex-col gap-2">
      <legend className="mb-1 text-sm font-medium">Ventas de la factura</legend>
      <label className="flex items-center gap-2 text-sm">
        <input
          type="checkbox"
          className="size-4 accent-primary"
          checked={todas}
          onChange={(e) => {
            onCambiar(new Set(e.target.checked ? elegibles.map((v) => v.id) : []));
          }}
        />
        Elegir todas
      </label>
      <ul className="flex max-h-72 flex-col gap-1 overflow-y-auto rounded-md border p-1">
        {ventas.map((v) => {
          const id = `${idBase}-venta-${String(v.id)}`;
          const deshabilitada = v.anulada && !elegidas.has(v.id);
          return (
            <li key={v.id}>
              <label
                htmlFor={id}
                className={cn(
                  "flex flex-wrap items-center gap-x-3 gap-y-1 rounded px-2 py-1.5 text-sm hover:bg-accent",
                  deshabilitada && "cursor-not-allowed opacity-60",
                )}
              >
                <input
                  id={id}
                  type="checkbox"
                  className="size-4 accent-primary"
                  checked={elegidas.has(v.id)}
                  disabled={deshabilitada}
                  onChange={(e) => {
                    const nuevas = new Set(elegidas);
                    if (e.target.checked) nuevas.add(v.id);
                    else nuevas.delete(v.id);
                    onCambiar(nuevas);
                  }}
                />
                <span className="font-mono font-semibold">{v.patente ?? "—"}</span>
                <span className="min-w-0 flex-1">{v.servicio_nombre}</span>
                <span className="text-muted-foreground">{formatearFechaHora(v.creado_en)}</span>
                <span className={cn("tabular-nums", v.anulada && "line-through")}>
                  {formatearMoneda(v.precio)}
                </span>
                <EstadoCobro venta={v} />
              </label>
            </li>
          );
        })}
      </ul>
      <p
        className="text-sm text-muted-foreground"
        aria-live="polite"
        data-testid={`${idBase}-elegidas`}
      >
        {`Elegidas: ${String(elegidas.size)} · ${formatearMoneda(
          // Vista previa en centavos (como el pago mixto): el total real lo calcula la BD.
          ventas
            .filter((v) => elegidas.has(v.id) && !v.anulada)
            .reduce((suma, v) => suma + Math.round(v.precio * 100), 0) / 100,
        )}`}
        <span className="text-xs"> (vista previa: el total lo calcula el sistema al guardar)</span>
      </p>
    </fieldset>
  );
}
