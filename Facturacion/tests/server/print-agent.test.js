// Agente de impresión (print-agent): CORS, /estado, /print y armado del ticket ESC/POS.
// Sin impresora real: la impresión y el estado son funciones falsas, y el ticket se arma sobre un
// objeto que anota las órdenes (mismos métodos que node-thermal-printer).
import { test, before, after, describe } from "node:test";
import assert from "node:assert/strict";
import http from "node:http";
import { CABECERA_AGENTE, crearAgente, interfazDe } from "../../print-agent/agente.js";
import {
  argumentosPowershell,
  crearWindows,
  SCRIPT_LISTAR,
  SCRIPT_RAW,
} from "../../print-agent/windows-raw.js";
import {
  anchoDePapel,
  armarTicket,
  armarTicketPrueba,
  limpiarTexto,
  pesos,
  renglones,
} from "../../print-agent/ticket.js";

function grabador() {
  const ordenes = [];
  const texto = [];
  const p = new Proxy(
    {},
    {
      get(_obj, nombre) {
        if (nombre === "ordenes") return ordenes;
        if (nombre === "texto") return texto.join("\n");
        return (...args) => {
          ordenes.push([nombre, ...args]);
          if (nombre === "println") texto.push(args[0]);
          if (nombre === "leftRight") texto.push(`${args[0]} | ${args[1]}`);
        };
      },
    },
  );
  return p;
}

const EMISION = {
  id: 9,
  estado: "autorizada",
  tipo: "factura",
  cbte_tipo: 6,
  clase: "B",
  ambiente: "homologacion",
  numero_formateado: "00003-00000012",
  fecha: "2026-12-09",
  cae: "70000000000001",
  cae_vto: "2026-12-19",
  total: 12100,
  neto: 10000,
  iva: 2100,
  receptor: { doc_tipo: 99, doc_nro: 0, nombre: null, condicion_iva: "Consumidor Final" },
  emisor: {
    razon_social: "Planta VTV SA",
    cuit: "30712345675",
    domicilio: "Ruta 9 km 10",
    iibb: "901-1",
    inicio_actividades: "2020-01-01",
    condicion_iva: "IVA Responsable Inscripto",
  },
  items: [{ servicio_nombre: "VTV Auto particular", patente: "AA111AA", precio: 12100 }],
  qr_url: "https://www.arca.gob.ar/fe/qr/?p=eyJ2ZXIiOjF9",
};

