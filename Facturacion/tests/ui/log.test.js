// Log en vivo en el navegador: lector del flujo, colector en memoria, filtros, texto para copiar y la
// pantalla (happy-dom).
import { test, beforeEach, afterEach } from "node:test";
import assert from "node:assert/strict";
import { crearNavegador } from "./_dom.js";
import { separarEventos } from "../../public/lib/api.js";
import {
  MAXIMO_EVENTOS,
  crearColectorLog,
  filtrarEventos,
  textoParaCopiar,
} from "../../public/lib/log-vivo.js";

let nav;
beforeEach(() => {
  nav = crearNavegador();
});
afterEach(async () => {
  await nav.cerrar();
});

const esperar = (ms = 0) => new Promise((r) => setTimeout(r, ms));

const arcaError = {
  id: 2,
  hora: "2026-12-10T15:00:01Z",
  tipo: "arca",
  nivel: "error",
  titulo: "Puntos de venta (FEParamGetPtosVenta)",
  ambiente: "produccion",
  origen: "Verificar todo",
  usuario: "Ana",
  duracion_ms: 120,
  error: "Error: Computador no autorizado",
  pedido: { texto: "[]", cortado: false },
  respuesta: { texto: '{\n  "mensaje": "Computador no autorizado"\n}', cortado: false },
};
const apiOk = {
  id: 1,
  hora: "2026-12-10T15:00:00Z",
  tipo: "api",
  nivel: "info",
  titulo: "GET /api/estado",
  ruta: "GET /api/estado",
  status: 200,
  duracion_ms: 8,
};

test("separarEventos: bloques completos, latidos ignorados, resto pendiente y \\r\\n", () => {
  const { eventos, resto } = separarEventos(
    'data: {"id":1}\n\n: latido\n\ndata: no es json\n\ndata: {"id":2}\r\n\r\ndata: {"id"',
  );
  assert.deepEqual(eventos, [{ id: 1 }, { id: 2 }]);
  assert.equal(resto, 'data: {"id"');
  assert.deepEqual(separarEventos(`${resto}:3}\n\n`).eventos, [{ id: 3 }]);
});

test("colector: junta lo nuevo primero, se reconecta si se corta y al salir borra todo", async () => {
  const flujos = [];
  const api = {
    escuchar(ruta, { alEvento, senal }) {
      assert.equal(ruta, "/api/log/vivo");
      return new Promise((resolve) => {
        flujos.push({ alEvento, cortar: resolve });
        senal.addEventListener("abort", resolve);
      });
    },
  };
  const colector = crearColectorLog({ api, esperar: (fn) => fn(), reintentoMs: 0 });
  const estados = [];
  colector.suscribir((s) => estados.push(s.estado));
  colector.iniciar();
  colector.iniciar(); // dos veces no abre dos conexiones
  assert.equal(flujos.length, 1);
  flujos[0].alEvento({ tipo: "inicio" });
  flujos[0].alEvento(apiOk);
  flujos[0].alEvento(arcaError);
  assert.equal(colector.estado().estado, "en_vivo");
  assert.deepEqual(
    colector.estado().eventos.map((e) => e.id),
    [2, 1],
  );
  // Se corta: reintenta solo, sin perder lo juntado.
  flujos[0].cortar();
  await esperar(5);
  assert.equal(flujos.length, 2);
  assert.ok(estados.includes("reconectando"));
  assert.equal(colector.estado().eventos.length, 2);
  colector.detener();
  assert.deepEqual(colector.estado(), { eventos: [], estado: "detenido", error: null });
});

test("colector: el servidor avisa el fin (venció el token) → se reconecta enseguida, sin error", async () => {
  const flujos = [];
  let esperas = 0;
  const api = {
    escuchar(_ruta, { alEvento, senal }) {
      return new Promise((resolve) => {
        flujos.push({ alEvento, cortar: resolve });
        senal.addEventListener("abort", resolve);
      });
    },
  };
  const colector = crearColectorLog({
    api,
    esperar: (fn) => {
      esperas += 1;
      fn();
    },
  });
  const vistos = [];
  colector.suscribir((s) => vistos.push({ estado: s.estado, error: s.error }));
  colector.iniciar();
  flujos[0].alEvento({ tipo: "inicio" });
  flujos[0].alEvento(apiOk);
  flujos[0].alEvento({ tipo: "fin", motivo: "sesion_vencida" });
  flujos[0].cortar();
  await esperar(5);
  assert.equal(flujos.length, 2, "abrió otra conexión");
  assert.equal(esperas, 0, "sin esperar el reintento");
  assert.ok(!vistos.some((v) => v.estado === "reconectando" || v.error), "sin mostrar un error");
  assert.deepEqual(
    colector.estado().eventos.map((e) => e.id),
    [1],
    "el aviso de fin no se lista y lo juntado sigue",
  );
  flujos[1].alEvento({ tipo: "inicio" });
  assert.equal(colector.estado().estado, "en_vivo");
  colector.detener();
});

