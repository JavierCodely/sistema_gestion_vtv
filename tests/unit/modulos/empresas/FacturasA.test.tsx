import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { toast } from "sonner";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { authDePrueba, perfilDePrueba, renderRuta } from "@tests/soporte/render";
import {
  argumentosDe,
  argumentosRpc,
  archivosBorrados,
  archivosSubidos,
  conFiltro,
  llamadas,
  reiniciarSupabaseFalso,
  responder,
  responderRpc,
  responderRpcEnCurso,
} from "@tests/soporte/supabase-falso";

vi.mock("sonner", () => ({ toast: { success: vi.fn(), warning: vi.fn(), error: vi.fn() } }));
vi.mock("@/compartido/lib/supabase", async () => ({
  supabase: (await import("@tests/soporte/supabase-falso")).supabaseFalso,
}));

const admin = authDePrueba({ perfil: perfilDePrueba({ rol: "admin" }) });
const normal = (texto: string | null | undefined) => (texto ?? "").replace(/\s/g, " ");

function resumen(cambios: Record<string, unknown>) {
  return {
    empresa_id: 3,
    razon_social: "Transportes Sur SA",
    cuit: "30712345671",
    activa: true,
    pendientes_cantidad: 2,
    pendientes_total: 48000,
    cobradas_cantidad: 1,
    cobradas_total: 30000,
    sin_factura_cantidad: 1,
    vencidas_cantidad: 1,
    ultima_venta: "2026-12-14T13:00:00Z",
    ...cambios,
  };
}

function venta(cambios: Record<string, unknown>) {
  return {
    id: 81,
    creado_en: "2026-12-14T13:00:00Z",
    patente: "AB123CD",
    servicio_nombre: "VTV auto",
    categoria_nombre: "Autos",
    certificado_nombre: "Certificado E",
    condicional: false,
    precio: 30000,
    caja_nombre: "Caja 1",
    usuario_nombre: "Carlos Demo",
    anulada: false,
    cobrada_en: null,
    pendiente: true,
    vencida: false,
    dias_sin_cobrar: 1,
    factura_a_id: null,
    ...cambios,
  };
}

function factura(cambios: Record<string, unknown>) {
  return {
    id: 2,
    empresa_id: 3,
    numero: "0003-12",
    fecha: "2026-12-11",
    nota: null,
    archivo_path: "empresa/3/a.pdf",
    creada_en: "2026-12-11T13:00:00Z",
    depositada_en: null,
    depositada_por_nombre: null,
    comprobante_path: null,
    deposito_nota: null,
    depositada: false,
    cantidad_ventas: 1,
    cantidad_anuladas: 0,
    cantidad_pendientes: 1,
    total: 18000,
    cobrado: 0,
    pendiente: 18000,
    estado: "pendiente",
    emision_id: null,
    emision_cae: null,
    emision_ambiente: null,
    ...cambios,
  };
}

const pdf = () => new File([new Uint8Array(2048)], "factura.pdf", { type: "application/pdf" });

beforeEach(() => {
  reiniciarSupabaseFalso();
  vi.mocked(toast.success).mockClear();
  responderRpc("cantidad_ventas_empresa_vencidas", { data: 0 });
  responderRpc("ventas_empresa_vencidas", { data: [] });
  responderRpc("archivos_facturas_a_sin_uso", { data: [] });
  responderRpc("resumen_empresas", {
    data: [
      resumen({}),
      resumen({
        empresa_id: 4,
        razon_social: "Tránsito Norte SRL",
        cuit: "20123456786",
        pendientes_cantidad: 0,
        pendientes_total: 0,
        vencidas_cantidad: 0,
        sin_factura_cantidad: 0,
      }),
    ],
  });
  responder("empresas", "select", {
    data: {
      id: 3,
      razon_social: "Transportes Sur SA",
      cuit: "30712345671",
      telefono: "011 4444-5555",
      email: null,
      nota: null,
      activa: true,
    },
  });
  responder(
    "v_ventas_empresas",
    "select",
    { data: [venta({}), venta({ id: 82, patente: "CD456EF", precio: 20000 })] },
    { cuando: conFiltro("is", "factura_a_id", null) },
  );
  responder("v_facturas_a", "select", { data: [factura({})] });
});