describe("ticket ESC/POS", () => {
  test("Factura B: emisor, código, número, ítems, total, Ley 27.743, CAE, QR, prueba y corte", () => {
    const p = grabador();
    armarTicket(p, EMISION, { ancho: 48 });
    const t = p.texto;
    for (const esperado of [
      "Planta VTV SA",
      "CUIT 30-71234567-5",
      "FACTURA B",
      "Cod. 06",
      "Nro 00003-00000012",
      "Fecha 09/12/2026",
      "Cliente: Consumidor Final",
      "VTV Auto particular AA111AA | $ 12.100,00",
      "TOTAL | $ 12.100,00",
      "CAE: 70000000000001",
      "Vto. CAE: 19/12/2026",
    ]) {
      assert.ok(t.includes(esperado), `falta "${esperado}" en:\n${t}`);
    }
    assert.match(
      t,
      /Ley 27\.743\) - IVA\s+Contenido: \$ 2\.100,00|Ley 27\.743\) - IVA Contenido: \$ 2\.100,00/,
    );
    assert.match(t, /sin validez fiscal/);
    assert.doesNotMatch(t, /Neto gravado/);
    const qr = p.ordenes.find((o) => o[0] === "printQR");
    assert.equal(qr[1], EMISION.qr_url);
    assert.deepEqual(p.ordenes.at(-1), ["cut"]);
  });

  test("Factura A: neto + IVA 21 % + total, cliente con CUIT; NC con comprobante asociado", () => {
    const a = grabador();
    armarTicket(
      a,
      {
        ...EMISION,
        cbte_tipo: 1,
        clase: "A",
        ambiente: "produccion",
        receptor: {
          doc_tipo: 80,
          doc_nro: 30712345675,
          nombre: "Taller SRL",
          condicion_iva: "IVA Responsable Inscripto",
          domicilio: "Calle 1",
        },
      },
      { ancho: 48 },
    );
    assert.match(a.texto, /Neto gravado \| \$ 10\.000,00/);
    assert.match(a.texto, /IVA 21% \| \$ 2\.100,00/);
    assert.match(a.texto, /CUIT 30-71234567-5/);
    assert.match(a.texto, /Cliente: Taller SRL/);
    assert.doesNotMatch(a.texto, /27\.743|sin validez/);
    const nc = grabador();
    armarTicket(
      nc,
      {
        ...EMISION,
        cbte_tipo: 8,
        tipo: "nota_credito",
        asociada: { cbte_tipo: 6, numero_formateado: "00003-00000011" },
      },
      { ancho: 32 },
    );
    assert.match(nc.texto, /NOTA DE CREDITO B/);
    assert.match(nc.texto, /Cod\. 08/);
    assert.match(nc.texto.replaceAll("\n", " "), /Comprobante asociado: Factura B 00003-00000011/);
    assert.ok(nc.texto.split("\n").every((l) => l.length <= 32 || l.includes(" | ")));
  });

  test("solo autorizadas; ticket de prueba; ancho por papel; formato", () => {
    assert.throws(
      () => armarTicket(grabador(), { ...EMISION, estado: "rechazada", cae: null }),
      /autorizados/,
    );
    const p = grabador();
    armarTicketPrueba(p, EMISION.emisor, { ancho: 32 });
    assert.match(p.texto, /TICKET DE PRUEBA/);
    assert.match(p.texto, /58 mm/);
    assert.deepEqual(p.ordenes.at(-1), ["cut"]);
    assert.equal(anchoDePapel(80), 48);
    assert.equal(anchoDePapel(58), 32);
    assert.equal(anchoDePapel("x"), 48);
    assert.equal(pesos(1234567.5), "$ 1.234.567,50");
    assert.deepEqual(renglones("uno dos tres cuatro", 8), ["uno dos", "tres", "cuatro"]);
  });
});

describe("ticket: sin órdenes ESC/POS escondidas en los datos", () => {
  test("ESC, GS y otros controles de cualquier dato se imprimen como espacio", () => {
    const p = grabador();
    const ESC = String.fromCharCode(0x1b);
    const GS = String.fromCharCode(0x1d);
    armarTicket(p, {
      ...EMISION,
      emisor: { ...EMISION.emisor, razon_social: `Planta${ESC}@${GS}V${String.fromCharCode(0)}A` },
      receptor: {
        doc_tipo: 80,
        doc_nro: 30712345675,
        nombre: `X${ESC}p${String.fromCharCode(0x9b)}`,
        domicilio: `Calle${String.fromCharCode(0x7f)}1`,
      },
      items: [{ servicio_nombre: `VTV${GS}k`, patente: `AA${ESC}`, precio: 12100 }],
      qr_url: `${EMISION.qr_url}${ESC}i`,
    });
    for (const orden of p.ordenes) {
      for (const arg of orden.slice(1)) {
        if (typeof arg === "string") {
          assert.doesNotMatch(arg, /\p{Cc}/u, `control en ${orden[0]}: ${JSON.stringify(arg)}`);
        }
      }
    }
    assert.match(p.texto, /Planta @ V A/);
    assert.equal(limpiarTexto(`a${ESC}b\nc`), "a b c");
  });
});

