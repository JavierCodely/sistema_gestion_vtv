import { test, beforeEach, afterEach } from "node:test";
import assert from "node:assert/strict";
import { crearNavegador } from "./_dom.js";

let nav;
beforeEach(() => {
  nav = crearNavegador();
});
afterEach(async () => {
  await nav.cerrar();
});

const esperar = (ms = 0) => new Promise((r) => setTimeout(r, ms));

/** API falsa: rutas → función(cuerpo) o valor. Anota los pedidos. */
function apiFalsa(rutas) {
  const pedidos = [];
  const responder = async (metodo, ruta, cuerpo) => {
    pedidos.push({ metodo, ruta, cuerpo });
    const clave = Object.keys(rutas).find((k) => {
      const [m, r] = k.split(" ");
      return m === metodo && (r.endsWith("*") ? ruta.startsWith(r.slice(0, -1)) : ruta === r);
    });
    if (!clave) throw new Error(`ruta no simulada: ${metodo} ${ruta}`);
    const v = rutas[clave];
    return typeof v === "function" ? v(cuerpo, ruta) : structuredClone(v);
  };
  return {
    pedidos,
    get: (r) => responder("GET", r),
    post: (r, c = {}) => responder("POST", r, c),
    put: (r, c = {}) => responder("PUT", r, c),
  };
}

function ctxDe(
  api,
  { ambiente = "homologacion", config = { impresora_modo: "navegador", papel_mm: 80 } } = {},
) {
  return {
    api,
    estado: () => ({ ambiente, falta: [] }),
    configuracion: async () => config,
    invalidarConfiguracion() {},
    recargarEstado: async () => ({ ambiente }),
    irA() {},
    ayuda() {},
  };
}

const venta = (id, precio) => ({
  id,
  fecha: "2026-12-09",
  creado_en: "2026-12-09T15:00:00Z",
  precio,
  servicio_nombre: "Auto",
  patente: `AA${id}`,
  vendedor_id: "u1",
  vendedor_nombre: "Cajero",
  caja_nombre: "Caja 1",
  medio: "efectivo",
  anulada: false,
  factura: null,
  nc: null,
});

test("Ventas: lista, total pedido a la API, Factura A bloqueada para consumidor final y facturar", async () => {
  const { montar } = await import("../../public/pantallas/ventas.js");
  const api = apiFalsa({
    "GET /api/vendedores": [{ id: "u1", nombre: "Cajero" }],
    "GET /api/ventas*": { ventas: [venta(1, 71000), venta(2, 45000)], siguiente: null },
    "POST /api/ventas/total": (c) => ({
      cantidad: c.venta_ids.length,
      total: 116000,
      neto: 95867.77,
      iva: 20132.23,
    }),
    "POST /api/facturas": (c) => ({
      emisiones: c.venta_ids.map((id) => ({
        id: 100 + id,
        tipo: "factura",
        clase: "B",
        cbte_tipo: 6,
        estado: "rechazada",
        pto_vta: 1,
        numero: null,
        total: 1,
        errores: [{ Code: 10016, Msg: "Fecha fuera de rango" }],
        explicacion: "La fecha no es válida.",
      })),
    }),
  });
  const contenedor = nav.document.createElement("div");
  nav.document.body.append(contenedor);
  await montar(contenedor, ctxDe(api));

  assert.ok(api.pedidos.some((p) => p.ruta.startsWith("/api/ventas?estado=sin_facturar")));
  const filas = contenedor.querySelectorAll("tbody tr");
  assert.equal(filas.length, 2);
  const boton = [...contenedor.querySelectorAll("button")].find((b) =>
    b.textContent.startsWith("Facturar"),
  );
  assert.equal(boton.disabled, true);

  // Elegir las dos ventas → el total lo calcula la API.
  for (const fila of filas) {
    const c = fila.querySelector("input[type=checkbox]");
    c.checked = true;
    c.dispatchEvent(new nav.window.Event("change"));
  }
  await esperar(300);
  const pedidoTotal = api.pedidos.find((p) => p.ruta === "/api/ventas/total");
  assert.deepEqual(pedidoTotal.cuerpo, { venta_ids: [1, 2] });
  assert.match(
    contenedor.querySelector(".total-seleccion").textContent,
    /2 ventas · Total \$ 116\.000,00/,
  );
  assert.equal(boton.textContent, "Facturar 2 ventas");

  // Factura A para consumidor final → mensaje claro.
  const radioA = contenedor.querySelector('input[value="A"]');
  radioA.checked = true;
  radioA.dispatchEvent(new nav.window.Event("change"));
  assert.match(
    contenedor.querySelector(".aviso-clase").textContent,
    /necesita un cliente con CUIT/,
  );
  const radioB = contenedor.querySelector('input[value="B"]');
  radioB.checked = true;
  radioB.dispatchEvent(new nav.window.Event("change"));
  assert.equal(contenedor.querySelector(".aviso-clase").textContent, "");

  // Agrupar y facturar (confirmando el diálogo).
  const agrupar = contenedor.querySelector('input[value="agrupar"]');
  assert.equal(agrupar.disabled, false);
  agrupar.checked = true;
  boton.click();
  await esperar();
  const confirmar = [...nav.document.querySelectorAll(".modal button")].find(
    (b) => b.textContent === "Sí, facturar",
  );
  assert.ok(confirmar, "pide confirmación");
  confirmar.click();
  await esperar(20);
  const facturar = api.pedidos.find((p) => p.ruta === "/api/facturas");
  assert.deepEqual(facturar.cuerpo, {
    venta_ids: [1, 2],
    cliente_id: null,
    clase: "B",
    agrupar: true,
  });
  const resultado = contenedor.querySelector(".resultado");
  assert.equal(resultado.dataset.estado, "rechazada");
  assert.match(resultado.textContent, /10016: Fecha fuera de rango/);
  assert.match(resultado.textContent, /La fecha no es válida/);
  assert.ok([...resultado.querySelectorAll("button")].some((b) => b.textContent === "Reintentar"));
});

