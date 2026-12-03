import { describe, expect, it } from "vitest";
import { revisarConteo } from "@/modulos/caja/lib/conteo-cierre";

describe("revisarConteo (vista previa del conteo al cerrar)", () => {
  it("vacío: pide el conteo", () => {
    expect(revisarConteo("  ", 35000)).toEqual({
      contado: null,
      diferencia: null,
      error: "Contá el efectivo de la caja e ingresá cuánto hay.",
    });
  });

  it("calcula contado − esperado en formato argentino, sin errores de punto flotante", () => {
    expect(revisarConteo("35.000", 35000)).toEqual({ contado: 35000, diferencia: 0, error: null });
    expect(revisarConteo("34.500", 35000).diferencia).toBe(-500);
    expect(revisarConteo("35.000,30", 35000.1).diferencia).toBe(0.2);
    expect(revisarConteo("0", 100).diferencia).toBe(-100);
  });

  it("mal escrito: sin diferencia y con el motivo", () => {
    expect(revisarConteo("12,345", 100)).toEqual({
      contado: null,
      diferencia: null,
      error: "El efectivo contado no puede tener más de 2 decimales.",
    });
  });

  it("sin lo esperado todavía (cargando): valida lo contado pero no calcula la diferencia", () => {
    expect(revisarConteo("100", null)).toEqual({ contado: 100, diferencia: null, error: null });
  });
});
