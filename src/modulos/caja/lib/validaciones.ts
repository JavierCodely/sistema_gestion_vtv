import {
  LARGO_MAXIMO_PATENTE,
  normalizarPatente,
  parsearMonto,
  type Errores,
} from "@/compartido/lib/validaciones";
import type { ClienteDeTransferencia, CobroVenta, DatosVenta } from "../api/consultas";

/** Mismo límite que el CHECK turnos_observaciones_largo (migración 014). */
export const LARGO_MAXIMO_OBSERVACIONES = 1000;

export interface FormularioVenta {
  servicioId: number | null;
  cobro: CobroVenta | null;
  patente: string;
  descuentoId: number | null;
  /** Precio final en pantalla: va a la BD para que rechace la venta si ya no es ese. */
  precioEsperado: number;
  /** Con el certificado condicional del servicio. */
  condicional: boolean;
  /** Condicional pagada al 50%. */
  condicionalMitad: boolean;
  /** Vuelta fuera de plazo: id de la condicional vencida que se honra (migración 46). */
  vueltaVencida: number | null;
  /** Quién paga una transferencia bancaria (solo con ese medio). */
  transferencia: ClienteDeTransferencia | null;
}

export type ErroresVenta = Errores<"servicioId" | "cobro" | "patente" | "transferencia">;

/** Lo que se puede controlar antes de llamar a `registrar_venta` (el resto lo valida la BD). */
export function validarVenta(
  formulario: FormularioVenta,
): { errores: ErroresVenta; datos?: undefined } | { errores?: undefined; datos: DatosVenta } {
  const errores: ErroresVenta = {};
  const { servicioId, cobro } = formulario;
  if (servicioId === null || !Number.isInteger(servicioId) || servicioId <= 0) {
    errores.servicioId = "Elegí un servicio.";
  }
  if (!cobro) errores.cobro = "Elegí el medio de pago.";
  const esTransferencia = cobro !== null && "medio" in cobro && cobro.medio === "transferencia";
  if (esTransferencia && formulario.transferencia === null) {
    errores.transferencia =
      "Indicá si la transferencia es de un consumidor final o de una empresa.";
  }

  const patente = normalizarPatente(formulario.patente);
  if (patente === "") {
    errores.patente = "Ingresá la patente del vehículo.";
  } else if (patente.length > LARGO_MAXIMO_PATENTE) {
    errores.patente = `La patente no puede superar los ${String(LARGO_MAXIMO_PATENTE)} caracteres.`;
  }

  if (servicioId === null || !cobro || Object.keys(errores).length > 0) return { errores };
  return {
    datos: {
      servicioId,
      cobro,
      patente: patente || null,
      descuentoId: formulario.descuentoId,
      precioEsperado: formulario.precioEsperado,
      condicional: formulario.condicional,
      condicionalMitad: formulario.condicional && formulario.condicionalMitad,
      // Una vuelta no es otra condicional (la BD rechaza las dos juntas).
      vueltaVencida: formulario.condicional ? null : formulario.vueltaVencida,
      // El cliente va solo con la transferencia bancaria (con otro medio la BD lo rechaza).
      transferencia: esTransferencia ? formulario.transferencia : null,
    },
  };
}

/** Observaciones del cierre: opcionales. */
export function validarObservaciones(texto: string): string | undefined {
  if (texto.trim().length > LARGO_MAXIMO_OBSERVACIONES) {
    return `Las observaciones no pueden superar los ${String(LARGO_MAXIMO_OBSERVACIONES)} caracteres.`;
  }
  return undefined;
}

/**
 * Efectivo que el admin contó en el cajón al cerrar (migración 57): obligatorio, puede ser 0 (cajón
 * vacío). La diferencia con lo esperado la calcula la BD.
 */
export function validarEfectivoContado(
  texto: string,
): { valor: number; error?: undefined } | { valor?: undefined; error: string } {
  if (!texto.trim()) return { error: "Contá el efectivo de la caja e ingresá cuánto hay." };
  return parsearMonto(texto, { permitirCero: true, nombre: "efectivo contado" });
}

/**
 * QR/Móvil anotado al cerrar (migración 71): obligatorio, acepta 0 (no hubo cobros por QR) y las
 * mismas reglas que el efectivo contado (`cerrar_turno`).
 */
export function validarQrContado(
  texto: string,
): { valor: number; error?: undefined } | { valor?: undefined; error: string } {
  if (!texto.trim())
    return { error: "Anotá cuánto entró por QR/Móvil (0 si no hubo cobros por QR)." };
  return parsearMonto(texto, { permitirCero: true, nombre: "QR/Móvil contado" });
}

export interface FormularioAperturaTurno {
  cajaId: string;
  /** Socio al que va la plata del turno (migración 74). */
  socioId: string;
  efectivoInicial: string;
}

export interface DatosAperturaTurno {
  cajaId: number;
  socioId: number;
  efectivoInicial: number;
}

export type ErroresAperturaTurno = Errores<keyof FormularioAperturaTurno>;

/**
 * Mismas reglas que `abrir_turno`: caja, socio (migración 74) y efectivo inicial mayor a cero
 * (`_validar_monto`). Si el socio no tiene el efectivo, lo dice la BD.
 */
export function validarAperturaTurno(formulario: FormularioAperturaTurno): {
  datos?: DatosAperturaTurno;
  errores?: ErroresAperturaTurno;
} {
  const errores: ErroresAperturaTurno = {};
  const cajaId = Number(formulario.cajaId);
  if (!formulario.cajaId || !Number.isInteger(cajaId) || cajaId <= 0)
    errores.cajaId = "Elegí una caja.";
  const socioId = Number(formulario.socioId);
  if (!formulario.socioId || !Number.isInteger(socioId) || socioId <= 0)
    errores.socioId = "Elegí el socio al que va la plata de esta caja.";
  const efectivo = parsearMonto(formulario.efectivoInicial);
  if (efectivo.error !== undefined) {
    errores.efectivoInicial =
      formulario.efectivoInicial.trim() === "" ? "Ingresá el efectivo inicial." : efectivo.error;
  }
  if (efectivo.valor === undefined || Object.keys(errores).length > 0) return { errores };
  return { datos: { cajaId, socioId, efectivoInicial: efectivo.valor } };
}