test("Configuración: pasar a producción pide las dos confirmaciones y manda la frase exacta", async () => {
  const { montar, FRASE_PRODUCCION } = await import("../../public/pantallas/configuracion.js");
  let config = {
    cuit: "20123456786",
    razon_social: "X",
    ambiente: "homologacion",
    papel_mm: 80,
    impresora_modo: "navegador",
    punto_venta: 1,
  };
  const api = apiFalsa({
    "GET /api/certificados": {
      homologacion: {
        clave_generada: true,
        csr: true,
        certificado: true,
        cuit: "20123456786",
        vence: "2027-12-01",
        alias: "vtvprueba",
      },
      produccion: null,
    },
    "POST /api/configuracion/ambiente": (c) => (config = { ...config, ambiente: c.ambiente }),
  });
  const ctx = { ...ctxDe(api), configuracion: async () => config };
  const contenedor = nav.document.createElement("div");
  nav.document.body.append(contenedor);
  await montar(contenedor, ctx);

  assert.match(
    contenedor.textContent,
    /Certificado cargado \(CUIT 20123456786\), vence el 01\/12\/2027/,
  );
  assert.match(contenedor.textContent, /No se la mandes NUNCA a nadie/);
  const pasar = [...contenedor.querySelectorAll("button")].find(
    (b) => b.textContent === "Pasar a PRODUCCIÓN",
  );
  pasar.click();
  await esperar();
  assert.match(
    nav.document.querySelector(".modal").textContent,
    /Las facturas tendrán validez fiscal\. ¿Continuar\?/,
  );
  [...nav.document.querySelectorAll(".modal button")]
    .find((b) => b.textContent === "Sí, continuar")
    .click();
  await esperar();
  const input = nav.document.querySelector(".modal input");
  const aceptar = [...nav.document.querySelectorAll(".modal button")].find(
    (b) => b.textContent === "Pasar a PRODUCCIÓN",
  );
  input.value = "las facturas";
  aceptar.click();
  assert.match(nav.document.querySelector(".modal .error").textContent, /exactamente/);
  assert.equal(
    api.pedidos.some((p) => p.ruta === "/api/configuracion/ambiente"),
    false,
  );
  input.value = FRASE_PRODUCCION;
  aceptar.click();
  await esperar(10);
  const cambio = api.pedidos.find((p) => p.ruta === "/api/configuracion/ambiente");
  assert.deepEqual(cambio.cuerpo, {
    ambiente: "produccion",
    confirmacion: "Las facturas tendrán validez fiscal",
  });
  assert.ok(
    [...contenedor.querySelectorAll("button")].some((b) =>
      b.textContent.startsWith("Volver a homologación"),
    ),
  );
});

