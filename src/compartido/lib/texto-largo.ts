/** Hasta este largo (y sin saltos de línea) un texto libre se muestra entero en la celda. */
export const LARGO_TEXTO_CORTO = 40;

/** Si el texto no entra en una línea de la tabla y conviene recortarlo (`TextoLargo`). */
export function esTextoLargo(texto: string): boolean {
  return texto.length > LARGO_TEXTO_CORTO || texto.includes("\n");
}
