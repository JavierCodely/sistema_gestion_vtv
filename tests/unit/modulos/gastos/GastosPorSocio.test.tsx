import { screen, waitFor } from "@testing-library/react";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { mesActual } from "@/compartido/lib/rango-fechas";
import type { Gasto } from "@/modulos/gastos/api/consultas";
import { GastosPorSocio } from "@/modulos/gastos/componentes/GastosPorSocio";
import { TablaGastos } from "@/modulos/gastos/componentes/TablaGastos";
import { renderConQuery } from "@tests/soporte/render";
import { argumentosRpc, reiniciarSupabaseFalso, responderRpc } from "@tests/soporte/supabase-falso";

vi.mock("@/compartido/lib/supabase", async () => ({
  supabase: (await import("@tests/soporte/supabase-falso")).supabaseFalso,
}));

const normal = (texto: string | null) => (texto ?? "").replace(/\s/g, " ");

beforeEach(() => {
  reiniciarSupabaseFalso();
});

describe("Gastos por socio (migración 74)", () => {
  it("muestra los gastos de cada fondo del mes actual, con los totales de la BD", async () => {
    responderRpc("resumen_gastos_socios", {
      data: [
        {
          socio_id: null,
          socio_nombre: "Fondo general",
          cantidad: 2,
          total: 5000,
          total_efectivo: 1000,
          total_transferencia: 4000,
        },
        {
          socio_id: 7,
          socio_nombre: "Ana Pérez",
          cantidad: 1,
          total: 300,
          total_efectivo: 0,
          total_transferencia: 300,
        },
      ],
    });
    renderConQuery(<GastosPorSocio />);
    const general = await screen.findByTestId("gastos-socio-general");
    expect(normal(general.textContent)).toBe("Fondo general2$ 1.000,00$ 4.000,00$ 5.000,00");
    expect(normal(screen.getByTestId("gastos-socio-7").textContent)).toBe(
      "Ana Pérez1$ 0,00$ 300,00$ 300,00",
    );
    const { desde, hasta } = mesActual();
    await waitFor(() => {
      expect(argumentosRpc("resumen_gastos_socios")).toEqual({ p_desde: desde, p_hasta: hasta });
    });
  });

  it("si no se puede leer, muestra el error", async () => {
    responderRpc("resumen_gastos_socios", {
      error: { code: "PGRST301", message: "JWT expired" },
    });
    renderConQuery(<GastosPorSocio />);
    expect(await screen.findByText("Tu sesión venció. Ingresá de nuevo.")).toBeInTheDocument();
  });
});

describe("TablaGastos completa: el socio de cada gasto", () => {
  const gasto = (cambios: Partial<Gasto>): Gasto => ({
    id: 1,
    fecha: "2026-12-20T13:00:00-03:00",
    turno_id: 5,
    caja_nombre: "Caja 1",
    socio_nombre: "Ana Pérez",
    usuario_nombre: "Carlos Cajero",
    concepto: "Comida",
    detalle: "Comida y refrigerio",
    medio: "efectivo",
    monto: -500,
    nota: "Almuerzo",
    anulada: false,
    motivo_anulacion: null,
    categoria_gasto_id: 2,
    reemplazado_por: null,
    corrige_a: null,
    ...cambios,
  });

  it("muestra el socio del turno y, sin turno, el fondo general", () => {
    renderConQuery(
      <TablaGastos
        completo
        vacio="—"
        gastos={[
          gasto({}),
          gasto({ id: 2, turno_id: null, caja_nombre: null, socio_nombre: null }),
        ]}
      />,
    );
    const celdas = screen
      .getAllByRole("cell")
      .filter((c) => c.getAttribute("data-label") === "Socio");
    expect(celdas.map((c) => c.textContent)).toEqual(["Ana Pérez", "Fondo general"]);
  });
});
