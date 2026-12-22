import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { aDetalleMovimiento } from "@/modulos/fondos/api/consultas";
import { nombreOrigen } from "@/modulos/fondos/lib/fondos";
import { authDePrueba, perfilDePrueba, renderRuta } from "@tests/soporte/render";
import {
  argumentosRpc,
  conFiltro,
  reiniciarSupabaseFalso,
  responder,
  responderRpc,
} from "@tests/soporte/supabase-falso";

vi.mock("sonner", () => ({ toast: { success: vi.fn(), error: vi.fn() } }));
vi.mock("@/compartido/lib/supabase", async () => ({
  supabase: (await import("@tests/soporte/supabase-falso")).supabaseFalso,
}));

const admin = authDePrueba({ perfil: perfilDePrueba({ rol: "admin" }) });
const normal = (texto: string | null | undefined) => (texto ?? "").replace(/\s/g, " ");

const CIERRE_QR = "cierre_qr:0000000000000000005";
const DEPOSITO = "deposito:0000000000000000002";

function fila(cambios: Record<string, unknown>) {
  return {
    cuenta: "transferencia",
    fecha: "2026-12-10T22:00:00+00:00",
    fecha_local: "2026-12-10",
    tipo: null,
    sentido: "ingreso",
    nota: null,
    usuario_nombre: "Ana Administradora",
    venta_id: null,
    gasto_id: null,
    compra_id: null,
    movimiento_id: null,
    turno_id: null,
    caja_nombre: null,
    pago_mixto: false,
    venta_pasada: false,
    factura_a_id: null,
    ...cambios,
  };
}

const VENTA = {
  id: 81,
  creado_en: "2026-12-10T13:00:00+00:00",
  patente: "AB123CD",
  servicio_nombre: "VTV auto",
  categoria_nombre: "Autos",
  certificado_nombre: "Certificado E",
  condicional: false,
  precio: 30000,
  monto: 30000,
  medio: "transferencia",
  anulada: false,
  anulada_en: null,
  caja_nombre: "Caja 1",
  usuario_nombre: "Carlos Demo",
  cliente_transferencia: "empresa",
  empresa_razon_social: "Transportes Sur SA",
  cobrada_en: "2026-12-12T15:00:00+00:00",
  cobrada_en_este_deposito: true,
};

beforeEach(() => {
  reiniciarSupabaseFalso();
  localStorage.clear();
  responderRpc("resumen_fondos", { data: [] });
  responder("caja_efectivo", "select", { data: { saldo: 0 } });
  responder("v_movimientos_fondos", "select", { data: [] });
  responder(
    "v_movimientos_fondos",
    "select",
    {
      data: [
        fila({
          clave: DEPOSITO,
          fecha: "2026-12-12T15:00:00+00:00",
          origen: "deposito",
          descripcion: "Depósito Transportes Sur SA · Factura 0003-12 · 1 venta",
          monto: 30000,
          factura_a_id: 2,
        }),
        fila({
          clave: CIERRE_QR,
          origen: "cierre_turno",
          tipo: "cierre_turno",
          descripcion: "Cierre de caja Caja 1 (turno #5) · QR/Móvil",
          monto: 45000,
          turno_id: 5,
          caja_nombre: "Caja 1",
        }),
      ],
    },
    { cuando: conFiltro("eq", "cuenta", "transferencia") },
  );
});

