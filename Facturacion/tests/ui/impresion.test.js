import { test } from "node:test";
import assert from "node:assert/strict";
import {
  imprimirEmision,
  imprimirPrueba,
  verificarImpresora,
  urlAgente,
  imprimirEnNavegador,
  listarImpresoras,
  CABECERA_AGENTE,
} from "../../public/impresion.js";
import { respuesta, crearNavegador } from "./_dom.js";

const emision = {
  id: 7,
  tipo: "factura",
  clase: "B",
  cbte_tipo: 6,
  ambiente: "homologacion",
  pto_vta: 1,
  numero: 1,
  fecha: "2026-12-09",
  total: 121,
  neto: 100,
  iva: 21,
  cae: "1",
  cae_vto: "2026-12-19",
  receptor: { doc_tipo: 99 },
  emisor: { razon_social: "X" },
};

function navegadorFalso() {
  const llamadas = [];
  return { llamadas, imprimirEnNavegador: async (html) => llamadas.push(html) };
}

test("opción A (navegador): arma el ticket y no llama al agente", async () => {
  const nav = navegadorFalso();
  let llamoRed = false;
  const r = await imprimirEmision(
    emision,
    { impresora_modo: "navegador", papel_mm: 58 },
    {
      ...nav,
      fetch: async () => {
        llamoRed = true;
      },
    },
  );
  assert.deepEqual(r, { modo: "navegador", aviso: null });
  assert.equal(llamoRed, false);
  assert.equal(nav.llamadas.length, 1);
  assert.match(nav.llamadas[0], /size: 58mm auto/);
});

test("opción B (agente): manda la emisión en JSON a <agente>/print", async () => {
  const nav = navegadorFalso();
  const pedidos = [];
  const r = await imprimirEmision(
    emision,
    {
      impresora_modo: "agente",
      agente_url: "http://localhost:9100/",
      papel_mm: 80,
      impresora_nombre: "POS-80",
    },
    {
      ...nav,
      fetch: async (url, op) => {
        pedidos.push({ url, op });
        return respuesta(200, { ok: true });
      },
    },
  );
  assert.deepEqual(r, { modo: "agente", aviso: null });
  assert.equal(nav.llamadas.length, 0);
  assert.equal(pedidos[0].url, "http://localhost:9100/print");
  assert.equal(pedidos[0].op.method, "POST");
  const cuerpo = JSON.parse(pedidos[0].op.body);
  assert.equal(cuerpo.emision.id, 7);
  assert.equal(cuerpo.papel_mm, 80);
  assert.equal(cuerpo.impresora_nombre, "POS-80");
  assert.ok(pedidos[0].op.signal, "lleva un tiempo límite");
  // Sin la cabecera propia el agente responde 403 (print-agent/agente.js).
  assert.equal(pedidos[0].op.headers["X-Agente-VTV"], "1");
});

test("respaldo B → A: si el agente no responde, imprime con el navegador y avisa", async () => {
  const nav = navegadorFalso();
  const r = await imprimirEmision(
    emision,
    { impresora_modo: "agente" },
    {
      ...nav,
      fetch: async () => {
        throw new TypeError("Failed to fetch");
      },
    },
  );
  assert.equal(r.modo, "navegador");
  assert.match(r.aviso, /no responde en http:\/\/localhost:9100.*opción A/);
  assert.equal(nav.llamadas.length, 1);
});

test("respaldo B → A: si el agente responde con error, también", async () => {
  const nav = navegadorFalso();
  const r = await imprimirEmision(
    emision,
    { impresora_modo: "agente" },
    { ...nav, fetch: async () => respuesta(500, { error: "Sin papel" }) },
  );
  assert.equal(r.modo, "navegador");
  assert.match(r.aviso, /Sin papel/);
});

test("respaldo B → A: si el agente tarda más que el límite, corta y usa el navegador", async () => {
  const nav = navegadorFalso();
  const lento = (url, op) =>
    new Promise((_, rechazar) =>
      op.signal.addEventListener("abort", () => rechazar(new Error("abortado"))),
    );
  const inicio = Date.now();
  const r = await imprimirEmision(
    emision,
    { impresora_modo: "agente" },
    { ...nav, fetch: lento, esperaMs: 50 },
  );
  assert.equal(r.modo, "navegador");
  assert.ok(Date.now() - inicio < 2000);
});

test("ticket de prueba con el agente caído también cae al navegador", async () => {
  const nav = navegadorFalso();
  const r = await imprimirPrueba(
    "<html></html>",
    { impresora_modo: "agente" },
    {
      ...nav,
      fetch: async () => {
        throw new Error("x");
      },
    },
  );
  assert.equal(r.modo, "navegador");
  assert.deepEqual(nav.llamadas, ["<html></html>"]);
});

test("urlAgente normaliza la dirección", () => {
  assert.equal(urlAgente({}), "http://localhost:9100");
  assert.equal(urlAgente({ agente_url: "http://localhost:9100/print" }), "http://localhost:9100");
  assert.equal(urlAgente({ agente_url: "http://192.168.0.5:9100/" }), "http://192.168.0.5:9100");
});

