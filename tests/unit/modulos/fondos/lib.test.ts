import { beforeEach, describe, expect, it, vi } from "vitest";
import {
  descripcionMovimiento,
  esReverso,
  fondoDeParametro,
  horaArgentina,
  nombreDelDia,
  fraseCuenta,
  nombreMovimiento,
  nombreOrigen,
  parametroDeFondo,
  tituloTraspaso,
} from "@/modulos/fondos/lib/fondos";
import {
  CLAVE_PESTANA,
  guardarPestana,
  leerPestanaGuardada,
  pestanaInicial,
} from "@/modulos/fondos/lib/pestanas";
import { validarMovimiento } from "@/modulos/fondos/lib/validaciones";

beforeEach(() => {
  localStorage.clear();
  vi.restoreAllMocks();
});

describe("nombres del libro de Fondos", () => {
  it("origen legible; uno desconocido se muestra tal cual", () => {
    expect(nombreOrigen("venta")).toBe("Venta");
    expect(nombreOrigen("venta_anulada")).toBe("Venta anulada");
    expect(nombreOrigen("compra")).toBe("Compra");
    expect(nombreOrigen("manual")).toBe("Manual");
    expect(nombreOrigen("cierre_turno")).toBe("Cierre de turno");
    expect(nombreOrigen("faltante_cierre")).toBe("Faltante de caja");
    expect(nombreOrigen("sobrante_cierre")).toBe("Sobrante de caja");
    expect(nombreOrigen("otro")).toBe("otro");
  });

  it("marca como reverso solo las anulaciones", () => {
    expect(esReverso("venta_anulada")).toBe(true);
    expect(esReverso("gasto_anulado")).toBe(true);
    expect(esReverso("compra_anulada")).toBe(true);
    expect(esReverso("venta")).toBe(false);
    expect(esReverso("manual")).toBe(false);
  });

  it("movimientos manuales: fondo inicial en efectivo, saldo inicial en las otras cuentas", () => {
    expect(nombreMovimiento("efectivo", "fondo_inicial")).toBe("Fondo inicial");
    expect(nombreMovimiento("transferencia", "fondo_inicial")).toBe("Saldo inicial");
    expect(nombreMovimiento("transferencia", "retiro")).toBe("Retiro");
    expect(descripcionMovimiento("transferencia", "retiro")).toContain(
      "no puede quedar en negativo",
    );
    expect(descripcionMovimiento("efectivo", "ingreso")).toContain("la caja de cambio");
  });
});

describe("pestaña de Fondos", () => {
  it("la de la URL gana; si no, la guardada; si no, Efectivo", () => {
    expect(pestanaInicial(null)).toBe("efectivo");
    guardarPestana("mixto");
    expect(localStorage.getItem(CLAVE_PESTANA)).toBe("mixto");
    expect(pestanaInicial(null)).toBe("mixto");
    expect(pestanaInicial("transferencia")).toBe("transferencia");
    // Crédito/Débito ya no existe (migración 54): una URL o pestaña guardada vieja no rompe.
    expect(pestanaInicial("tarjeta")).toBe("mixto");
    expect(pestanaInicial("cualquiera")).toBe("mixto");
  });

  it("ignora un valor guardado inválido", () => {
    localStorage.setItem(CLAVE_PESTANA, "caja");
    expect(leerPestanaGuardada()).toBeNull();
  });

  it("sin localStorage disponible no se rompe", () => {
    vi.spyOn(Storage.prototype, "getItem").mockImplementation(() => {
      throw new Error("bloqueado");
    });
    vi.spyOn(Storage.prototype, "setItem").mockImplementation(() => {
      throw new Error("bloqueado");
    });
    expect(() => {
      guardarPestana("transferencia");
    }).not.toThrow();
    expect(leerPestanaGuardada()).toBeNull();
    expect(pestanaInicial(null)).toBe("efectivo");
  });
});

describe("validarMovimiento", () => {
  it("exige monto válido y nota", () => {
    expect(validarMovimiento({ monto: "", nota: "" }).errores).toEqual({
      monto: "Ingresá un monto.",
      nota: "Escribí una nota.",
    });
    expect(validarMovimiento({ monto: "1.500,25", nota: " Cambio " })).toEqual({
      datos: { monto: 1500.25, nota: "Cambio" },
    });
  });

  it("rechaza una nota de más de 500 caracteres", () => {
    expect(validarMovimiento({ monto: "10", nota: "a".repeat(501) }).errores?.nota).toBeTruthy();
  });
});

describe("fondos por socio (migración 74)", () => {
  it("lee y escribe el fondo de la URL: sin parámetro o inválido = el general", () => {
    expect(fondoDeParametro(null)).toBeNull();
    expect(fondoDeParametro("general")).toBeNull();
    expect(fondoDeParametro("abc")).toBeNull();
    expect(fondoDeParametro("0")).toBeNull();
    expect(fondoDeParametro("7")).toBe(7);
    expect(parametroDeFondo(null)).toBe("general");
    expect(parametroDeFondo(7)).toBe("7");
  });

  it("nombra la cuenta del general o del socio", () => {
    expect(fraseCuenta("efectivo")).toBe("la caja de cambio");
    expect(fraseCuenta("efectivo", "Ana")).toBe("el efectivo de Ana");
    expect(fraseCuenta("transferencia", "Ana")).toBe("las transferencias de Ana");
    expect(descripcionMovimiento("transferencia", "retiro", "Ana")).toBe(
      "Dinero que se saca de las transferencias de Ana (no puede quedar en negativo).",
    );
  });

  it("títulos de los traspasos desde el general o desde un socio", () => {
    expect(tituloTraspaso(null, "enviar")).toBe("Pasar a un socio");
    expect(tituloTraspaso(null, "recibir")).toBe("Recibir de un socio");
    expect(tituloTraspaso(7, "enviar")).toBe("Pasar al fondo general");
    expect(tituloTraspaso(7, "recibir")).toBe("Recibir del fondo general");
    expect(nombreOrigen("traspaso", "manual:1")).toBe("Traspaso");
  });
});

describe("nombreDelDia y horaArgentina (turnos por socio)", () => {
  it("el nombre del día de una fecha de negocio, sin husos horarios", () => {
    expect(nombreDelDia("2026-12-20")).toBe("Domingo");
    expect(nombreDelDia("2026-12-21")).toBe("Lunes");
    expect(nombreDelDia("2026-12-26")).toBe("Sábado");
  });

  it("la hora en Argentina (UTC−3), en 24 horas", () => {
    expect(horaArgentina("2026-12-20T11:00:00Z")).toBe("08:00");
    expect(horaArgentina("2026-12-21T02:30:00Z")).toBe("23:30");
  });
});
