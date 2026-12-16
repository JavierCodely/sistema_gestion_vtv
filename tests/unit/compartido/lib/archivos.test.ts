import { beforeEach, describe, expect, it, vi } from "vitest";
import {
  BUCKET_FACTURAS_A,
  esRechazoDeLaBase,
  pathArchivo,
  subirYRegistrar,
  tipoDeArchivo,
  urlFirmada,
  validarArchivo,
} from "@/compartido/lib/archivos";
import {
  archivosBorrados,
  archivosSubidos,
  fallarStorage,
  reiniciarSupabaseFalso,
} from "@tests/soporte/supabase-falso";

vi.mock("@/compartido/lib/supabase", async () => ({
  supabase: (await import("@tests/soporte/supabase-falso")).supabaseFalso,
}));

const pdf = (tamano = 1000, nombre = "factura.pdf", tipo = "application/pdf") =>
  new File([new Uint8Array(tamano)], nombre, { type: tipo });

beforeEach(() => {
  reiniciarSupabaseFalso();
});

describe("archivos de facturas A", () => {
  it("acepta PDF e imágenes hasta 10 MB, con las reglas del bucket", () => {
    expect(validarArchivo(pdf())).toBeNull();
    expect(validarArchivo(pdf(10, "foto.png", "image/png"))).toBeNull();
    expect(validarArchivo(pdf(10, "planilla.xlsx", "application/vnd.ms-excel"))).toBe(
      "El archivo tiene que ser PDF, JPG, PNG o WEBP.",
    );
    expect(validarArchivo(pdf(0))).toBe("El archivo está vacío.");
    expect(validarArchivo(pdf(10 * 1024 * 1024 + 1))).toBe("El archivo supera los 10 MB.");
    // Sin tipo (algunos sistemas): por la extensión.
    expect(tipoDeArchivo({ name: "comprobante.JPEG", type: "" })).toBe("image/jpeg");
  });

  it("el path es único por subida, en la carpeta de la empresa", () => {
    const uno = pathArchivo("empresa/3", pdf());
    const otro = pathArchivo("empresa/3", pdf());
    expect(uno).toMatch(/^empresa\/3\/[0-9a-f-]{36}\.pdf$/);
    expect(uno).not.toBe(otro);
  });

  it("sube primero y registra después; si la BD rechaza, borra lo subido y muestra su error", async () => {
    const registrar = vi.fn((path: string) => Promise.resolve({ id: 1, path }));
    const buscar = vi.fn(() => Promise.resolve(null));
    const resultado = await subirYRegistrar("empresa/3", pdf(), registrar, buscar);
    expect(archivosSubidos.get(resultado.path)?.bucket).toBe(BUCKET_FACTURAS_A);
    expect(archivosSubidos.get(resultado.path)?.opciones).toEqual({
      contentType: "application/pdf",
      upsert: false,
    });

    // Rechazo de la base: error de Postgres con código.
    const rechazo = Object.assign(new Error("La factura ya está depositada"), { code: "P0001" });
    await expect(
      subirYRegistrar("empresa/3", pdf(), () => Promise.reject(rechazo), buscar),
    ).rejects.toBe(rechazo);
    expect(archivosBorrados).toHaveLength(1);
    expect(archivosSubidos.has(archivosBorrados[0] ?? "")).toBe(false);
    // Rechazada con seguridad: no hace falta releer.
    expect(buscar).not.toHaveBeenCalled();
  });

  it("RPC vencida pero guardada: relee, devuelve lo guardado y no borra el archivo", async () => {
    const vencida = Object.assign(new Error("AbortError: signal timed out"), { code: "" });
    const buscar = vi.fn((path: string) => Promise.resolve({ id: 7, path }));
    const resultado = await subirYRegistrar(
      "empresa/3",
      pdf(),
      () => Promise.reject(vencida),
      buscar,
    );
    expect(resultado.id).toBe(7);
    expect(buscar).toHaveBeenCalledWith(resultado.path);
    expect(archivosBorrados).toHaveLength(0);
    expect(archivosSubidos.has(resultado.path)).toBe(true);
  });

  it("RPC vencida y no guardada: muestra el error y no borra (la RPC puede estar terminando)", async () => {
    const vencida = new TypeError("Failed to fetch");
    const buscar = vi.fn(() => Promise.resolve(null));
    await expect(
      subirYRegistrar("empresa/3", pdf(), () => Promise.reject(vencida), buscar),
    ).rejects.toBe(vencida);
    expect(buscar).toHaveBeenCalledTimes(1);
    expect(archivosBorrados).toHaveLength(0);
    expect(archivosSubidos.size).toBe(1);

    // Si tampoco se puede releer, el error es el de la RPC y el archivo queda.
    await expect(
      subirYRegistrar(
        "empresa/3",
        pdf(),
        () => Promise.reject(vencida),
        () => Promise.reject(new Error("sin red")),
      ),
    ).rejects.toBe(vencida);
    expect(archivosBorrados).toHaveLength(0);
  });

  it("esRechazoDeLaBase: solo los errores con código de Postgres o PostgREST", () => {
    expect(esRechazoDeLaBase({ code: "23505", message: "duplicada" })).toBe(true);
    expect(esRechazoDeLaBase({ code: "PGRST301", message: "JWT" })).toBe(true);
    expect(esRechazoDeLaBase({ code: "", message: "TypeError: Failed to fetch" })).toBe(false);
    expect(esRechazoDeLaBase(new Error("La operación tardó demasiado"))).toBe(false);
    expect(esRechazoDeLaBase(null)).toBe(false);
  });

  it("no sube un archivo inválido y traduce los errores de Storage", async () => {
    const registrar = vi.fn();
    const buscar = vi.fn();
    await expect(subirYRegistrar("empresa/3", pdf(0), registrar, buscar)).rejects.toThrow(
      "El archivo está vacío.",
    );
    expect(archivosSubidos.size).toBe(0);

    fallarStorage("upload", {
      message: "new row violates row-level security policy",
      statusCode: "403",
    });
    await expect(subirYRegistrar("empresa/3", pdf(), registrar, buscar)).rejects.toThrow(
      "No tenés permiso para manejar archivos de facturas.",
    );
    expect(registrar).not.toHaveBeenCalled();
  });

  it("URL firmada para ver o descargar", async () => {
    expect(await urlFirmada("empresa/3/a.pdf")).toBe(
      "https://storage.test/facturas-a/empresa/3/a.pdf",
    );
    expect(await urlFirmada("empresa/3/a.pdf", { descargar: true })).toBe(
      "https://storage.test/facturas-a/empresa/3/a.pdf?download=a.pdf",
    );
    fallarStorage("createSignedUrl", { message: "Object not found", statusCode: "404" });
    await expect(urlFirmada("empresa/3/b.pdf")).rejects.toThrow("El archivo ya no está guardado.");
  });
});