describe("Facturas A (admin)", () => {
  it("lista las empresas que deben arriba, destacadas, y las al día abajo", async () => {
    renderRuta("/admin/facturas-a", admin);
    const deudora = await screen.findByTestId("empresa-deudora-3");
    expect(normal(deudora.textContent)).toContain("Transportes Sur SA");
    expect(normal(deudora.textContent)).toContain("CUIT 30-71234567-1");
    expect(normal(deudora.textContent)).toContain("$ 48.000,00");
    expect(normal(deudora.textContent)).toContain("1 con 7 días o más");
    const alDia = screen.getByTestId("empresa-al-dia-4");
    expect(normal(alDia.textContent)).toContain("Tránsito Norte SRL");
    expect(within(alDia).getByText("Al día")).toBeInTheDocument();
    // La fila entera abre la empresa.
    await userEvent.click(within(alDia).getByText("20-12345678-6"));
    expect(await screen.findByRole("heading", { name: "Transportes Sur SA" })).toBeInTheDocument();
  });

  it("el menú lleva el badge de vencidas y la pantalla las avisa", async () => {
    responderRpc("cantidad_ventas_empresa_vencidas", { data: 2 });
    responderRpc("ventas_empresa_vencidas", {
      data: [
        {
          venta_id: 70,
          empresa_id: 3,
          empresa_razon_social: "Transportes Sur SA",
          patente: "ZZ999ZZ",
          servicio_nombre: "VTV auto",
          precio: 30000,
          creado_en: "2026-12-01T13:00:00Z",
          fecha: "2026-12-01",
          dias: 14,
          factura_a_id: null,
        },
      ],
    });
    renderRuta("/admin/facturas-a", admin);
    const enlace = await screen.findByRole("link", { name: /Facturas A/ });
    expect(await within(enlace).findByTestId("badge-vencidas")).toHaveTextContent("2");
    const aviso = await screen.findByTestId("aviso-vencidas");
    expect(aviso).toHaveTextContent("1 venta lleva 7 días o más sin cobrar");
    expect(normal(within(aviso).getByTestId("vencida-70").textContent)).toContain("ZZ999ZZ");
  });

  it("sin vencidas no hay badge; si no se puede leer, tampoco (el menú sigue)", async () => {
    responderRpc("cantidad_ventas_empresa_vencidas", { error: { message: "falló" } });
    renderRuta("/admin/facturas-a", admin);
    await screen.findByTestId("empresa-deudora-3");
    expect(screen.queryByTestId("badge-vencidas")).toBeNull();
  });

  it("al entrar limpia en segundo plano los archivos sin uso, una vez por visita", async () => {
    responderRpc("archivos_facturas_a_sin_uso", {
      data: [
        { path: "empresa/3/viejo.pdf", subido_en: "2026-12-10T10:00:00Z" },
        { path: "empresa/4/suelto.png", subido_en: "2026-12-11T10:00:00Z" },
      ],
    });
    renderRuta("/admin/facturas-a", admin);
    await screen.findByTestId("empresa-deudora-3");
    await waitFor(() => {
      expect(archivosBorrados).toEqual(["empresa/3/viejo.pdf", "empresa/4/suelto.png"]);
    });
    expect(llamadas.filter((l) => l.tabla === "rpc:archivos_facturas_a_sin_uso")).toHaveLength(1);
  });

  it("si la limpieza falla, la pantalla sigue y queda la traza en la consola", async () => {
    const aviso = vi.spyOn(console, "warn").mockImplementation(() => undefined);
    responderRpc("archivos_facturas_a_sin_uso", {
      error: { code: "42501", message: "Solo el administrador puede hacer esto" },
    });
    renderRuta("/admin/facturas-a", admin);
    expect(await screen.findByTestId("empresa-deudora-3")).toBeInTheDocument();
    await waitFor(() => {
      expect(aviso).toHaveBeenCalledWith(
        "Facturas A: no se pudieron limpiar los archivos sin uso.",
        expect.objectContaining({ code: "42501" }),
      );
    });
    expect(screen.queryByText("Solo el administrador puede hacer esto")).toBeNull();
    expect(archivosBorrados).toHaveLength(0);
    aviso.mockRestore();
  });

  it("alta de empresa: controla el CUIT como la BD y guarda los opcionales vacíos en null", async () => {
    responder("empresas", "insert", {
      data: { id: 9, razon_social: "Nueva SA", cuit: "30712345671", activa: true },
    });
    renderRuta("/admin/facturas-a", admin);
    await userEvent.click(await screen.findByRole("button", { name: "Nueva empresa" }));
    const dialogo = await screen.findByRole("dialog", { name: "Nueva empresa" });
    await userEvent.type(within(dialogo).getByLabelText("Razón social"), "Nueva SA");
    await userEvent.type(within(dialogo).getByLabelText("CUIT"), "30-71234567-8");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Guardar" }));
    expect(
      await within(dialogo).findByText("El CUIT no es válido: revisá los 11 números."),
    ).toBeInTheDocument();
    expect(argumentosDe("empresas", "insert")).toBeUndefined();

    await userEvent.clear(within(dialogo).getByLabelText("CUIT"));
    await userEvent.type(within(dialogo).getByLabelText("CUIT"), "30-71234567-1");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Guardar" }));
    await waitFor(() => {
      expect(argumentosDe("empresas", "insert")).toEqual([
        {
          razon_social: "Nueva SA",
          cuit: "30712345671",
          telefono: null,
          email: null,
          nota: null,
          activa: true,
        },
      ]);
    });
    await waitFor(() => {
      expect(screen.queryByRole("dialog", { name: "Nueva empresa" })).toBeNull();
    });
  });

  it("un CUIT repetido muestra el mensaje de la pantalla", async () => {
    responder("empresas", "insert", {
      error: {
        code: "23505",
        message: 'duplicate key value violates unique constraint "empresas_cuit_unico"',
      },
    });
    renderRuta("/admin/facturas-a", admin);
    await userEvent.click(await screen.findByRole("button", { name: "Nueva empresa" }));
    const dialogo = await screen.findByRole("dialog", { name: "Nueva empresa" });
    await userEvent.type(within(dialogo).getByLabelText("Razón social"), "Otra SA");
    await userEvent.type(within(dialogo).getByLabelText("CUIT"), "30712345671");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Guardar" }));
    expect(
      await within(dialogo).findByText("Ya existe una empresa con ese CUIT."),
    ).toBeInTheDocument();
  });
});

