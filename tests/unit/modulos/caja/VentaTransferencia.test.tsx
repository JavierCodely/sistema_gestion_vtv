import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { toast } from "sonner";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { FormularioVenta } from "@/modulos/caja/componentes/FormularioVenta";
import type { Categoria, Servicio } from "@/modulos/servicios/api/consultas";
import { renderConQuery } from "@tests/soporte/render";
import {
  argumentosRpc,
  conFiltro,
  reiniciarSupabaseFalso,
  responder,
  responderRpc,
  responderRpcEnCurso,
  supabaseFalso,
} from "@tests/soporte/supabase-falso";

vi.mock("@/compartido/lib/supabase", async () => ({
  supabase: (await import("@tests/soporte/supabase-falso")).supabaseFalso,
}));
vi.mock("sonner", () => ({ toast: { success: vi.fn(), warning: vi.fn(), error: vi.fn() } }));

const CATEGORIAS: Categoria[] = [{ id: 1, nombre: "Autos", activa: true }];
const SERVICIOS: Servicio[] = [
  {
    id: 1,
    nombre: "VTV auto",
    categoria_id: 1,
    precio: 30000,
    requiere_certificado: false,
    activo: true,
  },
];

const TRANSPORTES = { id: 3, razon_social: "Transportes Sur SA", cuit: "30712345678" };
const TRANSITO = { id: 4, razon_social: "Tránsito Norte SRL", cuit: "30698765432" };

const normal = (texto: string | null | undefined) => (texto ?? "").replace(/\s/g, " ");

function renderFormulario() {
  renderConQuery(
    <FormularioVenta
      turnoId={5}
      onTurnoNoDisponible={vi.fn()}
      categorias={CATEGORIAS}
      servicios={SERVICIOS}
    />,
  );
}

/** Patente → Autos → VTV auto → 3 (Transferencia): queda en la ventana de quién paga. */
async function hastaLaTransferencia(patente = "AA111AA") {
  await screen.findByLabelText("1. Patente");
  await userEvent.keyboard(`${patente}{Enter}`);
  await screen.findByRole("listbox", { name: "2. Categoría" });
  await userEvent.keyboard("{Enter}");
  await screen.findByRole("listbox", { name: "3. Servicio · Autos" });
  await userEvent.keyboard("{Enter}");
  await screen.findByRole("listbox", { name: "4. Medio de pago" });
  await userEvent.keyboard("3{Enter}");
  return screen.findByTestId("dialogo-transferencia");
}

beforeEach(() => {
  reiniciarSupabaseFalso();
  vi.mocked(toast.success).mockClear();
  responderRpc("certificado_para_servicio", { data: null });
  responderRpc("certificado_condicional_para_servicio", { data: null });
  responderRpc("descuentos_para_servicio", { data: [] });
  responderRpc("condicionales_de_patente", { data: [] });
  responderRpc("ventas_anteriores_de_patente", { data: [] });
  responderRpc("empresa_de_patente", { data: [] });
  responderRpc("buscar_empresas", { data: [TRANSPORTES, TRANSITO] });
  responderRpc("registrar_venta", {
    data: { id: 90, servicio_nombre: "VTV auto", precio: 30000, sin_stock: false },
  });
});

