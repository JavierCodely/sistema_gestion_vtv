import { describe, expect, it } from "vitest";
import { estadoFactura, numeroComprobante, textoFactura } from "@/modulos/caja/lib/factura";

const sinFactura = {
  anulada: false,
  factura_tipo: null,
  factura_pto_vta: null,
  factura_numero: null,
  nc_cae: null,
};

describe("numeroComprobante", () => {
  it("rellena el punto de venta a 5 dígitos y el número a 8", () => {
    expect(numeroComprobante(3, 12)).toBe("00003-00000012");
    expect(numeroComprobante(99998, 99999999)).toBe("99998-99999999");
  });
});

describe("estadoFactura", () => {
  it("sin factura devuelve null", () => {
    expect(estadoFactura(sinFactura)).toBeNull();
    expect(estadoFactura({ ...sinFactura, anulada: true })).toBeNull();
  });

  it("A (1) y B (6), sin nota de crédito si no está anulada", () => {
    expect(
      estadoFactura({ ...sinFactura, factura_tipo: 1, factura_pto_vta: 3, factura_numero: 12 }),
    ).toEqual({ numero: "Factura A 00003-00000012", notaCredito: null, homologacion: false });
    expect(
      estadoFactura({ ...sinFactura, factura_tipo: 6, factura_pto_vta: 3, factura_numero: 12 }),
    ).toEqual({ numero: "Factura B 00003-00000012", notaCredito: null, homologacion: false });
  });

  it("anulada: NC pendiente sin nc_cae, emitida con nc_cae", () => {
    const facturada = { ...sinFactura, factura_tipo: 6, factura_pto_vta: 3, factura_numero: 12 };
    expect(estadoFactura({ ...facturada, anulada: true })?.notaCredito).toBe("pendiente");
    expect(
      estadoFactura({ ...facturada, anulada: true, nc_cae: "76123456789013" })?.notaCredito,
    ).toBe("emitida");
  });

  it("en homologación marca la factura como de prueba, solo si tiene factura", () => {
    const facturada = { ...sinFactura, factura_tipo: 6, factura_pto_vta: 3, factura_numero: 12 };
    const prueba = estadoFactura(facturada, true);
    expect(prueba?.homologacion).toBe(true);
    expect(prueba && textoFactura(prueba)).toBe(
      "Factura B 00003-00000012 (de prueba, homologación)",
    );
    const real = estadoFactura(facturada, false);
    expect(real && textoFactura(real)).toBe("Factura B 00003-00000012");
    expect(estadoFactura(sinFactura, true)).toBeNull();
  });
});