test("Verificar: junta los chequeos del servidor con el de la impresora y muestra la solución de cada ❌", async () => {
  const { montar } = await import("../../public/pantallas/verificar.js");
  const api = apiFalsa({
    "GET /api/errores-arca": [
      { codigo: 10016, titulo: "Fecha fuera de rango", explicacion: "x", solucion: "y" },
    ],
    "POST /api/verificacion": {
      chequeos: [
        {
          id: "certificado",
          titulo: "Certificado y clave",
          ok: true,
          detalle: "Bien",
          solucion: "",
        },
        {
          id: "wsaa",
          titulo: "Autenticación WSAA",
          ok: false,
          detalle: "Falló",
          solucion: "Autorizá wsfe en WSASS",
        },
      ],
    },
  });
  const contenedor = nav.document.createElement("div");
  nav.document.body.append(contenedor);
  await montar(contenedor, ctxDe(api));
  assert.match(contenedor.querySelector("table").textContent, /Fecha fuera de rango/);
  [...contenedor.querySelectorAll("button")]
    .find((b) => b.textContent.includes("Verificar todo"))
    .click();
  await esperar(10);
  const items = contenedor.querySelectorAll(".chequeo");
  assert.equal(items.length, 3, "2 del servidor + la impresora");
  assert.equal(items[2].dataset.id, "impresora");
  assert.match(contenedor.querySelector(".chequeo.mal").textContent, /Autorizá wsfe en WSASS/);
  assert.match(contenedor.textContent, /Hay 1 cosa para arreglar/);
});

test("Verificar en producción: no deja emitir facturas de prueba", async () => {
  const { montar } = await import("../../public/pantallas/verificar.js");
  const api = apiFalsa({ "GET /api/errores-arca": [] });
  const contenedor = nav.document.createElement("div");
  nav.document.body.append(contenedor);
  await montar(contenedor, ctxDe(api, { ambiente: "produccion" }));
  const b = [...contenedor.querySelectorAll("button")].find((x) =>
    x.textContent.includes("factura B de prueba"),
  );
  assert.equal(b.disabled, true);
});

test("Ventas: una venta con emisión en curso no se puede elegir y avisa; 'no_facturables' se avisa", async () => {
  const { montar } = await import("../../public/pantallas/ventas.js");
  const enCurso = { ...venta(3, 50000), emision_en_curso: { id: 9, estado: "a_confirmar" } };
  const api = apiFalsa({
    "GET /api/vendedores": [],
    "GET /api/ventas*": { ventas: [venta(1, 71000), venta(2, 45000), enCurso], siguiente: null },
    "POST /api/ventas/total": () => ({
      cantidad: 1,
      total: 71000,
      neto: 58677.69,
      iva: 12322.31,
      no_facturables: [2],
    }),
  });
  const contenedor = nav.document.createElement("div");
  nav.document.body.append(contenedor);
  await montar(contenedor, ctxDe(api));

  const filaCurso = contenedor.querySelector('tr[data-venta="3"]');
  assert.equal(filaCurso.querySelector("input[type=checkbox]").disabled, true);
  assert.match(filaCurso.textContent, /a confirmar: reintentala desde Historial/);

  // "Elegir todas" no incluye la que está en curso.
  const todas = contenedor.querySelector("thead input[type=checkbox]");
  todas.checked = true;
  todas.dispatchEvent(new nav.window.Event("change"));
  await esperar(300);
  assert.deepEqual(api.pedidos.find((p) => p.ruta === "/api/ventas/total").cuerpo, {
    venta_ids: [1, 2],
  });
  const aviso = contenedor.querySelector(".no-facturables");
  assert.match(aviso.textContent, /La venta N° 2 ya no se puede facturar/);
  aviso.querySelector("button").click();
  await esperar(300);
  assert.deepEqual(api.pedidos.filter((p) => p.ruta === "/api/ventas/total").at(-1).cuerpo, {
    venta_ids: [1],
  });
  assert.equal(contenedor.querySelector('tr[data-venta="2"] input').checked, false);
});

