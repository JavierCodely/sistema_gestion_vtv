import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { authDePrueba, perfilDePrueba, renderRuta } from "@tests/soporte/render";
import { argumentosDe, reiniciarSupabaseFalso, responder } from "@tests/soporte/supabase-falso";

vi.mock("@/compartido/lib/supabase", async () => ({
  supabase: (await import("@tests/soporte/supabase-falso")).supabaseFalso,
}));

const admin = authDePrueba({ perfil: perfilDePrueba({ rol: "admin" }) });
const normal = (texto: string | null) => (texto ?? "").replace(/\s/g, " ");

beforeEach(() => {
  reiniciarSupabaseFalso();
  responder("socios", "select", {
    data: [
      { id: 7, nombre: "Ana Pérez", activo: true, saldo_efectivo: 25000.5 },
      { id: 8, nombre: "Beto Gómez", activo: false, saldo_efectivo: 0 },
    ],
  });
});

describe("Socios (admin, migración 74)", () => {
  it("lista los socios con su efectivo y si están activos; el nombre lleva a su fondo", async () => {
    renderRuta("/admin/socios", admin);
    const ana = await screen.findByTestId("socio-Ana Pérez");
    expect(normal(within(ana).getByText(/\$/).textContent)).toBe("$ 25.000,50");
    expect(within(ana).getByRole("switch", { name: "Socio Ana Pérez activo" })).toBeChecked();
    expect(screen.getByRole("switch", { name: "Socio Beto Gómez activo" })).not.toBeChecked();
    expect(within(ana).getByRole("link", { name: "Ana Pérez" })).toHaveAttribute(
      "href",
      "/admin/fondos?fondo=7",
    );
  });

  it("sin socios explica que sin ellos no se abren cajas", async () => {
    responder("socios", "select", { data: [] });
    renderRuta("/admin/socios", admin);
    expect(await screen.findByText(/sin socios no se pueden abrir cajas/)).toBeInTheDocument();
  });

  it("crea un socio", async () => {
    responder("socios", "insert", {
      data: { id: 9, nombre: "Carla Ruiz", activo: true, saldo_efectivo: 0 },
    });
    renderRuta("/admin/socios", admin);
    await userEvent.click(await screen.findByRole("button", { name: "Nuevo socio" }));
    await userEvent.type(screen.getByLabelText("Nombre"), "Carla Ruiz");
    await userEvent.click(screen.getByRole("button", { name: "Crear socio" }));
    await waitFor(() => {
      expect(screen.queryByRole("dialog")).not.toBeInTheDocument();
    });
    expect(argumentosDe("socios", "insert")).toEqual([{ nombre: "Carla Ruiz" }]);
  });

  it("un nombre repetido muestra el mensaje propio", async () => {
    responder("socios", "insert", {
      error: { code: "23505", message: "duplicate key value violates unique constraint" },
    });
    renderRuta("/admin/socios", admin);
    await userEvent.click(await screen.findByRole("button", { name: "Nuevo socio" }));
    await userEvent.type(screen.getByLabelText("Nombre"), "ana pérez");
    await userEvent.click(screen.getByRole("button", { name: "Crear socio" }));
    expect(await screen.findByText("Ya existe un socio con ese nombre.")).toBeInTheDocument();
  });

  it("desactiva un socio", async () => {
    responder("socios", "update", {
      data: { id: 7, nombre: "Ana Pérez", activo: false, saldo_efectivo: 25000.5 },
    });
    renderRuta("/admin/socios", admin);
    await userEvent.click(await screen.findByRole("switch", { name: "Socio Ana Pérez activo" }));
    await waitFor(() => {
      expect(argumentosDe("socios", "update")).toEqual([{ activo: false }]);
    });
  });

  it("un cajero no llega a la pantalla", async () => {
    const { router } = renderRuta("/admin/socios", authDePrueba({ perfil: perfilDePrueba() }));
    await waitFor(() => {
      expect(router.state.location.pathname).toBe("/caja");
    });
  });
});
