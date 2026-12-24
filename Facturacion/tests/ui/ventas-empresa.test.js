// Ventas de una empresa (migración 72): la factura va a la misma empresa (razón social y CUIT) que
// eligió o creó el cajero; si todavía no es cliente de facturación, se carga con esos datos.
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

const ctxDe = (api) => ({
  api,
  estado: () => ({ ambiente: "homologacion", falta: [] }),
  configuracion: async () => ({ impresora_modo: "navegador", papel_mm: 80 }),
  invalidarConfiguracion() {},
  recargarEstado: async () => ({ ambiente: "homologacion" }),
  irA() {},
  ayuda() {},
});

const SUR = {
  id: 3,
  razon_social: "Transportes del Sur SA",
  cuit: "30711111111",
  cliente_id: null,
};
const NORTE = { id: 4, razon_social: "Logística Norte SRL", cuit: "30800000005", cliente_id: null };

const venta = (id, empresa = null) => ({
  id,
  fecha: "2026-12-23",
  creado_en: "2026-12-23T15:00:00Z",
  precio: 12100,
  servicio_nombre: "Auto",
  patente: `AA${id}`,
  vendedor_id: "u1",
  vendedor_nombre: "Cajero",
  caja_nombre: "Caja 1",
  medio: empresa ? "transferencia" : "efectivo",
  anulada: false,
  factura: null,
  nc: null,
  emision_en_curso: null,
  cliente_transferencia: empresa ? "empresa" : null,
  empresa,
});

const clienteSur = {
  id: 12,
  nombre: "Transportes del Sur SA",
  doc_tipo: 80,
  doc_nro: 30711111111,
  condicion_iva_id: 1,
  activo: true,
};

const rutasBase = (ventas, extra = {}) => ({
  "GET /api/vendedores": [],
  "GET /api/ventas*": { ventas, siguiente: null },
  "POST /api/ventas/total": (c) => ({
    cantidad: c.venta_ids.length,
    total: 12100 * c.venta_ids.length,
    neto: 10000 * c.venta_ids.length,
    iva: 2100 * c.venta_ids.length,
    no_facturables: [],
  }),
  ...extra,
});

async function montarCon(api) {
  const { montar } = await import("../../public/pantallas/ventas.js");
  const contenedor = nav.document.createElement("div");
  nav.document.body.append(contenedor);
  await montar(contenedor, ctxDe(api));
  return contenedor;
}

function elegir(contenedor, id) {
  const c = contenedor.querySelector(`tr[data-venta="${id}"] input[type=checkbox]`);
  c.checked = true;
  c.dispatchEvent(new nav.window.Event("change"));
}

const botonQueDice = (raiz, texto) =>
  [...raiz.querySelectorAll("button")].find((b) => b.textContent.startsWith(texto));

test("empresaDeSeleccion y ventaDeOtraEmpresa", async () => {
  const { empresaDeSeleccion, ventaDeOtraEmpresa } =
    await import("../../public/pantallas/ventas.js");
  assert.deepEqual(empresaDeSeleccion([venta(1), venta(2)]), { estado: "ninguna" });
  assert.deepEqual(empresaDeSeleccion([venta(1, SUR), venta(2, { ...SUR })]), {
    estado: "una",
    empresa: SUR,
  });
  assert.deepEqual(empresaDeSeleccion([venta(1, SUR), venta(2, NORTE)]), { estado: "varias" });
  assert.deepEqual(empresaDeSeleccion([venta(1, SUR), venta(2)]), { estado: "varias" });

  assert.equal(ventaDeOtraEmpresa([venta(1, SUR)], clienteSur), null);
  assert.equal(ventaDeOtraEmpresa([venta(1)], clienteSur), null, "sin empresa no se controla");
  assert.match(
    ventaDeOtraEmpresa([venta(1, SUR), venta(2, NORTE)], clienteSur),
    /N° 2 es de Logística Norte SRL \(CUIT 30-80000000-5\), no de Transportes del Sur SA/,
  );
  assert.match(
    ventaDeOtraEmpresa([venta(1, SUR)], { nombre: "Juan", doc_tipo: 96, doc_nro: 30711111 }),
    /no de Juan/,
    "un cliente con DNI nunca es la empresa",
  );
});

