// Log EN VIVO (decisión 2026-12-10): no se guarda nada, ni en la base ni en archivos. Cada evento
// (llamada a ARCA con lo que se mandó y lo que devolvió, errores de la API, mensajes del servidor) se
// manda solo a quienes tienen abierta la pantalla "Log" en ese momento; si nadie mira, se descarta.
// Al cerrar la pantalla, lo que se vio se pierde.
//
// Nunca viaja un certificado, una clave ni el token/firma de ARCA: todo pasa por `sanear`.
import { AsyncLocalStorage } from "node:async_hooks";
import { sanear, taparSecretos } from "./arca/errores.js";

/** Pedido HTTP en curso (lo pone app.js en /api): de ahí salen quién y desde qué ruta. */
export const pedidoEnCurso = new AsyncLocalStorage();

/** { usuario, ruta } del pedido en curso (o nulls fuera de un pedido, ej. el script de prueba). */
export function datosDelPedido() {
  const req = pedidoEnCurso.getStore();
  return {
    usuario: req?.usuario?.nombre || req?.usuario?.email || null,
    ruta: req ? `${req.method} ${req.originalUrl?.split("?")[0] ?? req.path}` : null,
  };
}

/** Tamaño máximo de lo mandado / lo devuelto en un evento (lo que sobra se corta y se avisa). */
export const MAXIMO_DETALLE = 50_000;

/**
 * Convierte cualquier valor en algo seguro para mostrar: JSON saneado (sin PEM, token ni sign),
 * cortado a MAXIMO_DETALLE caracteres. Devuelve { texto, cortado }.
 */
export function detalleSeguro(valor) {
  if (valor === undefined) return null;
  let texto;
  try {
    texto = JSON.stringify(
      valor,
      (_clave, v) => {
        if (typeof v === "bigint") return String(v);
        if (v instanceof Error) return { nombre: v.name, mensaje: v.message, codigo: v.code };
        return v;
      },
      2,
    );
  } catch {
    texto = String(valor);
  }
  const limpio = limpiar(texto ?? "null");
  return limpio.length > MAXIMO_DETALLE
    ? { texto: `${limpio.slice(0, MAXIMO_DETALLE)}\n… (cortado)`, cortado: true }
    : { texto: limpio, cortado: false };
}

/** Las mismas reglas que `sanear` (errores.js) pero sin cortar a 2000 caracteres. */
export function limpiar(texto) {
  return taparSecretos(texto);
}

/** Centro de eventos en memoria: publicar y suscribirse. Sin historial. */
export function crearRegistroVivo({ ahora = () => new Date() } = {}) {
  const oyentes = new Set();
  let siguienteId = 1;

  return {
    /** ¿Hay alguien mirando? (para no armar eventos que nadie va a ver) */
    activo: () => oyentes.size > 0,
    /** Cantidad de pantallas mirando (tests). */
    oyentes: () => oyentes.size,
    /**
     * @param {{ tipo: "arca"|"api"|"servidor", nivel?: "info"|"error", titulo: string, [k: string]: any }} evento
     */
    publicar(evento) {
      if (oyentes.size === 0) return null;
      const completo = { id: siguienteId++, hora: ahora().toISOString(), nivel: "info", ...evento };
      for (const oyente of oyentes) {
        try {
          oyente(completo);
        } catch {
          // Un oyente roto (conexión cerrada) no frena a los demás.
        }
      }
      return completo;
    },
    /** Devuelve la función para dejar de escuchar. */
    suscribir(oyente) {
      oyentes.add(oyente);
      return () => oyentes.delete(oyente);
    },
  };
}

/**
 * Envuelve un cliente de ARCA (InterfazArca): cada llamada publica un evento con la operación, lo que
 * se mandó, lo que ARCA devolvió (o el error) y cuánto tardó. No cambia el resultado ni el error.
 * @param {object} arca
 * @param {ReturnType<typeof crearRegistroVivo>} registro
 * @param {{ ambiente?: string, cuit?: string|number, origen?: string, usuario?: string|null, emisionId?: number|null }} contexto
 */
export function conRegistro(arca, registro, contexto = {}) {
  if (!registro) return arca;
  const envuelto = {};
  for (const [metodo, funcion] of Object.entries(arca)) {
    if (typeof funcion !== "function") {
      envuelto[metodo] = funcion;
      continue;
    }
    envuelto[metodo] = async (...args) => {
      const inicio = Date.now();
      const pedido = datosDelPedido();
      const base = () => ({
        tipo: "arca",
        operacion: metodo,
        titulo: `${NOMBRE_OPERACION[metodo] ?? metodo}`,
        ambiente: contexto.ambiente ?? null,
        cuit: contexto.cuit != null ? String(contexto.cuit) : null,
        origen: contexto.origen ?? pedido.ruta,
        usuario: contexto.usuario ?? pedido.usuario,
        emision_id: contexto.emisionId ?? null,
        duracion_ms: Date.now() - inicio,
        pedido: registro.activo() ? detalleSeguro(args.length === 1 ? args[0] : args) : null,
      });
      try {
        const resultado = await funcion.apply(arca, args);
        if (registro.activo()) {
          const conErrores = tieneErrores(resultado);
          registro.publicar({
            ...base(),
            nivel: conErrores ? "error" : "info",
            ok: !conErrores,
            respuesta: detalleSeguro(resultado),
          });
        }
        return resultado;
      } catch (error) {
        if (registro.activo()) {
          registro.publicar({
            ...base(),
            nivel: "error",
            ok: false,
            error: sanear(`${error?.name ?? "Error"}: ${error?.message ?? error}`),
            respuesta: detalleSeguro({
              nombre: error?.name,
              mensaje: error?.message,
              codigo: error?.code,
            }),
          });
        }
        throw error;
      }
    };
  }
  return envuelto;
}

/** Nombres legibles de las operaciones de la interfaz del SDK. */
export const NOMBRE_OPERACION = {
  getServerStatus: "Estado de los servidores de ARCA (FEDummy)",
  getSalesPoints: "Puntos de venta (FEParamGetPtosVenta)",
  getLastVoucher: "Último comprobante autorizado (FECompUltimoAutorizado)",
  createVoucher: "Pedir CAE (FECAESolicitar)",
  getVoucherInfo: "Consultar un comprobante (FECompConsultar)",
  getTaxpayerDetails: "Padrón: constancia de inscripción (getPersona_v2)",
};

/** ¿La respuesta de ARCA trae errores o un rechazo, aunque la llamada no haya fallado? */
export function tieneErrores(r) {
  if (!r || typeof r !== "object") return false;
  const errores = r.errors ?? r.Errors ?? r.response?.Errors;
  const crudo = errores?.err ?? errores?.Err ?? errores;
  const lista = crudo == null ? [] : Array.isArray(crudo) ? crudo : [crudo];
  // 602 = "sin resultados" (ej. homologación sin puntos de venta): es un aviso, no un error.
  const hayErrores = lista.some(
    (e) => e && typeof e === "object" && Number(e.code ?? e.Code) !== 602,
  );
  const rechazo = r.response?.FeCabResp?.Resultado === "R";
  return hayErrores || rechazo;
}
