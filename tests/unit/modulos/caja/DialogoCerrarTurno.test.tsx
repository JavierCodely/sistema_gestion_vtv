import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { toast } from "sonner";
import { beforeEach, describe, expect, it, vi } from "vitest";
import type { TotalesParaCierre, TurnoAbiertoResumen } from "@/modulos/caja/api/consultas";
import { DialogoCerrarTurno } from "@/modulos/caja/componentes/DialogoCerrarTurno";
import { renderConQuery } from "@tests/soporte/render";
import {
  argumentosRpc,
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

const CAJA_1: TurnoAbiertoResumen = {
  id: 4,
  caja_nombre: "Caja 1",
  socio_nombre: "Ana Pérez",
  abierto_en: "2026-11-21T11:00:00Z",
  atendido_por: ["Ana Administradora", "Carlos Demo"],
};
const CAJA_2: TurnoAbiertoResumen = {
  id: 7,
  caja_nombre: "Caja 2",
  socio_nombre: null,
  abierto_en: "2026-11-21T12:30:00Z",
  atendido_por: [],
};

beforeEach(() => {
  reiniciarSupabaseFalso();
  vi.mocked(toast.success).mockClear();
  vi.mocked(toast.warning).mockClear();
  responderRpc("cerrar_turno", { data: { id: 7, diferencia_cierre: 0 } });
  responderRpc("transferencias_de_turno", {
    data: [
      {
        cliente: "empresa",
        empresa_id: 3,
        empresa_razon_social: "Transportes Sur SA",
        cobradas_cantidad: 0,
        cobradas_total: 0,
        pendientes_cantidad: 1,
        pendientes_total: 18000,
      },
    ],
  });
  responder("v_turnos", "select", { data: totalesDe(CAJA_1) });
  responder(
    "v_turnos",
    "select",
    { data: totalesDe(CAJA_2) },
    { cuando: conFiltro("eq", "id", 7) },
  );
});

/** Totales en vivo de `v_turnos` (los calcula la BD): se esperan $ 35.000 en el cajón. */
function totalesDe(turno: TurnoAbiertoResumen): TotalesParaCierre {
  return {
    id: turno.id,
    caja_nombre: turno.caja_nombre,
    efectivo_inicial: 10000,
    ventas_cantidad: 2,
    ventas_efectivo: 30000,
    ventas_qr: 20000,
    ventas_transferencia: 0,
    ventas_transferencia_pendiente: 0,
    ventas_total: 50000,
    gastos_efectivo: 5000,
    efectivo_en_caja: 35000,
  };
}

const normal = (texto: string | null) => (texto ?? "").replace(/\s+/g, " ");

/**
 * Escribe el efectivo contado en el cajón y lo que entró por QR/Móvil (los dos obligatorios). Por
 * defecto el QR cuadra con lo que espera el sistema ($ 20.000).
 */
async function contar(dialogo: HTMLElement, monto: string, qr = "20.000") {
  await userEvent.type(within(dialogo).getByLabelText("Efectivo contado en la caja ($)"), monto);
  await userEvent.type(within(dialogo).getByLabelText("Entró por QR/Móvil ($)"), qr);
}

function abrir(turnos: TurnoAbiertoResumen[]) {
  const onCerrar = vi.fn();
  renderConQuery(
    <DialogoCerrarTurno turnos={turnos} descripcion="Elegí el turno." onCerrar={onCerrar} />,
  );
  return { onCerrar, dialogo: screen.getByRole("dialog", { name: "Cerrar turno" }) };
}

describe("DialogoCerrarTurno con elección de turno", () => {
  it("lista los turnos abiertos (caja, desde cuándo, quiénes atendieron) y exige elegir uno", async () => {
    const { dialogo, onCerrar } = abrir([CAJA_1, CAJA_2]);
    const grupo = within(dialogo).getByRole("group", { name: "Turno a cerrar" });
    const opciones = within(grupo).getAllByRole("radio");
    expect(opciones).toHaveLength(2);
    for (const opcion of opciones) expect(opcion).not.toBeChecked();
    expect(grupo).toHaveTextContent("Atendieron: Ana Administradora y Carlos Demo");
    expect(grupo).toHaveTextContent("Todavía nadie vendió ni cargó gastos");
    // Hora argentina (UTC−3)
    expect(grupo).toHaveTextContent(/Desde 21\/11\/2026,? 08:00/);
    // Hasta elegir la caja no hay totales ni conteo.
    expect(dialogo).not.toHaveTextContent(/\$\s?\d/);
    expect(within(dialogo).queryByLabelText("Efectivo contado en la caja ($)")).toBeNull();
    expect(dialogo).toHaveTextContent(
      "Elegí la caja para ver sus totales y contar el efectivo y el QR/Móvil.",
    );

    await userEvent.click(within(dialogo).getByRole("button", { name: "Cerrar turno" }));
    expect(within(dialogo).getByText("Elegí el turno que querés cerrar.")).toBeInTheDocument();
    expect(argumentosRpc("cerrar_turno")).toBeUndefined();

    await userEvent.click(within(grupo).getByRole("radio", { name: /Caja 2/ }));
    // Al elegirla: sus totales y con cuánto se inició
    expect(await within(dialogo).findByRole("region", { name: "Totales de Caja 2" })).toBeVisible();
    expect(normal(within(dialogo).getByTestId("cierre-efectivo-inicial").textContent)).toBe(
      "$ 10.000,00",
    );
    expect(normal(within(dialogo).getByTestId("cierre-ventas-efectivo").textContent)).toBe(
      "$ 30.000,00",
    );
    expect(normal(within(dialogo).getByTestId("cierre-ventas-qr").textContent)).toBe("$ 20.000,00");
    expect(normal(within(dialogo).getByTestId("cierre-ventas-transferencia").textContent)).toBe(
      "$ 0,00",
    );
    expect(normal(within(dialogo).getByTestId("cierre-transferencia-pendiente").textContent)).toBe(
      "$ 0,00",
    );
    // Transferencias del turno, por cliente (el admin ve los montos).
    const transferencias = within(dialogo).getByTestId("transferencias-del-turno");
    expect(
      normal((await within(transferencias).findByTestId("transferencias-3")).textContent),
    ).toContain("Transportes Sur SA");
    expect(argumentosRpc("transferencias_de_turno")).toEqual({ p_turno_id: 7 });
    expect(normal(within(dialogo).getByTestId("cierre-gastos-efectivo").textContent)).toBe(
      "$ 5.000,00",
    );
    expect(normal(within(dialogo).getByTestId("cierre-ventas-total").textContent)).toBe(
      "2 ventas · $ 50.000,00 vendido",
    );
    expect(normal(within(dialogo).getByTestId("cierre-efectivo-esperado").textContent)).toBe(
      "$ 35.000,00",
    );
    await contar(dialogo, "48.250,50");
    expect(normal(within(dialogo).getByTestId("cierre-diferencia").textContent)).toBe(
      "Sobran $ 13.250,50",
    );
    await userEvent.type(within(dialogo).getByLabelText("Observaciones (opcional)"), "Fin del día");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Cerrar turno" }));
    await waitFor(() => {
      expect(argumentosRpc("cerrar_turno")).toEqual({
        p_efectivo_contado: 48250.5,
        p_qr_contado: 20000,
        p_observaciones: "Fin del día",
        p_turno_id: 7,
      });
    });
    expect(toast.success).toHaveBeenCalledWith(
      "Turno de Caja 2 cerrado: el efectivo y el QR/Móvil cuadran",
    );
    await waitFor(() => {
      expect(onCerrar).toHaveBeenCalled();
    });
  });

  it("si hay un solo turno abierto, ya queda elegido", async () => {
    const { dialogo } = abrir([CAJA_1]);
    expect(within(dialogo).getByRole("radio", { name: /Caja 1/ })).toBeChecked();
    await contar(dialogo, "0");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Cerrar turno" }));
    await waitFor(() => {
      expect(argumentosRpc("cerrar_turno")).toEqual({
        p_turno_id: 4,
        p_efectivo_contado: 0,
        p_qr_contado: 20000,
      });
    });
  });

  it("mientras se escribe lo contado muestra en grande si cuadra, falta o sobra", async () => {
    const { dialogo } = abrir([CAJA_1]);
    const diferencia = await within(dialogo).findByTestId("cierre-diferencia");
    expect(diferencia).toHaveTextContent("—");
    const campo = within(dialogo).getByLabelText("Efectivo contado en la caja ($)");
    await userEvent.type(campo, "35.000");
    expect(diferencia).toHaveTextContent("Cuadra");
    expect(diferencia).toHaveClass("text-primary");
    await userEvent.clear(campo);
    await userEvent.type(campo, "34.500");
    expect(normal(diferencia.textContent)).toBe("Faltan $ 500,00");
    expect(diferencia).toHaveClass("text-destructive");
    await userEvent.clear(campo);
    await userEvent.type(campo, "0");
    expect(normal(diferencia.textContent)).toBe("Faltan $ 35.000,00");
    // Mal escrito: no hay diferencia y el error recién aparece al intentar cerrar
    await userEvent.clear(campo);
    await userEvent.type(campo, "abc");
    expect(diferencia).toHaveTextContent("—");
    expect(within(dialogo).queryByText("El efectivo contado no es válido.")).toBeNull();
    expect(argumentosRpc("cerrar_turno")).toBeUndefined();
  });

  it("el conteo es obligatorio y se valida antes de enviar", async () => {
    const { dialogo } = abrir([CAJA_1]);
    const boton = within(dialogo).getByRole("button", { name: "Cerrar turno" });
    await userEvent.click(boton);
    expect(
      within(dialogo).getByText("Contá el efectivo de la caja e ingresá cuánto hay."),
    ).toBeInTheDocument();
    expect(within(dialogo).getByLabelText("Efectivo contado en la caja ($)")).toHaveAttribute(
      "aria-invalid",
      "true",
    );
    await contar(dialogo, "12,345");
    await userEvent.click(boton);
    expect(
      within(dialogo).getByText("El efectivo contado no puede tener más de 2 decimales."),
    ).toBeInTheDocument();
    expect(argumentosRpc("cerrar_turno")).toBeUndefined();
  });

  it("avisa el faltante o el sobrante que calculó la BD", async () => {
    responderRpc("cerrar_turno", { data: { id: 4, diferencia_cierre: -500 } });
    const { dialogo, onCerrar } = abrir([CAJA_1]);
    await contar(dialogo, "19.600");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Cerrar turno" }));
    await waitFor(() => {
      expect(onCerrar).toHaveBeenCalled();
    });
    expect(toast.warning).toHaveBeenCalledWith(
      expect.stringMatching(
        /^Turno de Caja 1 cerrado · efectivo: faltan \$\s500,00 · QR\/Móvil: cuadra$/,
      ),
    );
    expect(toast.success).not.toHaveBeenCalled();
  });

  it("avisa el sobrante", async () => {
    responderRpc("cerrar_turno", { data: { id: 4, diferencia_cierre: 50.5 } });
    const { dialogo, onCerrar } = abrir([CAJA_1]);
    await contar(dialogo, "150,50");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Cerrar turno" }));
    await waitFor(() => {
      expect(onCerrar).toHaveBeenCalled();
    });
    expect(toast.warning).toHaveBeenCalledWith(
      expect.stringMatching(
        /^Turno de Caja 1 cerrado · efectivo: sobran \$\s50,50 · QR\/Móvil: cuadra$/,
      ),
    );
  });

  it("QR/Móvil: muestra lo que espera el sistema y si lo anotado cuadra, falta o sobra", async () => {
    const { dialogo } = abrir([CAJA_1]);
    const diferencia = await within(dialogo).findByTestId("cierre-diferencia-qr");
    expect(diferencia).toHaveTextContent("—");
    expect(
      await within(dialogo).findByText(/El sistema espera \$\s20\.000,00/),
    ).toBeInTheDocument();
    const campo = within(dialogo).getByLabelText("Entró por QR/Móvil ($)");
    await userEvent.type(campo, "20.000");
    expect(diferencia).toHaveTextContent("Cuadra");
    await userEvent.clear(campo);
    await userEvent.type(campo, "19.000");
    expect(normal(diferencia.textContent)).toBe("Faltan $ 1.000,00");
    expect(diferencia).toHaveClass("text-destructive");
    await userEvent.clear(campo);
    await userEvent.type(campo, "20.500,50");
    expect(normal(diferencia.textContent)).toBe("Sobran $ 500,50");
    // El efectivo no se mueve por el QR.
    expect(within(dialogo).getByTestId("cierre-diferencia")).toHaveTextContent("—");
  });

  it("el QR/Móvil es obligatorio (0 si no hubo) y se valida antes de enviar", async () => {
    const { dialogo } = abrir([CAJA_1]);
    await userEvent.type(
      within(dialogo).getByLabelText("Efectivo contado en la caja ($)"),
      "35.000",
    );
    const boton = within(dialogo).getByRole("button", { name: "Cerrar turno" });
    await userEvent.click(boton);
    expect(
      within(dialogo).getByText("Anotá cuánto entró por QR/Móvil (0 si no hubo cobros por QR)."),
    ).toBeInTheDocument();
    expect(within(dialogo).getByLabelText("Entró por QR/Móvil ($)")).toHaveAttribute(
      "aria-invalid",
      "true",
    );
    expect(argumentosRpc("cerrar_turno")).toBeUndefined();
    await userEvent.type(within(dialogo).getByLabelText("Entró por QR/Móvil ($)"), "0");
    await userEvent.click(boton);
    await waitFor(() => {
      expect(argumentosRpc("cerrar_turno")).toEqual({
        p_turno_id: 4,
        p_efectivo_contado: 35000,
        p_qr_contado: 0,
      });
    });
  });

  it("avisa el faltante de QR/Móvil que calculó la BD", async () => {
    responderRpc("cerrar_turno", { data: { id: 4, diferencia_cierre: 0, diferencia_qr: -1000 } });
    const { dialogo, onCerrar } = abrir([CAJA_1]);
    await contar(dialogo, "35.000", "19.000");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Cerrar turno" }));
    await waitFor(() => {
      expect(onCerrar).toHaveBeenCalled();
    });
    expect(toast.warning).toHaveBeenCalledWith(
      expect.stringMatching(
        /^Turno de Caja 1 cerrado · efectivo: cuadra · QR\/Móvil: faltan \$\s1\.000,00$/,
      ),
    );
  });

  it("sin turnos abiertos lo dice y no deja enviar", () => {
    const { dialogo } = abrir([]);
    expect(within(dialogo).getByText("No hay turnos abiertos.")).toBeInTheDocument();
    expect(within(dialogo).getByRole("button", { name: "Cerrar turno" })).toBeDisabled();
  });

  it("muestra el mensaje de la BD si no se puede cerrar", async () => {
    responderRpc("cerrar_turno", {
      error: { code: "P0001", message: "El turno ya está cerrado" },
    });
    const { dialogo } = abrir([CAJA_1]);
    await contar(dialogo, "100");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Cerrar turno" }));
    expect(await within(dialogo).findByRole("alert")).toHaveTextContent("El turno ya está cerrado");
  });

  it("no se cierra (Esc ni la X) mientras está cerrando el turno", async () => {
    // El cierre queda en curso hasta que el test lo termina (las demás RPC responden).
    const terminar = responderRpcEnCurso("cerrar_turno");
    const { dialogo, onCerrar } = abrir([CAJA_1]);
    await contar(dialogo, "100");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Cerrar turno" }));
    expect(await within(dialogo).findByRole("button", { name: "Cerrando…" })).toBeDisabled();

    await userEvent.keyboard("{Escape}");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Cerrar" }));
    expect(onCerrar).not.toHaveBeenCalled();
    expect(screen.getByRole("dialog", { name: "Cerrar turno" })).toBeInTheDocument();

    terminar({ data: { id: 4, diferencia_cierre: 0 } });
    await waitFor(() => {
      expect(onCerrar).toHaveBeenCalledTimes(1);
    });
  });
});

describe("DialogoCerrarTurno con un turno dado", () => {
  it("cierra ese turno (Cerrar este turno del detalle)", async () => {
    const onCerrar = vi.fn();
    renderConQuery(<DialogoCerrarTurno turnoId={9} descripcion="Caja 3." onCerrar={onCerrar} />);
    const dialogo = screen.getByRole("dialog", { name: "Cerrar turno" });
    expect(
      within(dialogo).queryByRole("group", { name: "Turno a cerrar" }),
    ).not.toBeInTheDocument();
    await contar(dialogo, "35.000");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Cerrar turno" }));
    await waitFor(() => {
      expect(argumentosRpc("cerrar_turno")).toEqual({
        p_turno_id: 9,
        p_efectivo_contado: 35000,
        p_qr_contado: 20000,
      });
    });
    await waitFor(() => {
      expect(onCerrar).toHaveBeenCalled();
    });
  });

  it("control de las transferencias: se consulta recién al abrir el detalle y muestra cada venta", async () => {
    responderRpc("ventas_transferencia_de_turno", {
      data: [
        {
          id: 55,
          creado_en: "2026-11-21T13:00:00Z",
          patente: "AB123CD",
          servicio_nombre: "VTV auto",
          precio: 18000,
          cliente: "empresa",
          empresa_id: 3,
          empresa_razon_social: "Transportes Sur SA",
          cobrada_en: null,
          cobrada_por: null,
          cobrada_por_nombre: null,
          pendiente: true,
          usuario_id: "c1",
          usuario_nombre: "Carlos Demo",
          anulada: false,
          anulada_en: null,
          factura_a_id: null,
          factura_numero: null,
          factura_depositada: null,
        },
      ],
    });
    renderConQuery(<DialogoCerrarTurno turnoId={9} descripcion="Caja 3." onCerrar={vi.fn()} />);
    const dialogo = screen.getByRole("dialog", { name: "Cerrar turno" });
    const pedidos = () => llamadas.filter((l) => l.tabla === "rpc:ventas_transferencia_de_turno");
    expect(pedidos()).toHaveLength(0);
    await userEvent.click(
      within(dialogo).getByRole("button", { name: "Ver el detalle de las transferencias" }),
    );
    const control = await screen.findByRole("dialog", { name: "Control de las transferencias" });
    const fila = await within(control).findByTestId("control-transferencia-55");
    expect(argumentosRpc("ventas_transferencia_de_turno")).toEqual({ p_turno_id: 9 });
    expect(fila).toHaveTextContent("AB123CD");
    expect(fila).toHaveTextContent("Transportes Sur SA");
    expect(fila).toHaveTextContent("Pendiente");
    expect(fila).toHaveTextContent("Carlos Demo");
    // Esc cierra solo el detalle: el cierre de caja sigue abierto.
    await userEvent.keyboard("{Escape}");
    await waitFor(() => {
      expect(screen.queryByRole("dialog", { name: "Control de las transferencias" })).toBeNull();
    });
    expect(screen.getByRole("dialog", { name: "Cerrar turno" })).toBeInTheDocument();
  });
});