describe("Fondos › Transferencia: de qué es cada movimiento", () => {
  it("nombra los orígenes nuevos del libro", () => {
    expect(nombreOrigen("cierre_turno", CIERRE_QR)).toBe("Cierre de QR/Móvil");
    expect(nombreOrigen("deposito", DEPOSITO)).toBe("Depósito de factura A");
    expect(nombreOrigen("venta", "venta:0000000000000000001:transferencia")).toBe(
      "Venta por transferencia",
    );
    expect(nombreOrigen("venta", "venta:0000000000000000001:qr")).toBe("Venta por QR/Móvil");
    expect(nombreOrigen("cierre_turno", "efectivo:1")).toBe("Cierre de turno");
    // El QR/Móvil anotado al cerrar que no cuadró (migración 71) y el del efectivo (58).
    expect(nombreOrigen("faltante_cierre", "diferencia_qr:0000000000000000004")).toBe(
      "Faltante de QR/Móvil",
    );
    expect(nombreOrigen("sobrante_cierre", "diferencia_qr:0000000000000000004")).toBe(
      "Sobrante de QR/Móvil",
    );
    expect(nombreOrigen("faltante_cierre", "efectivo:9")).toBe("Faltante de caja");
  });

  it("un depósito abre la empresa, la factura con su archivo y comprobante y las ventas", async () => {
    responderRpc("detalle_movimiento_fondos", {
      data: {
        clave: DEPOSITO,
        cuenta: "transferencia",
        origen: "deposito",
        tipo: null,
        sentido: "ingreso",
        fecha: "2026-12-12T15:00:00+00:00",
        descripcion: "Depósito Transportes Sur SA · Factura 0003-12 · 1 venta",
        nota: null,
        monto: 30000,
        usuario_nombre: "Ana Administradora",
        turno: null,
        factura: {
          id: 2,
          empresa_id: 3,
          empresa_razon_social: "Transportes Sur SA",
          empresa_cuit: "30712345671",
          numero: "0003-12",
          fecha: "2026-12-11",
          nota: null,
          archivo_path: "empresa/3/a.pdf",
          depositada_en: "2026-12-12T15:00:00+00:00",
          depositada_por_nombre: "Ana Administradora",
          comprobante_path: null,
          deposito_nota: "Banco Nación",
        },
        ventas: [VENTA],
      },
    });
    renderRuta("/admin/fondos?pestana=transferencia", admin);
    const deposito = await screen.findByTestId(`movimiento-${DEPOSITO}`);
    expect(normal(deposito.textContent)).toContain("Depósito de factura A");
    // Toda la fila abre el detalle (y también el botón "Ver", para el teclado).
    // (La descripción larga es un botón propio: abre el texto completo.)
    await userEvent.click(within(deposito).getByText("Depósito de factura A"));
    const dialogo = await screen.findByTestId("detalle-movimiento");
    expect(argumentosRpc("detalle_movimiento_fondos")).toEqual({ p_clave: DEPOSITO });
    expect(
      await within(dialogo).findByRole("heading", {
        name: /Factura A 0003-12 · Transportes Sur SA/,
      }),
    ).toBeInTheDocument();
    expect(normal(dialogo.textContent)).toContain("30-71234567-1");
    expect(normal(dialogo.textContent)).toContain("Nota del depósito: Banco Nación");
    expect(within(dialogo).getByRole("button", { name: "Ver la factura" })).toBeInTheDocument();
    expect(within(dialogo).getByText("Sin comprobante")).toBeInTheDocument();
    const venta = within(dialogo).getByTestId("venta-movimiento-81");
    expect(normal(venta.textContent)).toContain("AB123CD");
    expect(normal(venta.textContent)).toContain("VTV auto");
    expect(normal(venta.textContent)).toContain("Certificado E");
    expect(normal(venta.textContent)).toContain("$ 30.000,00");
    expect(within(venta).getByText("Cobrada en este depósito")).toBeInTheDocument();
  });

  it("un cierre de QR (botón Ver) muestra el turno y sus ventas por QR", async () => {
    responderRpc("detalle_movimiento_fondos", {
      data: {
        clave: CIERRE_QR,
        cuenta: "transferencia",
        origen: "cierre_turno",
        tipo: "cierre_turno",
        sentido: "ingreso",
        fecha: "2026-12-10T22:00:00+00:00",
        descripcion: "Cierre de caja Caja 1 (turno #5) · QR/Móvil",
        nota: null,
        monto: 45000,
        usuario_nombre: "Ana Administradora",
        turno: {
          id: 5,
          caja_id: 1,
          caja_nombre: "Caja 1",
          abierto_en: "2026-12-10T11:00:00+00:00",
          cerrado_en: "2026-12-10T22:00:00+00:00",
          total_qr: 45000,
        },
        factura: null,
        ventas: [
          {
            ...VENTA,
            id: 90,
            medio: "qr",
            cliente_transferencia: null,
            empresa_razon_social: null,
            monto: 30000,
            cobrada_en_este_deposito: false,
          },
          {
            ...VENTA,
            id: 91,
            medio: "mixto",
            cliente_transferencia: null,
            empresa_razon_social: null,
            precio: 20000,
            monto: 15000,
            cobrada_en_este_deposito: false,
          },
        ],
      },
    });
    renderRuta("/admin/fondos?pestana=transferencia", admin);
    const cierre = await screen.findByTestId(`movimiento-${CIERRE_QR}`);
    expect(normal(cierre.textContent)).toContain("Cierre de QR/Móvil");
    await userEvent.click(within(cierre).getByRole("button", { name: /^Ver de qué es/ }));
    const dialogo = await screen.findByTestId("detalle-movimiento");
    expect(
      await within(dialogo).findByRole("heading", { name: "Turno de Caja 1" }),
    ).toBeInTheDocument();
    // En un cierre de QR se ve lo que cada venta aportó en QR (la mixta, solo su parte).
    expect(normal(within(dialogo).getByTestId("venta-movimiento-91").textContent)).toContain(
      "$ 15.000,00",
    );
    expect(within(dialogo).getByRole("heading", { name: "Ventas (2)" })).toBeInTheDocument();
    await userEvent.keyboard("{Escape}");
    await waitFor(() => {
      expect(screen.queryByTestId("detalle-movimiento")).toBeNull();
    });
  });

  it("si el detalle no tiene la forma esperada, avisa en vez de mostrar datos a medias", () => {
    expect(() => aDetalleMovimiento({ clave: "x" })).toThrow(
      "No se pudo leer el detalle del movimiento (dato inesperado: detalle.cuenta). Recargá la página.",
    );
  });

  it("controla también el turno, la factura y cada venta que se muestran", () => {
    const base = {
      clave: CIERRE_QR,
      cuenta: "transferencia",
      origen: "cierre_turno",
      tipo: "cierre_turno",
      sentido: "ingreso",
      fecha: "2026-12-10T22:00:00+00:00",
      descripcion: null,
      nota: null,
      monto: 45000,
      usuario_nombre: null,
      turno: {
        id: 5,
        caja_id: 1,
        caja_nombre: "Caja 1",
        abierto_en: "2026-12-10T12:00:00+00:00",
        cerrado_en: "2026-12-10T22:00:00+00:00",
        total_qr: 45000,
      },
      factura: null,
      ventas: [VENTA],
    };
    // Bien formado: arma el objeto campo por campo.
    const detalle = aDetalleMovimiento(base);
    expect(detalle.turno?.caja_nombre).toBe("Caja 1");
    expect(detalle.ventas[0]?.cobrada_en_este_deposito).toBe(true);
    expect(detalle.factura).toBeNull();

    const error = (json: Record<string, unknown>) => () =>
      aDetalleMovimiento(json as Parameters<typeof aDetalleMovimiento>[0]);
    expect(error({ ...base, turno: { ...base.turno, caja_nombre: 7 } })).toThrow(
      "dato inesperado: turno.caja_nombre",
    );
    expect(error({ ...base, turno: "5" })).toThrow("dato inesperado: turno)");
    expect(error({ ...base, factura: { id: 2 } })).toThrow("dato inesperado: factura.empresa_id");
    expect(error({ ...base, ventas: [VENTA, { ...VENTA, precio: "30000" }] })).toThrow(
      "dato inesperado: ventas[1].precio",
    );
    expect(error({ ...base, ventas: [{ ...VENTA, anulada: null }] })).toThrow(
      "dato inesperado: ventas[0].anulada",
    );
    expect(error({ ...base, monto: null })).toThrow("dato inesperado: detalle.monto");
  });

  it("efectivo no abre detalle (solo Transferencia)", async () => {
    responder(
      "v_movimientos_fondos",
      "select",
      {
        data: [
          fila({
            cuenta: "efectivo",
            clave: "efectivo:0000000000000000001",
            origen: "manual",
            descripcion: "Fondo inicial",
            monto: 1000,
            movimiento_id: 1,
          }),
        ],
      },
      { cuando: conFiltro("eq", "cuenta", "efectivo") },
    );
    responder("v_movimientos_efectivo", "select", { data: [{ id: 1, saldo_resultante: 1000 }] });
    renderRuta("/admin/fondos?pestana=efectivo", admin);
    const fondo = await screen.findByTestId("movimiento-efectivo:0000000000000000001");
    expect(within(fondo).queryByRole("button", { name: /^Ver de qué es/ })).toBeNull();
  });
});
