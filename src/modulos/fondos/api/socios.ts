import { useInfiniteQuery, useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { siguienteCursor, TAMANO_PAGINA } from "@/compartido/lib/paginacion";
import type { RangoFechas } from "@/compartido/lib/rango-fechas";
import { supabase } from "@/compartido/lib/supabase";
import type { Tablas } from "@/compartido/tipos";
import type { Database } from "@/types/database";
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

type FilaTurno = Database["public"]["Views"]["v_turnos"]["Row"];

/** Un turno con cómo cerró: efectivo y QR/Móvil (esperado, contado y diferencia de la BD) y transferencia. */
export type TurnoDeSocio = Pick<
  FilaTurno,
  | "id"
  | "caja_nombre"
  | "socio_id"
  | "socio_nombre"
  | "fecha_apertura"
  | "abierto_en"
  | "cerrado_en"
  | "abierto"
  | "efectivo_inicial"
  | "efectivo_en_caja"
  | "efectivo_esperado"
  | "efectivo_contado"
  | "diferencia_cierre"
  | "ventas_qr"
  | "total_qr"
  | "qr_contado"
  | "diferencia_qr"
  | "ventas_transferencia"
  | "ventas_transferencia_pendiente"
  | "total_transferencia"
  | "total_transferencia_pendiente"
  | "gastos_total"
  | "gastos_efectivo"
>;

const COLUMNAS_TURNO_SOCIO =
  "id, caja_nombre, socio_id, socio_nombre, fecha_apertura, abierto_en, cerrado_en, abierto, efectivo_inicial, efectivo_en_caja, efectivo_esperado, efectivo_contado, diferencia_cierre, ventas_qr, total_qr, qr_contado, diferencia_qr, ventas_transferencia, ventas_transferencia_pendiente, total_transferencia, total_transferencia_pendiente, gastos_total, gastos_efectivo";

/**
 * Turnos de los socios (`v_turnos`, solo admin) abiertos en el rango (día de negocio de la apertura),
 * del más nuevo al más viejo, de a `TAMANO_PAGINA`. `socioId` null = todos los socios (los turnos
 * anteriores a la migración 74, sin socio, no aparecen). Bajo `["turnos"]`: abrir, cerrar, vender y
 * anular ya invalidan esa raíz.
 */
export function useTurnosDeSocios(socioId: number | null, rango: RangoFechas) {
  return useInfiniteQuery({
    queryKey: ["turnos", "socios", socioId, rango.desde, rango.hasta] as const,
    initialPageParam: null as number | null,
    queryFn: async ({ pageParam }): Promise<TurnoDeSocio[]> => {
      let consulta = supabase
        .from("v_turnos")
        .select(COLUMNAS_TURNO_SOCIO)
        .gte("fecha_apertura", rango.desde)
        .lte("fecha_apertura", rango.hasta)
        .order("id", { ascending: false })
        .limit(TAMANO_PAGINA);
      consulta =
        socioId === null ? consulta.not("socio_id", "is", null) : consulta.eq("socio_id", socioId);
      if (pageParam !== null) consulta = consulta.lt("id", pageParam);
      const { data, error } = await consulta;
      if (error) throw error;
      return data;
    },
    getNextPageParam: siguienteCursor,
  });
}
