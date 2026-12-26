import { describe, expect, it } from "vitest";
import { nombreFacturaA } from "@/compartido/lib/factura-a";

describe("nombreFacturaA", () => {
  it("la cargada a mano: «Factura A» + su número, o el id si no tiene", () => {
    expect(nombreFacturaA("0003-12", 2)).toBe("Factura A 0003-12");
    expect(nombreFacturaA(null, 7)).toBe("Factura A #7");
  });

  it("la emitida en ARCA ya trae la clase (migración 73)", () => {
    expect(nombreFacturaA("A 00003-00000012", 2)).toBe("Factura A 00003-00000012");
    expect(nombreFacturaA("B 00003-00000004", 2)).toBe("Factura B 00003-00000004");
  });
});