test("la lista muestra la empresa debajo del medio", async () => {
  const api = apiFalsa(rutasBase([venta(1, SUR), venta(2)]));
  const contenedor = await montarCon(api);
  const medio = contenedor.querySelector('tr[data-venta="1"] td[data-label="Medio"]');
  assert.match(medio.textContent, /Transferencia/);
  assert.equal(medio.querySelector(".empresa-de-venta").textContent, "Transportes del Sur SA");
  assert.equal(
    contenedor.querySelector('tr[data-venta="2"] .empresa-de-venta'),
    null,
    "una venta sin empresa no muestra nada",
  );
});

test("empresa que ya es cliente: queda elegida con Factura A y se factura a ella", async () => {
  const api = apiFalsa(
    rutasBase([venta(1, { ...SUR, cliente_id: 12 }), venta(2)], {
      "GET /api/clientes*": { clientes: [clienteSur], siguiente: null },
      "POST /api/facturas": (c) => ({
        emisiones: c.venta_ids.map((id) => ({
          id: 100 + id,
          estado: "rechazada",
          venta_ids: [id],
        })),
      }),
    }),
  );
  const contenedor = await montarCon(api);
  elegir(contenedor, 1);
  await esperar(20);

  assert.ok(api.pedidos.some((p) => p.ruta === "/api/clientes?buscar=30711111111"));
  assert.match(contenedor.querySelector(".empresa-venta").textContent, /Transportes del Sur SA/);
  assert.match(contenedor.querySelector(".empresa-venta").textContent, /30-71111111-1/);
  assert.equal(contenedor.querySelector('input[value="cliente"]').checked, true);
  assert.equal(contenedor.querySelector('input[value="A"]').checked, true, "propone la Factura A");
  assert.match(contenedor.querySelector(".cliente-elegido").textContent, /Transportes del Sur SA/);

  await esperar(300);
  botonQueDice(contenedor, "Facturar").click();
  await esperar();
  botonQueDice(nav.document.querySelector(".modal"), "Sí, facturar").click();
  await esperar(20);
  const pedido = api.pedidos.find((p) => p.ruta === "/api/facturas");
  assert.deepEqual(
    { cliente_id: pedido.cuerpo.cliente_id, clase: pedido.cuerpo.clase },
    { cliente_id: 12, clase: "A" },
  );
});

test("empresa sin cliente: se carga con su razón social y CUIT y la condición del padrón", async () => {
  const api = apiFalsa(
    rutasBase([venta(1, SUR), venta(2, SUR)], {
      "GET /api/padron/30711111111": {
        nombre: "TRANSPORTES DEL SUR SOCIEDAD ANONIMA",
        domicilio: "Ruta 3 km 5",
        condicion_iva_id: 1,
      },
      "POST /api/clientes": (c) => ({ id: 21, activo: true, ...c, doc_nro: Number(c.doc_nro) }),
    }),
  );
  const contenedor = await montarCon(api);
  elegir(contenedor, 1);
  await esperar(20);

  const zona = contenedor.querySelector(".empresa-venta");
  assert.match(zona.textContent, /Todavía no es cliente de facturación/);
  const condicion = zona.querySelector("select");
  assert.equal(condicion.value, "1", "la condición viene del padrón");
  assert.equal(zona.querySelector("input").value, "Ruta 3 km 5");
  assert.equal(contenedor.querySelector('input[value="B"]').checked, true, "hasta guardar, B");

  botonQueDice(zona, "Guardar como cliente").click();
  await esperar(20);
  const alta = api.pedidos.find((p) => p.metodo === "POST" && p.ruta === "/api/clientes");
  assert.deepEqual(alta.cuerpo, {
    nombre: "Transportes del Sur SA",
    doc_tipo: 80,
    doc_nro: "30711111111",
    condicion_iva_id: 1,
    domicilio: "Ruta 3 km 5",
  });
  assert.match(contenedor.querySelector(".cliente-elegido").textContent, /Transportes del Sur SA/);
  assert.equal(contenedor.querySelector('input[value="A"]').checked, true);
  assert.equal(zona.querySelector(".empresa-nueva"), null, "el formulario se cierra");

  // La otra venta de la misma empresa ya no pide cargarla.
  elegir(contenedor, 2);
  await esperar(20);
  assert.equal(contenedor.querySelector(".empresa-nueva"), null);
});

