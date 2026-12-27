import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { DialogoAbrirTurno } from "@/modulos/caja/componentes/DialogoAbrirTurno";
import { renderConQuery } from "@tests/soporte/render";
import {
  argumentosRpc,
  llamadas,
  reiniciarSupabaseFalso,
  responder,
  responderRpc,
} from "@tests/soporte/supabase-falso";

vi.mock("@/compartido/lib/supabase", async () => ({
  supabase: (await import("@tests/soporte/supabase-falso")).supabaseFalso,
}));

const CAJAS = [
  { id: 1, nombre: "Caja 1", ocupada: true, turno_id: 5, abierto_en: "2026-11-22T11:00:00Z" },
  { id: 2, nombre: "Caja 2", ocupada: false, turno_id: null, abierto_en: null },
  { id: 3, nombre: "Caja 3", ocupada: false, turno_id: null, abierto_en: null },
];

const ANA = { id: 7, nombre: "Ana Pérez", activo: true, saldo_efectivo: 50000 };
const BETO = { id: 8, nombre: "Beto Gómez", activo: true, saldo_efectivo: 1000 };
const INACTIVO = { id: 9, nombre: "Carla Ruiz", activo: false, saldo_efectivo: 0 };

beforeEach(() => {
  reiniciarSupabaseFalso();
  responderRpc("cajas_para_turno", { data: CAJAS });
  responder("socios", "select", { data: [ANA, INACTIVO] });
  responderRpc("abrir_turno", { data: { id: 9, caja_id: 3 } });
});

function abrir() {
  const onCerrar = vi.fn();
  renderConQuery(<DialogoAbrirTurno onCerrar={onCerrar} />);
  return { onCerrar };
}

