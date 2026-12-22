// "Conectar con ARCA" (asistente): con el certificado ya cargado, prueba el ingreso a la facturación
// electrónica (WSAA + wsfe), lista los puntos de venta Web Services y trae del padrón los datos del
// propio emisor (razón social, domicilio y condición frente al IVA) para proponerlos. No escribe nada:
// el asistente muestra lo encontrado y el admin lo confirma con PUT /api/configuracion.
import { listaErrores } from "./cliente.js";
import { explicarExcepcion } from "./errores.js";
import { buscarEnPadron } from "./padron.js";
import { CONDICIONES_IVA } from "../mapeos.js";

/** Única condición que emite Factura A y B (las que hace este programa). */
export const CONDICION_EMISOR_AB = 1;

/** Un punto de venta de getSalesPoints → { nro, tipo, habilitado, motivo }. */
export function puntoDeVenta(p) {
  const bloqueado = String(p?.bloqueado ?? "").toUpperCase() === "S";
  const baja = p?.fechaBaja != null && !["", "NULL"].includes(String(p.fechaBaja).toUpperCase());
  return {
    nro: Number(p?.nro),
    tipo: String(p?.emisionTipo ?? ""),
    habilitado: !bloqueado && !baja,
    motivo: bloqueado ? "Bloqueado en ARCA" : baja ? `Dado de baja (${p.fechaBaja})` : null,
  };
}

/** Aviso cuando la condición del emisor no es Responsable Inscripto (no emite A ni B). */
export function avisoCondicionEmisor(condicionId) {
  if (condicionId == null || Number(condicionId) === CONDICION_EMISOR_AB) return null;
  const nombre = CONDICIONES_IVA[condicionId] ?? "otra condición";
  return (
    `ARCA dice que el CUIT está como "${nombre}". Este programa emite Factura A y B, que son de ` +
    "los Responsables Inscriptos en IVA; un monotributista o un exento emite Factura C. " +
    "Si la condición cambió hace poco, revisala en tu constancia de inscripción antes de seguir."
  );
}

/**
 * @param {object} deps
 * @param {import("./cliente.js").InterfazArca} deps.arca
 * @param {string} deps.cuit CUIT del emisor (el del certificado)
 * @param {"homologacion"|"produccion"} deps.ambiente
 */
export async function probarConexion({ arca, cuit, ambiente }) {
  const resultado = {
    ambiente,
    autenticacion: null,
    puntos_venta: [],
    punto_sugerido: null,
    aviso_puntos: null,
    emisor: null,
    aviso_emisor: null,
  };

  // 1. Ingreso (WSAA) y permiso para wsfe: getSalesPoints los necesita a los dos.
  let lista;
  try {
    const r = await arca.getSalesPoints();
    const errores = listaErrores(r?.errors).filter((e) => e.code !== 602); // 602 = sin resultados
    if (errores.length > 0) throw new Error(errores.map((e) => `(${e.code}) ${e.msg}`).join(" · "));
    const crudo = r?.resultGet?.ptoVenta;
    lista = crudo == null ? [] : Array.isArray(crudo) ? crudo : [crudo];
  } catch (error) {
    const { mensaje, explicacion } = explicarExcepcion(error);
    resultado.autenticacion = { ok: false, detalle: mensaje, solucion: explicacion };
    return resultado; // Sin ingreso no tiene sentido seguir.
  }
  resultado.autenticacion = {
    ok: true,
    detalle: "ARCA aceptó el certificado y el permiso para la facturación electrónica (wsfe).",
  };

  // 2. Puntos de venta.
  resultado.puntos_venta = lista.map(puntoDeVenta).filter((p) => Number.isInteger(p.nro));
  const habilitados = resultado.puntos_venta.filter((p) => p.habilitado);
  if (habilitados.length === 1) resultado.punto_sugerido = habilitados[0].nro;
  if (habilitados.length === 0) {
    if (ambiente === "homologacion") {
      resultado.punto_sugerido = 1;
      resultado.aviso_puntos =
        "En homologación ARCA no lista puntos de venta: se usa el 1 (podés poner otro número).";
    } else {
      resultado.aviso_puntos =
        'ARCA no tiene puntos de venta para web services en este CUIT. En ARCA, "Administración de ' +
        'puntos de venta y domicilios", creá uno con el sistema "Factura Electrónica - Web Services" ' +
        "y volvé a probar.";
    }
  }

  // 3. Datos del emisor desde el padrón (si falla, se cargan a mano: no frena la conexión).
  try {
    const d = await buscarEnPadron(arca, cuit);
    resultado.emisor = {
      razon_social: d.nombre,
      domicilio: d.domicilio,
      condicion_iva_id: d.condicion_iva_id,
      condicion_iva: d.condicion_iva_id ? CONDICIONES_IVA[d.condicion_iva_id] : null,
    };
    resultado.aviso_emisor = avisoCondicionEmisor(d.condicion_iva_id);
  } catch (error) {
    resultado.aviso_emisor =
      `No se pudieron traer tus datos de ARCA (${error.message.replace(/: cargá los datos a mano$/, "")}). ` +
      "Cargalos a mano abajo. Para que la próxima vez se completen solos, autorizá el certificado " +
      'también para "ws_sr_constancia_inscripcion".';
  }
  return resultado;
}
