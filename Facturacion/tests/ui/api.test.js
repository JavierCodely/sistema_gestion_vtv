import { test } from "node:test";
import assert from "node:assert/strict";
import { crearApi, CLAVE_SESION, ErrorApi, consulta } from "../../public/lib/api.js";
import { almacenEnMemoria, respuesta } from "./_dom.js";

const sesion = (n) => ({
  access_token: `a${n}`,
  refresh_token: `r${n}`,
  expira_en: 3600,
  usuario: { id: "u", email: "admin@vtv.local", nombre: "Admin" },
});

/** fetch de mentira que responde con una función (url, opciones) → respuesta y anota los pedidos. */
function redFalsa(responder) {
  const pedidos = [];
  const f = async (url, opciones = {}) => {
    pedidos.push({
      url,
      metodo: opciones.method,
      auth: opciones.headers?.Authorization,
      cuerpo: opciones.body ? JSON.parse(opciones.body) : undefined,
    });
    return responder(url, opciones, pedidos);
  };
  return { f, pedidos };
}

test("login guarda los tokens en el almacenamiento de sesión y los manda como Bearer", async () => {
  const almacen = almacenEnMemoria();
  const { f, pedidos } = redFalsa((url) =>
    url === "/api/sesion" ? respuesta(200, sesion(1)) : respuesta(200, { ok: true }),
  );
  const api = crearApi({ fetch: f, almacen });
  await api.iniciarSesion("admin@vtv.local", "admin1234");
  assert.equal(JSON.parse(almacen.getItem(CLAVE_SESION)).access_token, "a1");
  assert.equal(pedidos[0].auth, undefined);
  assert.deepEqual(pedidos[0].cuerpo, { email: "admin@vtv.local", password: "admin1234" });
  await api.get("/api/estado");
  assert.equal(pedidos[1].auth, "Bearer a1");
  api.salir();
  assert.equal(almacen.getItem(CLAVE_SESION), null);
});

test("401 → renueva UNA vez con el refresh_token y repite el pedido", async () => {
  const almacen = almacenEnMemoria({ [CLAVE_SESION]: JSON.stringify(sesion(1)) });
  const { f, pedidos } = redFalsa((url, op) => {
    if (url === "/api/sesion/renovar") return respuesta(200, sesion(2));
    return op.headers.Authorization === "Bearer a2"
      ? respuesta(200, { ambiente: "homologacion" })
      : respuesta(401, { error: "Sesión vencida" });
  });
  let expiro = false;
  const api = crearApi({ fetch: f, almacen, alExpirar: () => (expiro = true) });
  const r = await api.get("/api/estado");
  assert.deepEqual(r, { ambiente: "homologacion" });
  assert.deepEqual(
    pedidos.map((p) => p.url),
    ["/api/estado", "/api/sesion/renovar", "/api/estado"],
  );
  assert.deepEqual(pedidos[1].cuerpo, { refresh_token: "r1" });
  assert.equal(JSON.parse(almacen.getItem(CLAVE_SESION)).access_token, "a2");
  assert.equal(expiro, false);
});

test("si después de renovar sigue dando 401 no renueva otra vez: cierra la sesión", async () => {
  const almacen = almacenEnMemoria({ [CLAVE_SESION]: JSON.stringify(sesion(1)) });
  const { f, pedidos } = redFalsa((url) =>
    url === "/api/sesion/renovar" ? respuesta(200, sesion(2)) : respuesta(401, { error: "No" }),
  );
  let expiro = 0;
  const api = crearApi({ fetch: f, almacen, alExpirar: () => expiro++ });
  await assert.rejects(api.get("/api/estado"), (e) => e instanceof ErrorApi && e.status === 401);
  assert.equal(pedidos.filter((p) => p.url === "/api/sesion/renovar").length, 1);
  assert.equal(pedidos.length, 3);
  assert.equal(expiro, 1);
  assert.equal(almacen.getItem(CLAVE_SESION), null);
});

