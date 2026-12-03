import { validarEfectivoContado } from "./validaciones";

export interface RevisionConteo {
  /** Lo contado (null si falta o está mal escrito). */
  contado: number | null;
  /** Contado − esperado: negativa = faltante (null si todavía no se puede calcular). */
  diferencia: number | null;
  /** Por qué todavía no se puede cerrar (null si está listo). */
  error: string | null;
}

const centavos = (monto: number) => Math.round(monto * 100);

/**
 * Vista previa del conteo al cerrar un turno: cuánto falta o sobra contra lo que espera el sistema
 * (`v_turnos.efectivo_en_caja`). Solo para mostrar mientras se escribe: la diferencia que queda
 * registrada la calcula la BD al cerrar (`cerrar_turno`, `diferencia_cierre`). En centavos enteros
 * para no arrastrar errores de punto flotante.
 */
export function revisarConteo(texto: string, esperado: number | null): RevisionConteo {
  const conteo = validarEfectivoContado(texto);
  if (conteo.valor === undefined) return { contado: null, diferencia: null, error: conteo.error };
  const diferencia = esperado === null ? null : (centavos(conteo.valor) - centavos(esperado)) / 100;
  return { contado: conteo.valor, diferencia, error: null };
}
