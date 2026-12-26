// Empresas (migración 73): estado de cada empresa, sus facturas A y "Facturar sus ventas"; Ventas con
// #/ventas?empresa=N elige todas las de esa empresa y avisa que la factura queda en "Facturas A".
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

const ctxDe = (api, extra = {}) => ({
  api,
  estado: () => ({ ambiente: "homologacion", falta: [] }),
  configuracion: async () => ({ impresora_modo: "navegador", papel_mm: 80 }),
  invalidarConfiguracion() {},
  recargarEstado: async () => ({ ambiente: "homologacion" }),
  irA() {},
  ayuda() {},
  parametro: () => null,
  ...extra,
});

const empresa = (id, cambios = {}) => ({
  id,
  razon_social: `Empresa ${id} SA`,
  cuit: "30711111111",
  activa: true,
  cliente_id: 12,
  sin_facturar: { cantidad: 2, total: 24200 },
  pendientes: { cantidad: 3, total: 36300 },
  facturas_cantidad: 1,
  ultima_venta: "2026-12-23T15:00:00Z",
  facturas: null,
  ...cambios,
});

const factura = (id, cambios = {}) => ({
  id,
  numero: "A 00003-00000001",
  fecha: "2026-12-23",
  total: 12100,
  pendiente: 12100,
  cantidad_ventas: 1,
  estado: "pendiente",
  depositada_en: null,
  emitida_en_arca: true,
  homologacion: true,
  ...cambios,
});

async function montarEmpresas(api, ctx = ctxDe(api)) {
  const { montar } = await import("../../public/pantallas/empresas.js");
  const contenedor = nav.document.createElement("div");
  nav.document.body.append(contenedor);
  await montar(contenedor, ctx);
  return contenedor;
}

test("estadoFacturaA y cantidadYTotal", async () => {
  const { estadoFacturaA, cantidadYTotal } = await import("../../public/pantallas/empresas.js");
  assert.deepEqual(estadoFacturaA(factura(1)), {
    texto: "Pendiente de depósito · $ 12.100,00",
    color: "amarillo",
  });
  assert.equal(
    estadoFacturaA(factura(1, { estado: "pagada", depositada_en: "2026-12-24T10:00:00Z" })).texto,
    "Depositada",
  );
  assert.equal(estadoFacturaA(factura(1, { estado: "pagada" })).texto, "Cobrada");
  assert.equal(estadoFacturaA(factura(1, { estado: "sin_ventas" })).color, "gris");
  assert.equal(cantidadYTotal({ cantidad: 0, total: 0 }), "—");
  assert.equal(cantidadYTotal({ cantidad: 1, total: 12100 }), "1 venta · $ 12.100,00");
});

test("lista las empresas con su estado y busca", async () => {
  const api = apiFalsa({
    "GET /api/empresas*": (_c, ruta) => ({
      empresas: ruta.includes("buscar=")
        ? [empresa(4)]
        : [empresa(3), empresa(4, { sin_facturar: { cantidad: 0, total: 0 } })],
    }),
  });
  const c = await montarEmpresas(api);
  const filas = c.querySelectorAll("tbody tr");
  assert.equal(filas.length, 2);
  assert.match(filas[0].textContent, /Empresa 3 SA/);
  assert.match(filas[0].textContent, /CUIT 30-71111111-1/);
  assert.match(filas[0].textContent, /2 ventas · \$ 24\.200,00/);
  assert.match(filas[1].textContent, /—/);
  assert.match(
    c.querySelector(".estado-lista").textContent,
    /2 empresas · 1 con ventas sin facturar/,
  );

  const buscar = c.querySelector("input[type=search]");
  buscar.value = "Empresa 4";
  buscar.dispatchEvent(new nav.window.Event("input"));
  await esperar(350);
  assert.ok(api.pedidos.some((p) => p.ruta === "/api/empresas?buscar=Empresa+4"));
  assert.equal(c.querySelectorAll("tbody tr").length, 1);
});

test("elegir una empresa muestra sus facturas A y lleva a facturar sus ventas", async () => {
  const idas = [];
  const api = apiFalsa({
    "GET /api/empresas/3": empresa(3, {
      facturas: [
        factura(10),
        factura(11, {
          numero: "0001-55",
          estado: "pagada",
          depositada_en: "2026-12-20T10:00:00Z",
          emitida_en_arca: false,
          homologacion: false,
        }),
      ],
    }),
    "GET /api/empresas*": { empresas: [empresa(3)] },
  });
  const c = await montarEmpresas(api, ctxDe(api, { irA: (r) => idas.push(r) }));
  c.querySelector('tr[data-empresa="3"]').click();
  await esperar(10);
  const panel = c.querySelector(".panel-empresa");
  assert.match(panel.querySelector("h2").textContent, /Empresa 3 SA/);
  assert.match(panel.textContent, /ya es cliente de facturación/);
  const items = panel.querySelectorAll("li[data-factura]");
  assert.equal(items.length, 2);
  assert.match(items[0].textContent, /Factura A 00003-00000001/);
  assert.match(items[0].textContent, /De prueba \(homologación\)/);
  assert.match(items[0].textContent, /Pendiente de depósito · \$ 12\.100,00/);
  assert.match(items[0].textContent, /emitida desde esta app/);
  assert.match(items[1].textContent, /Depositada/);
  assert.match(items[1].textContent, /cargada por el administrador/);
  assert.match(panel.textContent, /El depósito lo marca el administrador/);

  const boton = [...panel.querySelectorAll("button")].find((b) =>
    b.textContent.startsWith("Facturar sus"),
  );
  assert.equal(boton.textContent, "Facturar sus 2 ventas");
  boton.click();
  assert.deepEqual(idas, ["ventas?empresa=3"]);
});