describe("DialogoAbrirTurno", () => {
  it("abre el turno de la caja, sin elegir quién atiende: la primera libre ya elegida y se puede cambiar", async () => {
    const { onCerrar } = abrir();
    const dialogo = await screen.findByRole("dialog", { name: "Abrir turno" });
    expect(await within(dialogo).findByLabelText("Caja")).toHaveTextContent("Caja 2");
    expect(within(dialogo).queryByLabelText("Atiende")).not.toBeInTheDocument();
    expect(dialogo).toHaveTextContent("Cualquier cajero o administrador va a poder vender");

    await userEvent.click(within(dialogo).getByLabelText("Caja"));
    expect(screen.queryByRole("option", { name: "Caja 1" })).not.toBeInTheDocument();
    await userEvent.click(await screen.findByRole("option", { name: "Caja 3" }));
    expect(within(dialogo).getByLabelText("Caja")).toHaveTextContent("Caja 3");

    await userEvent.type(within(dialogo).getByLabelText("Efectivo inicial ($)"), "20.000");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Abrir turno" }));
    await waitFor(() => {
      expect(argumentosRpc("abrir_turno")).toEqual({
        p_caja_id: 3,
        p_socio_id: 7,
        p_efectivo_inicial: 20000,
      });
    });
    await waitFor(() => {
      expect(onCerrar).toHaveBeenCalled();
    });
    // No consulta usuarios ni turnos por persona.
    expect(llamadas.some((l) => l.tabla === "perfiles" || l.tabla === "turnos")).toBe(false);
  });

  it("con un solo socio activo ya queda elegido y muestra su efectivo", async () => {
    abrir();
    const dialogo = await screen.findByRole("dialog", { name: "Abrir turno" });
    expect(await within(dialogo).findByLabelText("Socio (a quién va la plata)")).toHaveTextContent(
      "Ana Pérez",
    );
    expect(within(dialogo).getByTestId("efectivo-socio")).toHaveTextContent(
      "Efectivo de Ana Pérez: $ 50.000,00",
    );
  });

  it("con varios socios hay que elegir uno (los desactivados no se ofrecen)", async () => {
    responder("socios", "select", { data: [ANA, BETO, INACTIVO] });
    abrir();
    const dialogo = await screen.findByRole("dialog", { name: "Abrir turno" });
    const socio = await within(dialogo).findByLabelText("Socio (a quién va la plata)");
    await userEvent.type(within(dialogo).getByLabelText("Efectivo inicial ($)"), "500");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Abrir turno" }));
    expect(
      within(dialogo).getByText("Elegí el socio al que va la plata de esta caja."),
    ).toBeInTheDocument();
    expect(argumentosRpc("abrir_turno")).toBeUndefined();

    await userEvent.click(socio);
    expect(screen.queryByRole("option", { name: "Carla Ruiz" })).not.toBeInTheDocument();
    await userEvent.click(await screen.findByRole("option", { name: "Beto Gómez" }));
    await userEvent.click(within(dialogo).getByRole("button", { name: "Abrir turno" }));
    await waitFor(() => {
      expect(argumentosRpc("abrir_turno")).toEqual({
        p_caja_id: 2,
        p_socio_id: 8,
        p_efectivo_inicial: 500,
      });
    });
  });

  it("sin socios activos lo explica y no deja enviar", async () => {
    responder("socios", "select", { data: [INACTIVO] });
    abrir();
    const dialogo = await screen.findByRole("dialog", { name: "Abrir turno" });
    expect(
      await within(dialogo).findByText(
        "No hay socios activos: creá uno en Socios y cargale el efectivo en Fondos.",
      ),
    ).toBeInTheDocument();
    expect(within(dialogo).getByRole("button", { name: "Abrir turno" })).toBeDisabled();
  });

  it("el efectivo inicial acepta solo números y pone el punto de miles solo", async () => {
    abrir();
    const dialogo = await screen.findByRole("dialog", { name: "Abrir turno" });
    await within(dialogo).findByLabelText("Caja");
    const efectivo = within(dialogo).getByLabelText("Efectivo inicial ($)");
    expect(efectivo).toHaveAttribute("inputMode", "numeric");
    await userEvent.type(efectivo, "1a2-3,4b5.6x7");
    expect(efectivo).toHaveValue("1.234.567");
    await userEvent.clear(efectivo);
    await userEvent.type(efectivo, "50000");
    expect(efectivo).toHaveValue("50.000");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Abrir turno" }));
    await waitFor(() => {
      expect(argumentosRpc("abrir_turno")).toEqual({
        p_caja_id: 2,
        p_socio_id: 7,
        p_efectivo_inicial: 50000,
      });
    });
  });

  it("al borrar un dígito del medio el cursor no salta al final", async () => {
    abrir();
    const dialogo = await screen.findByRole("dialog", { name: "Abrir turno" });
    await within(dialogo).findByLabelText("Caja");
    const efectivo = within(dialogo).getByLabelText<HTMLInputElement>("Efectivo inicial ($)");
    await userEvent.type(efectivo, "123456");
    expect(efectivo).toHaveValue("123.456");
    // Cursor después del "3" ("123|.456") y Backspace: queda "12.456" con el cursor después del "2".
    efectivo.setSelectionRange(3, 3);
    await userEvent.keyboard("{Backspace}");
    expect(efectivo).toHaveValue("12.456");
    expect(efectivo.selectionStart).toBe(2);
  });

  it("pide el efectivo inicial antes de enviar", async () => {
    abrir();
    const dialogo = await screen.findByRole("dialog", { name: "Abrir turno" });
    await within(dialogo).findByLabelText("Caja");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Abrir turno" }));
    expect(within(dialogo).queryByText("Elegí una caja.")).not.toBeInTheDocument();
    expect(within(dialogo).getByText("Ingresá el efectivo inicial.")).toBeInTheDocument();
    expect(argumentosRpc("abrir_turno")).toBeUndefined();
  });

  it("sin cajas libres lo explica y no deja enviar", async () => {
    responderRpc("cajas_para_turno", { data: [CAJAS[0]] });
    abrir();
    const dialogo = await screen.findByRole("dialog", { name: "Abrir turno" });
    expect(await within(dialogo).findByText(/^No hay cajas libres:/)).toBeInTheDocument();
    expect(within(dialogo).getByRole("button", { name: "Abrir turno" })).toBeDisabled();
  });

  it("si otro admin la abrió recién, muestra el mensaje de la BD", async () => {
    responderRpc("abrir_turno", {
      error: { code: "P0001", message: 'La caja "Caja 2" ya tiene un turno abierto' },
    });
    abrir();
    const dialogo = await screen.findByRole("dialog", { name: "Abrir turno" });
    await within(dialogo).findByLabelText("Caja");
    await userEvent.type(within(dialogo).getByLabelText("Efectivo inicial ($)"), "1000");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Abrir turno" }));
    expect(await within(dialogo).findByRole("alert")).toHaveTextContent(
      'La caja "Caja 2" ya tiene un turno abierto',
    );
  });
});
