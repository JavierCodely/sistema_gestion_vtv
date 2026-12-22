import { screen, within } from "@testing-library/react";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { TransferenciasDelTurno } from "@/modulos/caja/componentes/TransferenciasDelTurno";
import { renderConQuery } from "@tests/soporte/render";
import { argumentosRpc, reiniciarSupabaseFalso, responderRpc } from "@tests/soporte/supabase-falso";

vi.mock("@/compartido/lib/supabase", async () => ({
  supabase: (await import("@tests/soporte/supabase-falso")).supabaseFalso,
}));

const normal = (texto: string | null | undefined) => (texto ?? "").replace(/\s/g, " ");
const celdas = (fila: HTMLElement) =>
  within(fila)
    .getAllByRole("cell")
    .map((c) => normal(c.textContent));

beforeEach(() => {
  reiniciarSupabaseFalso();
});

describe("TransferenciasDelTurno", () => {
  it("el admin ve por cliente cuántas se cobraron y cuántas quedan pendientes, con montos", async () => {
    responderRpc("transferencias_de_turno", {
      data: [
        {
          cliente: "consumidor_final",
          empresa_id: null,
          empresa_razon_social: null,
          cobradas_cantidad: 2,
          cobradas_total: 60000,
          pendientes_cantidad: 0,
          pendientes_total: 0,
        },
        {
          cliente: "empresa",
          empresa_id: 3,
          empresa_razon_social: "Transportes Sur SA",
          cobradas_cantidad: 0,
          cobradas_total: 0,
          pendientes_cantidad: 1,
          pendientes_total: 30000,
        },
      ],
    });
    renderConQuery(<TransferenciasDelTurno turnoId={5} />);
    expect(screen.getByRole("heading", { name: "Transferencias del turno" })).toBeInTheDocument();
    expect(celdas(await screen.findByTestId("transferencias-consumidor-final"))).toEqual([
      "Consumidor final",
      "2 · $ 60.000,00",
      "0 · $ 0,00",
    ]);
    const empresa = screen.getByTestId("transferencias-3");
    expect(celdas(empresa)).toEqual(["Transportes Sur SA", "0 · $ 0,00", "1 · $ 30.000,00"]);
    expect(argumentosRpc("transferencias_de_turno")).toEqual({ p_turno_id: 5 });
  });

  it("el cajero ve solo las cantidades (la BD le manda los montos en null)", async () => {
    responderRpc("transferencias_de_turno", {
      data: [
        {
          cliente: "empresa",
          empresa_id: 3,
          empresa_razon_social: null,
          cobradas_cantidad: 1,
          cobradas_total: null,
          pendientes_cantidad: 2,
          pendientes_total: null,
        },
      ],
    });
    renderConQuery(<TransferenciasDelTurno turnoId={5} />);
    expect(celdas(await screen.findByTestId("transferencias-3"))).toEqual(["Empresa", "1", "2"]);
    expect(screen.queryByText(/\$/)).toBeNull();
  });

  it("sin transferencias lo dice", async () => {
    responderRpc("transferencias_de_turno", { data: [] });
    renderConQuery(<TransferenciasDelTurno turnoId={5} />);
    expect(
      await screen.findByText("No hubo transferencias bancarias en este turno."),
    ).toBeInTheDocument();
  });
});
