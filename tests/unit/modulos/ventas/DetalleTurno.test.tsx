import { screen, within, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { authDePrueba, perfilDePrueba, renderRuta } from "@tests/soporte/render";
import {
  argumentosRpc,
  conFiltro,
  llamadas,
  reiniciarSupabaseFalso,
  responder,
  responderRpc,
} from "@tests/soporte/supabase-falso";
import { CAJERO_ID, responderFacturaActual, turnoDePrueba, ventaDePrueba } from "./datos";

vi.mock("@/compartido/lib/supabase", async () => ({
  supabase: (await import("@tests/soporte/supabase-falso")).supabaseFalso,
}));

const admin = () => authDePrueba({ perfil: perfilDePrueba({ rol: "admin" }) });
const normal = (texto: string | null) => (texto ?? "").replace(/\s/g, " ");

beforeEach(() => {
  reiniciarSupabaseFalso();
  // La barra fija lista los turnos abiertos (misma vista, con `.eq("abierto", true)`).
  responder("v_turnos", "select", { data: [] }, { cuando: conFiltro("eq", "abierto", true) });
  responder(
    "rpc:nombre_usuario",
    "rpc",
    { data: "Carlos Demo" },
    { cuando: conFiltro("rpc", { p_usuario_id: CAJERO_ID }) },
  );
  responder(
    "rpc:nombre_usuario",
    "rpc",
    { data: "Ana Administradora" },
    { cuando: conFiltro("rpc", { p_usuario_id: "a1" }) },
  );
  responderRpc("resumen_ventas_de_turno", {
    data: [
      {
        realizadas_cantidad: 1,
        realizadas_total: 20000,
        anuladas_cantidad: 1,
        anuladas_total: 30000,
      },
    ],
  });
  responder("ventas", "select", {
    data: [
      ventaDePrueba({ id: 82, medio_pago: "transferencia", precio: 20000, usuario_id: "a1" }),
      ventaDePrueba({ id: 81, anulada: true, anulada_motivo: "Duplicada" }),
    ],
  });
  responder("v_movimientos_caja", "select", { data: [] });
});

/** Gasto de `v_movimientos_caja` (monto negativo; `concepto` = subcategoría, `detalle` = rubro). */
function gastoDePrueba(cambios: Record<string, unknown> = {}) {
  return {
    id: 9,
    fecha: "2026-11-20T13:45:00Z",
    turno_id: 5,
    caja_nombre: "Caja 1",
    usuario_nombre: "Carlos Demo",
    concepto: "Café y bebidas",
    detalle: "Comida y refrigerio",
    medio: "efectivo",
    monto: -1500,
    nota: "Café para la planta",
    anulada: false,
    motivo_anulacion: null,
    categoria_gasto_id: 3,
    reemplazado_por: null,
    corrige_a: null,
    ...cambios,
  };
}

describe("DetalleTurno (admin)", () => {
  it("muestra los totales, las observaciones y deja anular solo las ventas vigentes", async () => {
    responder("v_turnos", "select", {
      data: turnoDePrueba({
        abierto: false,
        cerrado_en: "2026-11-20T20:00:00Z",
        observaciones: "Sin novedad",
        // Foto del cierre: después se anuló una venta en efectivo de 5.000 (en vivo quedan 30.000)
        total_efectivo: 35000,
        // Conteo: se esperaban 40.000 y se contaron 39.500 (lo que volvió a la caja de cambio).
        efectivo_esperado: 40000,
        efectivo_contado: 39500,
        diferencia_cierre: -500,
        efectivo_cierre: 39500,
        efectivo_en_caja: 39500,
        // QR/Móvil (migración 71): se esperaban 20.000 y se anotaron 21.000.
        total_qr: 20000,
        qr_contado: 21000,
        diferencia_qr: 1000,
      }),
    });
    renderRuta("/admin/ventas/turnos/5", admin());

    expect(normal((await screen.findByTestId("total-Neto")).textContent)).toBe("$ 45.000,00");
    expect(normal(screen.getByTestId("total-QR/Móvil").textContent)).toBe("$ 20.000,00");
    expect(normal(screen.getByTestId("total-Transferencia").textContent)).toBe("$ 0,00");
    expect(screen.queryByTestId("total-Tarjeta")).not.toBeInTheDocument();
    expect(normal(screen.getByTestId("total-Gastos").textContent)).toBe("$ 5.000,00");
    expect(screen.getByText("Observaciones: Sin novedad")).toBeInTheDocument();
    // Turno cerrado: la foto del cierre por un lado y lo de hoy (en vivo) por otro, sin mezclarlos
    expect(screen.getByRole("heading", { name: "Al cerrar el turno" })).toBeInTheDocument();
    expect(normal(screen.getByTestId("efectivo-inicial").textContent)).toBe("$ 10.000,00");
    expect(normal(screen.getByTestId("efectivo-ventas-cierre").textContent)).toBe("$ 35.000,00");
    expect(normal(screen.getByTestId("efectivo-esperado").textContent)).toBe("$ 40.000,00");
    expect(normal(screen.getByTestId("efectivo-en-caja").textContent)).toBe("$ 39.500,00");
    expect(screen.getByText("Efectivo contado y devuelto")).toBeInTheDocument();
    expect(normal(screen.getByTestId("diferencia-cierre").textContent)).toBe("Faltan $ 500,00");
    expect(
      screen.getByText(/QR\/Móvil al cerrar: esperado \$\s20\.000,00 · anotado \$\s21\.000,00/),
    ).toBeInTheDocument();
    expect(normal(screen.getByTestId("diferencia-qr").textContent)).toBe("Sobran $ 1.000,00");
    expect(screen.getByRole("heading", { name: "Hoy, sin anuladas" })).toBeInTheDocument();
    expect(normal(screen.getByTestId("efectivo-ventas").textContent)).toBe("$ 30.000,00");
    expect(normal(screen.getByTestId("efectivo-gastos").textContent)).toBe("$ 5.000,00");
    expect(
      screen.getByText(/Lo que se anuló después del cierre salió de la caja de cambio/),
    ).toBeInTheDocument();
    // Cerrado: no se puede volver a cerrar
    expect(screen.queryByRole("button", { name: "Cerrar este turno" })).not.toBeInTheDocument();

    expect(
      within(await screen.findByTestId("venta-82")).getByRole("button", {
        name: "Anular venta N° 82",
      }),
    ).toBeInTheDocument();
    expect(within(screen.getByTestId("venta-81")).queryByRole("button")).not.toBeInTheDocument();

    responderRpc("anular_venta", { data: { id: 82, anulada: true } });
    responderFacturaActual(ventaDePrueba({ id: 82 }));
    await userEvent.click(screen.getByRole("button", { name: "Anular venta N° 82" }));
    const dialogo = screen.getByRole("dialog", { name: "Anular venta N° 82" });
    await waitFor(() => {
      expect(within(dialogo).getByRole("button", { name: "Anular venta" })).toBeEnabled();
    });
    await userEvent.type(within(dialogo).getByLabelText("Motivo"), "Error de cobro");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Anular venta" }));
    await waitFor(() => {
      expect(argumentosRpc("anular_venta")).toEqual({ p_venta_id: 82, p_motivo: "Error de cobro" });
    });
  });

  it("cierra el turno ajeno que quedó abierto (sin observaciones no las manda)", async () => {
    responder("v_turnos", "select", { data: turnoDePrueba() });
    responderRpc("cerrar_turno", { data: { id: 5, diferencia_cierre: 0 } });
    renderRuta("/admin/ventas/turnos/5", admin());

    await userEvent.click(await screen.findByRole("button", { name: "Cerrar este turno" }));
    const dialogo = screen.getByRole("dialog", { name: "Cerrar turno" });
    await userEvent.type(
      within(dialogo).getByLabelText("Efectivo contado en la caja ($)"),
      "35.000",
    );
    await userEvent.type(within(dialogo).getByLabelText("Entró por QR/Móvil ($)"), "20.000");
    await userEvent.click(within(dialogo).getByRole("button", { name: "Cerrar turno" }));
    await waitFor(() => {
      expect(argumentosRpc("cerrar_turno")).toEqual({
        p_turno_id: 5,
        p_efectivo_contado: 35000,
        p_qr_contado: 20000,
      });
    });
  });

  it("el turno es de la caja: muestra quién lo abrió, quiénes atendieron y quién hizo cada venta", async () => {
    responder("v_turnos", "select", { data: turnoDePrueba() });
    renderRuta("/admin/ventas/turnos/5", admin());
    expect(await screen.findByRole("heading", { name: /^Caja 1/ })).toBeInTheDocument();
    expect(screen.getByText(/por Ana Administradora/)).toBeInTheDocument();
    expect(screen.getByText("Atendieron: Ana Administradora y Carlos Demo")).toBeInTheDocument();
    expect(await screen.findByRole("columnheader", { name: "Vendió" })).toBeInTheDocument();
    await waitFor(() => {
      expect(screen.getByTestId("venta-82")).toHaveTextContent("Ana Administradora");
    });
    expect(screen.getByTestId("venta-81")).toHaveTextContent("Carlos Demo");
  });

  it("un turno abierto muestra el efectivo en caja en vivo, sin la foto del cierre", async () => {
    responder("v_turnos", "select", { data: turnoDePrueba() });
    renderRuta("/admin/ventas/turnos/5", admin());
    expect(normal((await screen.findByTestId("efectivo-en-caja")).textContent)).toBe("$ 35.000,00");
    expect(screen.getByText("Efectivo en caja")).toBeInTheDocument();
    expect(normal(screen.getByTestId("efectivo-ventas").textContent)).toBe("$ 30.000,00");
    expect(normal(screen.getByTestId("efectivo-gastos").textContent)).toBe("$ 5.000,00");
    expect(screen.queryByRole("heading", { name: "Al cerrar el turno" })).not.toBeInTheDocument();
    expect(screen.queryByTestId("efectivo-ventas-cierre")).not.toBeInTheDocument();
  });

  it("lo pendiente de cobro va aparte: en los totales y en la foto del cierre", async () => {
    responder("v_turnos", "select", {
      data: turnoDePrueba({
        abierto: false,
        cerrado_en: "2026-11-20T20:00:00Z",
        // La BD ya separa: transferencia cobrada 10.000, pendiente 25.000 (fuera del neto).
        ventas_transferencia: 10000,
        ventas_transferencia_pendiente: 25000,
        ventas_total: 85000,
        neto: 55000,
        total_qr: 20000,
        total_transferencia: 10000,
        total_transferencia_pendiente: 25000,
      }),
    });
    renderRuta("/admin/ventas/turnos/5", admin());
    expect(normal((await screen.findByTestId("total-Transferencia")).textContent)).toBe(
      "$ 10.000,00",
    );
    expect(normal(screen.getByTestId("total-Pendiente de cobro").textContent)).toBe("$ 25.000,00");
    // El neto es el de la BD: no se le vuelve a restar lo pendiente.
    expect(normal(screen.getByTestId("total-Neto").textContent)).toBe("$ 55.000,00");
    expect(screen.getByRole("heading", { name: "Cobros al cerrar el turno" })).toBeInTheDocument();
    expect(normal(screen.getByTestId("cierre-foto-transferencia").textContent)).toBe("$ 10.000,00");
    expect(normal(screen.getByTestId("cierre-foto-transferencia-pendiente").textContent)).toBe(
      "$ 25.000,00",
    );
  });

  it("un turno abierto o un cierre sin foto de transferencias no muestra los cobros al cerrar", async () => {
    responder("v_turnos", "select", { data: turnoDePrueba() });
    renderRuta("/admin/ventas/turnos/5", admin());
    await screen.findByTestId("total-Neto");
    expect(
      screen.queryByRole("heading", { name: "Cobros al cerrar el turno" }),
    ).not.toBeInTheDocument();
  });

  it("control de las transferencias: quién registró, quién cobró, anuladas tachadas y factura A", async () => {
    const base = {
      creado_en: "2026-11-20T13:00:00Z",
      servicio_nombre: "VTV auto",
      precio: 30000,
      cliente: "empresa",
      empresa_id: 3,
      empresa_razon_social: "Transportes Sur SA",
      usuario_id: "c1",
      usuario_nombre: "Carlos Demo",
      anulada: false,
      anulada_en: null,
      factura_a_id: null,
      factura_numero: null,
      factura_depositada: null,
    };
    responder("v_turnos", "select", { data: turnoDePrueba() });
    responderRpc("ventas_transferencia_de_turno", {
      data: [
        {
          ...base,
          id: 1,
          patente: "AA111AA",
          cobrada_en: "2026-11-22T13:00:00Z",
          cobrada_por: "a1",
          cobrada_por_nombre: "Ana Administradora",
          pendiente: false,
          factura_a_id: 2,
          factura_numero: "0003-12",
          factura_depositada: true,
        },
        {
          ...base,
          id: 2,
          patente: "BB222BB",
          cliente: "consumidor_final",
          empresa_id: null,
          empresa_razon_social: null,
          cobrada_en: "2026-11-20T13:00:00Z",
          cobrada_por: "c1",
          cobrada_por_nombre: "Carlos Demo",
          pendiente: false,
        },
        {
          ...base,
          id: 3,
          patente: "CC333CC",
          cobrada_en: null,
          cobrada_por: null,
          cobrada_por_nombre: null,
          pendiente: true,
          anulada: true,
          anulada_en: "2026-11-20T14:00:00Z",
        },
      ],
    });
    renderRuta("/admin/ventas/turnos/5", admin());
    expect(
      await screen.findByRole("heading", { name: "Control de las transferencias" }),
    ).toBeInTheDocument();
    const depositada = await screen.findByTestId("control-transferencia-1");
    expect(depositada).toHaveTextContent("Transportes Sur SA");
    expect(depositada).toHaveTextContent("Pagado");
    expect(depositada).toHaveTextContent("Cobró: Ana Administradora");
    expect(depositada).toHaveTextContent("Carlos Demo");
    expect(depositada).toHaveTextContent("Factura A 0003-12");
    expect(depositada).toHaveTextContent("Depositada");
    const final = screen.getByTestId("control-transferencia-2");
    expect(final).toHaveTextContent("Consumidor final");
    // La cobró quien la registró: no se repite.
    expect(final).not.toHaveTextContent("Cobró:");
    const anulada = screen.getByTestId("control-transferencia-3");
    expect(anulada).toHaveTextContent("Anulada");
    expect(anulada).not.toHaveTextContent("Pendiente");
    expect(within(anulada).getByText("CC333CC")).toHaveClass("line-through");
  });

  it("si el control de las transferencias falla, el resto del detalle sigue", async () => {
    responder("v_turnos", "select", { data: turnoDePrueba() });
    responderRpc("ventas_transferencia_de_turno", {
      error: { code: "42501", message: "Solo el administrador puede ver esto" },
    });
    renderRuta("/admin/ventas/turnos/5", admin());
    expect(await screen.findByText("Solo el administrador puede ver esto")).toBeInTheDocument();
    expect(screen.getByTestId("total-Neto")).toBeInTheDocument();
    expect(await screen.findByTestId("venta-82")).toBeInTheDocument();
  });

  it("un turno inexistente o un id inválido lo dicen", async () => {
    responder("v_turnos", "select", { data: null });
    const { unmount } = renderRuta("/admin/ventas/turnos/999", admin());
    expect(await screen.findByText("El turno no existe.")).toBeInTheDocument();
    unmount();
    renderRuta("/admin/ventas/turnos/abc", admin());
    expect(await screen.findByText("El turno no existe.")).toBeInTheDocument();
  });

  it("muestra el error de carga", async () => {
    responder("v_turnos", "select", { error: { code: "42501", message: "permission denied" } });
    renderRuta("/admin/ventas/turnos/5", admin());
    expect(await screen.findByRole("alert")).toBeInTheDocument();
  });

  it("muestra el estado de facturación de cada venta, sin botones de facturar", async () => {
    responder("v_turnos", "select", { data: turnoDePrueba() });
    responder("ventas", "select", {
      data: [
        ventaDePrueba({ id: 83 }),
        ventaDePrueba({
          id: 82,
          medio_pago: "transferencia",
          precio: 20000,
          factura_tipo: 6,
          factura_pto_vta: 3,
          factura_numero: 41,
        }),
        ventaDePrueba({
          id: 81,
          anulada: true,
          anulada_motivo: "Duplicada",
          factura_tipo: 1,
          factura_pto_vta: 3,
          factura_numero: 7,
        }),
      ],
    });
    renderRuta("/admin/ventas/turnos/5", admin());
    expect(await screen.findByTestId("venta-82")).toHaveTextContent("Factura B 00003-00000041");
    const anulada = screen.getByTestId("venta-81");
    expect(anulada).toHaveTextContent("Factura A 00003-00000007");
    expect(anulada).toHaveTextContent("NC pendiente");
    expect(screen.getByTestId("venta-83")).not.toHaveTextContent("Factura ");
    expect(screen.queryByRole("button", { name: /Facturar|Reintentar/ })).not.toBeInTheDocument();
    expect(screen.queryByRole("link", { name: /Ver Factura/ })).not.toBeInTheDocument();
  });

  it("filtra las ventas del turno por medio de pago y por categoría", async () => {
    responder("v_turnos", "select", { data: turnoDePrueba() });
    responder("ventas", "select", {
      data: [
        ventaDePrueba({ id: 84, categoria_id: 2, categorias_servicio: { nombre: "Motos" } }),
        ventaDePrueba({ id: 83, medio_pago: "transferencia" }),
        ventaDePrueba({ id: 82, medio_pago: "efectivo" }),
      ],
    });
    renderRuta("/admin/ventas/turnos/5", admin());
    await screen.findByTestId("venta-84");
    const ids = () => screen.getAllByTestId(/^venta-\d+$/).map((fila) => fila.dataset.testid);
    // Sin filtros no hay contador.
    expect(screen.queryByTestId("contador-ventas")).not.toBeInTheDocument();

    await userEvent.click(screen.getByRole("combobox", { name: "Medio de pago" }));
    await userEvent.click(await screen.findByRole("option", { name: "Transferencia" }));
    expect(ids()).toEqual(["venta-83"]);
    expect(screen.getByTestId("contador-ventas")).toHaveTextContent(
      "Con estos filtros: 1 venta de 3",
    );

    await userEvent.click(screen.getByRole("combobox", { name: "Categoría" }));
    await userEvent.click(await screen.findByRole("option", { name: "Motos" }));
    expect(screen.getByText("No hay ventas en este turno con esos filtros.")).toBeInTheDocument();
    expect(screen.getByTestId("contador-ventas")).toHaveTextContent(
      "Con estos filtros: 0 ventas de 3",
    );

    await userEvent.click(screen.getByRole("button", { name: "Limpiar filtros" }));
    expect(ids()).toEqual(["venta-84", "venta-83", "venta-82"]);
    expect(screen.queryByTestId("contador-ventas")).not.toBeInTheDocument();
  });

  it("muestra el total de ventas realizadas y anuladas del turno (lo calcula la BD)", async () => {
    responder("v_turnos", "select", { data: turnoDePrueba() });
    renderRuta("/admin/ventas/turnos/5", admin());
    expect(normal((await screen.findByTestId("total-realizadas")).textContent)).toBe(
      "Realizadas$ 20.000,001 venta",
    );
    expect(normal(screen.getByTestId("total-anuladas").textContent)).toBe(
      "Anuladas$ 30.000,001 venta",
    );
    expect(screen.getByRole("button", { name: "Certificados y servicios" })).toBeInTheDocument();
    expect(argumentosRpc("resumen_ventas_de_turno")).toEqual({ p_turno_id: 5 });
  });

  it("muestra el pago mixto con su detalle y el descuento; al anular avisa de la parte en efectivo", async () => {
    responder("v_turnos", "select", { data: turnoDePrueba() });
    responder("ventas", "select", {
      data: [
        ventaDePrueba({
          id: 83,
          precio: 27000,
          precio_lista: 30000,
          monto_descuento: 3000,
          descuento_nombre: "Jubilados",
          medio_pago: null,
          venta_pagos: [
            { medio: "efectivo", monto: 5000 },
            { medio: "transferencia", monto: 22000 },
          ],
        }),
        ventaDePrueba({ id: 82, medio_pago: "transferencia", precio: 20000 }),
      ],
    });
    renderRuta("/admin/ventas/turnos/5", admin());

    const mixta = await screen.findByTestId("venta-83");
    expect(normal(mixta.textContent)).toContain(
      "MixtoEfectivo $ 5.000,00 + Transferencia $ 22.000,00",
    );
    expect(normal(mixta.textContent)).toContain("Jubilados−$ 3.000,00 · lista $ 30.000,00");
    expect(normal(mixta.textContent)).toContain("$ 27.000,00");
    const simple = screen.getByTestId("venta-82");
    expect(normal(simple.textContent)).toContain("Transferencia");
    expect(normal(simple.textContent)).not.toContain("Mixto");
    expect(normal(simple.textContent)).not.toContain("lista");

    await userEvent.click(within(mixta).getByRole("button", { name: "Anular venta N° 83" }));
    const dialogo = screen.getByRole("dialog", { name: "Anular venta N° 83" });
    expect(normal(dialogo.textContent)).toContain(
      "Fue un pago mixto (Efectivo $ 5.000,00 + Transferencia $ 22.000,00): la parte en efectivo ($ 5.000,00) sale de la caja del turno si sigue abierto, o de la caja de cambio.",
    );
  });

  it("muestra los gastos del turno con hora, categoría, nota, quién lo cargó y con qué se pagó", async () => {
    responder("v_turnos", "select", { data: turnoDePrueba() });
    responder("v_movimientos_caja", "select", {
      data: [
        gastoDePrueba(),
        gastoDePrueba({
          id: 8,
          usuario_nombre: "Ana Administradora",
          concepto: "Resmas",
          detalle: "Librería",
          medio: "transferencia",
          monto: -3500,
          nota: "Papel",
          anulada: true,
          motivo_anulacion: "Cargado dos veces",
        }),
      ],
    });
    renderRuta("/admin/ventas/turnos/5", admin());

    const gastos = await screen.findByRole("region", { name: "Gastos" });
    const fila = await within(gastos).findByTestId("gasto-9");
    expect(within(gastos).getByRole("columnheader", { name: "Cargó" })).toBeInTheDocument();
    // 13:45 UTC = 10:45 en Argentina
    expect(normal(fila.textContent)).toContain("10:45");
    expect(fila).toHaveTextContent("Café y bebidas");
    expect(fila).toHaveTextContent("Comida y refrigerio");
    expect(fila).toHaveTextContent("Café para la planta");
    expect(fila).toHaveTextContent("Efectivo");
    expect(fila).toHaveTextContent("Carlos Demo");
    expect(normal(fila.textContent)).toContain("$ 1.500,00");
    const anulado = within(gastos).getByTestId("gasto-8");
    expect(anulado).toHaveTextContent("Anulado");
    expect(anulado).toHaveTextContent("Cargado dos veces");
    // Solo los gastos de este turno
    const consulta = llamadas.findLast((l) => l.tabla === "v_movimientos_caja");
    expect(consulta?.cadena).toEqual(
      expect.arrayContaining([
        { metodo: "eq", argumentos: ["tipo", "gasto"] },
        { metodo: "eq", argumentos: ["turno_id", 5] },
      ]),
    );
    // Las ventas siguen arriba
    expect(screen.getByRole("region", { name: "Ventas" })).toBeInTheDocument();
  });

  it("el filtro Mostrar deja ver solo los gastos o solo las ventas; el medio filtra los gastos", async () => {
    responder("v_turnos", "select", { data: turnoDePrueba() });
    responder("v_movimientos_caja", "select", {
      data: [gastoDePrueba(), gastoDePrueba({ id: 8, medio: "transferencia", monto: -3500 })],
    });
    renderRuta("/admin/ventas/turnos/5", admin());
    await screen.findByTestId("venta-82");
    await screen.findByTestId("gasto-9");
    const gastosVisibles = () =>
      screen.queryAllByTestId(/^gasto-\d+$/).map((fila) => fila.dataset.testid);

    await userEvent.click(screen.getByRole("combobox", { name: "Mostrar" }));
    await userEvent.click(await screen.findByRole("option", { name: "Solo gastos" }));
    expect(screen.queryByTestId("venta-82")).not.toBeInTheDocument();
    expect(screen.queryByRole("region", { name: "Ventas" })).not.toBeInTheDocument();
    expect(gastosVisibles()).toEqual(["gasto-9", "gasto-8"]);
    // Patente y categoría son de las ventas: con solo gastos no se ofrecen
    expect(screen.queryByRole("combobox", { name: "Categoría" })).not.toBeInTheDocument();

    await userEvent.click(screen.getByRole("combobox", { name: "Medio de pago" }));
    await userEvent.click(await screen.findByRole("option", { name: "Transferencia" }));
    expect(gastosVisibles()).toEqual(["gasto-8"]);
    expect(screen.getByTestId("contador-gastos")).toHaveTextContent(
      "Con estos filtros: 1 gasto de 2",
    );

    await userEvent.click(screen.getByRole("combobox", { name: "Mostrar" }));
    await userEvent.click(await screen.findByRole("option", { name: "Solo ventas" }));
    expect(screen.queryByRole("region", { name: "Gastos" })).not.toBeInTheDocument();
    expect(screen.getByTestId("venta-82")).toBeInTheDocument();

    await userEvent.click(screen.getByRole("button", { name: "Limpiar filtros" }));
    expect(screen.getByRole("combobox", { name: "Mostrar" })).toHaveTextContent("Ventas y gastos");
    expect(await screen.findByTestId("gasto-9")).toBeInTheDocument();
    expect(screen.getByTestId("venta-82")).toBeInTheDocument();
  });

  it("un turno sin gastos lo dice", async () => {
    responder("v_turnos", "select", { data: turnoDePrueba() });
    renderRuta("/admin/ventas/turnos/5", admin());
    expect(await screen.findByText("No se cargaron gastos en este turno.")).toBeInTheDocument();
  });
});
