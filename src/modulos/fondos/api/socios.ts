import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { supabase } from "@/compartido/lib/supabase";
import type { Tablas } from "@/compartido/tipos";
import { claveFondos } from "./claves";

/** Socio del negocio (migración 74): cada caja abierta es de uno y su plata va a su fondo. */
export type Socio = Pick<Tablas["socios"]["Row"], "id" | "nombre" | "activo" | "saldo_efectivo">;
type CambiosSocio = Pick<Tablas["socios"]["Update"], "nombre" | "activo">;

/**
 * Los socios cuelgan de `claveFondos`: su efectivo cambia con cada apertura, cierre, anulación o
 * movimiento de Fondos, que ya invalidan esa raíz.
 */
export const claveSocios = [...claveFondos, "socios"] as const;

export const MENSAJES_ERROR_SOCIO = { repetido: "Ya existe un socio con ese nombre." };

const COLUMNAS = "id, nombre, activo, saldo_efectivo";

/** Todos los socios (solo admin, RLS): los activos primero, por nombre. */
export function useSocios() {
  return useQuery({
    queryKey: claveSocios,
    queryFn: async (): Promise<Socio[]> => {
      const { data, error } = await supabase
        .from("socios")
        .select(COLUMNAS)
        .order("activo", { ascending: false })
        .order("nombre");
      if (error) throw error;
      return data;
    },
  });
}

export function useCrearSocio() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (nombre: string): Promise<Socio> => {
      const { data, error } = await supabase
        .from("socios")
        .insert({ nombre })
        .select(COLUMNAS)
        .single();
      if (error) throw error;
      return data;
    },
    onSuccess: () => queryClient.invalidateQueries({ queryKey: claveFondos }),
  });
}

/** Nombre o activación (el nombre también aparece en el libro de Fondos y en los turnos). */
export function useActualizarSocio() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async ({ id, cambios }: { id: number; cambios: CambiosSocio }): Promise<Socio> => {
      const { data, error } = await supabase
        .from("socios")
        .update(cambios)
        .eq("id", id)
        .select(COLUMNAS)
        .single();
      if (error) throw error;
      return data;
    },
    onSuccess: () =>
      Promise.all([
        queryClient.invalidateQueries({ queryKey: claveFondos }),
        queryClient.invalidateQueries({ queryKey: ["turnos"] }),
      ]),
  });
}