describe("Venta por transferencia bancaria", () => {
  it("consumidor final (tecla 1): paga en el momento y queda pagada", async () => {
    renderFormulario();
    const dialogo = await hastaLaTransferencia();
    const lista = within(dialogo).getByRole("listbox", { name: "¿Quién paga?" });
    expect(lista).toHaveFocus();
    expect(within(dialogo).getByRole("heading", { name: /^Transferencia · \$/ })).toHaveTextContent(
      /Transferencia · \$\s30\.000,00/,
    );
    await userEvent.keyboard("1{Enter}");

    const paso = await screen.findByTestId("paso-confirmar");
    expect(normal(paso.textContent)).toContain("Medio:Transferencia · Consumidor final");
    await userEvent.keyboard("{Enter}");
    await waitFor(() => {
      expect(argumentosRpc("registrar_venta")).toEqual({
        p_turno_id: 5,
        p_servicio_id: 1,
        p_medio_pago: "transferencia",
        p_patente: "AA111AA",
        p_precio_esperado: 30000,
        p_cliente_transferencia: "consumidor_final",
        p_transferencia_pagada: true,
      });
    });
  });

  it("empresa solo con el teclado: 2 letras → ↓ → Enter elige → Enter registra pendiente", async () => {
    renderFormulario();
    await hastaLaTransferencia();
    await userEvent.keyboard("2{Enter}");
    const buscador = await screen.findByRole("combobox", {
      name: "Buscar empresa (razón social o CUIT)",
    });
    expect(buscador).toHaveFocus();
    // Pendiente de cobro viene marcado.
    expect(screen.getByRole("radio", { name: "Pendiente de cobro" })).toHaveAttribute(
      "aria-checked",
      "true",
    );

    await userEvent.keyboard("tr");
    const lista = await screen.findByRole("listbox", { name: "Empresas encontradas" });
    expect(argumentosRpc("buscar_empresas")).toEqual({ p_texto: "tr" });
    expect(
      within(lista)
        .getAllByRole("option")
        .map((o) => normal(o.textContent)),
    ).toEqual(["Transportes Sur SACUIT 30-71234567-8", "Tránsito Norte SRLCUIT 30-69876543-2"]);
    await userEvent.keyboard("{ArrowDown}");
    const primera = within(lista).getByRole("option", { name: /Transportes Sur SA/ });
    expect(primera).toHaveAttribute("aria-selected", "true");
    expect(buscador).toHaveAttribute("aria-activedescendant", primera.id);
    await userEvent.keyboard("{Enter}");

    const paso = await screen.findByTestId("paso-confirmar");
    expect(normal(paso.textContent)).toContain(
      "Transferencia · Transportes Sur SA (CUIT 30-71234567-8) · Pendiente de cobro",
    );
    expect(screen.getByTestId("pago-transferencia")).toHaveTextContent("Pendiente de cobro");
    await userEvent.keyboard("{Enter}");
    await waitFor(() => {
      expect(argumentosRpc("registrar_venta")).toEqual({
        p_turno_id: 5,
        p_servicio_id: 1,
        p_medio_pago: "transferencia",
        p_patente: "AA111AA",
        p_precio_esperado: 30000,
        p_cliente_transferencia: "empresa",
        p_empresa_id: 3,
        p_transferencia_pagada: false,
      });
    });
  });

  it("Alt+P la marca pagada; sin empresa elegida, Enter avisa y no sigue", async () => {
    renderFormulario();
    await hastaLaTransferencia();
    await userEvent.keyboard("2{Enter}");
    await screen.findByRole("combobox", { name: "Buscar empresa (razón social o CUIT)" });
    await userEvent.keyboard("{Enter}");
    expect(await screen.findByRole("alert")).toHaveTextContent("Elegí la empresa que paga");
    expect(screen.queryByTestId("paso-confirmar")).toBeNull();

    await userEvent.keyboard("{Alt>}p{/Alt}");
    expect(screen.getByRole("radio", { name: "Pagado (ya depositó)" })).toHaveAttribute(
      "aria-checked",
      "true",
    );
    await userEvent.keyboard("tra");
    await screen.findByRole("listbox", { name: "Empresas encontradas" });
    await userEvent.keyboard("{ArrowDown}{ArrowDown}{Enter}");
    const paso = await screen.findByTestId("paso-confirmar");
    expect(normal(paso.textContent)).toContain("Tránsito Norte SRL");
    expect(screen.getByTestId("pago-transferencia")).toHaveTextContent("Pagado (ya depositó)");
    await userEvent.keyboard("{Enter}");
    await waitFor(() => {
      expect(argumentosRpc("registrar_venta")).toMatchObject({
        p_cliente_transferencia: "empresa",
        p_empresa_id: 4,
        p_transferencia_pagada: true,
      });
    });
  });

  it("propone la última empresa de la patente: Enter sigue con ella", async () => {
    responderRpc("empresa_de_patente", { data: [TRANSPORTES] });
    renderFormulario();
    const dialogo = await hastaLaTransferencia("AB123CD");
    expect(argumentosRpc("empresa_de_patente")).toEqual({ p_patente: "AB123CD" });
    const elegida = within(dialogo).getByTestId("empresa-elegida");
    expect(normal(elegida.textContent)).toContain("Última empresa de esta patente");
    expect(normal(elegida.textContent)).toContain("Transportes Sur SA");
    expect(
      within(dialogo).getByRole("combobox", { name: "Buscar empresa (razón social o CUIT)" }),
    ).toHaveFocus();
    await userEvent.keyboard("{Enter}");
    await screen.findByTestId("paso-confirmar");
    await userEvent.keyboard("{Enter}");
    await waitFor(() => {
      expect(argumentosRpc("registrar_venta")).toMatchObject({
        p_empresa_id: 3,
        p_transferencia_pagada: false,
      });
    });
  });

  it("si no se puede leer la empresa de la patente, la venta sigue y lo avisa", async () => {
    responderRpc("empresa_de_patente", { error: { message: "Sin conexión" } });
    renderFormulario();
    await hastaLaTransferencia();
    await userEvent.keyboard("2{Enter}");
    expect(
      await screen.findByRole("combobox", { name: "Buscar empresa (razón social o CUIT)" }),
    ).toBeInTheDocument();
    expect(screen.queryByTestId("empresa-elegida")).toBeNull();
  });

  it("Esc vuelve un paso: de la confirmación a la empresa, de la empresa a quién paga y al medio", async () => {
    renderFormulario();
    await hastaLaTransferencia();
    await userEvent.keyboard("2{Enter}");
    await screen.findByRole("combobox", { name: "Buscar empresa (razón social o CUIT)" });
    await userEvent.keyboard("tr");
    await screen.findByRole("listbox", { name: "Empresas encontradas" });
    await userEvent.keyboard("{ArrowDown}{Enter}");
    await screen.findByTestId("paso-confirmar");

    await userEvent.keyboard("{Escape}");
    const elegida = await screen.findByTestId("empresa-elegida");
    expect(elegida).toHaveTextContent("Transportes Sur SA");
    await userEvent.keyboard("{Escape}");
    expect(await screen.findByRole("listbox", { name: "¿Quién paga?" })).toBeInTheDocument();
    await userEvent.keyboard("{Escape}");
    expect(await screen.findByRole("listbox", { name: "4. Medio de pago" })).toBeInTheDocument();
    expect(screen.queryByTestId("dialogo-transferencia")).toBeNull();
    expect(argumentosRpc("registrar_venta")).toBeUndefined();
  });

  it("con texto escrito y nada marcado, Enter no sigue con la empresa propuesta: avisa que la marque", async () => {
    responderRpc("empresa_de_patente", { data: [TRANSPORTES] });
    renderFormulario();
    const dialogo = await hastaLaTransferencia("AB123CD");
    expect(within(dialogo).getByTestId("empresa-elegida")).toHaveTextContent("Transportes Sur SA");
    // Busca otra empresa pero no la marca: Enter no confirma la propuesta.
    await userEvent.keyboard("trá");
    await screen.findByRole("listbox", { name: "Empresas encontradas" });
    await userEvent.keyboard("{Enter}");
    expect(
      await within(dialogo).findByText("Marcá la empresa con ↓ y apretá Enter."),
    ).toBeVisible();
    expect(screen.queryByTestId("paso-confirmar")).toBeNull();

    // Con el campo vacío, Enter sí sigue con la propuesta.
    await userEvent.clear(
      within(dialogo).getByRole("combobox", { name: "Buscar empresa (razón social o CUIT)" }),
    );
    await userEvent.keyboard("{Enter}");
    await screen.findByTestId("paso-confirmar");
    await userEvent.keyboard("{Enter}");
    await waitFor(() => {
      expect(argumentosRpc("registrar_venta")).toMatchObject({ p_empresa_id: 3 });
    });
  });

  it("mientras llega la búsqueda nueva no ofrece ni deja elegir los resultados de la anterior", async () => {
    responder(
      "rpc:buscar_empresas",
      "rpc",
      { data: [TRANSITO] },
      { cuando: conFiltro("rpc", { p_texto: "trán" }) },
    );
    renderFormulario();
    await hastaLaTransferencia();
    await userEvent.keyboard("2{Enter}");
    const buscador = await screen.findByRole("combobox", {
      name: "Buscar empresa (razón social o CUIT)",
    });
    await userEvent.keyboard("tr");
    const lista = await screen.findByRole("listbox", { name: "Empresas encontradas" });
    expect(within(lista).getAllByRole("option")).toHaveLength(2);

    // Sigue escribiendo: lo de "tr" deja de ofrecerse antes de que llegue lo de "trán".
    await userEvent.keyboard("án");
    expect(screen.queryByRole("listbox", { name: "Empresas encontradas" })).toBeNull();
    expect(buscador).toHaveAttribute("aria-expanded", "false");
    await userEvent.keyboard("{ArrowDown}{Enter}");
    expect(screen.queryByTestId("paso-confirmar")).toBeNull();
    expect(screen.getByText("Marcá la empresa con ↓ y apretá Enter.")).toBeInTheDocument();

    // Llega la búsqueda de lo escrito: la marcada es de esa lista.
    const nueva = await screen.findByRole("listbox", { name: "Empresas encontradas" });
    expect(
      within(nueva)
        .getAllByRole("option")
        .map((o) => normal(o.textContent)),
    ).toEqual(["Tránsito Norte SRLCUIT 30-69876543-2"]);
    await userEvent.keyboard("{Enter}");
    await screen.findByTestId("paso-confirmar");
    await userEvent.keyboard("{Enter}");
    await waitFor(() => {
      expect(argumentosRpc("registrar_venta")).toMatchObject({ p_empresa_id: 4 });
    });
  });

  it("¿Ya depositó?: las flechas cambian la opción y el foco va con ella", async () => {
    renderFormulario();
    await hastaLaTransferencia();
    await userEvent.keyboard("2{Enter}");
    await screen.findByRole("combobox", { name: "Buscar empresa (razón social o CUIT)" });
    const pendiente = screen.getByRole("radio", { name: "Pendiente de cobro" });
    const pagado = screen.getByRole("radio", { name: "Pagado (ya depositó)" });
    expect(pendiente).toHaveAttribute("tabindex", "0");
    expect(pagado).toHaveAttribute("tabindex", "-1");

    await userEvent.tab();
    expect(pendiente).toHaveFocus();
    await userEvent.keyboard("{ArrowRight}");
    expect(pagado).toHaveFocus();
    expect(pagado).toHaveAttribute("aria-checked", "true");
    expect(pagado).toHaveAttribute("tabindex", "0");
    expect(pendiente).toHaveAttribute("aria-checked", "false");
    expect(pendiente).toHaveAttribute("tabindex", "-1");
    await userEvent.keyboard("{ArrowUp}");
    expect(pendiente).toHaveFocus();
    expect(pendiente).toHaveAttribute("aria-checked", "true");
  });

  it("no espera la empresa de la patente para avanzar; si llega tarde, la ventana la propone", async () => {
    const terminar = responderRpcEnCurso("empresa_de_patente");
    renderFormulario();
    // Avanza hasta la ventana con la lectura de la empresa todavía en camino.
    const dialogo = await hastaLaTransferencia("AB123CD");
    expect(argumentosRpc("empresa_de_patente")).toEqual({ p_patente: "AB123CD" });
    await userEvent.keyboard("2{Enter}");
    await within(dialogo).findByRole("combobox", { name: "Buscar empresa (razón social o CUIT)" });
    expect(within(dialogo).queryByTestId("empresa-elegida")).toBeNull();

    terminar({ data: [TRANSPORTES] });
    const elegida = await within(dialogo).findByTestId("empresa-elegida");
    expect(normal(elegida.textContent)).toContain("Última empresa de esta patente");
    expect(normal(elegida.textContent)).toContain("Transportes Sur SA");
    await userEvent.keyboard("{Enter}");
    await screen.findByTestId("paso-confirmar");
    await userEvent.keyboard("{Enter}");
    await waitFor(() => {
      expect(argumentosRpc("registrar_venta")).toMatchObject({ p_empresa_id: 3 });
    });
  });
});

