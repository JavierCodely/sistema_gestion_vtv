// Protocolo de emisión (contrato de la migración 60) con una cola por ambiente/CUIT/punto de venta/tipo.
//
// Nunca dos CAE para una venta:
//   1. Antes de emitir, se reconcilian las emisiones en curso del mismo punto y tipo ('a_confirmar' o
//      'enviando' cortada): _facturacion_tomar → si tienen número, getVoucherInfo; si figura y coincide
//      → _facturacion_autorizar; si no figura, getLastVoucher: si el último ≥ número NO se pide otro
//      (queda a confirmar, "reintentá en unos minutos"); si no → _facturacion_descartar_numero, que la
//      BD rechaza si el número se registró hace menos de 5 minutos (migración 61): queda a confirmar.
//   2. La emisión pedida: _facturacion_tomar → getLastVoucher + 1 → _facturacion_registrar_numero (el
//      número queda registrado ANTES de pedir el CAE) → createVoucher → autorizar | rechazar |
//      sin_respuesta (excepción o respuesta incompleta → 'a_confirmar').
// La BD además permite una sola emisión en curso por punto y tipo (índice único).
import { ErrorHttp } from "../errores-http.js";
import { listaErrores } from "./cliente.js";
import { explicarExcepcion, sanear } from "./errores.js";

/** Cola en el proceso: las tareas con la misma clave corren de a una, en orden de llegada. */
export function crearCola() {
  const colas = new Map();
  return function enCola(clave, tarea) {
    const anterior = colas.get(clave) ?? Promise.resolve();
    const actual = anterior.then(tarea, tarea);
    const cola = actual.catch(() => {});
    colas.set(clave, cola);
    cola.then(() => {
      if (colas.get(clave) === cola) colas.delete(clave);
    });
    return actual;
  };
}

