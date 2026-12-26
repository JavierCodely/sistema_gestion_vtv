// Servidor HTTP del agente (sin dependencias): GET /estado, GET /impresoras y POST /print, solo para
// la app.
// `crearAgente` recibe cómo imprimir y cómo consultar la impresora (en los tests, funciones falsas).
//
// Seguridad (cualquier página abierta en el navegador puede intentar hablarle a localhost):
// - todo pedido exige un `Origin` de la lista y la cabecera propia `X-Agente-VTV: 1` (fuerza la
//   consulta previa CORS: una <img>, un formulario o un fetch no-cors no la pueden mandar);
// - el `Host` tiene que ser localhost / 127.0.0.1 con el puerto del agente (contra DNS rebinding);
// - la impresora de /estado es siempre la de config.json; la que manda la app se valida (sin
//   caracteres de control ni comillas tipográficas) y una de red (tcp://) solo si está en config.json.
import http from "node:http";

const LIMITE_CUERPO = 1024 * 1024;

export const CABECERA_AGENTE = "X-Agente-VTV";

export const CONFIG_POR_DEFECTO = {
  puerto: 9100,
  host: "127.0.0.1",
  origenes: ["http://localhost:3000", "http://127.0.0.1:3000"],
  impresora: "",
  impresoras_red: [],
  papel_mm: 80,
};