test("colector: no insiste ante 403 y guarda como máximo MAXIMO_EVENTOS", async () => {
  let intentos = 0;
  const colector = crearColectorLog({
    api: {
      async escuchar() {
        intentos += 1;
        const e = new Error("Solo un administrador puede cambiar la configuración de facturación");
        e.status = 403;
        throw e;
      },
    },
    esperar: (fn) => fn(),
  });
  colector.iniciar();
  await esperar(5);
  assert.equal(intentos, 1);
  assert.equal(colector.estado().estado, "detenido");
  assert.match(colector.estado().error, /administrador/);

  let alEvento;
  const otro = crearColectorLog({
    api: {
      escuchar: (_r, o) => {
        alEvento = o.alEvento;
        return new Promise(() => {});
      },
    },
  });
  otro.iniciar();
  for (let i = 0; i < MAXIMO_EVENTOS + 5; i++) alEvento({ id: i, tipo: "api" });
  assert.equal(otro.estado().eventos.length, MAXIMO_EVENTOS);
  assert.equal(otro.estado().eventos[0].id, MAXIMO_EVENTOS + 4);
  otro.limpiar();
  assert.equal(otro.estado().eventos.length, 0);
});

test("filtros: ambiente, solo errores, tipo y texto libre", () => {
  const todos = [arcaError, apiOk];
  assert.deepEqual(filtrarEventos(todos, { soloErrores: true }), [arcaError]);
  assert.deepEqual(filtrarEventos(todos, { tipo: "api" }), [apiOk]);
  assert.deepEqual(filtrarEventos(todos, { ambiente: "homologacion" }), [apiOk]);
  assert.deepEqual(filtrarEventos(todos, { ambiente: "produccion" }), [arcaError, apiOk]);
  assert.deepEqual(filtrarEventos(todos, { texto: "COMPUTADOR" }), [arcaError]);
});

test("texto para copiar: del más viejo al más nuevo, con lo mandado y lo devuelto", () => {
  const t = textoParaCopiar([arcaError, apiOk]);
  assert.ok(t.indexOf("GET /api/estado") < t.indexOf("FEParamGetPtosVenta"));
  assert.match(t, /ERROR · arca · produccion/);
  assert.match(t, /Origen: Verificar todo/);
  assert.match(t, /Se mandó:\n\[\]/);
  assert.match(t, /ARCA devolvió:/);
});

test("pantalla Log: muestra en vivo, abre el detalle, filtra errores y limpia", async () => {
  const { montar } = await import("../../public/pantallas/log.js");
  let alEvento;
  const colector = crearColectorLog({
    api: {
      escuchar: (_r, o) => {
        alEvento = o.alEvento;
        return new Promise(() => {});
      },
    },
  });
  colector.iniciar();
  alEvento({ tipo: "inicio" });
  const contenedor = nav.document.createElement("div");
  nav.document.body.append(contenedor);
  await montar(contenedor, { log: colector });
  const $ = (s) => contenedor.querySelector(s);
  const $$ = (s) => [...contenedor.querySelectorAll(s)];

  assert.match($(".log-estado").textContent, /En vivo/);
  assert.ok($("[data-vacio]"), "vacío al principio");
  alEvento(apiOk);
  alEvento(arcaError);
  assert.equal($$(".log-evento").length, 2);
  assert.equal($(".log-evento").dataset.id, "2", "lo más nuevo arriba");
  assert.ok($(".log-evento.mal"), "el error en rojo");

  // Detalle: lo mandado y lo que devolvió ARCA.
  $(".log-evento .log-resumen").click();
  assert.match($(".log-detalle").textContent, /Lo que devolvió ARCA/);
  assert.match($(".log-detalle").textContent, /Computador no autorizado/);
  assert.equal($(".log-resumen").getAttribute("aria-expanded"), "true");

  // Solo errores.
  const errores = $('[data-filtro="errores"]');
  errores.checked = true;
  errores.dispatchEvent(new nav.window.Event("change"));
  assert.equal($$(".log-evento").length, 1);

  // Pausar: no redibuja hasta seguir.
  $('[data-accion="pausar"]').click();
  alEvento({ ...arcaError, id: 3 });
  assert.equal($$(".log-evento").length, 1);
  $('[data-accion="pausar"]').click();
  assert.equal($$(".log-evento").length, 2);

  $('[data-accion="limpiar"]').click();
  assert.equal($$(".log-evento").length, 0);

  // Fuera de la pantalla deja de dibujar, pero el colector sigue juntando.
  contenedor.remove();
  alEvento(apiOk);
  assert.equal(colector.estado().eventos.length, 1);
  colector.detener();
});

test("pantalla Log sin colector (no admin): lo explica", async () => {
  const { montar } = await import("../../public/pantallas/log.js");
  const contenedor = nav.document.createElement("div");
  await montar(contenedor, {});
  assert.match(contenedor.textContent, /solo para administradores/);
});