describe("Windows: nunca se arma código de PowerShell con datos", () => {
  const COMILLA = String.fromCharCode(0x2018);
  const MALICIOSO = `POS${COMILLA}; Start-Process calc; ${COMILLA}`;

  function ejecutorFalso(impresoras) {
    const llamadas = [];
    return {
      llamadas,
      ejecutar: async (script, argumentos) => {
        llamadas.push({ script, argumentos });
        return script === SCRIPT_LISTAR ? JSON.stringify(impresoras) : "7";
      },
    };
  }

  test("estado: lista todas sin argumentos y filtra en Node (el nombre no llega a PowerShell)", async () => {
    const f = ejecutorFalso([
      { Name: "POS-80", PrinterStatus: 0, WorkOffline: null },
      { Name: "Apagada", PrinterStatus: 128, WorkOffline: null },
    ]);
    const w = crearWindows({ ejecutar: f.ejecutar });
    assert.deepEqual(await w.estado("POS-80"), { ok: true });
    assert.match((await w.estado("Apagada")).error, /desconectada/);
    assert.match((await w.estado(MALICIOSO)).error, /No hay ninguna impresora/);
    assert.ok(f.llamadas.every((l) => l.script === SCRIPT_LISTAR && l.argumentos.length === 0));
  });

  test("enviar: el nombre va como un argumento suelto de -File (nunca -Command)", async () => {
    const f = ejecutorFalso([]);
    const w = crearWindows({ ejecutar: f.ejecutar });
    await w.enviar(MALICIOSO, Buffer.from([0x1b, 0x40]), "Comprobante");
    const { script, argumentos } = f.llamadas[0];
    assert.equal(script, SCRIPT_RAW);
    assert.equal(argumentos[argumentos.indexOf("-Impresora") + 1], MALICIOSO);
    const argv = argumentosPowershell(script, argumentos);
    assert.ok(!argv.includes("-Command"));
    assert.equal(argv[argv.indexOf("-File") + 1], SCRIPT_RAW);
    // El driver de node-thermal-printer usa el mismo camino.
    const resultado = await new Promise((resolve, reject) =>
      w.driver.printDirect({
        data: Buffer.from("x"),
        printer: "POS-80",
        docname: "T",
        success: resolve,
        error: reject,
      }),
    );
    assert.equal(resultado, "7");
  });

  test("interfazDe rechaza comillas tipográficas, controles, '-', 'auto' y tcp:// fuera de config", () => {
    const config = { impresora: "POS-80", impresoras_red: ["tcp://192.168.0.50:9100"] };
    assert.equal(interfazDe(MALICIOSO, config), null);
    assert.equal(interfazDe(`POS${String.fromCharCode(0x201c)}x`, config), null);
    assert.equal(interfazDe(`POS${String.fromCharCode(10)}x`, config), null);
    assert.equal(interfazDe('POS"x', config), null);
    assert.equal(interfazDe("-Archivo", config), null);
    assert.equal(interfazDe("auto", config), null);
    assert.equal(interfazDe("tcp://10.0.0.9:9100", config), null);
    assert.equal(interfazDe("tcp://192.168.0.50:9100", config), "tcp://192.168.0.50:9100");
    assert.equal(interfazDe("POS-80", config), "printer:POS-80");
    assert.equal(interfazDe("printer:EPSON TM-T20", config), "printer:EPSON TM-T20");
    assert.equal(interfazDe("", config), null);
  });
});

