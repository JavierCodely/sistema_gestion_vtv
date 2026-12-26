import { screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { DialogoAnularVenta } from "@/modulos/caja/componentes/DialogoAnularVenta";
import { renderConQuery } from "@tests/soporte/render";
import { toast } from "sonner";
import {
  argumentosRpc,
  responder,
  reiniciarSupabaseFalso,
  responderRpc,
} from "@tests/soporte/supabase-falso";
import { ventaDePrueba } from "../ventas/datos";

vi.mock("@/compartido/lib/supabase", async () => ({
  supabase: (await import("@tests/soporte/supabase-falso")).supabaseFalso,
}));
vi.mock("sonner", () => ({ toast: { success: vi.fn(), info: vi.fn() } }));

const venta = ventaDePrueba;

beforeEach(() => {
  reiniciarSupabaseFalso();
  vi.mocked(toast.success).mockClear();
  vi.mocked(toast.info).mockClear();
  // Estado actual de la factura (se relee al abrir): por defecto, sin factura.
  responderFactura({});
  responderRpc("facturacion_en_homologacion", { data: false });
});

/** Lo que devuelve la relectura de la factura de la venta 81. */
function responderFactura(cambios: Record<string, unknown>) {
  responder("ventas", "select", {
    data: {
      id: 81,
      anulada: false,
      factura_tipo: null,
      factura_pto_vta: null,
      factura_numero: null,
      nc_cae: null,
      ...cambios,
    },
  });
}

const botonAnular = () => screen.getByRole("button", { name: "Anular venta" });

describe("DialogoAnularVenta", () => {
  it("avisa de dónde sale el efectivo solo si fue en efectivo", () => {
    const { unmount } = renderConQuery(<DialogoAnularVenta venta={venta()} onCerrar={vi.fn()} />);
    expect(
      screen.getByText(
        /el monto sale de la caja del turno si sigue abierto o, si ya cerró, del efectivo del socio del turno/,
      ),
    ).toBeInTheDocument();
    unmount();
    renderConQuery(
      <DialogoAnularVenta venta={venta({ medio_pago: "transferencia" })} onCerrar={vi.fn()} />,
    );
    expect(screen.queryByText(/el monto sale de la caja/)).not.toBeInTheDocument();
  });

  it("exige el motivo y anula con la RPC", async () => {
    responderRpc("anular_venta", { data: { id: 81, anulada: true } });
    const onCerrar = vi.fn();
    renderConQuery(<DialogoAnularVenta venta={venta()} onCerrar={onCerrar} />);
    await waitFor(() => {
      expect(botonAnular()).toBeEnabled();
    });
    await userEvent.click(botonAnular());
    expect(screen.getByText("Escribí el motivo.")).toBeInTheDocument();
    expect(argumentosRpc("anular_venta")).toBeUndefined();

    await userEvent.type(screen.getByLabelText("Motivo"), " Servicio equivocado ");
    await userEvent.click(screen.getByRole("button", { name: "Anular venta" }));
    await waitFor(() => {
      expect(onCerrar).toHaveBeenCalled();
    });
    expect(argumentosRpc("anular_venta")).toEqual({
      p_venta_id: 81,
      p_motivo: "Servicio equivocado",
    });
  });

  it("muestra el rechazo de la BD (ej. no alcanza el efectivo)", async () => {
    responderRpc("anular_venta", {
      error: { code: "P0001", message: "No hay suficiente efectivo en la caja de cambio" },
    });
    renderConQuery(<DialogoAnularVenta venta={venta()} onCerrar={vi.fn()} />);
    await userEvent.type(screen.getByLabelText("Motivo"), "Error");
    await userEvent.click(screen.getByRole("button", { name: "Anular venta" }));
    expect(await screen.findByRole("alert")).toHaveTextContent(
      "No hay suficiente efectivo en la caja de cambio",
    );
  });

  it("al cajero: una venta ya cobrada con el depósito de una factura A la anula el admin (42501)", async () => {
    responderRpc("anular_venta", {
      error: {
        code: "42501",
        message:
          "Esta venta ya se cobró con el depósito de una factura A: la anula el administrador",
      },
    });
    renderConQuery(
      <DialogoAnularVenta
        venta={venta({ medio_pago: "transferencia", cliente_transferencia: "empresa" })}
        onCerrar={vi.fn()}
      />,
    );
    await userEvent.type(screen.getByLabelText("Motivo"), "Error");
    await waitFor(() => {
      expect(botonAnular()).toBeEnabled();
    });
    await userEvent.click(botonAnular());
    // Se muestra tal cual (no el "No tenés permiso" genérico de un 42501 de Postgres).
    expect(await screen.findByRole("alert")).toHaveTextContent(
      "Esta venta ya se cobró con el depósito de una factura A: la anula el administrador",
    );
    expect(screen.queryByText(/No tenés permiso/)).toBeNull();
  });

  it("facturada: avisa que la nota de crédito queda pendiente para la app de facturación", async () => {
    responderRpc("anular_venta", { data: { id: 81, anulada: true } });
    responderFactura({ factura_tipo: 6, factura_pto_vta: 3, factura_numero: 41 });
    const onCerrar = vi.fn();
    renderConQuery(
      <DialogoAnularVenta
        venta={venta({ factura_tipo: 6, factura_pto_vta: 3, factura_numero: 41 })}
        onCerrar={onCerrar}
      />,
    );
    expect(
      await screen.findByText(
        /Está facturada \(Factura B 00003-00000041\): la nota de crédito queda pendiente y se emite desde la app de facturación/,
      ),
    ).toBeInTheDocument();
    await userEvent.type(screen.getByLabelText("Motivo"), "Cobro duplicado");
    await userEvent.click(screen.getByRole("button", { name: "Anular venta" }));
    await waitFor(() => {
      expect(onCerrar).toHaveBeenCalled();
    });
    expect(toast.success).toHaveBeenCalledWith("Venta N° 81 anulada");
    expect(toast.info).toHaveBeenCalledWith(
      "La nota de crédito de la Factura B 00003-00000041 quedó pendiente: se emite desde la app de facturación.",
    );
  });

  it("sin factura no menciona la nota de crédito", async () => {
    responderRpc("anular_venta", { data: { id: 81, anulada: true } });
    const onCerrar = vi.fn();
    renderConQuery(<DialogoAnularVenta venta={venta()} onCerrar={onCerrar} />);
    await waitFor(() => {
      expect(botonAnular()).toBeEnabled();
    });
    expect(screen.queryByText(/nota de crédito/)).not.toBeInTheDocument();
    await userEvent.type(screen.getByLabelText("Motivo"), "Cobro duplicado");
    await userEvent.click(screen.getByRole("button", { name: "Anular venta" }));
    await waitFor(() => {
      expect(onCerrar).toHaveBeenCalled();
    });
    expect(toast.info).not.toHaveBeenCalled();
  });

  it("relee la factura al abrir: avisa aunque la lista todavía no la mostraba", async () => {
    responderRpc("anular_venta", { data: { id: 81, anulada: true } });
    responderFactura({ factura_tipo: 1, factura_pto_vta: 3, factura_numero: 7 });
    const onCerrar = vi.fn();
    // La lista era vieja: la venta llegó sin factura.
    renderConQuery(<DialogoAnularVenta venta={venta()} onCerrar={onCerrar} />);
    expect(
      await screen.findByText(/Está facturada \(Factura A 00003-00000007\)/),
    ).toBeInTheDocument();
    await userEvent.type(screen.getByLabelText("Motivo"), "Error");
    await userEvent.click(botonAnular());
    await waitFor(() => {
      expect(onCerrar).toHaveBeenCalled();
    });
    expect(toast.info).toHaveBeenCalledWith(
      "La nota de crédito de la Factura A 00003-00000007 quedó pendiente: se emite desde la app de facturación.",
    );
  });

  it("no deja anular mientras revisa la factura ni si no pudo revisarla (con Reintentar)", async () => {
    responder("ventas", "select", { error: { message: "Sin conexión con el servidor" } });
    renderConQuery(<DialogoAnularVenta venta={venta()} onCerrar={vi.fn()} />);
    expect(botonAnular()).toBeDisabled();
    expect(screen.getByText("Revisando si la venta está facturada…")).toBeInTheDocument();
    expect(
      await screen.findByText(/No se pudo revisar si la venta está facturada/),
    ).toBeInTheDocument();
    expect(botonAnular()).toBeDisabled();
    await userEvent.type(screen.getByLabelText("Motivo"), "Error");
    await userEvent.click(botonAnular());
    expect(argumentosRpc("anular_venta")).toBeUndefined();

    responderFactura({});
    await userEvent.click(screen.getByRole("button", { name: "Reintentar" }));
    await waitFor(() => {
      expect(botonAnular()).toBeEnabled();
    });
    expect(screen.queryByText(/No se pudo revisar/)).not.toBeInTheDocument();
  });

  it("si la venta ya no se puede leer, usa lo de la lista (la BD decide al anular)", async () => {
    responder("ventas", "select", { data: null });
    renderConQuery(
      <DialogoAnularVenta
        venta={venta({ factura_tipo: 6, factura_pto_vta: 3, factura_numero: 41 })}
        onCerrar={vi.fn()}
      />,
    );
    expect(
      await screen.findByText(/Está facturada \(Factura B 00003-00000041\)/),
    ).toBeInTheDocument();
    expect(botonAnular()).toBeEnabled();
  });

  it("en homologación avisa que la factura es de prueba", async () => {
    responderFactura({ factura_tipo: 6, factura_pto_vta: 3, factura_numero: 41 });
    responderRpc("facturacion_en_homologacion", { data: true });
    renderConQuery(<DialogoAnularVenta venta={venta()} onCerrar={vi.fn()} />);
    expect(
      await screen.findByText(
        /Está facturada \(Factura B 00003-00000041 \(de prueba, homologación\)\)/,
      ),
    ).toBeInTheDocument();
  });
});
