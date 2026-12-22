import { describe, expect, it } from "vitest";
import {
  detalleTransferencia,
  textoMedioTransferencia,
  textoPago,
} from "@/modulos/caja/lib/transferencia";

const EMPRESA = { id: 3, razon_social: "Transportes Sur SA", cuit: "30712345671" };

describe("transferencia bancaria", () => {
  it("texto del medio en la confirmación", () => {
    expect(
      textoMedioTransferencia({ cliente: { cliente: "consumidor_final" }, empresa: null }),
    ).toBe("Transferencia · Consumidor final");
    expect(
      textoMedioTransferencia({
        cliente: { cliente: "empresa", empresaId: 3, pagada: false },
        empresa: EMPRESA,
      }),
    ).toBe("Transferencia · Transportes Sur SA (CUIT 30-71234567-1) · Pendiente de cobro");
    expect(textoPago(true)).toBe("Pagado (ya depositó)");
  });

  it("detalle en las listas: cliente, empresa y si está pendiente (sin cobrar)", () => {
    const base = {
      medio_pago: "transferencia" as const,
      cliente_transferencia: "empresa" as const,
      cobrada_en: null,
      empresa_id: 3,
      anulada: false,
    };
    // La razón social la busca `NombreEmpresa` con el id (nombre_empresa, migración 66).
    expect(detalleTransferencia(base)).toEqual({
      cliente: "Empresa",
      empresaId: 3,
      pendiente: true,
    });
    expect(
      detalleTransferencia({
        ...base,
        cliente_transferencia: "consumidor_final",
        cobrada_en: "2026-12-15T12:00:00Z",
        empresa_id: null,
      }),
    ).toEqual({ cliente: "Consumidor final", empresaId: null, pendiente: false });
    expect(detalleTransferencia({ ...base, medio_pago: "qr" })).toBeNull();
    // Una anulada nunca queda "pendiente": ya no se cobra.
    expect(detalleTransferencia({ ...base, anulada: true })).toEqual({
      cliente: "Empresa",
      empresaId: 3,
      pendiente: false,
    });
  });
});