// Controles C0/C1 y DEL (\p{Cc}), comillas tipográficas (PowerShell las toma como comillas) y separadores raros.
const CARACTERES_PROHIBIDOS = /[\p{Cc}\u2018-\u201f\u2028\u2029"`]/u;

/**
 * Interfaz de node-thermal-printer para un nombre de impresora, o null si no es aceptable.
 * - "tcp://IP:puerto" solo si está en config.json (`impresora` o `impresoras_red`).
 * - Si no, impresora de Windows por nombre ("printer:<nombre>").
 */
export function interfazDe(nombre, config = CONFIG_POR_DEFECTO) {
  const texto = String(nombre ?? "").trim();
  if (!texto || texto.length > 200 || CARACTERES_PROHIBIDOS.test(texto)) return null;
  if (/^tcp:/i.test(texto)) {
    if (!/^tcp:\/\/[A-Za-z0-9.-]+(:\d{1,5})?$/i.test(texto)) return null;
    const permitidas = [config.impresora, ...(config.impresoras_red ?? [])].map((x) =>
      String(x ?? "")
        .trim()
        .toLowerCase(),
    );
    return permitidas.includes(texto.toLowerCase()) ? texto : null;
  }
  const windows = texto.replace(/^printer:/i, "").trim();
  // Un nombre que empieza con "-" se confundiría con un parámetro de PowerShell; "auto" haría que
  // node-thermal-printer elija otra impresora.
  if (!windows || windows.startsWith("-") || windows.toLowerCase() === "auto") return null;
  return `printer:${windows}`;
}

function responder(res, status, cuerpo, cors) {
  res.writeHead(status, {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    "X-Content-Type-Options": "nosniff",
    ...cors,
  });
  res.end(JSON.stringify(cuerpo));
}

function leerCuerpo(req) {
  return new Promise((resolve, reject) => {
    let total = 0;
    const partes = [];
    req.on("data", (c) => {
      total += c.length;
      if (total > LIMITE_CUERPO) {
        reject(Object.assign(new Error("El ticket es demasiado grande"), { status: 413 }));
        req.destroy();
      } else partes.push(c);
    });
    req.on("end", () => resolve(Buffer.concat(partes).toString("utf8")));
    req.on("error", reject);
  });
}

function hostPermitido(req) {
  const puerto = req.socket.localPort;
  const host = String(req.headers.host ?? "").toLowerCase();
  return host === `localhost:${puerto}` || host === `127.0.0.1:${puerto}`;
}

/**
 * @param {object} deps
 * @param {typeof CONFIG_POR_DEFECTO} deps.config
 * @param {(pedido: {tipo: "emision"|"prueba", emision?, emisor?, interfaz: string, papel_mm: number}) => Promise<void>} deps.imprimir
 * @param {(interfaz: string) => Promise<{ok: boolean, error?: string}>} deps.estado
 * @param {() => Promise<Array<{nombre: string, desconectada: boolean}>>} [deps.listar] impresoras
 *   de Windows (GET /impresoras, para elegirla desde la app sin escribir el nombre a mano)
 * @param {(texto: string) => void} [deps.log]
 */
export function crearAgente({ config, imprimir, estado, listar, log = () => {} }) {
  const origenes = new Set(config.origenes ?? CONFIG_POR_DEFECTO.origenes);

  return http.createServer(async (req, res) => {
    const origen = req.headers.origin;
    const origenOk = Boolean(origen) && origenes.has(origen);
    const cors = origenOk
      ? {
          "Access-Control-Allow-Origin": origen,
          Vary: "Origin",
          "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
          "Access-Control-Allow-Headers": `Content-Type, ${CABECERA_AGENTE}`,
          "Access-Control-Max-Age": "600",
        }
      : { Vary: "Origin" };

    if (!hostPermitido(req)) {
      responder(res, 403, { ok: false, error: "Host no permitido" }, {});
      return;
    }
    // Sin Origin (pedido que no viene de la app: <img>, otra herramienta) o de otra página: nada.
    if (!origenOk) {
      responder(res, 403, { ok: false, error: "Origen no permitido" }, cors);
      return;
    }
    if (req.method === "OPTIONS") {
      res.writeHead(204, cors);
      res.end();
      return;
    }
    if (req.headers[CABECERA_AGENTE.toLowerCase()] !== "1") {
      responder(res, 403, { ok: false, error: `Falta la cabecera ${CABECERA_AGENTE}` }, cors);
      return;
    }

    const url = new URL(req.url, "http://localhost");
    try {
      if (req.method === "GET" && url.pathname === "/estado") {
        // Siempre la impresora de config.json: el navegador no elige qué se consulta.
        const interfaz = interfazDe(config.impresora, config);
        if (!interfaz) {
          responder(
            res,
            200,
            {
              ok: false,
              impresora: null,
              error:
                'El agente está funcionando pero no tiene una impresora por defecto: elegila en Configuración → Impresora ("Buscar impresoras") o cargala en config.json del agente',
            },
            cors,
          );
          return;
        }
        const r = await estado(interfaz);
        responder(
          res,
          200,
          {
            ok: Boolean(r.ok),
            impresora: interfaz,
            ...(r.ok ? {} : { error: r.error ?? "La impresora no responde" }),
          },
          cors,
        );
        return;
      }
      if (req.method === "GET" && url.pathname === "/impresoras") {
        if (!listar) {
          responder(
            res,
            501,
            { ok: false, error: "Este agente no puede listar las impresoras de Windows" },
            cors,
          );
          return;
        }
        let impresoras;
        try {
          impresoras = await listar();
        } catch (e) {
          log(`No se pudo listar las impresoras: ${e?.message ?? e}`);
          responder(
            res,
            500,
            {
              ok: false,
              error:
                "No se pudo leer la lista de impresoras de Windows. Probá de nuevo en un rato.",
            },
            cors,
          );
          return;
        }
        responder(
          res,
          200,
          {
            ok: true,
            // Solo las que se pueden usar por nombre (las mismas reglas que /print).
            impresoras: impresoras
              .filter((p) => interfazDe(p.nombre, config)?.startsWith("printer:"))
              .map((p) => ({ nombre: p.nombre, desconectada: Boolean(p.desconectada) })),
            predeterminada: String(config.impresora ?? "").trim() || null,
            papel_mm: Number(config.papel_mm) === 58 ? 58 : 80,
          },
          cors,
        );
        return;
      }
      if (req.method === "POST" && url.pathname === "/print") {
        if (!String(req.headers["content-type"] ?? "").includes("application/json")) {
          responder(res, 415, { ok: false, error: "Mandá el ticket como JSON" }, cors);
          return;
        }
        let cuerpo;
        try {
          cuerpo = JSON.parse(await leerCuerpo(req));
        } catch (e) {
          responder(
            res,
            e.status ?? 400,
            { ok: false, error: e.status ? e.message : "El ticket no es un JSON válido" },
            cors,
          );
          return;
        }
        const pedida = String(cuerpo?.impresora_nombre ?? "").trim() || config.impresora;
        if (!String(pedida ?? "").trim()) {
          responder(
            res,
            400,
            {
              ok: false,
              error: "Falta el nombre de la impresora: cargalo en Configuración → Impresora",
            },
            cors,
          );
          return;
        }
        const interfaz = interfazDe(pedida, config);
        if (!interfaz) {
          responder(
            res,
            400,
            {
              ok: false,
              error:
                "El nombre de la impresora no es válido (sin comillas ni caracteres raros; una impresora de red tiene que estar en config.json del agente)",
            },
            cors,
          );
          return;
        }
        const papel = Number(cuerpo?.papel_mm ?? config.papel_mm) === 58 ? 58 : 80;
        if (cuerpo?.prueba === true) {
          await imprimir({
            tipo: "prueba",
            emisor: cuerpo.emisor ?? null,
            interfaz,
            papel_mm: papel,
          });
        } else {
          const e = cuerpo?.emision;
          if (!e || e.estado !== "autorizada" || !e.cae) {
            responder(
              res,
              400,
              { ok: false, error: "Solo se imprimen comprobantes autorizados (con CAE)" },
              cors,
            );
            return;
          }
          await imprimir({ tipo: "emision", emision: e, interfaz, papel_mm: papel });
        }
        responder(res, 200, { ok: true, impresora: interfaz }, cors);
        return;
      }
      responder(res, 404, { ok: false, error: "No existe" }, cors);
    } catch (error) {
      log(`Error al imprimir: ${error?.message ?? error}`);
      responder(
        res,
        500,
        { ok: false, error: `No se pudo imprimir: ${error?.message ?? error}` },
        cors,
      );
    }
  });
}
