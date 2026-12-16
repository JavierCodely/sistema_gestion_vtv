/** Solo los dígitos de un CUIT (la BD guarda así: el trigger de `empresas` saca guiones y espacios). */
export function digitosCuit(texto: string): string {
  return texto.replace(/\D/g, "");
}

const PESOS_CUIT = [5, 4, 3, 2, 7, 6, 5, 4, 3, 2] as const;

/**
 * Misma regla que `cuit_valido()` de la BD: 11 dígitos con el dígito verificador correcto (los
 * guiones y espacios no cuentan: el trigger de `empresas` los saca).
 */
export function cuitValido(texto: string): boolean {
  const cuit = digitosCuit(texto);
  if (cuit.length !== 11) return false;
  const suma = PESOS_CUIT.reduce((total, peso, i) => total + Number(cuit[i]) * peso, 0);
  let verificador = 11 - (suma % 11);
  if (verificador === 11) verificador = 0;
  else if (verificador === 10) return false;
  return verificador === Number(cuit[10]);
}

/** "30-71234567-8" (si no tiene 11 dígitos, tal cual). */
export function formatearCuit(cuit: string): string {
  const d = digitosCuit(cuit);
  return d.length === 11 ? `${d.slice(0, 2)}-${d.slice(2, 10)}-${d.slice(10)}` : cuit;
}
