import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { supabase } from "@/compartido/lib/supabase";
import type { Tablas } from "@/compartido/tipos";
import type { Database } from "@/types/database";
import type { DatosEmpresa, DatosEmpresaNueva } from "../lib/validaciones";
import { claveEmpresas, clavesEmpresas } from "./claves";

type Funciones = Database["public"]["Functions"];

/** Empresa encontrada por la caja (`buscar_empresas` / `empresa_de_patente`): sin datos de contacto. */
export type EmpresaEncontrada = Funciones["buscar_empresas"]["Returns"][number];

/** Fila de la tabla `empresas` (solo admin, RLS). */
export type Empresa = Pick<
  Tablas["empresas"]["Row"],
  "id" | "razon_social" | "cuit" | "telefono" | "email" | "nota" | "activa"
>;

/**
 * Fila de `resumen_empresas()`: lo pendiente y lo cobrado de cada empresa, sin anuladas; primero las
 * que deben (de mayor a menor deuda). `ultima_venta` es null si todavía no tiene ventas.
 */
export type ResumenEmpresa = Omit<
  Funciones["resumen_empresas"]["Returns"][number],
  "ultima_venta"
> & {
  ultima_venta: string | null;
};

export const MENSAJES_ERROR_EMPRESA = {
  enUso: "La empresa ya tiene ventas: desactivala en vez de borrarla.",
  restricciones: {
    empresas_razon_social_unica: "Ya existe una empresa con esa razón social.",
    empresas_cuit_unico: "Ya existe una empresa con ese CUIT.",
    empresas_cuit_valido: "El CUIT no es válido: revisá los 11 números.",
    empresas_email_valido: "El email no es válido.",
    empresas_razon_social_valida: "La razón social no es válida (hasta 200 caracteres).",
    empresas_telefono_valido: "El teléfono no puede superar los 50 caracteres.",
    empresas_nota_valida: "La nota no puede superar los 500 caracteres.",
  },
};

/** Mínimo de letras o números para buscar (mismo control que `buscar_empresas`). */
export const MINIMO_BUSQUEDA_EMPRESA = 2;

const COLUMNAS_EMPRESA = "id, razon_social, cuit, telefono, email, nota, activa";

/** Empresas con lo pendiente y lo cobrado (`resumen_empresas`, solo admin). */
export function useResumenEmpresas() {
  return useQuery({
    queryKey: clavesEmpresas.resumen,
    staleTime: 0,
    queryFn: async (): Promise<ResumenEmpresa[]> => {
      const { data, error } = await supabase.rpc("resumen_empresas");
      if (error) throw error;
      return data;
    },
  });
}

/** Datos de una empresa (contacto y nota), para el detalle y para editarla. `id` ≤ 0: no consulta. */
export function useEmpresa(id: number) {
  return useQuery({
    queryKey: clavesEmpresas.empresa(id),
    enabled: id > 0,
    queryFn: async (): Promise<Empresa | null> => {
      const { data, error } = await supabase
        .from("empresas")
        .select(COLUMNAS_EMPRESA)
        .eq("id", id)
        .maybeSingle();
      if (error) throw error;
      return data;
    },
  });
}

/**
 * Empresas activas que coinciden con el texto (`buscar_empresas`: razón social sin acentos ni
 * mayúsculas o dígitos del CUIT). Con menos de 2 caracteres no consulta. La usa la caja.
 */
export function useBuscarEmpresas(texto: string) {
  const limpio = texto.trim();
  return useQuery({
    queryKey: clavesEmpresas.buscar(limpio),
    enabled: limpio.length >= MINIMO_BUSQUEDA_EMPRESA,
    staleTime: 30_000,
    queryFn: async (): Promise<EmpresaEncontrada[]> => {
      const { data, error } = await supabase.rpc("buscar_empresas", { p_texto: limpio });
      if (error) throw error;
      return data;
    },
  });
}

/**
 * Opciones para leer, al pasar la patente en la caja, la empresa de su última transferencia
 * (`empresa_de_patente`): la ventana de transferencia la propone. Siempre se lee de nuevo.
 */
export function consultaEmpresaDePatente(patente: string) {
  return {
    queryKey: clavesEmpresas.dePatente(patente),
    staleTime: 0,
    queryFn: async (): Promise<EmpresaEncontrada | null> => {
      const { data, error } = await supabase.rpc("empresa_de_patente", { p_patente: patente });
      if (error) throw error;
      return data[0] ?? null;
    },
  };
}

/**
 * Empresa nueva desde la caja (`crear_empresa`, migración 70; cajero o admin): razón social y CUIT.
 * Devuelve lo mismo que `buscar_empresas`, así queda elegida. La BD rechaza un CUIT o una razón
 * social ya cargados (con el nombre de la que existe) y lo invalida todo de empresas (búsquedas,
 * resumen del admin).
 */
export function useCrearEmpresa() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (datos: DatosEmpresaNueva): Promise<EmpresaEncontrada> => {
      const { data, error } = await supabase.rpc("crear_empresa", {
        p_razon_social: datos.razon_social,
        p_cuit: datos.cuit,
      });
      if (error) throw error;
      const creada = data[0];
      if (!creada) throw new Error("No se pudo crear la empresa: volvé a intentarlo.");
      return creada;
    },
    onSettled: () => queryClient.invalidateQueries({ queryKey: claveEmpresas }),
  });
}

/** Alta (sin `id`) o edición de una empresa: el admin escribe directo (grants por columna). */
export function useGuardarEmpresa() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async ({ id, datos }: { id: number | null; datos: DatosEmpresa }) => {
      const consulta =
        id === null
          ? supabase.from("empresas").insert(datos)
          : supabase.from("empresas").update(datos).eq("id", id);
      const { data, error } = await consulta.select(COLUMNAS_EMPRESA).single();
      if (error) throw error;
      return data;
    },
    onSuccess: () => queryClient.invalidateQueries({ queryKey: claveEmpresas }),
  });
}