test("verificarImpresora: agente ok, agente caído y modo navegador", async () => {
  const ok = await verificarImpresora(
    { impresora_modo: "agente" },
    {
      fetch: async (url) =>
        url.endsWith("/estado")
          ? respuesta(200, { ok: true, impresora: "POS-80" })
          : respuesta(404, {}),
    },
  );
  assert.equal(ok.ok, true);
  assert.match(ok.detalle, /POS-80/);
  const caido = await verificarImpresora(
    { impresora_modo: "agente" },
    {
      fetch: async () => {
        throw new Error("x");
      },
    },
  );
  assert.equal(caido.ok, false);
  assert.match(caido.solucion, /print-agent/);
  const sinPapel = await verificarImpresora(
    { impresora_modo: "agente" },
    { fetch: async () => respuesta(200, { ok: false, error: "sin papel" }) },
  );
  assert.equal(sinPapel.ok, false);
  assert.match(sinPapel.detalle, /sin papel/);
  const navegador = await verificarImpresora({ impresora_modo: "navegador" });
  assert.equal(navegador.ok, true);
  assert.match(navegador.detalle, /ticket de prueba/);
});

test("imprimirEnNavegador: carga el ticket en un iframe oculto y llama a print() con todo cargado", async () => {
  const nav = crearNavegador();
  try {
    const html = "<!doctype html><html><body><p id='t'>TICKET</p></body></html>";
    let impreso = null;
    // happy-dom no imprime: se intercepta print() de la ventana del iframe antes de que cargue.
    const promesa = imprimirEnNavegador(html, { documento: nav.document, quitarEnMs: 10 });
    const marco = nav.document.querySelector("iframe");
    assert.ok(marco, "crea el iframe");
    assert.equal(marco.getAttribute("aria-hidden"), "true");
    marco.contentWindow.print = () =>
      (impreso = marco.contentWindow.document.getElementById("t")?.textContent);
    await promesa;
    assert.equal(impreso, "TICKET");
    await new Promise((r) => setTimeout(r, 30));
    assert.equal(nav.document.querySelector("iframe"), null, "después lo quita");
  } finally {
    await nav.cerrar();
  }
});

test("todo pedido al agente lleva la cabecera X-Agente-VTV", async () => {
  const cabeceras = [];
  const fetch = async (url, op) => {
    cabeceras.push(op.headers?.["X-Agente-VTV"]);
    return url.endsWith("/impresoras")
      ? respuesta(200, { ok: true, impresoras: [{ nombre: "POS-80", desconectada: false }] })
      : respuesta(200, { ok: true });
  };
  const config = { impresora_modo: "agente" };
  await imprimirPrueba("<p>x</p>", config, { fetch, imprimirEnNavegador: async () => {} });
  await verificarImpresora(config, { fetch });
  await verificarImpresora({ ...config, impresora_nombre: "POS-80" }, { fetch });
  await listarImpresoras(config, { fetch });
  assert.deepEqual(CABECERA_AGENTE, { "X-Agente-VTV": "1" });
  assert.deepEqual(cabeceras, ["1", "1", "1", "1"]);
});

test("listarImpresoras: lista, agente caído y agente viejo", async () => {
  const pedidos = [];
  const r = await listarImpresoras(
    { agente_url: "http://localhost:9100/" },
    {
      fetch: async (url) => {
        pedidos.push(url);
        return respuesta(200, {
          ok: true,
          impresoras: [
            { nombre: "POS-80", desconectada: false },
            { nombre: "Microsoft Print to PDF", desconectada: true },
          ],
          predeterminada: null,
          papel_mm: 58,
        });
      },
    },
  );
  assert.equal(pedidos[0], "http://localhost:9100/impresoras");
  assert.deepEqual(r.impresoras[1], { nombre: "Microsoft Print to PDF", desconectada: true });
  assert.equal(r.papel_mm, 58);
  await assert.rejects(
    listarImpresoras(
      {},
      {
        fetch: async () => {
          throw new TypeError("Failed to fetch");
        },
      },
    ),
    (e) => e.agenteCaido === true && /no responde/.test(e.message),
  );
  await assert.rejects(
    listarImpresoras({}, { fetch: async () => respuesta(404, {}) }),
    /versión vieja/,
  );
});

test("verificarImpresora con la impresora elegida en la app: la busca en la lista de Windows", async () => {
  const lista = (impresoras) => async (url) =>
    url.endsWith("/impresoras") ? respuesta(200, { ok: true, impresoras }) : respuesta(404, {});
  const config = { impresora_modo: "agente", impresora_nombre: "POS-80" };
  const ok = await verificarImpresora(config, {
    fetch: lista([{ nombre: "POS-80", desconectada: false }]),
  });
  assert.equal(ok.ok, true);
  assert.match(ok.detalle, /POS-80.*lista/);
  const falta = await verificarImpresora(config, { fetch: lista([{ nombre: "Otra" }]) });
  assert.equal(falta.ok, false);
  assert.match(falta.solucion, /Buscar impresoras/);
  const apagada = await verificarImpresora(config, {
    fetch: lista([{ nombre: "POS-80", desconectada: true }]),
  });
  assert.equal(apagada.ok, false);
  assert.match(apagada.detalle, /desconectada/);
  const caido = await verificarImpresora(config, {
    fetch: async () => {
      throw new TypeError("x");
    },
  });
  assert.equal(caido.ok, false);
  assert.match(caido.solucion, /npm start/);
});
