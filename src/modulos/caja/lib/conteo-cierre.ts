import { validarEfectivoContado, validarQrContado } from "./validaciones";

export interface RevisionConteo {
  /** Lo contado (null si falta o está mal escrito). */
  contado: number | null;
  /** Contado − esperado: negativa = faltante (null si todavía no se puede calcular). */
  diferencia: number | null;
  /** Por qué todavía no se puede cerrar (null si está listo). */
  error: string | null;
}

type Validador = (
  texto: string,
) => { valor: number; error?: undefined } | { valor?: undefined; error: string };

const centavos = (monto: number) => Math.round(monto * 100);

function revisar(texto: string, esperado: number | null, validar: Validador): RevisionConteo {
  const conteo = validar(texto);
  if (conteo.valor === undefined) return { contado: null, diferencia: null, error: conteo.error };
  const diferencia = esperado === null ? null : (centavos(conteo.valor) - centavos(esperado)) / 100;
  return { contado: conteo.valor, diferencia, error: null };
}

/**
 * Vista previa del conteo del efectivo al cerrar un turno: cuánto falta o sobra contra lo que espera
 * el sistema (`v_turnos.efectivo_en_caja`). Solo para mostrar mientras se escribe: la diferencia que
 * queda registrada la calcula la BD al cerrar (`cerrar_turno`, `diferencia_cierre`). En centavos
 * enteros para no arrastrar errores de punto flotante.
 */
export function revisarConteo(texto: string, esperado: number | null): RevisionConteo {
  return revisar(texto, esperado, validarEfectivoContado);
}

/**
 * Lo mismo para el QR/Móvil (migración 71): contra `v_turnos.ventas_qr`. La diferencia registrada es
 * `turnos.diferencia_qr`, de la BD.
 */
export function revisarConteoQr(texto: string, esperado: number | null): RevisionConteo {
  return revisar(texto, esperado, validarQrContado);
}