test("Ventas: 'una por venta' que se frena muestra qué se facturó, qué no y el error", async () => {
  const { montar } = await import("../../public/pantallas/ventas.js");
  const api = apiFalsa({
    "GET /api/vendedores": [],
    "GET /api/ventas*": { ventas: [venta(1, 100), venta(2, 200), venta(3, 300)], siguiente: null },
    "POST /api/ventas/total": (c) => ({
      cantidad: c.venta_ids.length,
      total: 600,
      neto: 495.87,
      iva: 104.13,
      no_facturables: [],
    }),
    "POST /api/facturas": () => ({
      emisiones: [
        {
          id: 11,
          tipo: "factura",
          clase: "B",
          cbte_tipo: 6,
          estado: "autorizada",
          pto_vta: 1,
          numero: 5,
          total: 100,
          cae: "76123456789012",
          cae_vto: "2026-12-20",
          venta_ids: [1],
          receptor: { doc_tipo: 99 },
        },
        {
          id: 12,
          tipo: "factura",
          clase: "B",
          cbte_tipo: 6,
          estado: "a_confirmar",
          pto_vta: 1,
          numero: 6,
          total: 200,
          venta_ids: [2],
          mensaje: "Tiempo de espera agotado",
        },
      ],
      error:
        "Se frenó en la venta N° 2: queda 1 venta sin facturar. Revisá el motivo y volvé a facturarlas.",
    }),
    "GET /api/emisiones/*": () => ({
      id: 11,
      tipo: "factura",
      clase: "B",
      cbte_tipo: 6,
      ambiente: "homologacion",
      total: 100,
      iva: 17.36,
      receptor: { doc_tipo: 99 },
      emisor: {},
    }),
  });
  const contenedor = nav.document.createElement("div");
  nav.document.body.append(contenedor);
  await montar(contenedor, ctxDe(api));
  const todas = contenedor.querySelector("thead input[type=checkbox]");
  todas.checked = true;
  todas.dispatchEvent(new nav.window.Event("change"));
  await esperar(300);
  [...contenedor.querySelectorAll("button")]
    .find((b) => b.textContent === "Facturar 3 ventas")
    .click();
  await esperar();
  [...nav.document.querySelectorAll(".modal button")]
    .find((b) => b.textContent === "Sí, facturar")
    .click();
  // Espera a que termine: la aprobada se pide para imprimir (happy-dom no imprime de verdad).
  for (let i = 0; i < 300 && !api.pedidos.some((p) => p.ruta === "/api/emisiones/11"); i++)
    await esperar(10);
  assert.ok(
    api.pedidos.some((p) => p.ruta === "/api/emisiones/11"),
    "imprime el ticket de la aprobada",
  );
  assert.ok(
    !api.pedidos.some((p) => p.ruta === "/api/emisiones/12"),
    "la no aprobada no se imprime",
  );
  const res = contenedor.querySelector(".resultados");
  assert.deepEqual(api.pedidos.find((p) => p.ruta === "/api/facturas").cuerpo.agrupar, false);
  assert.match(res.textContent, /Se frenó en la venta N° 2/);
  assert.match(
    res.querySelector(".resumen-facturacion").textContent,
    /Facturadas: N° 1.*Sin facturar: N° 2, N° 3/s,
  );
  const aConfirmar = res.querySelector('.resultado[data-estado="a_confirmar"]');
  assert.match(
    aConfirmar.textContent,
    /ARCA no respondió\. Tocá "Reintentar": no se va a facturar dos veces/,
  );
  assert.match(aConfirmar.textContent, /Tiempo de espera agotado/);
});