test("si la renovación falla, cierra la sesión sin repetir el pedido", async () => {
  const almacen = almacenEnMemoria({ [CLAVE_SESION]: JSON.stringify(sesion(1)) });
  const { f, pedidos } = redFalsa(() => respuesta(401, { error: "Sesión vencida" }));
  let expiro = 0;
  const api = crearApi({ fetch: f, almacen, alExpirar: () => expiro++ });
  await assert.rejects(api.get("/api/ventas"), /Sesión vencida/);
  assert.deepEqual(
    pedidos.map((p) => p.url),
    ["/api/ventas", "/api/sesion/renovar"],
  );
  assert.equal(expiro, 1);
});

test("dos pedidos con 401 al mismo tiempo comparten una sola renovación", async () => {
  const almacen = almacenEnMemoria({ [CLAVE_SESION]: JSON.stringify(sesion(1)) });
  const { f, pedidos } = redFalsa(async (url, op) => {
    if (url === "/api/sesion/renovar") {
      await new Promise((r) => setTimeout(r, 10));
      return respuesta(200, sesion(2));
    }
    return op.headers.Authorization === "Bearer a2" ? respuesta(200, { url }) : respuesta(401, {});
  });
  const api = crearApi({ fetch: f, almacen });
  const [a, b] = await Promise.all([api.get("/api/a"), api.get("/api/b")]);
  assert.deepEqual([a.url, b.url], ["/api/a", "/api/b"]);
  assert.equal(pedidos.filter((p) => p.url === "/api/sesion/renovar").length, 1);
});

test("errores de la API llegan con el mensaje en español; sin red, un mensaje claro", async () => {
  const api = crearApi({
    fetch: async () => respuesta(409, { error: "La venta ya está facturada" }),
    almacen: almacenEnMemoria({ [CLAVE_SESION]: JSON.stringify(sesion(1)) }),
  });
  await assert.rejects(
    api.post("/api/facturas", {}),
    (e) => e.status === 409 && e.message === "La venta ya está facturada",
  );
  const sinRed = crearApi({
    fetch: async () => {
      throw new TypeError("Failed to fetch");
    },
    almacen: almacenEnMemoria(),
  });
  await assert.rejects(
    sinRed.get("/api/estado"),
    (e) => e.status === 0 && /No hay conexión/.test(e.message),
  );
});

test("consulta() omite los vacíos", () => {
  assert.equal(
    consulta({ estado: "sin_facturar", vendedor: "", desde: null, cursor: 15 }),
    "?estado=sin_facturar&cursor=15",
  );
  assert.equal(consulta({}), "");
});

test("escuchar (log en vivo): con el token vencido renueva y reabre el flujo con el token nuevo", async () => {
  const almacen = almacenEnMemoria({ [CLAVE_SESION]: JSON.stringify(sesion(1)) });
  const { f, pedidos } = redFalsa((url, op) => {
    if (url === "/api/sesion/renovar") return respuesta(200, sesion(2));
    if (op.headers.Authorization !== "Bearer a2")
      return respuesta(401, { error: "Sesión vencida" });
    return new Response('data: {"tipo":"inicio"}\n\ndata: {"tipo":"api","id":1}\n\n', {
      status: 200,
      headers: { "Content-Type": "text/event-stream" },
    });
  });
  const api = crearApi({ fetch: f, almacen });
  const eventos = [];
  await api.escuchar("/api/log/vivo", { alEvento: (e) => eventos.push(e) });
  assert.deepEqual(
    pedidos.map((p) => [p.url, p.auth]),
    [
      ["/api/log/vivo", "Bearer a1"],
      ["/api/sesion/renovar", undefined],
      ["/api/log/vivo", "Bearer a2"],
    ],
  );
  assert.deepEqual(eventos, [{ tipo: "inicio" }, { tipo: "api", id: 1 }]);
});