test("una empresa sin ventas sin facturar no ofrece facturar; si falla la lectura lo dice", async () => {
  let falla = false;
  const api = apiFalsa({
    "GET /api/empresas/3": () => {
      if (falla) throw new Error("sin conexión");
      return empresa(3, { sin_facturar: { cantidad: 0, total: 0 }, facturas: [] });
    },
    "GET /api/empresas*": { empresas: [empresa(3)] },
  });
  const c = await montarEmpresas(api);
  c.querySelector('tr[data-empresa="3"]').click();
  await esperar(10);
  const panel = c.querySelector(".panel-empresa");
  assert.match(panel.textContent, /No tiene ventas sin facturar/);
  assert.match(panel.textContent, /Todavía no tiene facturas A/);
  assert.equal(
    [...panel.querySelectorAll("button")].some((b) => b.textContent.startsWith("Facturar")),
    false,
  );
  falla = true;
  c.querySelector('tr[data-empresa="3"]').click();
  await esperar(10);
  assert.match(panel.textContent, /No se pudo leer la empresa: sin conexión/);
});

// --- Ventas con #/ventas?empresa=N ------------------------------------------------------------------
const SUR = { id: 3, razon_social: "Transportes del Sur SA", cuit: "30711111111", cliente_id: 12 };
const clienteSur = {
  id: 12,
  nombre: "Transportes del Sur SA",
  doc_tipo: 80,
  doc_nro: 30711111111,
  condicion_iva_id: 1,
  activo: true,
};
const ventaSur = (id, cambios = {}) => ({
  id,
  fecha: "2026-12-23",
  creado_en: "2026-12-23T15:00:00Z",
  precio: 12100,
  servicio_nombre: "Auto",
  patente: `AA${id}`,
  vendedor_id: "u1",
  vendedor_nombre: "Cajero",
  caja_nombre: "Caja 1",
  medio: "transferencia",
  anulada: false,
  factura: null,
  nc: null,
  emision_en_curso: null,
  cliente_transferencia: "empresa",
  empresa: { ...SUR },
  factura_a: null,
  ...cambios,
});

test("Ventas de una empresa: elige todas, una sola factura, y avisa que queda en Facturas A", async () => {
  const api = apiFalsa({
    "GET /api/vendedores": [],
    "GET /api/ventas*": {
      ventas: [ventaSur(1), ventaSur(2, { factura_a: { id: 7, numero: null, depositada: false } })],
      siguiente: null,
    },
    "GET /api/clientes*": { clientes: [clienteSur], siguiente: null },
    "POST /api/ventas/total": (cuerpo) => ({
      cantidad: cuerpo.venta_ids.length,
      total: 12100 * cuerpo.venta_ids.length,
      neto: 10000 * cuerpo.venta_ids.length,
      iva: 2100 * cuerpo.venta_ids.length,
      no_facturables: [],
    }),
    "POST /api/facturas": (cuerpo) => ({
      emisiones: [{ id: 50, estado: "autorizada", venta_ids: cuerpo.venta_ids, clase: "A" }],
    }),
    "GET /api/emisiones/50": { id: 50, estado: "autorizada" },
  });
  const { montar } = await import("../../public/pantallas/ventas.js");
  const contenedor = nav.document.createElement("div");
  nav.document.body.append(contenedor);
  await montar(contenedor, ctxDe(api, { parametro: (n) => (n === "empresa" ? "3" : null) }));
  await esperar(20);

  assert.ok(api.pedidos.some((p) => p.ruta === "/api/ventas?estado=sin_facturar&empresa=3"));
  assert.match(
    contenedor.querySelector(".filtro-empresa").textContent,
    /Ventas de Transportes del Sur SA/,
  );
  assert.match(contenedor.querySelector(".filtro-empresa").textContent, /Facturas A/);
  const marcadas = [...contenedor.querySelectorAll("tbody input[type=checkbox]")].filter(
    (c) => c.checked,
  );
  assert.equal(marcadas.length, 2, "elige todas las ventas de la empresa");
  const agrupar = contenedor.querySelector('input[value="agrupar"]');
  assert.equal(agrupar.checked, true, "propone una sola factura");
  assert.match(
    contenedor.querySelector('tr[data-venta="2"]').textContent,
    /En la Factura A N° 7 del administrador: se facturan juntas/,
  );
  // La empresa ya es cliente: queda elegida con Factura A.
  await esperar(20);
  assert.equal(contenedor.querySelector('input[value="A"]').checked, true);

  const { textoFacturaA } = await import("../../public/pantallas/ventas.js");
  assert.equal(
    textoFacturaA({ id: 9, numero: "A 00003-00000004", depositada: true }),
    "En la Factura A 00003-00000004 del administrador (depositada): se facturan juntas.",
  );
  assert.equal(textoFacturaA(null), null);

  // Facturar: confirma y muestra el aviso de Facturas A.
  const boton = [...contenedor.querySelectorAll("button")].find((b) =>
    b.textContent.startsWith("Facturar 2"),
  );
  boton.click();
  await esperar(10);
  const si = [...nav.document.querySelectorAll("button")].find(
    (b) => b.textContent === "Sí, facturar",
  );
  si.click();
  await esperar(50);
  const pedido = api.pedidos.find((p) => p.ruta === "/api/facturas");
  assert.deepEqual(pedido.cuerpo, { venta_ids: [1, 2], cliente_id: 12, clase: "A", agrupar: true });
  assert.match(
    contenedor.querySelector(".aviso-factura-a").textContent,
    /La factura quedó guardada en "Facturas A" del Sistema VTV/,
  );
});
