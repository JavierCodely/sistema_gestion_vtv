// Integración (Supabase LOCAL + ARCA falso): Host permitido (DNS rebinding), CSP con el agente de
// impresión de la base desde el arranque y al guardarlo, y el log en vivo que se cierra al vencer el
// token, al perder la sesión y con tope de conexiones.
import http from "node:http";
import { test, before, after, describe } from "node:test";
import assert from "node:assert/strict";
import {
  clienteComo,
  levantarApp,
  reservarBaseLocal,
  sqlLocal,
  supabaseLocal,
  tokenDe,
} from "./_entorno.js";
import { vencimientoDe } from "../../server/auth.js";
import { separarEventos } from "../../public/lib/api.js";

const sb = supabaseLocal();
let liberarBase;
let entorno;
let agenteOriginal;
let desfase = 0; // reloj del log en vivo (para simular que el token está por vencer)

before(async () => {
  liberarBase = reservarBaseLocal(sb);
  agenteOriginal = sqlLocal("select agente_url from facturacion_configuracion where id")[0]
    ?.agente_url;
  // El agente configurado en la base ANTES de arrancar: la primera página ya lo tiene que permitir.
  sqlLocal("update facturacion_configuracion set agente_url = 'http://127.0.0.1:9555' where id");
  entorno = await levantarApp({
    sb,
    opcionesLog: { revalidarMs: 300, maximo: 1, ahora: () => Date.now() + desfase },
  });
});

after(async () => {
  if (!liberarBase) return;
  try {
    const valor = agenteOriginal == null ? "null" : `'${agenteOriginal.replace(/'/g, "''")}'`;
    sqlLocal(`update facturacion_configuracion set agente_url = ${valor} where id`);
  } finally {
    await entorno?.cerrar();
    liberarBase();
  }
});

/** GET con un Host elegido (fetch no deja cambiarlo). */
function pedirConHost(host, ruta = "/") {
  const { port } = new URL(entorno.url);
  return new Promise((resolve, reject) => {
    const req = http.request(
      { host: "127.0.0.1", port, path: ruta, method: "GET", headers: { Host: host } },
      (res) => {
        let cuerpo = "";
        res.on("data", (d) => (cuerpo += d));
        res.on("end", () => resolve({ status: res.statusCode, cuerpo, headers: res.headers }));
      },
    );
    req.on("error", reject);
    req.end();
  });
}

/** Abre el log en vivo y junta los eventos hasta que el servidor cierra (o vence `ms`). */
async function escucharLog(token, ms = 8000) {
  const control = new AbortController();
  const r = await fetch(`${entorno.url}/api/log/vivo`, {
    headers: { Authorization: `Bearer ${token}` },
    signal: control.signal,
  });
  if (r.status !== 200) return { status: r.status, cuerpo: await r.json(), eventos: [] };
  const eventos = [];
  const reloj = setTimeout(() => control.abort(), ms);
  let crudo = "";
  let cerro = false;
  try {
    const lector = r.body.getReader();
    const decodificador = new TextDecoder();
    for (;;) {
      const { value, done } = await lector.read();
      if (done) {
        cerro = true;
        break;
      }
      crudo += decodificador.decode(value, { stream: true });
      const { eventos: nuevos, resto } = separarEventos(crudo);
      crudo = resto;
      eventos.push(...nuevos);
    }
  } catch (error) {
    if (error?.name !== "AbortError") throw error;
  } finally {
    clearTimeout(reloj);
  }
  return { status: 200, eventos, cerro, abortar: () => control.abort() };
}

