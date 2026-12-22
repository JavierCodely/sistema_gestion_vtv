import { describe, expect, it } from "vitest";
import {
  validarDatosFactura,
  validarEmpresa,
  validarNotaOpcional,
  type FormularioEmpresa,
} from "@/modulos/empresas/lib/validaciones";

const empresa = (cambios: Partial<FormularioEmpresa> = {}): FormularioEmpresa => ({
  razonSocial: "  Transportes   Sur SA ",
  cuit: "30-71234567-1",
  telefono: "",
  email: "",
  nota: "",
  activa: true,
  ...cambios,
});

describe("validarEmpresa", () => {
  it("normaliza la razón social, deja el CUIT en dígitos y los opcionales vacíos en null", () => {
    expect(validarEmpresa(empresa()).datos).toEqual({
      razon_social: "Transportes Sur SA",
      cuit: "30712345671",
      telefono: null,
      email: null,
      nota: null,
      activa: true,
    });
  });

  it("exige razón social y un CUIT válido; controla el email", () => {
    expect(validarEmpresa(empresa({ razonSocial: " ", cuit: "" })).errores).toEqual({
      razonSocial: "Ingresá la razón social.",
      cuit: "Ingresá el CUIT.",
    });
    expect(validarEmpresa(empresa({ cuit: "30712345678" })).errores?.cuit).toBe(
      "El CUIT no es válido: revisá los 11 números.",
    );
    expect(validarEmpresa(empresa({ email: "sin-arroba" })).errores?.email).toBe(
      "El email no es válido.",
    );
  });
});

describe("validarDatosFactura", () => {
  it("fecha entre 2000 y hoy; número y nota opcionales", () => {
    expect(
      validarDatosFactura({ fecha: "2026-12-10", numero: " 0003-12 ", nota: "" }, "2026-12-15")
        .datos,
    ).toEqual({
      fecha: "2026-12-10",
      numero: "0003-12",
      nota: null,
    });
    expect(
      validarDatosFactura({ fecha: "", numero: "", nota: "" }, "2026-12-15").errores?.fecha,
    ).toBe("Ingresá la fecha de la factura.");
    expect(
      validarDatosFactura({ fecha: "2026-12-16", numero: "", nota: "" }, "2026-12-15").errores
        ?.fecha,
    ).toBe("La fecha de la factura tiene que estar entre el 01/01/2000 y hoy.");
    expect(validarNotaOpcional("x".repeat(501))).toBe(
      "La nota no puede superar los 500 caracteres.",
    );
  });
});