describe("Empresa nueva desde la caja (migración 70)", () => {
  const NUEVA = { id: 9, razon_social: "Logística Andina SA", cuit: "30710000030" };

  /** Hasta el buscador de Factura A con `texto` escrito y sin resultados. */
  async function hastaElBuscadorSinResultados(texto: string) {
    responderRpc("buscar_empresas", { data: [] });
    renderFormulario();
    await hastaLaTransferencia();
    await userEvent.keyboard("2{Enter}");
    await screen.findByRole("combobox", { name: "Buscar empresa (razón social o CUIT)" });
    await userEvent.keyboard(texto);
  }

  it("sin resultados ofrece cargarla; Alt+N la crea con la razón social escrita y sigue con ella", async () => {
    responderRpc("crear_empresa", { data: [NUEVA] });
    await hastaElBuscadorSinResultados("Logística Andina");
    expect(
      await screen.findByText(
        "No hay empresas activas con “Logística Andina”. Si es nueva, cargala con “Nueva empresa” (Alt+N).",
      ),
    ).toBeInTheDocument();

    await userEvent.keyboard("{Alt>}n{/Alt}");
    const formulario = await screen.findByTestId("nueva-empresa");
    expect(within(formulario).getByLabelText("Razón social")).toHaveValue("Logística Andina");
    // Se buscó por razón social: el foco va al CUIT, lo que falta.
    expect(within(formulario).getByLabelText("CUIT")).toHaveFocus();
    await userEvent.keyboard("30-71000003-0{Enter}");

    await waitFor(() => {
      expect(argumentosRpc("crear_empresa")).toEqual({
        p_razon_social: "Logística Andina",
        p_cuit: "30710000030",
      });
    });
    const elegida = await screen.findByTestId("empresa-elegida");
    expect(normal(elegida.textContent)).toContain("Empresa nueva (recién cargada)");
    expect(normal(elegida.textContent)).toContain("Logística Andina SA");
    expect(normal(elegida.textContent)).toContain("CUIT 30-71000003-0");
    expect(
      screen.getByRole("combobox", { name: "Buscar empresa (razón social o CUIT)" }),
    ).toHaveFocus();

    await userEvent.keyboard("{Enter}");
    const paso = await screen.findByTestId("paso-confirmar");
    expect(normal(paso.textContent)).toContain(
      "Transferencia · Logística Andina SA (CUIT 30-71000003-0) · Pendiente de cobro",
    );
    await userEvent.keyboard("{Enter}");
    await waitFor(() => {
      expect(argumentosRpc("registrar_venta")).toMatchObject({
        p_cliente_transferencia: "empresa",
        p_empresa_id: 9,
        p_transferencia_pagada: false,
      });
    });
  });

  it("después de crearla, marcar «Pagado» o «Pendiente de cobro» con el clic y Enter sigue a la confirmación", async () => {
    responderRpc("crear_empresa", { data: [NUEVA] });
    await hastaElBuscadorSinResultados("Logística Andina");
    await userEvent.keyboard("{Alt>}n{/Alt}");
    await screen.findByTestId("nueva-empresa");
    await userEvent.keyboard("30-71000003-0{Enter}");
    await screen.findByTestId("empresa-elegida");

    // El foco queda en la opción tocada: Enter no puede quedarse sin hacer nada.
    await userEvent.click(screen.getByRole("radio", { name: "Pagado (ya depositó)" }));
    expect(screen.getByRole("radio", { name: "Pagado (ya depositó)" })).toHaveFocus();
    await userEvent.keyboard("{Enter}");
    const paso = await screen.findByTestId("paso-confirmar");
    expect(normal(paso.textContent)).toContain(
      "Transferencia · Logística Andina SA (CUIT 30-71000003-0) · Pagado",
    );

    // Esc vuelve a la ventana: con «Pendiente de cobro» tocado, Enter también sigue.
    await userEvent.keyboard("{Escape}");
    await userEvent.click(await screen.findByRole("radio", { name: "Pendiente de cobro" }));
    await userEvent.keyboard("{Enter}");
    expect(normal((await screen.findByTestId("paso-confirmar")).textContent)).toContain(
      "· Pendiente de cobro",
    );
    await userEvent.keyboard("{Enter}");
    await waitFor(() => {
      expect(argumentosRpc("registrar_venta")).toMatchObject({
        p_empresa_id: 9,
        p_transferencia_pagada: false,
      });
    });
  });

  it("Enter en «¿Ya depositó?» sin empresa elegida avisa que falta la empresa", async () => {
    renderFormulario();
    await hastaLaTransferencia();
    await userEvent.keyboard("2{Enter}");
    await screen.findByRole("combobox", { name: "Buscar empresa (razón social o CUIT)" });
    await userEvent.click(screen.getByRole("radio", { name: "Pagado (ya depositó)" }));
    await userEvent.keyboard("{Enter}");
    expect(await screen.findByRole("alert")).toHaveTextContent(
      "Elegí la empresa que paga: escribí 2 letras, ↓ para marcarla y Enter.",
    );
    expect(screen.queryByTestId("paso-confirmar")).toBeNull();
    // La opción tocada sigue marcada.
    expect(screen.getByRole("radio", { name: "Pagado (ya depositó)" })).toHaveAttribute(
      "aria-checked",
      "true",
    );
  });

  it("si se buscó por CUIT, lo pone en el CUIT; valida antes de llamar a la base", async () => {
    await hastaElBuscadorSinResultados("30-71000003-1");
    await userEvent.click(await screen.findByRole("button", { name: "Nueva empresa (Alt+N)" }));
    const formulario = await screen.findByTestId("nueva-empresa");
    expect(within(formulario).getByLabelText("CUIT")).toHaveValue("30-71000003-1");
    expect(within(formulario).getByLabelText("Razón social")).toHaveFocus();
    await userEvent.keyboard("Logística Andina SA{Enter}");

    expect(
      await within(formulario).findByText("El CUIT no es válido: revisá los 11 números."),
    ).toBeInTheDocument();
    expect(argumentosRpc("crear_empresa")).toBeUndefined();

    await userEvent.clear(within(formulario).getByLabelText("Razón social"));
    await userEvent.click(
      within(formulario).getByRole("button", { name: "Guardar empresa (Enter)" }),
    );
    expect(await within(formulario).findByText("Ingresá la razón social.")).toBeInTheDocument();
    expect(argumentosRpc("crear_empresa")).toBeUndefined();
  });

  it("muestra el rechazo de la base (empresa ya cargada) y Esc vuelve al buscador sin cerrar la ventana", async () => {
    responderRpc("crear_empresa", {
      error: {
        code: "P0001",
        message: "Ya existe la empresa Logística Andina SA con ese CUIT: buscala por el CUIT",
      },
    });
    await hastaElBuscadorSinResultados("Andina");
    await userEvent.keyboard("{Alt>}n{/Alt}");
    const formulario = await screen.findByTestId("nueva-empresa");
    await userEvent.keyboard("30710000030{Enter}");
    expect(await within(formulario).findByRole("alert")).toHaveTextContent(
      "Ya existe la empresa Logística Andina SA con ese CUIT: buscala por el CUIT",
    );

    await userEvent.keyboard("{Escape}");
    expect(
      await screen.findByRole("combobox", { name: "Buscar empresa (razón social o CUIT)" }),
    ).toBeInTheDocument();
    expect(screen.queryByTestId("nueva-empresa")).toBeNull();
    expect(screen.getByTestId("dialogo-transferencia")).toBeInTheDocument();
    expect(screen.queryByTestId("empresa-elegida")).toBeNull();
  });

  it("mientras se guarda no se cierra ni vuelve, y un doble Enter crea una sola vez", async () => {
    const terminar = responderRpcEnCurso("crear_empresa");
    await hastaElBuscadorSinResultados("Andina");
    await userEvent.keyboard("{Alt>}n{/Alt}");
    const formulario = await screen.findByTestId("nueva-empresa");
    await userEvent.keyboard("30710000030{Enter}{Enter}");
    expect(await within(formulario).findByRole("button", { name: "Guardando…" })).toBeDisabled();
    await userEvent.keyboard("{Escape}");
    expect(screen.getByTestId("nueva-empresa")).toBeInTheDocument();

    terminar({ data: [NUEVA] });
    expect(await screen.findByTestId("empresa-elegida")).toHaveTextContent("Logística Andina SA");
    expect(
      vi.mocked(supabaseFalso.rpc).mock.calls.filter(([nombre]) => nombre === "crear_empresa"),
    ).toHaveLength(1);
  });
});