test("Configuración: 'Buscar impresoras' trae la lista del agente y deja elegir sin escribir el nombre", async () => {
  const { montar } = await import("../../public/pantallas/configuracion.js");
  const config = {
    cuit: "20123456786",
    razon_social: "X",
    ambiente: "homologacion",
    papel_mm: 80,
    impresora_modo: "agente",
    agente_url: "http://localhost:9100",
    punto_venta: 1,
  };
  const api = apiFalsa({ "GET /api/certificados": { homologacion: null, produccion: null } });
  const fetchOriginal = globalThis.fetch;
  const pedidos = [];
  let agenteCaido = true;
  globalThis.fetch = async (url, op) => {
    pedidos.push({ url, op });
    if (agenteCaido) throw new TypeError("Failed to fetch");
    return new Response(
      JSON.stringify({
        ok: true,
        impresoras: [
          { nombre: "POS-80", desconectada: false },
          { nombre: "Microsoft Print to PDF", desconectada: true },
        ],
        predeterminada: null,
        papel_mm: 80,
      }),
      { status: 200, headers: { "Content-Type": "application/json" } },
    );
  };
  try {
    const contenedor = nav.document.createElement("div");
    nav.document.body.append(contenedor);
    await montar(contenedor, { ...ctxDe(api), configuracion: async () => config });
    const buscar = contenedor.querySelector('[data-accion="buscar-impresoras"]');
    const estado = contenedor.querySelector('[data-estado="impresoras"]');

    // Agente apagado: explica cómo abrirlo.
    buscar.click();
    await esperar(10);
    assert.match(estado.textContent, /no responde.*npm start/);

    agenteCaido = false;
    buscar.click();
    await esperar(10);
    assert.equal(pedidos.at(-1).url, "http://localhost:9100/impresoras");
    assert.equal(pedidos.at(-1).op.headers["X-Agente-VTV"], "1");
    const botones = [...contenedor.querySelectorAll("[data-impresora]")];
    assert.deepEqual(
      botones.map((b) => b.dataset.impresora),
      ["POS-80", "Microsoft Print to PDF"],
    );
    assert.match(botones[1].textContent, /desconectada/);
    botones[0].click();
    const etiqueta = [...contenedor.querySelectorAll("label")].find(
      (l) => l.textContent === "Nombre de la impresora en Windows",
    );
    const nombre = contenedor.querySelector(`#${etiqueta.htmlFor}`);
    assert.equal(nombre.value, "POS-80");
    assert.equal(botones[0].getAttribute("aria-pressed"), "true");
    assert.match(estado.textContent, /Elegiste "POS-80"/);
  } finally {
    globalThis.fetch = fetchOriginal;
  }
});

test("Configuración: con otra dirección del agente, 'Buscar impresoras' pide guardar y al guardar se recarga la página (CSP)", async () => {
  const { montar } = await import("../../public/pantallas/configuracion.js");
  let config = {
    cuit: "20123456786",
    razon_social: "X",
    ambiente: "homologacion",
    papel_mm: 80,
    impresora_modo: "agente",
    agente_url: "http://localhost:9100",
    punto_venta: 1,
  };
  const api = apiFalsa({
    "GET /api/certificados": { homologacion: null, produccion: null },
    "PUT /api/configuracion": (c) => (config = { ...config, ...c }),
  });
  const fetchOriginal = globalThis.fetch;
  const pedidosAgente = [];
  globalThis.fetch = async (url) => {
    pedidosAgente.push(url);
    throw new TypeError("Failed to fetch");
  };
  let recargas = 0;
  let estadosRecargados = 0;
  try {
    const contenedor = nav.document.createElement("div");
    nav.document.body.append(contenedor);
    await montar(contenedor, {
      ...ctxDe(api),
      configuracion: async () => config,
      recargarEstado: async () => {
        estadosRecargados += 1;
        return { ambiente: "homologacion" };
      },
      recargarPagina: () => {
        recargas += 1;
      },
    });
    const etiqueta = [...contenedor.querySelectorAll("label")].find(
      (l) => l.textContent === "Dirección del agente",
    );
    const direccion = contenedor.querySelector(`#${etiqueta.htmlFor}`);
    const estado = contenedor.querySelector('[data-estado="impresoras"]');

    // Guardar sin cambiar la dirección: no recarga.
    const form = direccion.closest("form");
    form.dispatchEvent(new nav.window.Event("submit", { cancelable: true }));
    await esperar(10);
    assert.equal(recargas, 0);
    assert.equal(estadosRecargados, 1);

    // Dirección nueva sin guardar: no le pega al agente y explica qué hacer.
    direccion.value = "http://localhost:9200";
    contenedor.querySelector('[data-accion="buscar-impresoras"]').click();
    await esperar(10);
    assert.equal(pedidosAgente.length, 0);
    assert.match(estado.textContent, /tocá "Guardar" \(la página se recarga\)/);

    // Al guardarla, se recarga la página para que rija la CSP con la dirección nueva.
    form.dispatchEvent(new nav.window.Event("submit", { cancelable: true }));
    await esperar(10);
    assert.equal(config.agente_url, "http://localhost:9200");
    assert.equal(recargas, 1);
  } finally {
    globalThis.fetch = fetchOriginal;
  }
});
