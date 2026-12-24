// Pantallas de la app de escritorio: la primera configuración (server/escritorio/configurar.*) y la
// pantalla local de arranque de la ventana (escritorio/ui/inicio.*).
import { test, beforeEach, afterEach } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { crearNavegador } from "./_dom.js";

const AQUI = path.dirname(fileURLToPath(import.meta.url));
const RAIZ = path.resolve(AQUI, "..", "..");

let nav;
beforeEach(() => {
  nav = crearNavegador();
});
afterEach(async () => {
  await nav.cerrar();
});

const esperar = (ms = 0) => new Promise((r) => setTimeout(r, ms));

function cargarHtml(relativo) {
  const html = fs.readFileSync(path.join(RAIZ, relativo), "utf8");
  nav.document.body.innerHTML = html.slice(html.indexOf("<body>") + 6, html.indexOf("</body>"));
}

const json = (status, cuerpo) => ({ ok: status < 400, status, json: async () => cuerpo });

test("configurar: completa lo que ya había, prueba y guarda, y abre la app cuando arranca", async () => {
  const { montar } = await import("../../server/escritorio/configurar.js");
  cargarHtml("server/escritorio/configurar.html");
  const pedidos = [];
  let saludes = 0;
  const idas = [];
  const pedir = async (url, opciones = {}) => {
    pedidos.push({ url, opciones });
    if (url === "/api/escritorio/estado") {
      return json(200, {
        motivo: "Falta completar SUPABASE_ANON_KEY",
        ruta: "C:\\Users\\x\\AppData\\Local\\FacturacionVTV\\.env",
        actuales: { supabase_url: "https://abc.supabase.co", anon_key: "" },
      });
    }
    if (url === "/api/escritorio/configurar") return json(200, { ok: true });
    if (url === "/api/salud") {
      saludes += 1;
      if (saludes < 2) throw new Error("todavía no");
      return json(200, { ok: true });
    }
    throw new Error(`pedido inesperado ${url}`);
  };
  await montar(nav.document, { pedir, ir: (u) => idas.push(u) });
  const $ = (id) => nav.document.getElementById(id);
  assert.equal($("motivo").textContent, "Falta completar SUPABASE_ANON_KEY");
  assert.match($("ruta").textContent, /FacturacionVTV\\\.env$/);
  assert.equal($("supabase_url").value, "https://abc.supabase.co");
  assert.equal($("db_url").type, "password", "la contraseña de la base no se ve");

  $("anon_key").value = "sb_publishable_x";
  $("db_url").value = "postgresql://facturacion_app:x@127.0.0.1:54322/postgres";
  $("formulario").dispatchEvent(new nav.window.Event("submit", { cancelable: true }));
  await esperar(1300);

  const guardado = pedidos.find((p) => p.url === "/api/escritorio/configurar");
  assert.equal(guardado.opciones.method, "POST");
  assert.equal(guardado.opciones.headers["X-Configurar-VTV"], "1");
  assert.deepEqual(JSON.parse(guardado.opciones.body), {
    supabase_url: "https://abc.supabase.co",
    anon_key: "sb_publishable_x",
    db_url: "postgresql://facturacion_app:x@127.0.0.1:54322/postgres",
    ca: "",
  });
  assert.deepEqual(idas, ["/"], "espera a la app y la abre");
});

test("configurar: muestra el error del servidor y deja volver a intentar", async () => {
  const { montar } = await import("../../server/escritorio/configurar.js");
  cargarHtml("server/escritorio/configurar.html");
  const pedir = async (url) =>
    url === "/api/escritorio/configurar"
      ? json(400, { error: "No se pudo conectar con la base: timeout" })
      : json(200, { actuales: {} });
  await montar(nav.document, { pedir, ir: () => assert.fail("no tiene que abrir la app") });
  const $ = (id) => nav.document.getElementById(id);
  $("formulario").dispatchEvent(new nav.window.Event("submit", { cancelable: true }));
  await esperar(20);
  assert.equal($("error").textContent, "No se pudo conectar con la base: timeout");
  assert.equal($("estado").textContent, "");
  assert.equal($("guardar").disabled, false);
});

test("esperarApp: deja de esperar después de los intentos", async () => {
  const { esperarApp } = await import("../../server/escritorio/configurar.js");
  let n = 0;
  const ok = await esperarApp({
    pedir: async () => {
      n += 1;
      return json(503, {});
    },
    intentos: 3,
    esperaMs: 1,
  });
  assert.equal(ok, false);
  assert.equal(n, 3);
});

test("arranque de la ventana: espera, y si el servidor falla muestra el error y reintenta", async () => {
  const { montar, vista } = await import("../../escritorio/ui/inicio.js");
  assert.equal(vista({ etapa: "arrancando" }).error, null);
  cargarHtml("escritorio/ui/index.html");
  let estado = { etapa: "arrancando", salida: [] };
  const comandos = [];
  const invocar = async (comando) => {
    comandos.push(comando);
    if (comando === "estado_servidor") return estado;
    if (comando === "reintentar") estado = { etapa: "arrancando", salida: [] };
    return null;
  };
  const detener = montar(nav.document, invocar);
  try {
    const $ = (id) => nav.document.getElementById(id);
    await esperar(10);
    assert.equal($("mensaje").textContent, "Abriendo la facturación…");
    assert.equal($("error").hidden, true);

    estado = {
      etapa: "error",
      error: "El servidor de la facturación se cerró con un error (código 1).",
      salida: ["El puerto 3000 ya está en uso"],
    };
    await esperar(500);
    assert.equal($("error").hidden, false);
    assert.match($("texto-error").textContent, /código 1/);
    assert.match($("salida").textContent, /3000 ya está en uso/);

    $("reintentar").click();
    await esperar(10);
    assert.ok(comandos.includes("reintentar"));
    assert.equal($("error").hidden, true);
  } finally {
    detener();
  }
});

test("arranque de la ventana: fuera de la app de escritorio lo dice", async () => {
  const { montar } = await import("../../escritorio/ui/inicio.js");
  cargarHtml("escritorio/ui/index.html");
  montar(nav.document, undefined)();
  assert.match(
    nav.document.getElementById("texto-error").textContent,
    /dentro de la app de escritorio/,
  );
});