test("empresa sin cliente: sin condición (ARCA no responde) no deja guardar", async () => {
  const api = apiFalsa(
    rutasBase([venta(1, SUR)], {
      "GET /api/padron/30711111111": () => {
        throw new Error("ARCA no respondió");
      },
    }),
  );
  const contenedor = await montarCon(api);
  elegir(contenedor, 1);
  await esperar(20);
  const zona = contenedor.querySelector(".empresa-venta");
  assert.match(zona.textContent, /No se pudo consultar ARCA \(ARCA no respondió\)/);
  botonQueDice(zona, "Guardar como cliente").click();
  await esperar();
  assert.match(zona.querySelector(".error").textContent, /Elegí la condición frente al IVA/);
  assert.ok(!api.pedidos.some((p) => p.metodo === "POST" && p.ruta === "/api/clientes"));
});

test("ventas de distintas empresas: avisa y el cliente que puso la empresa vuelve a consumidor final", async () => {
  const api = apiFalsa(
    rutasBase([venta(1, { ...SUR, cliente_id: 12 }), venta(2, NORTE), venta(3)], {
      "GET /api/clientes*": { clientes: [clienteSur], siguiente: null },
    }),
  );
  const contenedor = await montarCon(api);
  elegir(contenedor, 1);
  await esperar(20);
  assert.equal(contenedor.querySelector('input[value="cliente"]').checked, true);

  elegir(contenedor, 2);
  await esperar(20);
  assert.match(contenedor.querySelector(".empresa-venta").textContent, /distintas empresas/);
  assert.equal(contenedor.querySelector('input[value="cf"]').checked, true);
  assert.equal(contenedor.querySelector(".cliente-elegido").textContent, "");
});

test("no factura a un cliente con otro CUIT que la empresa de la venta", async () => {
  const otro = {
    id: 30,
    nombre: "Otro SRL",
    doc_tipo: 80,
    doc_nro: 30800000005,
    condicion_iva_id: 1,
  };
  const api = apiFalsa(
    rutasBase([venta(1, { ...SUR, cliente_id: 12 })], {
      "GET /api/clientes*": (c, ruta) => ({
        clientes: ruta.includes("30711111111") ? [clienteSur] : [otro],
        siguiente: null,
      }),
    }),
  );
  const contenedor = await montarCon(api);
  elegir(contenedor, 1);
  await esperar(20);

  // El facturador busca y elige otro cliente a mano.
  const buscador = contenedor.querySelector('input[type="search"]');
  buscador.value = "Otro";
  buscador.dispatchEvent(new nav.window.Event("input"));
  await esperar(350);
  botonQueDice(contenedor.querySelector(".lista-clientes"), "Otro SRL").click();
  await esperar(300);

  botonQueDice(contenedor, "Facturar").click();
  await esperar();
  assert.equal(nav.document.querySelector(".modal"), null, "no llega a pedir confirmación");
  assert.match(
    nav.document.querySelector(".notificacion.error").textContent,
    /N° 1 es de Transportes del Sur SA \(CUIT 30-71111111-1\), no de Otro SRL/,
  );
  assert.ok(!api.pedidos.some((p) => p.ruta === "/api/facturas"));
});
