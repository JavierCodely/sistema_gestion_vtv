import { useInfiniteQuery, useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { siguienteCursor, siguienteCursorDe, TAMANO_PAGINA } from "@/compartido/lib/paginacion";
import type { RangoFechas } from "@/compartido/lib/rango-fechas";
import { supabase } from "@/compartido/lib/supabase";
import type { Database, Json } from "@/types/database";
import type { Cuenta, Fondo, TipoMovimientoManual } from "../lib/fondos";
import { claveFondos, clavesFondos } from "./claves";
import { claveEfectivo } from "./efectivo";

type Funciones = Database["public"]["Functions"];
type Vistas = Database["public"]["Views"];

/**
 * Fila de `resumen_fondos()` (una por fondo y cuenta, migración 74): saldo de todos los tiempos;
 * ingresos, egresos (positivo) y neto del rango.
 */
export type ResumenCuenta = Omit<Funciones["resumen_fondos"]["Returns"][number], "socio_id"> & {
  /** NULL = el fondo general (el tipo generado no marca anulables las columnas de una RPC). */
  socio_id: number | null;
};

/** Un fondo (el general o un socio) con el resumen de sus dos cuentas. */
export interface ResumenFondo {
  /** `null` = el fondo general. */
  fondo: Fondo;
  nombre: string;
  activo: boolean;
  cuentas: Partial<Record<Cuenta, ResumenCuenta>>;
}

/** Gastos sin anular de un fondo en el rango (`resumen_gastos_socios`, migración 74). */
export type GastosDeSocio = Omit<
  Funciones["resumen_gastos_socios"]["Returns"][number],
  "socio_id"
> & {
  /** NULL = el fondo general. */
  socio_id: number | null;
};
/** Fila única de `resumen_ventas_mixtas()`. Informativa: ya está incluida en las cuentas. */
export type ResumenVentasMixtas = Funciones["resumen_ventas_mixtas"]["Returns"][number];

const COLUMNAS_LIBRO =
  "cuenta, clave, fecha, fecha_local, origen, tipo, sentido, descripcion, nota, monto, usuario_nombre, venta_id, gasto_id, compra_id, movimiento_id, turno_id, caja_nombre, pago_mixto, venta_pasada, factura_a_id";

type FilaLibro = Pick<
  Vistas["v_movimientos_fondos"]["Row"],
  | "cuenta"
  | "clave"
  | "fecha"
  | "fecha_local"
  | "origen"
  | "tipo"
  | "sentido"
  | "descripcion"
  | "nota"
  | "monto"
  | "usuario_nombre"
  | "venta_id"
  | "gasto_id"
  | "compra_id"
  | "movimiento_id"
  | "turno_id"
  | "caja_nombre"
  | "pago_mixto"
  | "venta_pasada"
  | "factura_a_id"
>;

/** Una fila del libro de una cuenta (`v_movimientos_fondos`), con `monto` con signo. */
export type MovimientoFondos = Omit<
  FilaLibro,
  "cuenta" | "clave" | "fecha" | "origen" | "monto" | "pago_mixto" | "venta_pasada"
> & {
  cuenta: Cuenta;
  clave: string;
  fecha: string;
  origen: string;
  monto: number;
  pago_mixto: boolean;
  venta_pasada: boolean;
  /** Solo en efectivo: saldo de la caja de cambio después del movimiento (`movimientos_efectivo`). */
  saldo_resultante: number | null;
};

/** Cursor del libro: `(fecha, clave)` de la última fila (la vista no tiene un `id` propio). */
interface CursorLibro {
  fecha: string;
  clave: string;
}

function aMovimiento(fila: FilaLibro): MovimientoFondos {
  const { cuenta, clave, fecha, origen, monto } = fila;
  // Son NOT NULL en todas las ramas de la vista; el tipo generado de una vista no lo sabe.
  if (cuenta === null || clave === null || fecha === null || origen === null || monto === null) {
    throw new Error("El libro de Fondos devolvió un movimiento incompleto.");
  }
  return {
    ...fila,
    cuenta,
    clave,
    fecha,
    origen,
    monto,
    pago_mixto: fila.pago_mixto ?? false,
    venta_pasada: fila.venta_pasada ?? false,
    saldo_resultante: null,
  };
}

/** Junta las filas de `resumen_fondos` por fondo, en el orden de la BD (el general primero). */
export function agruparPorFondo(filas: ResumenCuenta[]): ResumenFondo[] {
  const fondos: ResumenFondo[] = [];
  for (const fila of filas) {
    let fondo = fondos.find((f) => f.fondo === fila.socio_id);
    if (!fondo) {
      fondo = {
        fondo: fila.socio_id,
        nombre: fila.socio_nombre,
        activo: fila.socio_activo,
        cuentas: {},
      };
      fondos.push(fondo);
    }
    fondo.cuentas[fila.cuenta] = fila;
  }
  return fondos;
}

/**
 * Saldos y totales de cada fondo (el general y cada socio) y cuenta en el rango (`resumen_fondos`).
 * Solo admin. `rango` null (fechas incompletas o invertidas): no consulta.
 */
export function useResumenFondos(rango: RangoFechas | null) {
  return useQuery({
    queryKey: clavesFondos.resumen(rango ?? { desde: "", hasta: "" }),
    enabled: rango !== null,
    queryFn: async (): Promise<ResumenFondo[]> => {
      const { data, error } = await supabase.rpc("resumen_fondos", {
        p_desde: rango?.desde ?? "",
        p_hasta: rango?.hasta ?? "",
      });
      if (error) throw error;
      return agruparPorFondo(data);
    },
  });
}

/** Gastos sin anular por socio (y del fondo general) en el rango. `rango` null: no consulta. */
export function useResumenGastosSocios(rango: RangoFechas | null) {
  return useQuery({
    queryKey: clavesFondos.resumenGastosSocios(rango ?? { desde: "", hasta: "" }),
    enabled: rango !== null,
    queryFn: async (): Promise<GastosDeSocio[]> => {
      const { data, error } = await supabase.rpc("resumen_gastos_socios", {
        p_desde: rango?.desde ?? "",
        p_hasta: rango?.hasta ?? "",
      });
      if (error) throw error;
      return data;
    },
  });
}

/**
 * Libro de una cuenta de un fondo (`fondo` null = el general; si no, el socio) en el rango
 * (`fecha_local` entre desde y hasta), del más nuevo al más viejo, con "Ver más". Se pagina por
 * `(fecha desc, clave desc)`: la fecha viaja tal cual llega (con microsegundos), entre comillas. En
 * efectivo suma el saldo resultante (el de ese fondo) de cada movimiento.
 */
export function useLibroFondos(cuenta: Cuenta, fondo: Fondo, rango: RangoFechas | null) {
  return useInfiniteQuery({
    queryKey: clavesFondos.libro(cuenta, fondo, rango ?? { desde: "", hasta: "" }),
    enabled: rango !== null,
    initialPageParam: null as CursorLibro | null,
    queryFn: async ({ pageParam }): Promise<MovimientoFondos[]> => {
      const base = supabase
        .from("v_movimientos_fondos")
        .select(COLUMNAS_LIBRO)
        .eq("cuenta", cuenta);
      let consulta = (fondo === null ? base.is("socio_id", null) : base.eq("socio_id", fondo))
        .gte("fecha_local", rango?.desde ?? "")
        .lte("fecha_local", rango?.hasta ?? "")
        .order("fecha", { ascending: false })
        .order("clave", { ascending: false })
        .limit(TAMANO_PAGINA);
      if (pageParam !== null) {
        consulta = consulta.or(
          `fecha.lt."${pageParam.fecha}",and(fecha.eq."${pageParam.fecha}",clave.lt."${pageParam.clave}")`,
        );
      }
      const { data, error } = await consulta;
      if (error) throw error;
      const movimientos = data.map(aMovimiento);
      return cuenta === "efectivo" ? conSaldoResultante(movimientos) : movimientos;
    },
    getNextPageParam: (ultima) =>
      siguienteCursorDe(ultima, ({ fecha, clave }): CursorLibro => ({ fecha, clave })),
  });
}

/** El libro de efectivo mostraba (y sigue mostrando) el saldo después de cada movimiento. */
async function conSaldoResultante(movimientos: MovimientoFondos[]): Promise<MovimientoFondos[]> {
  const ids = movimientos.flatMap((m) => (m.movimiento_id === null ? [] : [m.movimiento_id]));
  if (ids.length === 0) return movimientos;
  const { data, error } = await supabase
    .from("v_movimientos_efectivo")
    .select("id, saldo_resultante")
    .in("id", ids);
  if (error) throw error;
  const saldos = new Map(data.map((fila) => [fila.id, fila.saldo_resultante]));
  return movimientos.map((m) => ({
    ...m,
    saldo_resultante: m.movimiento_id === null ? null : (saldos.get(m.movimiento_id) ?? null),
  }));
}

/** Totales de las ventas mixtas del rango (sin anuladas). Informativos: no se suman a las cuentas. */
export function useResumenVentasMixtas(rango: RangoFechas | null) {
  return useQuery({
    queryKey: clavesFondos.resumenMixtas(rango ?? { desde: "", hasta: "" }),
    enabled: rango !== null,
    queryFn: async (): Promise<ResumenVentasMixtas | null> => {
      const { data, error } = await supabase.rpc("resumen_ventas_mixtas", {
        p_desde: rango?.desde ?? "",
        p_hasta: rango?.hasta ?? "",
      });
      if (error) throw error;
      return data[0] ?? null;
    },
  });
}

const COLUMNAS_MIXTA =
  "id, creado_en, caja_nombre, servicio_nombre, patente, usuario_nombre, precio, pago_efectivo, pago_qr, anulada, anulada_motivo";

export type VentaMixta = Pick<
  Vistas["v_ventas_mixtas"]["Row"],
  | "id"
  | "creado_en"
  | "caja_nombre"
  | "servicio_nombre"
  | "patente"
  | "usuario_nombre"
  | "precio"
  | "pago_efectivo"
  | "pago_qr"
  | "anulada"
  | "anulada_motivo"
>;

/** Ventas con pago mixto del rango (anuladas incluidas, se tachan), con "Ver más" por `id`. */
export function useVentasMixtas(rango: RangoFechas | null) {
  return useInfiniteQuery({
    queryKey: clavesFondos.mixtas(rango ?? { desde: "", hasta: "" }),
    enabled: rango !== null,
    initialPageParam: null as number | null,
    queryFn: async ({ pageParam }): Promise<VentaMixta[]> => {
      let consulta = supabase
        .from("v_ventas_mixtas")
        .select(COLUMNAS_MIXTA)
        .gte("fecha_local", rango?.desde ?? "")
        .lte("fecha_local", rango?.hasta ?? "")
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

/**
 * Movimiento manual de una cuenta de un fondo (`movimiento_fondos`; `fondo` null = el general). Un
 * retiro que deja la cuenta en negativo lo rechaza la BD (P0001, con el saldo disponible).
 */
export function useMovimientoFondos() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async ({
      cuenta,
      tipo,
      monto,
      nota,
      fondo,
    }: {
      cuenta: Cuenta;
      tipo: TipoMovimientoManual;
      monto: number;
      nota: string;
      fondo: Fondo;
    }) => {
      const { data, error } = await supabase.rpc("movimiento_fondos", {
        p_cuenta: cuenta,
        p_tipo: tipo,
        p_monto: monto,
        p_nota: nota,
        ...(fondo === null ? {} : { p_socio_id: fondo }),
      });
      if (error) throw error;
      return data;
    },
    onSuccess: () =>
      Promise.all([
        queryClient.invalidateQueries({ queryKey: claveFondos }),
        queryClient.invalidateQueries({ queryKey: claveEfectivo }),
      ]),
  });
}

/** Venta que explica una fila del libro (cierre de QR, depósito o la venta misma). */
export interface VentaDelMovimiento {
  id: number;
  creado_en: string;
  patente: string | null;
  servicio_nombre: string;
  categoria_nombre: string | null;
  certificado_nombre: string | null;
  condicional: boolean;
  /** Lo cobrado en la venta. */
  precio: number;
  /** Lo que la venta aporta a esta fila (en un cierre de QR, su parte en QR). */
  monto: number | null;
  medio: string;
  anulada: boolean;
  anulada_en: string | null;
  caja_nombre: string | null;
  usuario_nombre: string | null;
  cliente_transferencia: string | null;
  empresa_razon_social: string | null;
  cobrada_en: string | null;
  /** En un depósito: la venta la cobró este depósito (las otras ya estaban cobradas). */
  cobrada_en_este_deposito: boolean;
}

/** Turno de un cierre de QR. */
export interface TurnoDelMovimiento {
  id: number;
  caja_id: number;
  caja_nombre: string;
  abierto_en: string;
  cerrado_en: string | null;
  total_qr: number | null;
}

/** Factura A de un depósito, con sus archivos (paths del bucket `facturas-a`). */
export interface FacturaDelMovimiento {
  id: number;
  empresa_id: number;
  empresa_razon_social: string;
  empresa_cuit: string;
  numero: string | null;
  fecha: string;
  nota: string | null;
  archivo_path: string | null;
  depositada_en: string | null;
  depositada_por_nombre: string | null;
  comprobante_path: string | null;
  deposito_nota: string | null;
}

/** Lo que devuelve `detalle_movimiento_fondos(clave)` (migración 65, solo admin). */
export interface DetalleMovimiento {
  clave: string;
  cuenta: Cuenta;
  origen: string;
  tipo: string | null;
  sentido: string;
  fecha: string;
  descripcion: string | null;
  nota: string | null;
  monto: number;
  usuario_nombre: string | null;
  turno: TurnoDelMovimiento | null;
  factura: FacturaDelMovimiento | null;
  ventas: VentaDelMovimiento[];
}

type ObjetoJson = Record<string, Json | undefined>;

function esObjeto(valor: Json | undefined): valor is ObjetoJson {
  return typeof valor === "object" && valor !== null && !Array.isArray(valor);
}

/** El detalle llegó con otra forma que la de la migración: se avisa en vez de mostrar datos a medias. */
export class DetalleMalFormado extends Error {
  constructor(campo: string) {
    super(
      `No se pudo leer el detalle del movimiento (dato inesperado: ${campo}). Recargá la página.`,
    );
    this.name = "DetalleMalFormado";
  }
}

/** Lectores de un campo del jsonb: controlan el tipo y nombran el campo si no coincide. */
function lector(objeto: ObjetoJson, donde: string) {
  const falla = (campo: string): never => {
    throw new DetalleMalFormado(`${donde}.${campo}`);
  };
  return {
    texto(campo: string): string {
      const v = objeto[campo];
      return typeof v === "string" ? v : falla(campo);
    },
    textoONulo(campo: string): string | null {
      const v = objeto[campo];
      if (v === null || v === undefined) return null;
      return typeof v === "string" ? v : falla(campo);
    },
    numero(campo: string): number {
      const v = objeto[campo];
      return typeof v === "number" && Number.isFinite(v) ? v : falla(campo);
    },
    numeroONulo(campo: string): number | null {
      const v = objeto[campo];
      if (v === null || v === undefined) return null;
      return typeof v === "number" && Number.isFinite(v) ? v : falla(campo);
    },
    booleano(campo: string): boolean {
      const v = objeto[campo];
      return typeof v === "boolean" ? v : falla(campo);
    },
  };
}

function aTurno(json: Json | undefined): TurnoDelMovimiento | null {
  if (json === null || json === undefined) return null;
  if (!esObjeto(json)) throw new DetalleMalFormado("turno");
  const l = lector(json, "turno");
  return {
    id: l.numero("id"),
    caja_id: l.numero("caja_id"),
    caja_nombre: l.texto("caja_nombre"),
    abierto_en: l.texto("abierto_en"),
    cerrado_en: l.textoONulo("cerrado_en"),
    total_qr: l.numeroONulo("total_qr"),
  };
}

function aFactura(json: Json | undefined): FacturaDelMovimiento | null {
  if (json === null || json === undefined) return null;
  if (!esObjeto(json)) throw new DetalleMalFormado("factura");
  const l = lector(json, "factura");
  return {
    id: l.numero("id"),
    empresa_id: l.numero("empresa_id"),
    empresa_razon_social: l.texto("empresa_razon_social"),
    empresa_cuit: l.texto("empresa_cuit"),
    numero: l.textoONulo("numero"),
    fecha: l.texto("fecha"),
    nota: l.textoONulo("nota"),
    archivo_path: l.textoONulo("archivo_path"),
    depositada_en: l.textoONulo("depositada_en"),
    depositada_por_nombre: l.textoONulo("depositada_por_nombre"),
    comprobante_path: l.textoONulo("comprobante_path"),
    deposito_nota: l.textoONulo("deposito_nota"),
  };
}

function aVenta(json: Json | undefined, indice: number): VentaDelMovimiento {
  const donde = `ventas[${String(indice)}]`;
  if (!esObjeto(json)) throw new DetalleMalFormado(donde);
  const l = lector(json, donde);
  return {
    id: l.numero("id"),
    creado_en: l.texto("creado_en"),
    patente: l.textoONulo("patente"),
    servicio_nombre: l.texto("servicio_nombre"),
    categoria_nombre: l.textoONulo("categoria_nombre"),
    certificado_nombre: l.textoONulo("certificado_nombre"),
    condicional: l.booleano("condicional"),
    precio: l.numero("precio"),
    monto: l.numeroONulo("monto"),
    medio: l.texto("medio"),
    anulada: l.booleano("anulada"),
    anulada_en: l.textoONulo("anulada_en"),
    caja_nombre: l.textoONulo("caja_nombre"),
    usuario_nombre: l.textoONulo("usuario_nombre"),
    cliente_transferencia: l.textoONulo("cliente_transferencia"),
    empresa_razon_social: l.textoONulo("empresa_razon_social"),
    cobrada_en: l.textoONulo("cobrada_en"),
    cobrada_en_este_deposito: l.booleano("cobrada_en_este_deposito"),
  };
}

const CUENTAS: readonly Cuenta[] = ["efectivo", "transferencia"];

/**
 * El jsonb llega sin tipo: se arma campo por campo con la forma que define la migración (también
 * el turno, la factura y cada venta que se muestran). Si algo no coincide, `DetalleMalFormado` con
 * el campo: la pantalla lo muestra en vez de datos a medias.
 */
export function aDetalleMovimiento(json: Json): DetalleMovimiento {
  if (!esObjeto(json)) throw new DetalleMalFormado("detalle");
  const l = lector(json, "detalle");
  const cuenta = CUENTAS.find((c) => c === json.cuenta);
  if (cuenta === undefined) throw new DetalleMalFormado("detalle.cuenta");
  const ventas = json.ventas;
  if (!Array.isArray(ventas)) throw new DetalleMalFormado("detalle.ventas");
  return {
    clave: l.texto("clave"),
    cuenta,
    origen: l.texto("origen"),
    tipo: l.textoONulo("tipo"),
    sentido: l.texto("sentido"),
    fecha: l.texto("fecha"),
    descripcion: l.textoONulo("descripcion"),
    nota: l.textoONulo("nota"),
    monto: l.numero("monto"),
    usuario_nombre: l.textoONulo("usuario_nombre"),
    turno: aTurno(json.turno),
    factura: aFactura(json.factura),
    ventas: ventas.map((v, i) => aVenta(v, i)),
  };
}

/** De qué es una fila del libro de Fondos (`detalle_movimiento_fondos`). `clave` null: no consulta. */
export function useDetalleMovimiento(clave: string | null) {
  return useQuery({
    queryKey: clavesFondos.detalle(clave ?? ""),
    enabled: clave !== null,
    queryFn: async (): Promise<DetalleMovimiento> => {
      const { data, error } = await supabase.rpc("detalle_movimiento_fondos", {
        p_clave: clave ?? "",
      });
      if (error) throw error;
      return aDetalleMovimiento(data);
    },
  });
}

/**
 * Traspaso entre el fondo de un socio y el fondo general (`traspaso_fondos`, migración 74), en
 * efectivo o transferencia: `desde` o `hacia` es el socio y el otro, `null` (el general). Si el origen
 * no alcanza, la BD lo rechaza (P0001, con el saldo) y no se mueve nada.
 */
export function useTraspasoFondos() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async ({
      cuenta,
      monto,
      nota,
      desde,
      hacia,
    }: {
      cuenta: Cuenta;
      monto: number;
      nota: string;
      desde: Fondo;
      hacia: Fondo;
    }) => {
      const { data, error } = await supabase.rpc("traspaso_fondos", {
        p_cuenta: cuenta,
        p_monto: monto,
        p_nota: nota,
        ...(desde === null ? {} : { p_desde_socio_id: desde }),
        ...(hacia === null ? {} : { p_hacia_socio_id: hacia }),
      });
      if (error) throw error;
      return data;
    },
    onSuccess: () =>
      Promise.all([
        queryClient.invalidateQueries({ queryKey: claveFondos }),
        queryClient.invalidateQueries({ queryKey: claveEfectivo }),
      ]),
  });
}
