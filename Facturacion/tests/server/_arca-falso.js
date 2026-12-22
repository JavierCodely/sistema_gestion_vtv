// ARCA falso para los tests: misma interfaz y mismas formas de respuesta que el SDK @arcasdk/core
// (server/arca/cliente.js). NUNCA se habla con ARCA real en los tests.

function errorDeRed(texto = "socket hang up") {
  const e = new Error(texto);
  e.code = "ECONNRESET";
  return e;
}

export function crearArcaFalso() {
  let siguienteCae = 70000000000000;
  const falso = {
    /** Comprobantes autorizados: clave `${pv}|${tipo}|${nro}` → datos. */
    comprobantes: new Map(),
    /** Último número por `${pv}|${tipo}`. */
    ultimos: new Map(),
    llamadas: [],
    /** Qué hace el próximo createVoucher: "aprobar" | "rechazar" | "cortar_antes" | "cortar_despues". */
    proximoCreate: [],
    rechazo: {
      errores: [
        { Code: 10246, Msg: "El campo Condición Frente al IVA del receptor es obligatorio" },
      ],
      obs: [],
    },
    /** getVoucherInfo no encuentra los comprobantes (aunque existan) mientras esté en true. */
    consultaCiega: false,
    /** getVoucherInfo / getLastVoucher tiran error de red. */
    sinRed: false,
    padron: new Map(),
    puntosDeVenta: [],
    estadoServidor: { appServer: "OK", dbServer: "OK", authServer: "OK" },
    fallaAutenticacion: null,
    /** Lo que se pidió crear, para revisar el payload. */
    pedidos: [],

    ultimo(pv, tipo) {
      return falso.ultimos.get(`${pv}|${tipo}`) ?? 0;
    },
    /** Simula un comprobante emitido desde otro sistema (consume el número). */
    consumirNumero(pv, tipo, datos = {}) {
      const nro = falso.ultimo(pv, tipo) + 1;
      falso.ultimos.set(`${pv}|${tipo}`, nro);
      falso.comprobantes.set(`${pv}|${tipo}|${nro}`, {
        docTipo: 99,
        docNro: 0,
        impTotal: 1,
        cbteFch: "20000101",
        codAutorizacion: "11111111111111",
        fchVto: "20000111",
        ...datos,
      });
      return nro;
    },

    async getServerStatus() {
      falso.llamadas.push("getServerStatus");
      return falso.estadoServidor;
    },
    async getSalesPoints() {
      falso.llamadas.push("getSalesPoints");
      if (falso.fallaAutenticacion) throw new Error(falso.fallaAutenticacion);
      return { resultGet: { ptoVenta: falso.puntosDeVenta }, errors: undefined };
    },
    async getLastVoucher(pv, tipo) {
      falso.llamadas.push(`getLastVoucher ${pv} ${tipo}`);
      if (falso.fallaAutenticacion) throw new Error(falso.fallaAutenticacion);
      if (falso.sinRed) throw errorDeRed();
      return { cbteNro: falso.ultimo(pv, tipo), cbteTipo: tipo, ptoVta: pv, errors: undefined };
    },
    async getVoucherInfo(nro, pv, tipo) {
      falso.llamadas.push(`getVoucherInfo ${nro} ${pv} ${tipo}`);
      if (falso.sinRed) throw errorDeRed();
      if (falso.consultaCiega) return null;
      const c = falso.comprobantes.get(`${pv}|${tipo}|${nro}`);
      if (!c) return null;
      return {
        ...c,
        cbteDesde: nro,
        cbteHasta: nro,
        resultado: "A",
        emisionTipo: "CAE",
        errors: undefined,
      };
    },
    async createVoucher(v) {
      falso.llamadas.push(`createVoucher ${v.PtoVta} ${v.CbteTipo} ${v.CbteDesde}`);
      falso.pedidos.push(structuredClone(v));
      const modo = falso.proximoCreate.shift() ?? "aprobar";
      if (modo === "cortar_antes") throw errorDeRed();
      const clave = `${v.PtoVta}|${v.CbteTipo}`;
      if (v.CbteDesde !== falso.ultimo(v.PtoVta, v.CbteTipo) + 1) {
        return {
          response: {
            FeCabResp: { Resultado: "R" },
            FeDetResp: {
              FECAEDetResponse: [
                { Resultado: "R", CbteDesde: v.CbteDesde, CAE: "", CAEFchVto: "" },
              ],
            },
            Errors: {
              Err: [
                {
                  Code: 10016,
                  Msg: "El numero o fecha del comprobante no se corresponde con el proximo a autorizar.",
                },
              ],
            },
          },
          cae: "",
          caeFchVto: "",
        };
      }
      if (modo === "rechazar") {
        return {
          response: {
            FeCabResp: { Resultado: "R" },
            FeDetResp: {
              FECAEDetResponse: [
                {
                  Resultado: "R",
                  CbteDesde: v.CbteDesde,
                  CAE: "",
                  CAEFchVto: "",
                  Observaciones: { Obs: falso.rechazo.obs },
                },
              ],
            },
            Errors: falso.rechazo.errores.length ? { Err: falso.rechazo.errores } : undefined,
          },
          cae: "",
          caeFchVto: "",
        };
      }
      const cae = String(siguienteCae++);
      const vto = `${v.CbteFch.slice(0, 6)}${String(Math.min(Number(v.CbteFch.slice(6)) + 10, 28)).padStart(2, "0")}`;
      falso.ultimos.set(clave, v.CbteDesde);
      falso.comprobantes.set(`${clave}|${v.CbteDesde}`, {
        docTipo: v.DocTipo,
        docNro: v.DocNro,
        impTotal: v.ImpTotal,
        cbteFch: v.CbteFch,
        codAutorizacion: cae,
        fchVto: vto,
      });
      if (modo === "cortar_despues") throw errorDeRed("ETIMEDOUT esperando la respuesta");
      return {
        response: {
          FeCabResp: { Resultado: "A", PtoVta: v.PtoVta, CbteTipo: v.CbteTipo },
          FeDetResp: {
            FECAEDetResponse: [
              {
                Resultado: "A",
                CbteDesde: v.CbteDesde,
                CbteFch: v.CbteFch,
                CAE: cae,
                CAEFchVto: vto,
              },
            ],
          },
        },
        cae,
        caeFchVto: vto,
      };
    },
    async getTaxpayerDetails(cuit) {
      falso.llamadas.push(`getTaxpayerDetails ${cuit}`);
      if (falso.sinRed) throw errorDeRed();
      return falso.padron.get(String(cuit)) ?? null;
    },
  };
  return falso;
}
