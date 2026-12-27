import { ZONA_HORARIA } from "@/compartido/lib/formato";
import { DIAS_SEMANA } from "@/compartido/lib/periodo";
import type { Enums } from "@/compartido/tipos";

export type Cuenta = Enums["cuenta_fondos"];
export type TipoMovimientoManual = Enums["tipo_mov_fondos"];

/**
 * Un fondo de Fondos (migración 74): `null` = el **fondo general** (la caja de cambio y la cuenta
 * transferencia de siempre); si no, el id del socio.
 */
export type Fondo = number | null;

/** Parámetro de la URL con el fondo elegido (`/admin/fondos?fondo=3`; sin él, el general). */
export const PARAMETRO_FONDO = "fondo";
export const NOMBRE_FONDO_GENERAL = "Fondo general";

/** El fondo de la URL: un id de socio válido; cualquier otra cosa (o nada) es el general. */
export function fondoDeParametro(valor: string | null): Fondo {
  if (valor === null || !/^[1-9][0-9]*$/.test(valor)) return null;
  const id = Number(valor);
  return Number.isSafeInteger(id) ? id : null;
}

/** El valor de la URL (y del selector) de un fondo. */
export function parametroDeFondo(fondo: Fondo): string {
  return fondo === null ? "general" : String(fondo);
}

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

/** "la caja de cambio" / "transferencias" (general) o "el efectivo de Ana" / "las transferencias de Ana". */
export function fraseCuenta(cuenta: Cuenta, nombreSocio: string | null = null): string {
  if (nombreSocio === null) return NOMBRE_CUENTA_FRASE[cuenta];
  return `${cuenta === "efectivo" ? "el efectivo" : "las transferencias"} de ${nombreSocio}`;
}

/** `nombreSocio` null: una cuenta del fondo general. */
export function descripcionMovimiento(
  cuenta: Cuenta,
  tipo: TipoMovimientoManual,
  nombreSocio: string | null = null,
): string {
  const donde = fraseCuenta(cuenta, nombreSocio);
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
  /** Entre el fondo de un socio y el general (migración 74): una fila en cada fondo. */
  traspaso: "Traspaso",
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

export type SentidoTraspaso = "enviar" | "recibir";

/** Título del botón y del diálogo de traspaso (migración 74): desde un socio o desde el fondo general. */
export function tituloTraspaso(fondo: Fondo, sentido: SentidoTraspaso): string {
  if (fondo === null) return sentido === "enviar" ? "Pasar a un socio" : "Recibir de un socio";
  return sentido === "enviar" ? "Pasar al fondo general" : "Recibir del fondo general";
}

/** "Viernes" de un día YYYY-MM-DD (sin husos horarios: la fecha ya es el día de negocio). */
export function nombreDelDia(fecha: string): string {
  const dia = new Date(`${fecha}T12:00:00Z`).getUTCDay(); // 0 = domingo
  return DIAS_SEMANA[(dia + 6) % 7] ?? "";
}

const soloHora = new Intl.DateTimeFormat("es-AR", {
  timeZone: ZONA_HORARIA,
  hour: "2-digit",
  minute: "2-digit",
  hourCycle: "h23",
});

/** "17:06" en hora argentina. */
export function horaArgentina(iso: string): string {
  return soloHora.format(new Date(iso));
}
