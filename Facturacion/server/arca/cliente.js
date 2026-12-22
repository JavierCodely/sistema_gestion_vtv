// Única puerta al SDK @arcasdk/core. El resto del servidor usa esta interfaz delgada (mismos nombres y
// formas de respuesta que el SDK), así los tests inyectan un ARCA falso: los endpoints del SDK están
// fijos y nunca se habla con ARCA real en los tests.
import path from "node:path";
import { Arca } from "@arcasdk/core";

/**
 * @typedef {object} InterfazArca
 * @property {() => Promise<{appServer: string, dbServer: string, authServer: string}>} getServerStatus
 * @property {() => Promise<{resultGet?: {ptoVenta?: Array<{nro: number, emisionTipo: string, bloqueado: string, fechaBaja?: string}>}, errors?: {err?: Array<{code: number, msg: string}>}}>} getSalesPoints
 * @property {(ptoVta: number, cbteTipo: number) => Promise<{cbteNro: number, errors?: object}>} getLastVoucher
 * @property {(voucher: object) => Promise<{response: object, cae: string, caeFchVto: string}>} createVoucher
 * @property {(numero: number, ptoVta: number, cbteTipo: number) => Promise<object|null>} getVoucherInfo
 * @property {(cuit: number) => Promise<object|null>} getTaxpayerDetails
 */

/**
 * Crea el cliente real de ARCA para un ambiente.
 * @param {{ambiente: "homologacion"|"produccion", cuit: string|number, cert: string, key: string, dirCerts: string}} opciones
 * @returns {InterfazArca}
 */
export function crearArcaReal({ ambiente, cuit, cert, key, dirCerts }) {
  if (ambiente !== "homologacion" && ambiente !== "produccion") {
    throw new Error("Ambiente de ARCA desconocido");
  }
  const arca = new Arca({
    cuit: Number(cuit),
    cert,
    key,
    production: ambiente === "produccion",
    // Los tickets de WSAA (permiso de acceso de ~12 h) se guardan por ambiente; el SDK los renueva.
    ticketPath: path.join(dirCerts, "tickets", ambiente),
  });
  const fe = arca.electronicBillingService;
  return {
    getServerStatus: () => fe.getServerStatus(),
    getSalesPoints: () => fe.getSalesPoints(),
    getLastVoucher: (ptoVta, cbteTipo) => fe.getLastVoucher(ptoVta, cbteTipo),
    createVoucher: (voucher) => fe.createVoucher(voucher),
    getVoucherInfo: (numero, ptoVta, cbteTipo) => fe.getVoucherInfo(numero, ptoVta, cbteTipo),
    getTaxpayerDetails: (cuitConsultado) =>
      arca.registerInscriptionProofService.getTaxpayerDetails(cuitConsultado),
  };
}

/** Lista de errores del SDK ({err: [...]}, {Err: [...]}, un objeto suelto o nada) → [{code, msg}]. */
export function listaErrores(errores) {
  if (!errores) return [];
  const crudo = errores.err ?? errores.Err ?? errores.Obs ?? errores.obs ?? errores;
  const lista = Array.isArray(crudo) ? crudo : [crudo];
  return lista
    .filter((e) => e && typeof e === "object")
    .map((e) => ({ code: Number(e.code ?? e.Code) || null, msg: String(e.msg ?? e.Msg ?? "") }));
}

export const TIMEOUT_ARCA_POR_DEFECTO = 90_000;

/** Error de una llamada a ARCA que no respondió a tiempo (se trata como "sin respuesta"). */
export class SinRespuestaArca extends Error {
  constructor(metodo, ms) {
    super(`ARCA no respondió en ${Math.round(ms / 1000)} segundos`);
    this.name = "SinRespuestaArca";
    this.metodo = metodo;
  }
}

/**
 * Envuelve un cliente de ARCA: cada llamada tiene un límite de tiempo. Vencido, la promesa se rechaza
 * con SinRespuestaArca (el pedido pudo haber llegado: quien llama lo trata como sin respuesta).
 * @param {InterfazArca} arca
 * @param {number} ms
 * @returns {InterfazArca}
 */
export function conLimiteDeTiempo(arca, ms = TIMEOUT_ARCA_POR_DEFECTO) {
  const envuelto = {};
  for (const [metodo, funcion] of Object.entries(arca)) {
    if (typeof funcion !== "function") {
      envuelto[metodo] = funcion;
      continue;
    }
    envuelto[metodo] = (...args) =>
      new Promise((resolve, reject) => {
        const reloj = setTimeout(() => reject(new SinRespuestaArca(metodo, ms)), ms);
        Promise.resolve()
          .then(() => funcion.apply(arca, args))
          .then(
            (valor) => {
              clearTimeout(reloj);
              resolve(valor);
            },
            (error) => {
              clearTimeout(reloj);
              reject(error);
            },
          );
      });
  }
  return envuelto;
}