describe("Empresas: caracteres que no se pueden guardar (migración 68)", () => {
  const casos = [
    [
      "insert",
      "La razón social tiene caracteres que no se pueden guardar: escribila de nuevo sin pegarla",
    ],
    [
      "insert",
      "El teléfono tiene caracteres que no se pueden guardar: escribilo de nuevo sin pegarlo",
    ],
    [
      "insert",
      "El email tiene caracteres que no se pueden guardar: escribilo de nuevo sin pegarlo",
    ],
    [
      "insert",
      "La nota tiene caracteres que no se pueden guardar (solo se admiten saltos de línea)",
    ],
  ] as const;
  it.each(casos)(
    "el rechazo 22023 de la BD se ve en el diálogo de empresa: %s %s",
    async (op, mensaje) => {
      responder("empresas", op, { error: { code: "22023", message: mensaje } });
      renderRuta("/admin/facturas-a", admin);
      await userEvent.click(await screen.findByRole("button", { name: "Nueva empresa" }));
      const dialogo = await screen.findByRole("dialog", { name: "Nueva empresa" });
      await userEvent.type(within(dialogo).getByLabelText("Razón social"), "Otra SA");
      await userEvent.type(within(dialogo).getByLabelText("CUIT"), "30712345671");
      await userEvent.click(within(dialogo).getByRole("button", { name: "Guardar" }));
      expect(await within(dialogo).findByText(mensaje)).toBeInTheDocument();
    },
  );

  it("al editar, el rechazo de la BD también se ve en el diálogo", async () => {
    const mensaje =
      "La razón social tiene caracteres que no se pueden guardar: escribila de nuevo sin pegarla";
    responder("empresas", "update", { error: { code: "22023", message: mensaje } });
    renderRuta("/admin/facturas-a/empresas/3", admin);
    await userEvent.click(await screen.findByRole("button", { name: "Editar empresa" }));
    const dialogo = await screen.findByRole("dialog");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Guardar" }));
    expect(await within(dialogo).findByText(mensaje)).toBeInTheDocument();
  });
});