describe("Host permitido (DNS rebinding)", () => {
  test("localhost:<puerto> y 127.0.0.1:<puerto> sí; otro nombre u otro puerto: 403", async () => {
    const { port } = new URL(entorno.url);
    assert.equal((await pedirConHost(`localhost:${port}`, "/api/salud")).status, 200);
    assert.equal((await pedirConHost(`127.0.0.1:${port}`, "/api/salud")).status, 200);
    for (const host of [
      `atacante.example:${port}`,
      "atacante.example",
      `localhost:${Number(port) + 1}`,
      "localhost",
      `127.0.0.1.nip.io:${port}`,
    ]) {
      const r = await pedirConHost(host, "/api/salud");
      assert.equal(r.status, 403, host);
      assert.match(r.cuerpo, /Host no permitido/);
    }
    assert.equal((await pedirConHost(`atacante.example:${port}`, "/")).status, 403);
  });
});

describe("CSP con el agente de impresión de la base", () => {
  test("desde el arranque (sin leer antes la configuración) y al guardarlo en Configuración", async () => {
    const pagina = await fetch(`${entorno.url}/`);
    assert.equal(pagina.status, 200);
    assert.match(
      pagina.headers.get("content-security-policy"),
      /connect-src 'self' http:\/\/localhost:9100 http:\/\/127\.0\.0\.1:9555;/,
    );

    const admin = await clienteComo(sb, "admin@vtv.local", "admin1234");
    const token = await tokenDe(admin);
    const guardar = await entorno.pedir("PUT", "/api/configuracion", {
      token,
      body: { agente_url: "http://localhost:9777" },
    });
    assert.equal(guardar.status, 200, JSON.stringify(guardar.body));
    const despues = await fetch(`${entorno.url}/`);
    assert.match(
      despues.headers.get("content-security-policy"),
      /connect-src 'self' http:\/\/localhost:9100 http:\/\/localhost:9777;/,
    );
    // Una dirección de la red no se guarda (la BD solo acepta esta PC) y la CSP no cambia.
    const red = await entorno.pedir("PUT", "/api/configuracion", {
      token,
      body: { agente_url: "http://192.168.0.10:9100" },
    });
    assert.equal(red.status, 400);
    assert.match(
      (await fetch(`${entorno.url}/`)).headers.get("content-security-policy"),
      /http:\/\/localhost:9777;/,
    );
  });
});

describe("log en vivo: dura lo que la sesión", () => {
  test("se cierra al vencer el token (avisa el fin) y no deja abrir más de `maximo` a la vez", async () => {
    const admin = await clienteComo(sb, "admin@vtv.local", "admin1234");
    const token = await tokenDe(admin);
    // El reloj del servidor queda a 600 ms del vencimiento del token.
    desfase = vencimientoDe(token) * 1000 - Date.now() - 600;
    try {
      const abierto = escucharLog(token);
      // Mientras está abierta, una segunda pantalla no entra (tope = 1).
      await new Promise((r) => setTimeout(r, 150));
      const segunda = await escucharLog(token, 1000);
      assert.equal(segunda.status, 429);
      assert.match(segunda.cuerpo.error, /pantallas de Log abiertas/);
      const r = await abierto;
      assert.equal(r.cerro, true, "el servidor cerró la conexión");
      assert.equal(r.eventos[0].tipo, "inicio");
      assert.deepEqual(
        r.eventos.filter((e) => e.tipo === "fin").map((e) => e.motivo),
        ["sesion_vencida"],
      );
    } finally {
      desfase = 0;
    }
    // Cerrada, libera su lugar.
    const otra = escucharLog(token, 1000);
    const r = await otra;
    assert.equal(r.status, 200);
  });

  test("si la sesión se cierra (getUser falla) se corta en la próxima revalidación", async () => {
    const admin = await clienteComo(sb, "admin@vtv.local", "admin1234");
    const token = await tokenDe(admin);
    const abierto = escucharLog(token);
    await new Promise((r) => setTimeout(r, 150));
    await admin.auth.signOut({ scope: "local" }); // solo esta sesión
    const r = await abierto;
    assert.equal(r.cerro, true);
    assert.deepEqual(
      r.eventos.filter((e) => e.tipo === "fin").map((e) => e.motivo),
      ["sin_permiso"],
    );
    // Con ese token ya no se abre.
    assert.equal((await escucharLog(token, 1000)).status, 401);
  });
});