describe("servidor del agente", () => {
  let servidor;
  let url;
  let puerto;
  const impresos = [];
  const consultados = [];
  let estadoImpresora = { ok: true };
  let listaRota = false;

  before(async () => {
    servidor = crearAgente({
      config: {
        origenes: ["http://localhost:3000"],
        impresora: "POS-80",
        impresoras_red: ["tcp://10.0.0.5:9100"],
        papel_mm: 80,
      },
      imprimir: async (pedido) => {
        if (pedido.interfaz === "printer:Rota") throw new Error("sin papel");
        impresos.push(pedido);
      },
      estado: async (interfaz) => {
        consultados.push(interfaz);
        return estadoImpresora;
      },
      listar: async () => {
        if (listaRota) throw new Error("PowerShell falló");
        return [
          { nombre: "POS-80", desconectada: false },
          { nombre: "Microsoft Print to PDF", desconectada: true },
          { nombre: "-Rara", desconectada: false },
        ];
      },
    });
    await new Promise((r) => servidor.listen(0, "127.0.0.1", r));
    puerto = servidor.address().port;
    url = `http://127.0.0.1:${puerto}`;
  });
  after(() => new Promise((r) => servidor.close(r)));

  const APP = { Origin: "http://localhost:3000", [CABECERA_AGENTE]: "1" };
  const JSON_APP = { ...APP, "Content-Type": "application/json" };

  /** Pedido crudo (fetch no deja cambiar Host). */
  function crudo({ metodo = "GET", ruta = "/estado", cabeceras = {} }) {
    return new Promise((resolve, reject) => {
      const req = http.request(
        { host: "127.0.0.1", port: puerto, method: metodo, path: ruta, headers: cabeceras },
        (res) => {
          let cuerpo = "";
          res.on("data", (c) => (cuerpo += c));
          res.on("end", () => resolve({ status: res.statusCode, cuerpo }));
        },
      );
      req.on("error", reject);
      req.end();
    });
  }

  test("la cabecera se llama X-Agente-VTV", () => {
    assert.equal(CABECERA_AGENTE, "X-Agente-VTV");
  });

  test("preflight CORS del POST JSON solo para la app, con la cabecera propia", async () => {
    const ok = await fetch(`${url}/print`, {
      method: "OPTIONS",
      headers: {
        Origin: "http://localhost:3000",
        "Access-Control-Request-Method": "POST",
        "Access-Control-Request-Headers": "content-type,x-agente-vtv",
      },
    });
    assert.equal(ok.status, 204);
    assert.equal(ok.headers.get("access-control-allow-origin"), "http://localhost:3000");
    assert.match(ok.headers.get("access-control-allow-headers"), /Content-Type/i);
    assert.match(ok.headers.get("access-control-allow-headers"), /X-Agente-VTV/i);
    assert.match(ok.headers.get("access-control-allow-methods"), /POST/);
    const otra = await fetch(`${url}/print`, {
      method: "OPTIONS",
      headers: { Origin: "http://malo.example" },
    });
    assert.equal(otra.status, 403);
    assert.equal(otra.headers.get("access-control-allow-origin"), null);
    const post = await fetch(`${url}/print`, {
      method: "POST",
      headers: { ...JSON_APP, Origin: "http://malo.example" },
      body: JSON.stringify({ emision: EMISION }),
    });
    assert.equal(post.status, 403);
    assert.equal(impresos.length, 0);
  });

  test("sin Origin, sin X-Agente-VTV o con otro Host: 403 y no se consulta ni imprime nada", async () => {
    const antes = consultados.length;
    assert.equal(
      (await fetch(`${url}/estado`, { headers: { [CABECERA_AGENTE]: "1" } })).status,
      403,
    );
    assert.equal(
      (await fetch(`${url}/estado`, { headers: { Origin: "http://localhost:3000" } })).status,
      403,
    );
    const sinCabecera = await fetch(`${url}/print`, {
      method: "POST",
      headers: { Origin: "http://localhost:3000", "Content-Type": "application/json" },
      body: JSON.stringify({ emision: EMISION }),
    });
    assert.equal(sinCabecera.status, 403);
    const rebinding = await crudo({ cabeceras: { ...APP, Host: `malo.example:${puerto}` } });
    assert.equal(rebinding.status, 403);
    assert.match(rebinding.cuerpo, /Host/);
    const otroPuerto = await crudo({ cabeceras: { ...APP, Host: "localhost:1" } });
    assert.equal(otroPuerto.status, 403);
    const localhost = await crudo({ cabeceras: { ...APP, Host: `localhost:${puerto}` } });
    assert.equal(localhost.status, 200);
    assert.equal(consultados.length, antes + 1);
    assert.equal(impresos.length, 0);
  });

  test("GET /estado: siempre la impresora de config.json (ignora ?impresora=)", async () => {
    const r = await fetch(`${url}/estado`, { headers: APP });
    assert.deepEqual(await r.json(), { ok: true, impresora: "printer:POS-80" });
    assert.equal(r.headers.get("access-control-allow-origin"), "http://localhost:3000");
    const COMILLA = String.fromCharCode(0x2018);
    const inyectada = await fetch(
      `${url}/estado?impresora=${encodeURIComponent(`x${COMILLA}; calc; ${COMILLA}`)}`,
      { headers: APP },
    );
    assert.equal((await inyectada.json()).impresora, "printer:POS-80");
    assert.equal(consultados.at(-1), "printer:POS-80");
    estadoImpresora = { ok: false, error: "Sin papel" };
    assert.deepEqual(await (await fetch(`${url}/estado`, { headers: APP })).json(), {
      ok: false,
      impresora: "printer:POS-80",
      error: "Sin papel",
    });
    estadoImpresora = { ok: true };
  });

  test("GET /impresoras: las de Windows que se pueden usar por nombre; solo para la app", async () => {
    const r = await fetch(`${url}/impresoras`, { headers: APP });
    assert.equal(r.status, 200);
    const datos = await r.json();
    assert.deepEqual(datos.impresoras, [
      { nombre: "POS-80", desconectada: false },
      { nombre: "Microsoft Print to PDF", desconectada: true },
    ]);
    assert.equal(datos.predeterminada, "POS-80");
    assert.equal(datos.papel_mm, 80);
    assert.equal(r.headers.get("access-control-allow-origin"), "http://localhost:3000");
    // Sin la cabecera propia u otra página: nada.
    const sinCabecera = await fetch(`${url}/impresoras`, {
      headers: { Origin: "http://localhost:3000" },
    });
    assert.equal(sinCabecera.status, 403);
    const otra = await fetch(`${url}/impresoras`, {
      headers: { Origin: "http://malo.example", "X-Agente-VTV": "1" },
    });
    assert.equal(otra.status, 403);
    // Si Windows no responde: error claro, sin detalles internos.
    listaRota = true;
    try {
      const rota = await fetch(`${url}/impresoras`, { headers: APP });
      assert.equal(rota.status, 500);
      const cuerpo = await rota.json();
      assert.match(cuerpo.error, /No se pudo leer la lista de impresoras/);
      assert.doesNotMatch(cuerpo.error, /PowerShell/);
    } finally {
      listaRota = false;
    }
  });

  test("GET /impresoras en un agente sin lista: 501", async () => {
    const otro = crearAgente({
      config: { origenes: ["http://localhost:3000"] },
      imprimir: async () => {},
      estado: async () => ({ ok: true }),
    });
    await new Promise((r) => otro.listen(0, "127.0.0.1", r));
    try {
      const r = await fetch(`http://127.0.0.1:${otro.address().port}/impresoras`, {
        headers: APP,
      });
      assert.equal(r.status, 501);
    } finally {
      await new Promise((r) => otro.close(r));
    }
  });

  test("POST /print: emisión con papel e impresora de la app; prueba; errores", async () => {
    const r = await fetch(`${url}/print`, {
      method: "POST",
      headers: JSON_APP,
      body: JSON.stringify({
        emision: EMISION,
        papel_mm: 58,
        impresora_nombre: "tcp://10.0.0.5:9100",
      }),
    });
    assert.equal(r.status, 200);
    assert.deepEqual(await r.json(), { ok: true, impresora: "tcp://10.0.0.5:9100" });
    assert.deepEqual(impresos.at(-1), {
      tipo: "emision",
      emision: EMISION,
      interfaz: "tcp://10.0.0.5:9100",
      papel_mm: 58,
    });

    const prueba = await fetch(`${url}/print`, {
      method: "POST",
      headers: JSON_APP,
      body: JSON.stringify({ prueba: true, emisor: EMISION.emisor, papel_mm: 80 }),
    });
    assert.equal(prueba.status, 200);
    assert.equal(impresos.at(-1).tipo, "prueba");
    assert.equal(impresos.at(-1).interfaz, "printer:POS-80");

    const cuantos = impresos.length;
    const sinCae = await fetch(`${url}/print`, {
      method: "POST",
      headers: JSON_APP,
      body: JSON.stringify({ emision: { ...EMISION, estado: "a_confirmar", cae: null } }),
    });
    assert.equal(sinCae.status, 400);
    const roto = await fetch(`${url}/print`, { method: "POST", headers: JSON_APP, body: "{" });
    assert.equal(roto.status, 400);
    const COMILLA = String.fromCharCode(0x2018);
    for (const nombre of [
      `POS${COMILLA}; Start-Process calc; ${COMILLA}`,
      "tcp://10.9.9.9:9100",
      `POS${String.fromCharCode(27)}`,
    ]) {
      const malo = await fetch(`${url}/print`, {
        method: "POST",
        headers: JSON_APP,
        body: JSON.stringify({ emision: EMISION, impresora_nombre: nombre }),
      });
      assert.equal(malo.status, 400, nombre);
      assert.match((await malo.json()).error, /no es válido/);
    }
    assert.equal(impresos.length, cuantos);
    const falla = await fetch(`${url}/print`, {
      method: "POST",
      headers: JSON_APP,
      body: JSON.stringify({ emision: EMISION, impresora_nombre: "Rota" }),
    });
    assert.equal(falla.status, 500);
    assert.match((await falla.json()).error, /sin papel/);
    assert.equal((await fetch(`${url}/otra`, { headers: APP })).status, 404);
  });
});
