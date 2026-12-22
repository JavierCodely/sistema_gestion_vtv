import type { Enums } from "@/compartido/tipos";

export type Cuenta = Enums["cuenta_fondos"];
export type TipoMovimientoManual = Enums["tipo_mov_fondos"];

/** Orden de las cuentas en pantalla (la tarjeta se quitó en la migración 54). */
export const CUENTAS: readonly Cuenta[] = ["efectivo", "transferencia"];

export const NOMBRE_CUENTA: Record<Cuenta, string> = {
  efectivo: "Efectivo",
  transferencia: "Transferencia",
};

/** Para frases: "No alcanza el saldo de transferencias", "Ingreso registrado en …". */
export const NOMBRE_CUENTA_FRASE: Record<Cuenta, string> = {
  efectivo: "la caja de cambio",
  transferencia: "transferencias",
};

/** Botones de movimiento manual: en efectivo, "Fondo inicial" (como siempre); en las otras, "Saldo inicial". */
export function nombreMovimiento(cuenta: Cuenta, tipo: TipoMovimientoManual): string {
  if (tipo === "fondo_inicial") return cuenta === "efectivo" ? "Fondo inicial" : "Saldo inicial";
  return tipo === "ingreso" ? "Ingreso" : "Retiro";
}

export function descripcionMovimiento(cuenta: Cuenta, tipo: TipoMovimientoManual): string {
  const donde = NOMBRE_CUENTA_FRASE[cuenta];
  if (tipo === "fondo_inicial") return `Dinero con el que arranca ${donde}.`;
  if (tipo === "ingreso") return `Dinero que se agrega a ${donde}.`;
  return `Dinero que se saca de ${donde} (no puede quedar en negativo).`;
}

/** `origen` de `v_movimientos_fondos`. */
const ORIGENES = {
  venta: "Venta",
  venta_anulada: "Venta anulada",
  gasto: "Gasto",
  gasto_anulado: "Gasto anulado",
  compra: "Compra",
  compra_anulada: "Compra anulada",
  manual: "Manual",
  apertura_turno: "Apertura de turno",
  cierre_turno: "Cierre de turno",
  /** Depósito de una factura A de una empresa (migración 65): cobra sus transferencias pendientes. */
  deposito: "Depósito de factura A",
  /** Conteo al cerrar un turno que no cuadró (migración 58): egreso / ingreso aparte del cierre. */
  faltante_cierre: "Faltante de caja",
  sobrante_cierre: "Sobrante de caja",
} as const;

export type Origen = keyof typeof ORIGENES;

/**
 * Nombre legible del origen; uno desconocido (agregado en la BD después) se muestra tal cual. Con la
 * `clave` se distinguen las filas de la cuenta transferencia (migración 65): el QR/Móvil de un turno
 * entra con su cierre (`cierre_qr:<turno>`, origen `cierre_turno`) y una venta puede ser por QR o por
 * transferencia bancaria (`venta:<id>:qr` / `venta:<id>:transferencia`).
 */
export function nombreOrigen(origen: string, clave = ""): string {
  if (clave.startsWith("cierre_qr:")) return "Cierre de QR/Móvil";
  // El QR/Móvil anotado al cerrar que no cuadró (migración 71), aparte del cierre por lo esperado.
  if (clave.startsWith("diferencia_qr:")) {
    return origen === "faltante_cierre" ? "Faltante de QR/Móvil" : "Sobrante de QR/Móvil";
  }
  if (origen === "venta" && clave.endsWith(":transferencia")) return "Venta por transferencia";
  if (origen === "venta" && clave.endsWith(":qr")) return "Venta por QR/Móvil";
  return origen in ORIGENES ? ORIGENES[origen as Origen] : origen;
}

/** Reverso de una anulación (venta o gasto anulados, compra corregida): se marca en el libro. */
export function esReverso(origen: string): boolean {
  return origen === "venta_anulada" || origen === "gasto_anulado" || origen === "compra_anulada";
}
