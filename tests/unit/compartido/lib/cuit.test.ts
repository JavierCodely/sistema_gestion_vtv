import { describe, expect, it } from "vitest";
import { cuitValido, digitosCuit, formatearCuit } from "@/compartido/lib/cuit";

describe("cuit", () => {
  it("valida igual que cuit_valido() de la BD (11 dígitos y verificador)", () => {
    expect(cuitValido("30712345671")).toBe(true);
    expect(cuitValido("30-71234567-1")).toBe(true);
    expect(cuitValido("20123456786")).toBe(true);
    expect(cuitValido("30712345678")).toBe(false);
    expect(cuitValido("3071234567")).toBe(false);
    expect(cuitValido("")).toBe(false);
  });

  it("deja solo los dígitos y formatea con guiones", () => {
    expect(digitosCuit("30-71234567 1")).toBe("30712345671");
    expect(formatearCuit("30712345671")).toBe("30-71234567-1");
    expect(formatearCuit("123")).toBe("123");
  });
});
