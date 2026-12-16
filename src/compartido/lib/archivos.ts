import { supabase } from "@/compartido/lib/supabase";

/**
 * Archivos de las facturas A y de los comprobantes de depósito (migración 65): bucket privado
 * `facturas-a` de Storage. Solo un admin activo lee, sube, reemplaza y borra (políticas de
 * `storage.objects`); las RPC que guardan un path exigen que el archivo ya esté subido. Lo usan la
 * pantalla de Facturas A (`empresas`) y el detalle del libro de Fondos.
 */
export const BUCKET_FACTURAS_A = "facturas-a";

/** Mismo tope que el bucket (`file_size_limit`). */
export const TAMANO_MAXIMO_ARCHIVO = 10 * 1024 * 1024;

/** Tipos que acepta el bucket (`allowed_mime_types`) y la extensión con la que se guardan. */
const EXTENSIONES: Record<string, string> = {
  "application/pdf": "pdf",
  "image/jpeg": "jpg",
  "image/png": "png",
  "image/webp": "webp",
};

/** Tipo según la extensión, para un archivo que llega sin `type` (pasa en algunos sistemas). */
const TIPOS_POR_EXTENSION: Record<string, string> = {
  pdf: "application/pdf",
  jpg: "image/jpeg",
  jpeg: "image/jpeg",
  png: "image/png",
  webp: "image/webp",
};

/** Para el `accept` de un `<input type="file">`. */
export const ACEPTA_ARCHIVOS =
  ".pdf,.jpg,.jpeg,.png,.webp,application/pdf,image/jpeg,image/png,image/webp";

export const TEXTO_TIPOS_ARCHIVO = "PDF, JPG, PNG o WEBP, hasta 10 MB";

/** Cuánto vale una URL firmada para ver o descargar un archivo. */
const VIGENCIA_URL_SEGUNDOS = 120;

/** Tipo del archivo (MIME) que se va a guardar; null si no es uno de los permitidos. */
export function tipoDeArchivo(archivo: Pick<File, "name" | "type">): string | null {
  if (archivo.type in EXTENSIONES) return archivo.type;
  if (archivo.type !== "") return null;
  const extension = archivo.name.split(".").pop()?.toLowerCase() ?? "";
  return TIPOS_POR_EXTENSION[extension] ?? null;
}

/** Revisa tipo y tamaño antes de subir (las mismas reglas que el bucket). null = sirve. */
export function validarArchivo(archivo: Pick<File, "name" | "type" | "size">): string | null {
  if (tipoDeArchivo(archivo) === null) {
    return "El archivo tiene que ser PDF, JPG, PNG o WEBP.";
  }
  if (archivo.size === 0) return "El archivo está vacío.";
  if (archivo.size > TAMANO_MAXIMO_ARCHIVO) return "El archivo supera los 10 MB.";
  return null;
}

/**
 * Path único dentro del bucket: `<carpeta>/<uuid>.<ext>` (ej. `empresa/3/9f…c1.pdf`). Nunca se pisa
 * un archivo existente: cada subida es un objeto nuevo.
 */
export function pathArchivo(carpeta: string, archivo: Pick<File, "name" | "type">): string {
  const tipo = tipoDeArchivo(archivo);
  const extension = tipo === null ? "bin" : (EXTENSIONES[tipo] ?? "bin");
  return `${carpeta}/${crypto.randomUUID()}.${extension}`;
}

/** Error de Storage (en inglés) → mensaje para la pantalla. */
function mensajeDeStorage(error: unknown, accion: string): string {
  const estado =
    typeof error === "object" && error !== null && "statusCode" in error
      ? String(error.statusCode)
      : "";
  const mensaje =
    typeof error === "object" && error !== null && "message" in error ? String(error.message) : "";
  if (estado === "413" || /too large|exceeded the maximum/i.test(mensaje)) {
    return "El archivo supera los 10 MB.";
  }
  if (estado === "415" || /mime type|not supported/i.test(mensaje)) {
    return "El archivo tiene que ser PDF, JPG, PNG o WEBP.";
  }
  if (estado === "403" || /row-level security|unauthorized/i.test(mensaje)) {
    return "No tenés permiso para manejar archivos de facturas.";
  }
  if (estado === "404" || /not found/i.test(mensaje)) {
    return "El archivo ya no está guardado.";
  }
  if (/timeout|timed out|aborted/i.test(mensaje)) {
    return `No se pudo ${accion}: tardó demasiado. Intentá de nuevo.`;
  }
  if (/failed to fetch|networkerror|load failed|fetch failed/i.test(mensaje)) {
    return `No se pudo ${accion}: revisá tu conexión e intentá de nuevo.`;
  }
  return `No se pudo ${accion}. Intentá de nuevo.`;
}

