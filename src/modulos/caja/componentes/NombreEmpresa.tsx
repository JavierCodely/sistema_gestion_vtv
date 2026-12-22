import { CLIENTES_TRANSFERENCIA, useNombreEmpresa } from "../api/consultas";

/**
 * Razón social de la empresa de una transferencia en las listas de ventas (`nombre_empresa`, migración
 * 66; el cajero no lee `empresas`). TanStack Query comparte la consulta entre las filas de la misma
 * empresa. Mientras carga, "…"; si no se puede mostrar (o falla), "Empresa".
 */
export function NombreEmpresa({ empresaId }: { empresaId: number }) {
  const nombre = useNombreEmpresa(empresaId);
  if (nombre.isPending) return <span aria-label="Cargando empresa">…</span>;
  return <>{nombre.data ?? CLIENTES_TRANSFERENCIA.empresa}</>;
}
