import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { authDePrueba, perfilDePrueba, renderRuta } from "@tests/soporte/render";
import {
  argumentosDe,
  llamadas,
  reiniciarSupabaseFalso,
  responder,
} from "@tests/soporte/supabase-falso";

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
  responder("v_turnos", "select", { data: [] });
});

/** Un turno de `v_turnos` con las columnas de "Turnos por socio" (los montos los calcula la BD). */
function turno(parcial: Record<string, unknown>) {
  return {
    id: 31,
    caja_nombre: "Caja 1",
    socio_id: 7,
    socio_nombre: "Ana Pérez",
    fecha_apertura: "2026-12-20",
    abierto_en: "2026-12-20T11:00:00Z",
    cerrado_en: "2026-12-20T20:00:00Z",
    abierto: false,
    efectivo_inicial: 5000,
    efectivo_en_caja: 34500,
    efectivo_esperado: 35000,
    efectivo_contado: 34500,
    diferencia_cierre: -500,
    ventas_qr: 20000,
    total_qr: 20000,
    qr_contado: 21000,
    diferencia_qr: 1000,
    ventas_transferencia: 15000,
    ventas_transferencia_pendiente: 12100,
    total_transferencia: 15000,
    total_transferencia_pendiente: 12100,
    gastos_total: 3500,
    ...parcial,
  };
}

/** Filtros de la última consulta a `v_turnos`. */
function filtrosTurnos() {
  const llamada = llamadas.findLast((l) => l.tabla === "v_turnos");
  return llamada?.cadena.map((c) => [c.metodo, ...c.argumentos]) ?? [];
}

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

  it("turnos por socio: cómo cerró cada turno en efectivo (contado), QR/Móvil y transferencia", async () => {
    responder("v_turnos", "select", {
      data: [
        turno({}),
        turno({
          id: 32,
          caja_nombre: "Caja 2",
          socio_id: 8,
          socio_nombre: "Beto Gómez",
          efectivo_contado: 10000,
          efectivo_esperado: 10000,
          diferencia_cierre: 0,
          qr_contado: 0,
          total_qr: 0,
          diferencia_qr: 0,
          total_transferencia_pendiente: 0,
          gastos_total: 0,
        }),
      ],
    });
    renderRuta("/admin/socios", admin);
    const fila = await screen.findByTestId("turno-socio-31");
    // La fecha con el nombre del día (20/12/2026 fue domingo) lleva al detalle del turno.
    const fecha = within(fila).getByRole("link", { name: "Ver el turno #31 de Caja 1" });
    expect(fecha).toHaveAttribute("href", "/admin/ventas/turnos/31");
    expect(normal(fecha.textContent)).toBe("Domingo20/12/2026");
    expect(fila).toHaveTextContent("Ana Pérez");
    // Apertura: solo la hora (11:00 UTC = 08:00 en Argentina).
    expect(within(fila).getAllByRole("cell")[2]).toHaveTextContent(/^08:00$/);
    // Solo las columnas pedidas, en este orden.
    expect(
      within(screen.getByTestId("turnos-socios-tabla"))
        .getAllByRole("columnheader")
        .map((c) => c.textContent),
    ).toEqual([
      "Fecha",
      "Socio",
      "Apertura",
      "Efectivo esperado",
      "Efectivo contado",
      "QR/Móvil esperado",
      "QR/Móvil anotado",
      "Gastos",
      "Transferencia",
    ]);
    expect(normal(screen.getByTestId("turno-socio-contado-31").textContent)).toContain(
      "$ 34.500,00",
    );
    expect(normal(screen.getByTestId("turno-socio-diferencia-31").textContent)).toBe(
      "Faltan $ 500,00",
    );
    expect(normal(screen.getByTestId("turno-socio-diferencia-qr-31").textContent)).toBe(
      "Sobran $ 1.000,00",
    );
    expect(normal(screen.getByTestId("turno-socio-transferencia-31").textContent)).toBe(
      "$ 15.000,00Pend. $ 12.100,00",
    );
    expect(normal(screen.getByTestId("turno-socio-gastos-31").textContent)).toBe("$ 3.500,00");
    expect(screen.getByTestId("turno-socio-32")).toHaveTextContent("Beto Gómez");
    expect(normal(screen.getByTestId("turno-socio-gastos-32").textContent)).toBe("$ 0,00");
    expect(screen.getByTestId("turno-socio-diferencia-32")).toHaveTextContent("Cuadra");
    expect(screen.getByTestId("turno-socio-transferencia-32")).not.toHaveTextContent("Pend.");
    // Todos los socios (sin los turnos anteriores a los socios) y el mes actual por fecha de apertura
    const filtros = filtrosTurnos();
    expect(filtros).toContainEqual(["not", "socio_id", "is", null]);
    expect(filtros.some(([m, c]) => m === "gte" && c === "fecha_apertura")).toBe(true);
    expect(filtros.some(([m, c]) => m === "lte" && c === "fecha_apertura")).toBe(true);
  });

  it("un turno abierto muestra lo de ahora (en vivo) y todavía no tiene conteo", async () => {
    responder("v_turnos", "select", {
      data: [
        turno({
          abierto: true,
          cerrado_en: null,
          efectivo_esperado: null,
          efectivo_contado: null,
          diferencia_cierre: null,
          qr_contado: null,
          diferencia_qr: null,
          total_qr: null,
          total_transferencia: null,
          total_transferencia_pendiente: null,
          ventas_qr: 4000,
        }),
      ],
    });
    renderRuta("/admin/socios", admin);
    const fila = await screen.findByTestId("turno-socio-31");
    expect(within(fila).getByText("Abierto")).toBeInTheDocument();
    expect(normal(fila.textContent)).toContain("$ 34.500,00en vivo");
    expect(normal(fila.textContent)).toContain("$ 4.000,00en vivo");
    expect(screen.getByTestId("turno-socio-diferencia-31")).toHaveTextContent("—");
  });

  it("un cierre anterior al conteo dice 'Sin conteo'", async () => {
    responder("v_turnos", "select", {
      data: [
        turno({
          efectivo_contado: null,
          diferencia_cierre: null,
          qr_contado: null,
          diferencia_qr: null,
        }),
      ],
    });
    renderRuta("/admin/socios", admin);
    expect(await screen.findByTestId("turno-socio-diferencia-31")).toHaveTextContent("Sin conteo");
    expect(screen.getByTestId("turno-socio-diferencia-qr-31")).toHaveTextContent("Sin conteo");
  });

  it("filtra los turnos por socio", async () => {
    renderRuta("/admin/socios", admin);
    expect(
      await screen.findByText("No hay turnos de los socios en este período."),
    ).toBeInTheDocument();
    await userEvent.click(screen.getByRole("combobox", { name: "Socio" }));
    await userEvent.click(await screen.findByRole("option", { name: "Beto Gómez" }));
    expect(
      await screen.findByText("No hay turnos de este socio en este período."),
    ).toBeInTheDocument();
    expect(filtrosTurnos()).toContainEqual(["eq", "socio_id", 8]);
  });

  it("un cajero no llega a la pantalla", async () => {
    const { router } = renderRuta("/admin/socios", authDePrueba({ perfil: perfilDePrueba() }));
    await waitFor(() => {
      expect(router.state.location.pathname).toBe("/caja");
    });
  });
});
