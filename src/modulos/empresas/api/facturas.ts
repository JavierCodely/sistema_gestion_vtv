import type { PostgrestError } from "@supabase/supabase-js";
import { useInfiniteQuery, useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { useEffect, useRef } from "react";
import { borrarArchivos, subirYRegistrar } from "@/compartido/lib/archivos";
import { siguienteCursor, TAMANO_PAGINA } from "@/compartido/lib/paginacion";
import { supabase } from "@/compartido/lib/supabase";
import { claveFondos } from "@/modulos/fondos/api/claves";
import type { Database } from "@/types/database";
import type { DatosFactura } from "../lib/validaciones";
import { claveEmpresas, clavesEmpresas } from "./claves";

type Vistas = Database["public"]["Views"];
type Funciones = Database["public"]["Functions"];

/**
 * Venta por transferencia de una empresa (`v_ventas_empresas`, solo admin). `pendiente` = todavía no
 * se cobró (se cobra con el depósito de su factura A); `vencida` = pendiente con 7 días o más.
 */
export type VentaDeEmpresa = Pick<
  Vistas["v_ventas_empresas"]["Row"],
  | "id"
  | "creado_en"
  | "patente"
  | "servicio_nombre"
  | "categoria_nombre"
  | "certificado_nombre"
  | "condicional"
  | "precio"
  | "caja_nombre"
  | "usuario_nombre"
  | "anulada"
  | "cobrada_en"
  | "pendiente"
  | "vencida"
  | "dias_sin_cobrar"
  | "factura_a_id"
>;

const COLUMNAS_VENTA_EMPRESA =
  "id, creado_en, patente, servicio_nombre, categoria_nombre, certificado_nombre, condicional, precio, caja_nombre, usuario_nombre, anulada, cobrada_en, pendiente, vencida, dias_sin_cobrar, factura_a_id";

/** Factura A con sus totales (`v_facturas_a`, solo admin; los calcula la vista, sin anuladas). */
export type FacturaA = Pick<
  Vistas["v_facturas_a"]["Row"],
  | "id"
  | "empresa_id"
  | "numero"
  | "fecha"
  | "nota"
  | "archivo_path"
  | "creada_en"
  | "depositada_en"
  | "depositada_por_nombre"
  | "comprobante_path"
  | "deposito_nota"
  | "depositada"
  | "cantidad_ventas"
  | "cantidad_anuladas"
  | "cantidad_pendientes"
  | "total"
  | "cobrado"
  | "pendiente"
  | "estado"
  | "emision_id"
  | "emision_cae"
  | "emision_ambiente"
>;

const COLUMNAS_FACTURA =
  "id, empresa_id, numero, fecha, nota, archivo_path, creada_en, depositada_en, depositada_por_nombre, comprobante_path, deposito_nota, depositada, cantidad_ventas, cantidad_anuladas, cantidad_pendientes, total, cobrado, pendiente, estado, emision_id, emision_cae, emision_ambiente";

/** Venta de empresa pendiente con 7 días o más sin cobrar (`ventas_empresa_vencidas`). */
export type VentaVencida = Omit<
  Funciones["ventas_empresa_vencidas"]["Returns"][number],
  "factura_a_id" | "patente"
> & {
  factura_a_id: number | null;
  patente: string | null;
};

/** Fila que devuelven las RPC de facturas A. */
export type FilaFacturaA = Funciones["crear_factura_a"]["Returns"];

/** Carpeta del bucket donde van los archivos de una empresa (`empresa/<id>/<uuid>.<ext>`). */
export const carpetaEmpresa = (empresaId: number) => `empresa/${String(empresaId)}`;

/**
 * Ventas de la empresa que todavía no están en ninguna factura, de la más nueva a la más vieja, de a
 * `TAMANO_PAGINA` con "Ver más" (cursor sobre `id`).
 */
export function useVentasSinFactura(empresaId: number) {
  return useInfiniteQuery({
    queryKey: clavesEmpresas.ventasSinFactura(empresaId),
    enabled: empresaId > 0,
    initialPageParam: null as number | null,
    queryFn: async ({ pageParam }): Promise<VentaDeEmpresa[]> => {
      let consulta = supabase
        .from("v_ventas_empresas")
        .select(COLUMNAS_VENTA_EMPRESA)
        .eq("empresa_id", empresaId)
        .is("factura_a_id", null)
        .order("id", { ascending: false })
        .limit(TAMANO_PAGINA);
      if (pageParam !== null) consulta = consulta.lt("id", pageParam);
      const { data, error } = await consulta;
      if (error) throw error;
      return data;
    },
    getNextPageParam: siguienteCursor,
  });
}

/** Ventas de una factura A (para verlas o cambiarlas). `facturaId` ≤ 0: no consulta. */
export function useVentasDeFactura(facturaId: number) {
  return useQuery({
    queryKey: clavesEmpresas.ventasDeFactura(facturaId),
    enabled: facturaId > 0,
    queryFn: async (): Promise<VentaDeEmpresa[]> => {
      const { data, error } = await supabase
        .from("v_ventas_empresas")
        .select(COLUMNAS_VENTA_EMPRESA)
        .eq("factura_a_id", facturaId)
        .order("id", { ascending: false });
      if (error) throw error;
      return data;
    },
  });
}

/** Facturas A de una empresa: primero las pendientes de depósito, después las pagadas. */
export function useFacturasA(empresaId: number) {
  return useQuery({
    queryKey: clavesEmpresas.facturas(empresaId),
    enabled: empresaId > 0,
    queryFn: async (): Promise<FacturaA[]> => {
      const { data, error } = await supabase
        .from("v_facturas_a")
        .select(COLUMNAS_FACTURA)
        .eq("empresa_id", empresaId)
        .order("depositada", { ascending: true })
        .order("fecha", { ascending: false })
        .order("id", { ascending: false });
      if (error) throw error;
      return data;
    },
  });
}

/** Ventas de empresas con 7 días o más sin cobrar (aviso de Facturas A). */
export function useVentasVencidas() {
  return useQuery({
    queryKey: clavesEmpresas.vencidas,
    staleTime: 0,
    queryFn: async (): Promise<VentaVencida[]> => {
      const { data, error } = await supabase.rpc("ventas_empresa_vencidas");
      if (error) throw error;
      return data;
    },
  });
}

/**
 * Borra del bucket los archivos que ninguna factura usa (`archivos_facturas_a_sin_uso`: subidos hace
 * más de un día y sin factura; quedan si una subida no llegó a registrarse o no se pudo borrar el
 * anterior). Por la API de Storage: la base no deja borrar objetos por SQL.
 */
export async function limpiarArchivosSinUso(): Promise<number> {
  const { data, error } = await supabase.rpc("archivos_facturas_a_sin_uso");
  if (error) throw error;
  const paths = data.map((f) => f.path);
  await borrarArchivos(paths);
  return paths.length;
}

/**
 * Al entrar a Facturas A, una vez por visita: limpia los archivos sin uso en segundo plano, sin
 * bloquear ni avisar en la pantalla. Si falla, queda la traza en la consola y se reintenta la
 * próxima vez.
 */
export function useLimpiarArchivosSinUso() {
  const hecha = useRef(false);
  useEffect(() => {
    if (hecha.current) return;
    hecha.current = true;
    limpiarArchivosSinUso().catch((e: unknown) => {
      console.warn("Facturas A: no se pudieron limpiar los archivos sin uso.", e);
    });
  }, []);
}

/**
 * Contador del badge del menú (`cantidad_ventas_empresa_vencidas`). Se relee cada 5 minutos: el
 * vencimiento depende del día, no de un movimiento. Si falla, el menú se muestra sin el badge.
 */
export function useCantidadVencidas() {
  return useQuery({
    queryKey: clavesEmpresas.cantidadVencidas,
    staleTime: 60_000,
    refetchInterval: 5 * 60_000,
    retry: false,
    queryFn: async (): Promise<number> => {
      const { data, error } = await supabase.rpc("cantidad_ventas_empresa_vencidas");
      if (error) throw error;
      return data;
    },
  });
}

/**
 * Todo lo que cambia con una factura o su depósito: empresas (resumen, ventas, facturas, vencidas),
 * las ventas de la caja y de los turnos (cobrada o pendiente) y Fondos (el depósito).
 */
function useInvalidarFacturas() {
  const queryClient = useQueryClient();
  return () =>
    Promise.all([
      queryClient.invalidateQueries({ queryKey: claveEmpresas }),
      queryClient.invalidateQueries({ queryKey: ["caja"] }),
      queryClient.invalidateQueries({ queryKey: ["turnos"] }),
      queryClient.invalidateQueries({ queryKey: claveFondos }),
    ]);
}

/** Las RPC de facturas A devuelven la fila de `facturas_a`. */
function filaFactura(respuesta: {
  data: FilaFacturaA | null;
  error: PostgrestError | null;
}): FilaFacturaA {
  if (respuesta.error) throw respuesta.error;
  if (!respuesta.data) throw new Error("La base no devolvió la factura. Recargá la página.");
  return respuesta.data;
}

/**
 * Relectura tras una escritura sin respuesta segura (venció el tiempo o se cortó la red): la factura
 * que tiene guardado ese path como archivo o comprobante, o null si ninguna lo tiene. El path es
 * `empresa/<id>/<uuid>.<ext>` (lo arma `pathArchivo`): no lleva caracteres especiales del filtro.
 */
async function facturaConArchivo(path: string): Promise<FilaFacturaA | null> {
  const { data, error } = await supabase
    .from("facturas_a")
    .select("*")
    .or(`archivo_path.eq."${path}",comprobante_path.eq."${path}"`)
    .limit(1);
  if (error) throw error;
  return data[0] ?? null;
}

export interface DatosCrearFactura extends DatosFactura {
  empresaId: number;
  ventaIds: number[];
  archivo: File | null;
}

/**
 * Crea la factura A. Con archivo: primero lo sube y después llama a la RPC con el path; si la RPC
 * falla, borra lo que subió (`subirYRegistrar`).
 */
export function useCrearFacturaA() {
  const invalidar = useInvalidarFacturas();
  return useMutation({
    mutationFn: async ({
      empresaId,
      ventaIds,
      fecha,
      numero,
      nota,
      archivo,
    }: DatosCrearFactura) => {
      const crear = (path: string | null) =>
        Promise.resolve(
          supabase.rpc("crear_factura_a", {
            p_empresa_id: empresaId,
            p_venta_ids: ventaIds,
            p_fecha: fecha,
            ...(numero !== null && { p_numero: numero }),
            ...(nota !== null && { p_nota: nota }),
            ...(path !== null && { p_archivo_path: path }),
          }),
        ).then(filaFactura);
      return archivo === null
        ? crear(null)
        : subirYRegistrar(carpetaEmpresa(empresaId), archivo, crear, facturaConArchivo);
    },
    onSuccess: invalidar,
    onError: invalidar,
  });
}

/** Reemplaza las ventas de una factura sin depositar (`fijar_ventas_factura_a`). */
export function useFijarVentasFacturaA() {
  const invalidar = useInvalidarFacturas();
  return useMutation({
    mutationFn: ({ facturaId, ventaIds }: { facturaId: number; ventaIds: number[] }) =>
      Promise.resolve(
        supabase.rpc("fijar_ventas_factura_a", { p_factura_id: facturaId, p_venta_ids: ventaIds }),
      ).then(filaFactura),
    onSuccess: invalidar,
    onError: invalidar,
  });
}

/** Fecha, número y nota (`actualizar_factura_a`; también en una depositada). */
export function useActualizarFacturaA() {
  const invalidar = useInvalidarFacturas();
  return useMutation({
    mutationFn: ({ facturaId, fecha, numero, nota }: DatosFactura & { facturaId: number }) =>
      Promise.resolve(
        supabase.rpc("actualizar_factura_a", {
          p_factura_id: facturaId,
          p_fecha: fecha,
          ...(numero !== null && { p_numero: numero }),
          ...(nota !== null && { p_nota: nota }),
        }),
      ).then(filaFactura),
    onSuccess: invalidar,
    onError: invalidar,
  });
}

/** Resultado de reemplazar un archivo: si el anterior no se pudo borrar, queda el aviso. */
export interface ResultadoArchivo {
  factura: FilaFacturaA;
  anteriorSinBorrar: boolean;
}

/**
 * Borra el archivo anterior después de reemplazarlo; si falla, la factura ya quedó bien (devuelve
 * true para avisarlo; el archivo suelto lo levanta la limpieza de `archivos_facturas_a_sin_uso`).
 * Antes relee la factura: si todavía usa ese path (otro admin la cambió al mismo tiempo y la pantalla
 * tenía un dato viejo), no lo borra.
 */
async function borrarAnterior(
  facturaId: number,
  anterior: string | null,
  nuevo: string | null,
): Promise<boolean> {
  if (anterior === null || anterior === nuevo) return false;
  try {
    const { data, error } = await supabase
      .from("facturas_a")
      .select("archivo_path, comprobante_path")
      .eq("id", facturaId)
      .maybeSingle();
    if (error) throw error;
    if (data !== null && (data.archivo_path === anterior || data.comprobante_path === anterior)) {
      return false;
    }
    await borrarArchivos([anterior]);
    return false;
  } catch {
    return true;
  }
}

/** Adjunta o reemplaza el archivo de la factura: sube, registra y borra el anterior. */
export function useAdjuntarArchivoFacturaA() {
  const invalidar = useInvalidarFacturas();
  return useMutation({
    mutationFn: async ({
      factura,
      archivo,
    }: {
      factura: Pick<FacturaA, "id" | "empresa_id" | "archivo_path">;
      archivo: File;
    }): Promise<ResultadoArchivo> => {
      const fila = await subirYRegistrar(
        carpetaEmpresa(factura.empresa_id),
        archivo,
        (path) =>
          Promise.resolve(
            supabase.rpc("adjuntar_archivo_factura_a", {
              p_factura_id: factura.id,
              p_archivo_path: path,
            }),
          ).then(filaFactura),
        facturaConArchivo,
      );
      return {
        factura: fila,
        anteriorSinBorrar: await borrarAnterior(
          factura.id,
          factura.archivo_path,
          fila.archivo_path,
        ),
      };
    },
    onSuccess: invalidar,
    onError: invalidar,
  });
}

/**
 * Marca la factura como depositada (`marcar_factura_a_depositada`): cobra sus ventas pendientes y
 * deja una fila "Depósito" en Fondos › Transferencia. El comprobante es opcional.
 */
export function useMarcarFacturaADepositada() {
  const invalidar = useInvalidarFacturas();
  return useMutation({
    mutationFn: async ({
      factura,
      comprobante,
      nota,
    }: {
      factura: Pick<FacturaA, "id" | "empresa_id">;
      comprobante: File | null;
      nota: string | null;
    }) => {
      const depositar = (path: string | null) =>
        Promise.resolve(
          supabase.rpc("marcar_factura_a_depositada", {
            p_factura_id: factura.id,
            ...(path !== null && { p_comprobante_path: path }),
            ...(nota !== null && { p_nota: nota }),
          }),
        ).then(filaFactura);
      return comprobante === null
        ? depositar(null)
        : subirYRegistrar(
            carpetaEmpresa(factura.empresa_id),
            comprobante,
            depositar,
            facturaConArchivo,
          );
    },
    onSuccess: invalidar,
    onError: invalidar,
  });
}

/** Adjunta o reemplaza el comprobante del depósito de una factura ya depositada. */
export function useAdjuntarComprobanteFacturaA() {
  const invalidar = useInvalidarFacturas();
  return useMutation({
    mutationFn: async ({
      factura,
      comprobante,
    }: {
      factura: Pick<FacturaA, "id" | "empresa_id" | "comprobante_path">;
      comprobante: File;
    }): Promise<ResultadoArchivo> => {
      const fila = await subirYRegistrar(
        carpetaEmpresa(factura.empresa_id),
        comprobante,
        (path) =>
          Promise.resolve(
            supabase.rpc("adjuntar_comprobante_factura_a", {
              p_factura_id: factura.id,
              p_comprobante_path: path,
            }),
          ).then(filaFactura),
        facturaConArchivo,
      );
      return {
        factura: fila,
        anteriorSinBorrar: await borrarAnterior(
          factura.id,
          factura.comprobante_path,
          fila.comprobante_path,
        ),
      };
    },
    onSuccess: invalidar,
    onError: invalidar,
  });
}

/**
 * Elimina una factura sin depositar (`eliminar_factura_a`, libera sus ventas) y después borra sus
 * archivos de Storage. `archivosSinBorrar`: la factura se eliminó pero el archivo quedó en el bucket.
 */
export function useEliminarFacturaA() {
  const invalidar = useInvalidarFacturas();
  return useMutation({
    mutationFn: async (facturaId: number) => {
      const fila = await Promise.resolve(
        supabase.rpc("eliminar_factura_a", { p_factura_id: facturaId }),
      ).then(filaFactura);
      const paths = [fila.archivo_path, fila.comprobante_path].filter(
        (p): p is string => p !== null,
      );
      let archivosSinBorrar = false;
      try {
        await borrarArchivos(paths);
      } catch {
        archivosSinBorrar = true;
      }
      return { factura: fila, archivosSinBorrar };
    },
    onSuccess: invalidar,
    onError: invalidar,
  });
}