/** Sube un archivo nuevo al bucket (nunca reemplaza: el path es único). */
export async function subirArchivo(path: string, archivo: File): Promise<void> {
  const { error } = await supabase.storage.from(BUCKET_FACTURAS_A).upload(path, archivo, {
    contentType: tipoDeArchivo(archivo) ?? undefined,
    upsert: false,
  });
  if (error) throw new Error(mensajeDeStorage(error, "subir el archivo"));
}

/** Borra archivos del bucket (por la API: la BD no deja borrar objetos por SQL). */
export async function borrarArchivos(paths: readonly string[]): Promise<void> {
  if (paths.length === 0) return;
  const { error } = await supabase.storage.from(BUCKET_FACTURAS_A).remove([...paths]);
  if (error) throw new Error(mensajeDeStorage(error, "borrar el archivo"));
}

/**
 * Rechazo definitivo de la base: un error de Postgres o de PostgREST trae su `code` (SQLSTATE o
 * `PGRST…`) y la escritura no se hizo. Un corte de red o un pedido vencido llegan sin código: la RPC
 * pudo haberse ejecutado igual.
 */
export function esRechazoDeLaBase(error: unknown): boolean {
  return (
    typeof error === "object" &&
    error !== null &&
    "code" in error &&
    typeof error.code === "string" &&
    error.code !== ""
  );
}

/**
 * Sube el archivo y después registra su path en la BD con `registrar` (la RPC verifica que esté
 * subido).
 *
 * - La base lo rechazó (`esRechazoDeLaBase`): borra lo que se subió y relanza el error de la RPC.
 * - Sin respuesta segura (venció el tiempo o se cortó la red): la RPC pudo haber guardado el path.
 *   `buscarRegistrado(path)` lo relee: si quedó guardado, la operación salió bien y devuelve esa
 *   fila. Si no aparece, relanza el error **sin borrar** el archivo: la RPC todavía podría estar
 *   terminando en la base y quedaría apuntando a un archivo borrado. Un archivo que de verdad quedó
 *   sin uso lo borra la limpieza de `archivos_facturas_a_sin_uso()` (solo los de más de un día).
 */
export async function subirYRegistrar<T>(
  carpeta: string,
  archivo: File,
  registrar: (path: string) => Promise<T>,
  buscarRegistrado: (path: string) => Promise<T | null>,
): Promise<T> {
  const error = validarArchivo(archivo);
  if (error !== null) throw new Error(error);
  const path = pathArchivo(carpeta, archivo);
  await subirArchivo(path, archivo);
  try {
    return await registrar(path);
  } catch (e) {
    if (esRechazoDeLaBase(e)) {
      // Si tampoco se puede borrar, queda suelto y sin uso (lo levanta la limpieza): el error que
      // importa es el de la RPC.
      await borrarArchivos([path]).catch(() => undefined);
      throw e;
    }
    let registrado: T | null;
    try {
      registrado = await buscarRegistrado(path);
    } catch {
      throw e;
    }
    if (registrado !== null) return registrado;
    throw e;
  }
}

/** URL firmada (vale unos minutos) para ver o, con `descargar`, bajar el archivo. */
export async function urlFirmada(
  path: string,
  { descargar = false }: { descargar?: boolean } = {},
): Promise<string> {
  const nombre = path.split("/").pop() ?? "archivo";
  const { data, error } = await supabase.storage
    .from(BUCKET_FACTURAS_A)
    .createSignedUrl(path, VIGENCIA_URL_SEGUNDOS, descargar ? { download: nombre } : undefined);
  if (error) throw new Error(mensajeDeStorage(error, "abrir el archivo"));
  return data.signedUrl;
}
