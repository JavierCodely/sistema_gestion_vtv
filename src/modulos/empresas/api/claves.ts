/**
 * Claves de TanStack Query de empresas y facturas A (migraciones 64 y 65). Todo cuelga de
 * `["empresas"]`: las ventas por transferencia (caja), los depósitos y las facturas lo invalidan
 * entero (resumen, ventas, facturas, vencidas y el contador del menú).
 */
export const claveEmpresas = ["empresas"] as const;

export const clavesEmpresas = {
  resumen: ["empresas", "resumen"] as const,
  empresa: (id: number) => ["empresas", "empresa", id] as const,
  /** Razón social para las listas de ventas (`nombre_empresa`, migración 66). */
  nombre: (id: number) => ["empresas", "nombre", id] as const,
  buscar: (texto: string) => ["empresas", "buscar", texto] as const,
  dePatente: (patente: string) => ["empresas", "de-patente", patente] as const,
  ventasSinFactura: (empresaId: number) => ["empresas", "ventas-sin-factura", empresaId] as const,
  ventasDeFactura: (facturaId: number) => ["empresas", "ventas-de-factura", facturaId] as const,
  facturas: (empresaId: number) => ["empresas", "facturas", empresaId] as const,
  vencidas: ["empresas", "vencidas", "lista"] as const,
  cantidadVencidas: ["empresas", "vencidas", "cantidad"] as const,
};
