/**
 * Nombre para mostrar una factura A de una empresa: "Factura A <número cargado a mano>" o
 * "Factura A #<id>" sin número. Las que emite la app `Facturacion/` en ARCA (migración 73) guardan la
 * clase con el número ("A 00003-00000012"; a una empresa exenta, "B …"): "Factura A 00003-00000012".
 */
export function nombreFacturaA(numero: string | null | undefined, id: number): string {
  if (numero && /^[AB] \d{5}-\d{8}$/.test(numero)) return `Factura ${numero}`;
  return `Factura A ${numero ?? `#${String(id)}`}`;
}