/** Hoy en Argentina, 'AAAA-MM-DD' (día de negocio, como fecha_local de la BD). */
export function hoyArgentina(ahora = new Date()) {
  return new Intl.DateTimeFormat("en-CA", {
    timeZone: "America/Argentina/Buenos_Aires",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).format(ahora);
}

/** 'AAAA-MM-DD' → 'AAAAMMDD' (formato de ARCA). */
export function aFechaArca(fecha) {
  return fecha ? String(fecha).slice(0, 10).replaceAll("-", "") : undefined;
}

/** 'AAAAMMDD' (ARCA) → 'AAAA-MM-DD'; null si no viene. */
export function deFechaArca(texto) {
  const m = String(texto ?? "").match(/^(\d{4})(\d{2})(\d{2})/);
  return m ? `${m[1]}-${m[2]}-${m[3]}` : null;
}

/** Payload de createVoucher (IVoucher del SDK) con los importes que calculó la BD. */
export function armarComprobante(e, numero, fecha) {
  const comprobante = {
    CantReg: 1,
    PtoVta: Number(e.pto_vta),
    CbteTipo: Number(e.cbte_tipo),
    // La VTV es un servicio: Concepto 2 con período de servicio y vencimiento del pago.
    Concepto: 2,
    DocTipo: Number(e.doc_tipo),
    DocNro: Number(e.doc_nro),
    CbteDesde: numero,
    CbteHasta: numero,
    CbteFch: aFechaArca(fecha),
    ImpTotal: Number(e.total),
    ImpTotConc: 0,
    ImpNeto: Number(e.neto),
    ImpOpEx: 0,
    ImpIVA: Number(e.iva),
    ImpTrib: 0,
    FchServDesde: aFechaArca(e.fecha_serv_desde),
    FchServHasta: aFechaArca(e.fecha_serv_hasta),
    FchVtoPago: aFechaArca(fecha),
    MonId: "PES",
    MonCotiz: 1,
    // Obligatoria (RG 5616; manual WSFEv1 v4.8, códigos 10245/10246).
    CondicionIVAReceptorId: Number(e.condicion_iva_id),
    Iva: [{ Id: 5, BaseImp: Number(e.neto), Importe: Number(e.iva) }],
  };
  if (e.tipo === "nota_credito") {
    const a = e.asociada;
    if (!a?.numero)
      throw new ErrorHttp(409, "La nota de crédito no tiene la factura asociada con número");
    comprobante.CbtesAsoc = [
      {
        Tipo: Number(a.cbte_tipo),
        PtoVta: Number(a.pto_vta),
        Nro: Number(a.numero),
        Cuit: String(a.cuit),
        CbteFch: aFechaArca(a.fecha),
      },
    ];
  }
  return comprobante;
}

/** Controles locales del payload (los mismos que haría el SDK antes de mandar). */
export function validarComprobante(c) {
  const centavos = (n) => Math.round(n * 100);
  if (!Number.isInteger(c.CbteDesde) || c.CbteDesde < 1 || c.CbteDesde > 99999999)
    return "El número de comprobante no es válido";
  if (
    centavos(c.ImpTotal) !==
    centavos(c.ImpTotConc) +
      centavos(c.ImpNeto) +
      centavos(c.ImpOpEx) +
      centavos(c.ImpTrib) +
      centavos(c.ImpIVA)
  ) {
    return "El importe total no es la suma del neto y el IVA";
  }
  if (!c.CondicionIVAReceptorId) return "Falta la condición frente al IVA del receptor";
  if (!c.FchServDesde || !c.FchServHasta || !c.FchVtoPago) return "Faltan las fechas del servicio";
  return null;
}

/** ¿El comprobante que devuelve getVoucherInfo es el de esta emisión? */
export function coincide(info, e) {
  return (
    Number(info.docTipo) === Number(e.doc_tipo) &&
    Number(info.docNro) === Number(e.doc_nro) &&
    Math.round(Number(info.impTotal) * 100) === Math.round(Number(e.total) * 100) &&
    deFechaArca(info.cbteFch) === String(e.fecha).slice(0, 10) &&
    (info.cbteDesde == null || Number(info.cbteDesde) === Number(e.numero)) &&
    /^\d{14}$/.test(String(info.codAutorizacion ?? ""))
  );
}

function textoErrores(lista) {
  return lista.map((e) => (e.code ? `(${e.code}) ${e.msg}` : e.msg)).join(" · ");
}

function comoLista(valor) {
  if (valor == null) return [];
  return Array.isArray(valor) ? valor : [valor];
}

/**
 * @param {object} deps
 * @param {(nombre: string, args?: object) => Promise<any>} deps.rpc
 * @param {(config: object) => Promise<import("./cliente.js").InterfazArca>} deps.obtenerArca
 * @param {() => string} [deps.hoy] fecha del comprobante 'AAAA-MM-DD'
 * @param {(texto: string) => void} [deps.log]
 */
export function crearEmisor({ rpc, obtenerArca, hoy = () => hoyArgentina(), log = () => {} }) {
  const enCola = crearCola();

  const emisionDe = (id) => rpc("_facturacion_emision", { p_id: id });
  const tomar = (id, usuarioId) =>
    rpc("_facturacion_tomar", { p_emision_id: id, p_usuario_id: usuarioId });
  const sinRespuesta = (id, mensaje) =>
    rpc("_facturacion_sin_respuesta", { p_id: id, p_mensaje: mensaje });

  /** Deja la emisión a confirmar (no se pide otro número hasta confirmarla) y la devuelve. */
  async function quedaAConfirmar(e, mensaje) {
    try {
      return await sinRespuesta(e.id, mensaje);
    } catch (error) {
      log(`No se pudo dejar a confirmar la emisión ${e.id}: ${sanear(error.message)}`);
      throw new ErrorHttp(
        500,
        `${mensaje} (no se pudo guardar el estado: reintentá en unos segundos)`,
      );
    }
  }

  /**
   * Reconciliación de una emisión 'enviando' con número. Devuelve la emisión autorizada, o la emisión
   * 'enviando' sin número (descartado), o tira 409 dejándola 'a_confirmar'.
   */
  async function reconciliar(arca, e) {
    const nro = e.numero_texto ?? `${e.pto_vta}-${e.numero}`;
    let info;
    try {
      info = await arca.getVoucherInfo(Number(e.numero), Number(e.pto_vta), Number(e.cbte_tipo));
    } catch (error) {
      const { mensaje } = explicarExcepcion(error);
      return quedaAConfirmar(
        e,
        `No se pudo consultar a ARCA si el comprobante ${nro} (emisión N° ${e.id}) quedó autorizado: ${mensaje}. Reintentá en unos minutos.`,
      );
    }
    if (info && coincide(info, e)) {
      log(`Emisión ${e.id}: ARCA ya tenía el comprobante ${nro}, se confirma.`);
      return rpc("_facturacion_autorizar", {
        p_id: e.id,
        p_numero: Number(e.numero),
        p_fecha: deFechaArca(info.cbteFch),
        p_cae: String(info.codAutorizacion),
        p_cae_vto: deFechaArca(info.fchVto),
        p_observaciones: info.observaciones
          ? [{ code: null, msg: String(info.observaciones) }]
          : [],
      });
    }
    if (!info) {
      // No figura: confirmar con el último autorizado antes de liberar el número.
      let ultimo;
      try {
        ultimo = await arca.getLastVoucher(Number(e.pto_vta), Number(e.cbte_tipo));
      } catch (error) {
        const { mensaje } = explicarExcepcion(error);
        return quedaAConfirmar(
          e,
          `No se pudo confirmar con ARCA el comprobante ${nro} (emisión N° ${e.id}): ${mensaje}. Reintentá en unos minutos.`,
        );
      }
      const errores = listaErrores(ultimo?.errors);
      if (errores.length > 0 || !Number.isFinite(Number(ultimo?.cbteNro))) {
        return quedaAConfirmar(
          e,
          `No se pudo confirmar con ARCA el comprobante ${nro} (emisión N° ${e.id}): ${textoErrores(errores) || "respuesta incompleta"}. Reintentá en unos minutos.`,
        );
      }
      if (Number(ultimo.cbteNro) >= Number(e.numero)) {
        return quedaAConfirmar(
          e,
          `ARCA ya numeró hasta el ${ultimo.cbteNro} pero todavía no muestra el comprobante ${nro} (emisión N° ${e.id}): no se pide otro número hasta confirmarlo. Reintentá en unos minutos.`,
        );
      }
    }
    // No es de esta emisión (no figura, o ese número lo tiene otro comprobante): se libera el número.
    // La BD no deja descartar un número registrado hace menos de 5 minutos (ARCA puede estar
    // procesándolo todavía): en ese caso queda a confirmar y se reconcilia en el próximo intento.
    try {
      const descartada = await rpc("_facturacion_descartar_numero", { p_id: e.id });
      log(`Emisión ${e.id}: el comprobante ${nro} no figura en ARCA, se descartó el número.`);
      return descartada;
    } catch (error) {
      if (error.status === 409 && /ARCA puede estar procesando todavía/.test(error.message)) {
        log(`Emisión ${e.id}: el comprobante ${nro} no figura en ARCA todavía; queda a confirmar.`);
        return quedaAConfirmar(e, `${error.message} (emisión N° ${e.id}).`);
      }
      throw error;
    }
  }

  /** Reconcilia las otras emisiones en curso del mismo punto y tipo (las deja confirmadas o preparadas). */
  async function reconciliarOtras(arca, config, cbteTipo, excepto, usuarioId) {
    const enCurso =
      (await rpc("_facturacion_emisiones", {
        p_estado: "en_curso",
        p_cursor: null,
        p_limite: 500,
      })) ?? [];
    const delPunto = enCurso.filter(
      (o) =>
        Number(o.id) !== Number(excepto) &&
        o.ambiente === config.ambiente &&
        o.cuit_emisor === config.cuit &&
        Number(o.pto_vta) === Number(config.punto_venta) &&
        Number(o.cbte_tipo) === Number(cbteTipo),
    );
    for (const o of delPunto.sort((a, b) => Number(a.id) - Number(b.id))) {
      let t;
      try {
        t = await tomar(o.id, usuarioId);
      } catch (error) {
        // Otra PC la está mandando en este momento: la emisión pedida va a esperar su turno en la BD.
        if (error.status === 409 && /se está enviando en este momento/.test(error.message))
          continue;
        throw error;
      }
      let r = t;
      if (t.numero != null) r = await reconciliar(arca, t);
      if (r.estado === "a_confirmar") {
        // Hasta confirmarla no se puede emitir otra del mismo punto y tipo.
        throw new ErrorHttp(
          409,
          `${r.mensaje ?? `La emisión N° ${r.id} quedó a confirmar con ARCA.`} Hasta confirmarla no se emite otra del mismo tipo.`,
        );
      }
      if (r.estado === "enviando" && r.numero == null) {
        await sinRespuesta(
          r.id,
          "ARCA no tiene este comprobante: quedó preparado para enviarlo de nuevo",
        );
      }
    }
  }

  /** Pide número, lo registra y manda el comprobante. `e` = emisión 'enviando' sin número. */
  async function enviar(arca, e) {
    let ultimo;
    try {
      ultimo = await arca.getLastVoucher(Number(e.pto_vta), Number(e.cbte_tipo));
    } catch (error) {
      const { mensaje } = explicarExcepcion(error);
      return sinRespuesta(e.id, `No se pudo pedir el último número a ARCA: ${mensaje}`);
    }
    const erroresUltimo = listaErrores(ultimo?.errors);
    if (erroresUltimo.length > 0 || !Number.isFinite(Number(ultimo?.cbteNro))) {
      return sinRespuesta(
        e.id,
        `ARCA no dio el último número: ${textoErrores(erroresUltimo) || "respuesta incompleta"}`,
      );
    }
    const numero = Number(ultimo.cbteNro) + 1;
    const fecha = hoy();
    const comprobante = armarComprobante(e, numero, fecha);
    const problema = validarComprobante(comprobante);
    if (problema) return sinRespuesta(e.id, `No se mandó a ARCA: ${problema}`);

    // El número queda registrado ANTES de pedir el CAE.
    await rpc("_facturacion_registrar_numero", { p_id: e.id, p_numero: numero, p_fecha: fecha });

    let resultado;
    try {
      resultado = await arca.createVoucher(comprobante);
    } catch (error) {
      const { mensaje } = explicarExcepcion(error);
      log(`Emisión ${e.id}: sin respuesta de ARCA (${mensaje}); queda a confirmar.`);
      return sinRespuesta(
        e.id,
        `No llegó la respuesta de ARCA (${mensaje}): la factura quedó a confirmar. Reintentá en unos minutos.`,
      );
    }

    const respuesta = resultado?.response ?? {};
    const detalle = comoLista(respuesta.FeDetResp?.FECAEDetResponse)[0];
    const errores = listaErrores(respuesta.Errors);
    const observaciones = listaErrores(detalle?.Observaciones);
    const cae = String(detalle?.CAE ?? resultado?.cae ?? "");

    if (detalle?.Resultado === "A" && /^\d{14}$/.test(cae)) {
      try {
        return await rpc("_facturacion_autorizar", {
          p_id: e.id,
          p_numero: numero,
          p_fecha: deFechaArca(detalle.CbteFch) ?? fecha,
          p_cae: cae,
          p_cae_vto: deFechaArca(detalle.CAEFchVto ?? resultado?.caeFchVto),
          p_observaciones: observaciones,
        });
      } catch (error) {
        // ARCA autorizó pero no se pudo guardar: queda a confirmar y el próximo intento lo reconcilia.
        log(`Emisión ${e.id}: ARCA autorizó pero no se pudo guardar (${sanear(error.message)}).`);
        return quedaAConfirmar(
          e,
          `ARCA autorizó el comprobante (CAE ${cae}) pero no se pudo guardar en la base: quedó a confirmar. Reintentá en unos segundos y se confirma solo.`,
        );
      }
    }
    if (detalle?.Resultado === "R" || errores.length > 0) {
      const mensaje = textoErrores([...errores, ...observaciones]) || "ARCA rechazó el comprobante";
      return rpc("_facturacion_rechazar", {
        p_id: e.id,
        p_errores: errores,
        p_observaciones: observaciones,
        p_mensaje: mensaje,
      });
    }
    // Respuesta incompleta (sin resultado claro): no se sabe si se autorizó → a confirmar.
    return sinRespuesta(
      e.id,
      "La respuesta de ARCA llegó incompleta: la factura quedó a confirmar. Reintentá en unos minutos.",
    );
  }

  async function procesar(id, usuarioId, config) {
    const arca = await obtenerArca(config, { origen: `Emisión #${id}`, emisionId: id });
    const inicial = await emisionDe(id);
    await reconciliarOtras(arca, config, inicial.cbte_tipo, id, usuarioId);
    let e = await tomar(id, usuarioId);
    if (e.numero != null) {
      e = await reconciliar(arca, e);
      if (e.estado !== "enviando") return e;
    }
    return enviar(arca, e);
  }

  /**
   * Emite (o reconcilia y reintenta) una emisión ya preparada. Devuelve el EmisionJSON final:
   * 'autorizada', 'rechazada', 'a_confirmar' o 'preparada' con el motivo en `mensaje`.
   */
  async function emitir(id, usuarioId) {
    const config = await rpc("_facturacion_config");
    if (!config?.completa) {
      throw new ErrorHttp(
        409,
        `Completá la configuración del emisor antes de facturar: falta ${(config?.faltan ?? []).join(", ")}`,
      );
    }
    const inicial = await emisionDe(id);
    if (inicial.estado === "autorizada") return inicial;
    const clave = [config.ambiente, config.cuit, config.punto_venta, inicial.cbte_tipo].join("|");
    return enCola(clave, () => procesar(id, usuarioId, config));
  }

  return { emitir };
}
