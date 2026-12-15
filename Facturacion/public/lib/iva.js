// Condiciones frente al IVA (códigos de ARCA, CondicionIVAReceptorId).

export const CONDICIONES_IVA = [
  [1, "IVA Responsable Inscripto"],
  [6, "Responsable Monotributo"],
  [13, "Monotributista Social"],
  [16, "Monotributo Trabajador Independiente Promovido"],
  [4, "IVA Sujeto Exento"],
  [5, "Consumidor Final"],
  [15, "IVA No Alcanzado"],
];

const NOMBRES = new Map(CONDICIONES_IVA);

export function nombreCondicionIva(id) {
  return NOMBRES.get(Number(id)) ?? "—";
}

/** Condiciones que reciben Factura A (RG 5616: también monotributistas). */
export const CONDICIONES_FACTURA_A = [1, 6, 13, 16];

/**
 * Qué clase le corresponde a un cliente (solo para guiar al usuario; la BD decide y valida).
 * Sin cliente = consumidor final → B.
 */
export function claseParaCliente(cliente) {
  if (!cliente) return "B";
  return Number(cliente.doc_tipo) === 80 &&
    CONDICIONES_FACTURA_A.includes(Number(cliente.condicion_iva_id))
    ? "A"
    : "B";
}

/** Mensaje claro de por qué no se puede emitir esa clase (null si se puede). */
export function motivoClaseNoPermitida(cliente, clase) {
  const corresponde = claseParaCliente(cliente);
  if (clase === corresponde) return null;
  if (clase === "A") {
    if (!cliente)
      return "La Factura A necesita un cliente con CUIT. Para un consumidor final va la Factura B.";
    if (Number(cliente.doc_tipo) !== 80)
      return "La Factura A necesita un cliente con CUIT (este cliente tiene DNI). Va Factura B.";
    return `La Factura A es solo para Responsables Inscriptos y monotributistas. Este cliente es "${nombreCondicionIva(
      cliente.condicion_iva_id,
    )}": va Factura B.`;
  }
  return `Este cliente es "${nombreCondicionIva(cliente.condicion_iva_id)}" con CUIT: ARCA exige Factura A.`;
}

export const TIPOS_DOC = [
  [80, "CUIT"],
  [96, "DNI"],
];
