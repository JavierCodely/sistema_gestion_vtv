// "Buscar en ARCA": constancia de inscripción (ws_sr_constancia_inscripcion, getPersona_v2) → nombre,
// domicilio fiscal y condición frente al IVA ESTIMADA. Si ARCA falla, el cliente se carga a mano.
//
// Mapeo de la condición (estimado; el usuario la confirma antes de guardar):
//   - datosMonotributo presente (categoría o impuesto 20 MONOTRIBUTO) → 6 Responsable Monotributo
//   - impuesto 30 (IVA) activo en datosRegimenGeneral                  → 1 IVA Responsable Inscripto
//   - impuesto 32 (IVA EXENTO) activo                                  → 4 IVA Sujeto Exento
//   - impuesto 34 (IVA NO ALCANZADO) activo                            → 15 IVA No Alcanzado
//   - ninguno de los anteriores                                         → null (elegirla a mano)
// Monotributista Social (13) y Trabajador Independiente Promovido (16) no se distinguen en la
// constancia: aparecen como monotributo (6) y el usuario puede corregirlo.
import { ErrorHttp } from "../errores-http.js";
import { explicarExcepcion } from "./errores.js";

export const IMPUESTO_IVA = 30;
export const IMPUESTO_IVA_EXENTO = 32;
export const IMPUESTO_IVA_NO_ALCANZADO = 34;
export const IMPUESTO_MONOTRIBUTO = 20;

function lista(valor) {
  if (valor == null) return [];
  return Array.isArray(valor) ? valor : [valor];
}

/** Dígito verificador del CUIT (módulo 11), igual que cuit_valido() de la BD. */
export function cuitValido(cuit) {
  const s = String(cuit ?? "");
  if (!/^\d{11}$/.test(s)) return false;
  const pesos = [5, 4, 3, 2, 7, 6, 5, 4, 3, 2];
  const suma = pesos.reduce((acc, p, i) => acc + p * Number(s[i]), 0);
  let dv = 11 - (suma % 11);
  if (dv === 11) dv = 0;
  if (dv === 10) return false;
  return dv === Number(s[10]);
}

/** Condición frente al IVA estimada desde la constancia (ver el mapeo arriba). */
export function condicionEstimada(detalle) {
  const activo = (i) => !i?.estadoImpuesto || String(i.estadoImpuesto).toUpperCase() === "AC";
  const mono = detalle?.datosMonotributo;
  const impuestosMono = lista(mono?.impuesto)
    .filter(activo)
    .map((i) => Number(i.idImpuesto));
  if (
    mono &&
    (mono.categoriaMonotributo ||
      impuestosMono.includes(IMPUESTO_MONOTRIBUTO) ||
      Object.keys(mono).length > 0)
  ) {
    return 6;
  }
  const impuestos = lista(detalle?.datosRegimenGeneral?.impuesto)
    .filter(activo)
    .map((i) => Number(i.idImpuesto));
  if (impuestos.includes(IMPUESTO_IVA)) return 1;
  if (impuestos.includes(IMPUESTO_IVA_EXENTO)) return 4;
  if (impuestos.includes(IMPUESTO_IVA_NO_ALCANZADO)) return 15;
  return null;
}

function textoLimpio(...partes) {
  return partes
    .map((p) => (p == null ? "" : String(p).trim()))
    .filter(Boolean)
    .join(", ")
    .replace(/\s+/g, " ");
}

/** { nombre, domicilio, condicion_iva_id } desde el TaxpayerDetailsDto del SDK. */
export function datosDePadron(detalle) {
  const g = detalle?.datosGenerales ?? {};
  const nombre = g.razonSocial
    ? String(g.razonSocial).trim()
    : [g.apellido, g.nombre]
        .filter((p) => p != null && String(p).trim())
        .join(" ")
        .trim();
  const d = g.domicilioFiscal ?? lista(g.domicilio)[0] ?? null;
  const domicilio = d
    ? textoLimpio(
        d.direccion,
        d.localidad,
        d.descripcionProvincia,
        d.codPostal ? `CP ${d.codPostal}` : null,
      )
    : typeof g.domicilio === "string"
      ? g.domicilio.trim()
      : "";
  return {
    nombre: nombre ? nombre.slice(0, 200) : null,
    domicilio: domicilio ? domicilio.slice(0, 300) : null,
    condicion_iva_id: condicionEstimada(detalle),
  };
}

/** Consulta el padrón; 400 si el CUIT es inválido, 409 si ARCA no lo encuentra o falla. */
export async function buscarEnPadron(arca, cuit) {
  if (!cuitValido(cuit)) throw new ErrorHttp(400, "El CUIT no es válido: revisá los 11 números");
  let detalle;
  try {
    detalle = await arca.getTaxpayerDetails(Number(cuit));
  } catch (error) {
    const { mensaje, explicacion } = explicarExcepcion(error);
    throw new ErrorHttp(409, `No se pudo consultar ARCA (${mensaje}): cargá los datos a mano`, {
      explicacion,
    });
  }
  if (!detalle)
    throw new ErrorHttp(409, "ARCA no encontró ese CUIT: revisalo o cargá los datos a mano");
  const g = detalle.datosGenerales ?? {};
  if (detalle.errorConstancia?.error && !g.razonSocial && !g.apellido) {
    throw new ErrorHttp(
      409,
      `ARCA no da la constancia de ese CUIT (${detalle.errorConstancia.error}): cargá los datos a mano`,
    );
  }
  return datosDePadron(detalle);
}
