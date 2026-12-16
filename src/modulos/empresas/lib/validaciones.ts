import { cuitValido, digitosCuit } from "@/compartido/lib/cuit";
import { hoyEnArgentina } from "@/compartido/lib/formato";
import { LARGO_MAXIMO_NOTA, type Errores } from "@/compartido/lib/validaciones";

/** Mismos topes que los CHECK de `empresas` y `facturas_a` (migración 64). */
export const LARGO_MAXIMO_RAZON_SOCIAL = 200;
export const LARGO_MAXIMO_TELEFONO = 50;
export const LARGO_MAXIMO_EMAIL_EMPRESA = 200;
export const LARGO_MAXIMO_NUMERO_FACTURA = 50;

/** Fecha mínima de una factura A (`_fecha_factura_a`). */
export const FECHA_MINIMA_FACTURA = "2000-01-01";

export interface FormularioEmpresa {
  razonSocial: string;
  cuit: string;
  telefono: string;
  email: string;
  nota: string;
  activa: boolean;
}

/** Columnas que el admin escribe (los opcionales vacíos van como NULL, igual que el trigger). */
export interface DatosEmpresa {
  razon_social: string;
  cuit: string;
  telefono: string | null;
  email: string | null;
  nota: string | null;
  activa: boolean;
}

export type ErroresEmpresa = Errores<"razonSocial" | "cuit" | "telefono" | "email" | "nota">;

const EMAIL = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;

const opcional = (texto: string) => (texto.trim() === "" ? null : texto.trim());

/** Las reglas de los CHECK de `empresas`: razón social, CUIT válido (como `cuit_valido`) y topes. */
export function validarEmpresa(
  formulario: FormularioEmpresa,
): { errores: ErroresEmpresa; datos?: undefined } | { errores?: undefined; datos: DatosEmpresa } {
  const errores: ErroresEmpresa = {};
  const razonSocial = formulario.razonSocial.trim().replace(/\s+/g, " ");
  if (razonSocial === "") errores.razonSocial = "Ingresá la razón social.";
  else if (razonSocial.length > LARGO_MAXIMO_RAZON_SOCIAL) {
    errores.razonSocial = `La razón social no puede superar los ${String(LARGO_MAXIMO_RAZON_SOCIAL)} caracteres.`;
  }
  if (formulario.cuit.trim() === "") errores.cuit = "Ingresá el CUIT.";
  else if (!cuitValido(formulario.cuit)) {
    errores.cuit = "El CUIT no es válido: revisá los 11 números.";
  }
  const telefono = opcional(formulario.telefono);
  if (telefono !== null && telefono.length > LARGO_MAXIMO_TELEFONO) {
    errores.telefono = `El teléfono no puede superar los ${String(LARGO_MAXIMO_TELEFONO)} caracteres.`;
  }
  const email = opcional(formulario.email);
  if (email !== null && (email.length > LARGO_MAXIMO_EMAIL_EMPRESA || !EMAIL.test(email))) {
    errores.email = "El email no es válido.";
  }
  const nota = opcional(formulario.nota);
  if (nota !== null && nota.length > LARGO_MAXIMO_NOTA) {
    errores.nota = `La nota no puede superar los ${String(LARGO_MAXIMO_NOTA)} caracteres.`;
  }
  if (Object.keys(errores).length > 0) return { errores };
  return {
    datos: {
      razon_social: razonSocial,
      cuit: digitosCuit(formulario.cuit),
      telefono,
      email,
      nota,
      activa: formulario.activa,
    },
  };
}

export interface FormularioDatosFactura {
  fecha: string;
  numero: string;
  nota: string;
}

export interface DatosFactura {
  fecha: string;
  numero: string | null;
  nota: string | null;
}

export type ErroresFactura = Errores<"fecha" | "numero" | "nota" | "ventas">;

/** Fecha (entre el 01/01/2000 y hoy), número y nota opcionales, como `crear_factura_a`. */
export function validarDatosFactura(
  formulario: FormularioDatosFactura,
  hoy: string = hoyEnArgentina(),
): { errores: ErroresFactura; datos?: undefined } | { errores?: undefined; datos: DatosFactura } {
  const errores: ErroresFactura = {};
  if (formulario.fecha === "") errores.fecha = "Ingresá la fecha de la factura.";
  else if (formulario.fecha < FECHA_MINIMA_FACTURA || formulario.fecha > hoy) {
    errores.fecha = "La fecha de la factura tiene que estar entre el 01/01/2000 y hoy.";
  }
  const numero = opcional(formulario.numero);
  if (numero !== null && numero.length > LARGO_MAXIMO_NUMERO_FACTURA) {
    errores.numero = `El número no puede superar los ${String(LARGO_MAXIMO_NUMERO_FACTURA)} caracteres.`;
  }
  const nota = opcional(formulario.nota);
  if (nota !== null && nota.length > LARGO_MAXIMO_NOTA) {
    errores.nota = `La nota no puede superar los ${String(LARGO_MAXIMO_NOTA)} caracteres.`;
  }
  if (Object.keys(errores).length > 0) return { errores };
  return { datos: { fecha: formulario.fecha, numero, nota } };
}

/** Nota opcional del depósito (≤ 500). */
export function validarNotaOpcional(nota: string): string | undefined {
  return nota.trim().length > LARGO_MAXIMO_NOTA
    ? `La nota no puede superar los ${String(LARGO_MAXIMO_NOTA)} caracteres.`
    : undefined;
}