describe("Detalle de una empresa", () => {
  it("muestra las ventas sin factura y las facturas con su archivo", async () => {
    renderRuta("/admin/facturas-a/empresas/3", admin);
    expect(await screen.findByRole("heading", { name: "Transportes Sur SA" })).toBeInTheDocument();
    const fila = await screen.findByTestId("venta-empresa-81");
    expect(normal(fila.textContent)).toContain("AB123CD");
    expect(normal(fila.textContent)).toContain("Certificado E");
    expect(normal(fila.textContent)).toContain("Carlos Demo");
    expect(within(fila).getByText("Pendiente")).toBeInTheDocument();
    const tarjeta = await screen.findByTestId("factura-a-2");
    expect(tarjeta).toHaveTextContent("Factura A 0003-12");
    expect(tarjeta).toHaveTextContent("Sin depositar");
    expect(normal(within(tarjeta).getByTestId("factura-total-2").textContent)).toBe("$ 18.000,00");
    expect(
      within(tarjeta).getByRole("button", { name: "Ver la factura 0003-12" }),
    ).toBeInTheDocument();
  });

  it("crea una factura A con varias ventas: sube el PDF y registra su path", async () => {
    responderRpc("crear_factura_a", { data: { id: 5, numero: "0003-20" } });
    renderRuta("/admin/facturas-a/empresas/3", admin);
    await userEvent.click(await screen.findByRole("button", { name: "Nueva factura A" }));
    const dialogo = await screen.findByRole("dialog", { name: "Nueva factura A" });
    // Vienen todas elegidas.
    expect(within(dialogo).getByTestId("crear-factura-elegidas")).toHaveTextContent(
      /Elegidas: 2 · \$\s50\.000,00/,
    );
    expect(within(dialogo).getByTestId("crear-factura-elegidas")).toHaveTextContent(
      "(vista previa: el total lo calcula el sistema al guardar)",
    );
    await userEvent.type(within(dialogo).getByLabelText("Número (opcional)"), "0003-20");
    await userEvent.upload(
      within(dialogo).getByLabelText("Archivo de la factura (opcional)"),
      pdf(),
    );
    await userEvent.click(within(dialogo).getByRole("button", { name: "Crear factura" }));

    await waitFor(() => {
      expect(argumentosRpc("crear_factura_a")).toBeDefined();
    });
    const [path] = [...archivosSubidos.keys()];
    expect(path).toMatch(/^empresa\/3\/[0-9a-f-]{36}\.pdf$/);
    expect(argumentosRpc("crear_factura_a")).toEqual({
      p_empresa_id: 3,
      p_venta_ids: [81, 82],
      p_fecha: expect.stringMatching(/^\d{4}-\d{2}-\d{2}$/) as unknown,
      p_numero: "0003-20",
      p_archivo_path: path,
    });
    await waitFor(() => {
      expect(screen.queryByRole("dialog", { name: "Nueva factura A" })).toBeNull();
    });
    expect(vi.mocked(toast.success)).toHaveBeenCalledWith("Factura A 0003-20 creada.");
  });

  it("si la BD rechaza la factura, borra el archivo subido y muestra el error", async () => {
    responderRpc("crear_factura_a", {
      error: { code: "P0001", message: "La venta N° 82 ya está en otra factura" },
    });
    renderRuta("/admin/facturas-a/empresas/3", admin);
    await userEvent.click(await screen.findByRole("button", { name: "Nueva factura A" }));
    const dialogo = await screen.findByRole("dialog", { name: "Nueva factura A" });
    await userEvent.upload(
      within(dialogo).getByLabelText("Archivo de la factura (opcional)"),
      pdf(),
    );
    await userEvent.click(within(dialogo).getByRole("button", { name: "Crear factura" }));
    expect(
      await within(dialogo).findByText("La venta N° 82 ya está en otra factura"),
    ).toBeInTheDocument();
    expect(archivosBorrados).toHaveLength(1);
    expect(archivosSubidos.size).toBe(0);
  });

  it("RPC vencida pero guardada: la relectura encuentra la factura, la da por creada y no borra el archivo", async () => {
    responderRpc("crear_factura_a", {
      error: { code: "", message: "TypeError: Failed to fetch" },
    });
    responder("facturas_a", "select", {
      data: [{ id: 5, numero: "0003-20", archivo_path: "empresa/3/x.pdf", comprobante_path: null }],
    });
    renderRuta("/admin/facturas-a/empresas/3", admin);
    await userEvent.click(await screen.findByRole("button", { name: "Nueva factura A" }));
    const dialogo = await screen.findByRole("dialog", { name: "Nueva factura A" });
    await userEvent.upload(
      within(dialogo).getByLabelText("Archivo de la factura (opcional)"),
      pdf(),
    );
    await userEvent.click(within(dialogo).getByRole("button", { name: "Crear factura" }));
    await waitFor(() => {
      expect(screen.queryByRole("dialog", { name: "Nueva factura A" })).toBeNull();
    });
    expect(vi.mocked(toast.success)).toHaveBeenCalledWith("Factura A 0003-20 creada.");
    expect(archivosBorrados).toHaveLength(0);
    // La relectura busca el path subido como archivo o comprobante.
    const [path] = [...archivosSubidos.keys()];
    expect(argumentosDe("facturas_a", "select", "or")).toEqual([
      `archivo_path.eq."${path ?? ""}",comprobante_path.eq."${path ?? ""}"`,
    ]);
  });

  it("RPC vencida y no guardada: muestra el error y deja el archivo (lo levanta la limpieza)", async () => {
    responderRpc("crear_factura_a", {
      error: { code: "", message: "TypeError: Failed to fetch" },
    });
    responder("facturas_a", "select", { data: [] });
    renderRuta("/admin/facturas-a/empresas/3", admin);
    await userEvent.click(await screen.findByRole("button", { name: "Nueva factura A" }));
    const dialogo = await screen.findByRole("dialog", { name: "Nueva factura A" });
    await userEvent.upload(
      within(dialogo).getByLabelText("Archivo de la factura (opcional)"),
      pdf(),
    );
    await userEvent.click(within(dialogo).getByRole("button", { name: "Crear factura" }));
    expect(await within(dialogo).findByText(/revisá tu conexión/i)).toBeInTheDocument();
    expect(archivosBorrados).toHaveLength(0);
    expect(archivosSubidos.size).toBe(1);
  });

  it("las ventas sin factura vienen de a 50 con Ver más (cursor por id)", async () => {
    const pagina = Array.from({ length: 50 }, (_, i) =>
      venta({ id: 200 - i, patente: `AA${String(200 - i)}BB` }),
    );
    responder(
      "v_ventas_empresas",
      "select",
      { data: pagina },
      { cuando: conFiltro("is", "factura_a_id", null) },
    );
    responder(
      "v_ventas_empresas",
      "select",
      { data: [venta({ id: 90, patente: "ZZ090ZZ" })] },
      { cuando: conFiltro("lt", "id", 151) },
    );
    renderRuta("/admin/facturas-a/empresas/3", admin);
    expect(await screen.findByTestId("venta-empresa-200")).toBeInTheDocument();
    expect(argumentosDe("v_ventas_empresas", "select", "limit")).toEqual([50]);
    await userEvent.click(screen.getByRole("button", { name: "Ver más ventas" }));
    expect(await screen.findByTestId("venta-empresa-90")).toBeInTheDocument();
    expect(screen.getByTestId("venta-empresa-151")).toBeInTheDocument();
    // Página incompleta: no hay más.
    expect(screen.queryByRole("button", { name: "Ver más ventas" })).toBeNull();
  });

  it("cambiar ventas: mientras se guarda, Esc no cierra el diálogo", async () => {
    responder(
      "v_ventas_empresas",
      "select",
      { data: [venta({ id: 70, factura_a_id: 2 })] },
      { cuando: conFiltro("eq", "factura_a_id", 2) },
    );
    const terminar = responderRpcEnCurso("fijar_ventas_factura_a");
    renderRuta("/admin/facturas-a/empresas/3", admin);
    const tarjeta = await screen.findByTestId("factura-a-2");
    await userEvent.click(within(tarjeta).getByRole("button", { name: "Cambiar ventas" }));
    const dialogo = await screen.findByRole("dialog", { name: "Ventas de la factura 0003-12" });
    await userEvent.click(await within(dialogo).findByRole("button", { name: "Guardar ventas" }));
    expect(await within(dialogo).findByRole("button", { name: "Guardando…" })).toBeDisabled();
    await userEvent.keyboard("{Escape}");
    expect(
      screen.getByRole("dialog", { name: "Ventas de la factura 0003-12" }),
    ).toBeInTheDocument();

    terminar({ data: { id: 2, numero: "0003-12" } });
    await waitFor(() => {
      expect(screen.queryByRole("dialog", { name: "Ventas de la factura 0003-12" })).toBeNull();
    });
  });

  it("reemplazar el archivo: si la factura releída ya no usa el anterior, lo borra", async () => {
    responderRpc("adjuntar_archivo_factura_a", {
      data: { id: 2, numero: "0003-12", archivo_path: "empresa/3/nuevo.pdf" },
    });
    responder("facturas_a", "select", {
      data: { archivo_path: "empresa/3/nuevo.pdf", comprobante_path: null },
    });
    renderRuta("/admin/facturas-a/empresas/3", admin);
    const tarjeta = await screen.findByTestId("factura-a-2");
    await userEvent.click(within(tarjeta).getByRole("button", { name: "Reemplazar archivo" }));
    const dialogo = await screen.findByRole("dialog", { name: "Reemplazar factura" });
    await userEvent.upload(within(dialogo).getByLabelText("Archivo de la factura"), pdf());
    await userEvent.click(within(dialogo).getByRole("button", { name: "Guardar" }));
    await waitFor(() => {
      expect(archivosBorrados).toEqual(["empresa/3/a.pdf"]);
    });
    expect(argumentosDe("facturas_a", "select", "eq")).toEqual(["id", 2]);
  });

  it("reemplazar el archivo: si otro admin dejó la factura con el anterior, no lo borra", async () => {
    responderRpc("adjuntar_archivo_factura_a", {
      data: { id: 2, numero: "0003-12", archivo_path: "empresa/3/nuevo.pdf" },
    });
    // Releída: la factura vuelve a usar el que la pantalla tenía como anterior.
    responder("facturas_a", "select", {
      data: { archivo_path: "empresa/3/a.pdf", comprobante_path: null },
    });
    renderRuta("/admin/facturas-a/empresas/3", admin);
    const tarjeta = await screen.findByTestId("factura-a-2");
    await userEvent.click(within(tarjeta).getByRole("button", { name: "Reemplazar archivo" }));
    const dialogo = await screen.findByRole("dialog", { name: "Reemplazar factura" });
    await userEvent.upload(within(dialogo).getByLabelText("Archivo de la factura"), pdf());
    await userEvent.click(within(dialogo).getByRole("button", { name: "Guardar" }));
    await waitFor(() => {
      expect(screen.queryByRole("dialog", { name: "Reemplazar factura" })).toBeNull();
    });
    expect(archivosBorrados).toHaveLength(0);
  });

  it("si reemplazar el archivo falla, igual relee las facturas (invalida en onError)", async () => {
    responderRpc("adjuntar_archivo_factura_a", {
      error: { code: "P0001", message: "La factura ya no existe" },
    });
    renderRuta("/admin/facturas-a/empresas/3", admin);
    const tarjeta = await screen.findByTestId("factura-a-2");
    const lecturas = () => llamadas.filter((l) => l.tabla === "v_facturas_a").length;
    const antes = lecturas();
    await userEvent.click(within(tarjeta).getByRole("button", { name: "Reemplazar archivo" }));
    const dialogo = await screen.findByRole("dialog", { name: "Reemplazar factura" });
    await userEvent.upload(within(dialogo).getByLabelText("Archivo de la factura"), pdf());
    await userEvent.click(within(dialogo).getByRole("button", { name: "Guardar" }));
    expect(await within(dialogo).findByText("La factura ya no existe")).toBeInTheDocument();
    await waitFor(() => {
      expect(lecturas()).toBeGreaterThan(antes);
    });
  });

  it("sin ventas elegidas no la crea", async () => {
    renderRuta("/admin/facturas-a/empresas/3", admin);
    await userEvent.click(await screen.findByRole("button", { name: "Nueva factura A" }));
    const dialogo = await screen.findByRole("dialog", { name: "Nueva factura A" });
    await userEvent.click(within(dialogo).getByLabelText("Elegir todas"));
    await userEvent.click(within(dialogo).getByRole("button", { name: "Crear factura" }));
    expect(
      await within(dialogo).findByText("Elegí al menos una venta para la factura."),
    ).toBeInTheDocument();
    expect(argumentosRpc("crear_factura_a")).toBeUndefined();
  });

  it("Depositado sin comprobante: solo la factura (y la nota si hay)", async () => {
    responderRpc("marcar_factura_a_depositada", { data: { id: 2, numero: "0003-12" } });
    renderRuta("/admin/facturas-a/empresas/3", admin);
    const tarjeta = await screen.findByTestId("factura-a-2");
    await userEvent.click(within(tarjeta).getByRole("button", { name: "Depositado" }));
    const dialogo = await screen.findByRole("dialog", { name: "Marcar como depositada" });
    expect(normal(dialogo.textContent)).toContain("Se cobran 1 ventas pendientes por $ 18.000,00");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Depositado" }));
    await waitFor(() => {
      expect(argumentosRpc("marcar_factura_a_depositada")).toEqual({ p_factura_id: 2 });
    });
    expect(archivosSubidos.size).toBe(0);
  });

  it("Depositado con comprobante y nota: sube el comprobante y registra su path", async () => {
    responderRpc("marcar_factura_a_depositada", { data: { id: 2, numero: "0003-12" } });
    renderRuta("/admin/facturas-a/empresas/3", admin);
    const tarjeta = await screen.findByTestId("factura-a-2");
    await userEvent.click(within(tarjeta).getByRole("button", { name: "Depositado" }));
    const dialogo = await screen.findByRole("dialog", { name: "Marcar como depositada" });
    await userEvent.upload(
      within(dialogo).getByLabelText("Comprobante del depósito (opcional)"),
      new File([new Uint8Array(100)], "comprobante.png", { type: "image/png" }),
    );
    await userEvent.type(within(dialogo).getByLabelText("Nota (opcional)"), "Banco Nación");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Depositado" }));
    await waitFor(() => {
      expect(argumentosRpc("marcar_factura_a_depositada")).toBeDefined();
    });
    const [path] = [...archivosSubidos.keys()];
    expect(path).toMatch(/^empresa\/3\/[0-9a-f-]{36}\.png$/);
    expect(argumentosRpc("marcar_factura_a_depositada")).toEqual({
      p_factura_id: 2,
      p_comprobante_path: path,
      p_nota: "Banco Nación",
    });
  });

  it("un archivo que no es PDF ni imagen no se acepta", async () => {
    renderRuta("/admin/facturas-a/empresas/3", admin);
    const tarjeta = await screen.findByTestId("factura-a-2");
    await userEvent.click(within(tarjeta).getByRole("button", { name: "Reemplazar archivo" }));
    const dialogo = await screen.findByRole("dialog", { name: "Reemplazar factura" });
    await userEvent.upload(
      within(dialogo).getByLabelText("Archivo de la factura"),
      new File(["x"], "planilla.xlsx", { type: "application/vnd.ms-excel" }),
      { applyAccept: false },
    );
    expect(
      within(dialogo).getByText("El archivo tiene que ser PDF, JPG, PNG o WEBP."),
    ).toBeInTheDocument();
    await userEvent.click(within(dialogo).getByRole("button", { name: "Guardar" }));
    expect(argumentosRpc("adjuntar_archivo_factura_a")).toBeUndefined();
    expect(archivosSubidos.size).toBe(0);
  });

  it("una factura depositada deja adjuntar el comprobante y no se elimina", async () => {
    responder("v_facturas_a", "select", {
      data: [
        factura({
          depositada: true,
          depositada_en: "2026-12-12T15:00:00Z",
          depositada_por_nombre: "Ana Administradora",
          cantidad_pendientes: 0,
          pendiente: 0,
          cobrado: 18000,
          estado: "pagada",
        }),
      ],
    });
    responderRpc("adjuntar_comprobante_factura_a", { data: { id: 2 } });
    renderRuta("/admin/facturas-a/empresas/3", admin);
    const tarjeta = await screen.findByTestId("factura-a-2");
    expect(tarjeta).toHaveTextContent("Depositada");
    expect(within(tarjeta).queryByRole("button", { name: "Eliminar" })).toBeNull();
    expect(within(tarjeta).queryByRole("button", { name: "Depositado" })).toBeNull();
    await userEvent.click(within(tarjeta).getByRole("button", { name: "Adjuntar comprobante" }));
    const dialogo = await screen.findByRole("dialog", { name: "Adjuntar comprobante" });
    await userEvent.upload(within(dialogo).getByLabelText("Comprobante del depósito"), pdf());
    await userEvent.click(within(dialogo).getByRole("button", { name: "Guardar" }));
    await waitFor(() => {
      expect(argumentosRpc("adjuntar_comprobante_factura_a")).toEqual({
        p_factura_id: 2,
        p_comprobante_path: [...archivosSubidos.keys()][0],
      });
    });
  });

  it("una factura sin depositar con todas sus ventas anuladas no figura como pagada ni se deposita", async () => {
    responder("v_facturas_a", "select", {
      data: [
        factura({
          cantidad_ventas: 0,
          cantidad_anuladas: 1,
          cantidad_pendientes: 0,
          total: 0,
          pendiente: 0,
          estado: "sin_ventas",
        }),
      ],
    });
    renderRuta("/admin/facturas-a/empresas/3", admin);
    const tarjeta = await screen.findByTestId("factura-a-2");
    expect(within(tarjeta).getByTestId("factura-sin-ventas-2")).toHaveTextContent(
      "Sin ventas (todas anuladas)",
    );
    expect(tarjeta).not.toHaveTextContent("Sin depositar");
    expect(within(tarjeta).queryByRole("button", { name: "Depositado" })).toBeNull();
    expect(within(tarjeta).getByRole("button", { name: "Cambiar ventas" })).toBeInTheDocument();
    expect(within(tarjeta).getByRole("button", { name: "Eliminar" })).toBeInTheDocument();
  });

  it("una factura emitida en ARCA desde la facturación: su número, el CAE, sin cambiar ventas ni eliminar (migración 73)", async () => {
    responder("v_facturas_a", "select", {
      data: [
        factura({
          numero: "A 00003-00000001",
          archivo_path: null,
          emision_id: 40,
          emision_cae: "75123456789012",
          emision_ambiente: "homologacion",
        }),
      ],
    });
    responderRpc("actualizar_factura_a", { data: { id: 2 } });
    renderRuta("/admin/facturas-a/empresas/3", admin);
    const tarjeta = await screen.findByTestId("factura-a-2");
    expect(normal(tarjeta.textContent)).toContain("Factura A 00003-00000001");
    expect(normal(tarjeta.textContent)).not.toContain("Factura A Factura A");
    expect(within(tarjeta).getByTestId("factura-arca-2")).toHaveTextContent("Emitida en ARCA");
    expect(tarjeta).toHaveTextContent("De prueba (homologación)");
    expect(tarjeta).toHaveTextContent("CAE 75123456789012");
    expect(within(tarjeta).queryByRole("button", { name: "Cambiar ventas" })).toBeNull();
    expect(within(tarjeta).queryByRole("button", { name: "Eliminar" })).toBeNull();
    expect(within(tarjeta).getByRole("button", { name: "Depositado" })).toBeInTheDocument();

    await userEvent.click(within(tarjeta).getByRole("button", { name: "Editar datos" }));
    const dialogo = await screen.findByRole("dialog", { name: "Datos de la factura" });
    expect(dialogo).toHaveTextContent("el número y la fecha no se cambian");
    expect(within(dialogo).getByLabelText("Número (opcional)")).toHaveAttribute("readonly");
    expect(within(dialogo).getByLabelText("Fecha de la factura")).toHaveAttribute("readonly");
    await userEvent.type(within(dialogo).getByLabelText("Nota (opcional)"), "Se manda por mail");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Guardar" }));
    await waitFor(() => {
      expect(argumentosRpc("actualizar_factura_a")).toEqual({
        p_factura_id: 2,
        p_fecha: "2026-12-11",
        p_numero: "A 00003-00000001",
        p_nota: "Se manda por mail",
      });
    });
  });

  it("una factura cargada a mano sigue diciendo «Factura A <número>»", async () => {
    renderRuta("/admin/facturas-a/empresas/3", admin);
    const tarjeta = await screen.findByTestId("factura-a-2");
    expect(normal(tarjeta.textContent)).toContain("Factura A 0003-12");
    expect(within(tarjeta).queryByTestId("factura-arca-2")).toBeNull();
    expect(within(tarjeta).getByRole("button", { name: "Cambiar ventas" })).toBeInTheDocument();
  });

  it("eliminar una factura sin depositar borra también su archivo", async () => {
    responderRpc("eliminar_factura_a", {
      data: { id: 2, numero: "0003-12", archivo_path: "empresa/3/a.pdf", comprobante_path: null },
    });
    renderRuta("/admin/facturas-a/empresas/3", admin);
    const tarjeta = await screen.findByTestId("factura-a-2");
    await userEvent.click(within(tarjeta).getByRole("button", { name: "Eliminar" }));
    const dialogo = await screen.findByRole("dialog", { name: "¿Eliminar la factura 0003-12?" });
    await userEvent.click(within(dialogo).getByRole("button", { name: "Eliminar factura" }));
    await waitFor(() => {
      expect(argumentosRpc("eliminar_factura_a")).toEqual({ p_factura_id: 2 });
    });
    await waitFor(() => {
      expect(archivosBorrados).toEqual(["empresa/3/a.pdf"]);
    });
  });
});
