// App de escritorio (server/escritorio.js): primera configuración, arranque con la impresión
// integrada y el agente en el mismo proceso. Sin ARCA, sin la base de la nube y sin PowerShell: el
// servidor, la base y el agente se reemplazan por dobles (salvo el agente real, que se prueba solo en
// lo que no toca Windows).
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import http from "node:http";
import os from "node:os";
import path from "node:path";
import {
  arrancarAgente,
  arrancarEscritorio,
  CABECERA_CONFIGURAR,
  LINEA_LISTA,
  puertoDe,
  revisarConfiguracion,
} from "../../server/escritorio.js";
import { crearServidorAgente } from "../../print-agent/servicio.js";

const URL_LOCAL = "postgresql://facturacion_app:facturacion_local@127.0.0.1:54322/postgres";
const URL_NUBE =
  "postgresql://facturacion_app.abcdef:secreta@aws-0-sa-east-1.pooler.supabase.com:6543/postgres";
const PEM = "-----BEGIN CERTIFICATE-----\nMIIBszCCAVmgAwIBAgIU\n-----END CERTIFICATE-----";

function carpetaTemporal() {
  return fs.mkdtempSync(path.join(os.tmpdir(), "fact-escritorio-"));
}

/** Entorno aislado: el .env y la carpeta privada en una carpeta temporal. */
function entorno(extra = {}) {
  const dir = carpetaTemporal();
  return { dir, env: { LOCALAPPDATA: dir, FACTURACION_ENV: path.join(dir, ".env"), ...extra } };
}

function servidorVacio() {
  return new Promise((resolve) => {
    const s = http.createServer((_q, r) => r.end("ok"));
    s.listen(0, "127.0.0.1", () => resolve(s));
  });
}

/** Doble de iniciarServidor: un servidor cualquiera y la config que recibió. */
function iniciarFalso() {
  const llamadas = [];
  return {
    llamadas,
    async iniciar(config) {
      llamadas.push(config);
      const servidor = await servidorVacio();
      return { servidor, url: `http://localhost:${config.puerto}` };
    },
  };
}

const agenteFalso = async () => ({ servidor: await servidorVacio(), aviso: null });

test("puertoDe: el PUERTO del .env o 3000 si no sirve", () => {
  assert.equal(puertoDe({ PUERTO: "3010" }), 3010);
  assert.equal(puertoDe({}), 3000);
  assert.equal(puertoDe({ PUERTO: "nada" }), 3000);
  assert.equal(puertoDe({ PUERTO: "70000" }), 3000);
});

test("revisarConfiguracion: valida cada dato con un mensaje claro", () => {
  const base = {
    supabase_url: "http://127.0.0.1:54321",
    anon_key: "sb_publishable_x",
    db_url: URL_LOCAL,
  };
  const ok = revisarConfiguracion({ ...base, supabase_url: "  http://127.0.0.1:54321 " });
  assert.equal(ok.valores.SUPABASE_URL, "http://127.0.0.1:54321");
  assert.equal(ok.valores.FACTURACION_DB_URL, URL_LOCAL);
  assert.equal(ok.ca, null, "la base local no necesita certificado");

  assert.throws(
    () => revisarConfiguracion({ ...base, supabase_url: "supabase" }),
    /Supabase no es válida/,
  );
  assert.throws(
    () => revisarConfiguracion({ ...base, supabase_url: "ftp://x" }),
    /Supabase no es válida/,
  );
  assert.throws(() => revisarConfiguracion({ ...base, anon_key: "" }), /clave publicable/);
  assert.throws(
    () => revisarConfiguracion({ ...base, anon_key: "dos partes" }),
    /clave publicable/,
  );
  assert.throws(() => revisarConfiguracion({ ...base, db_url: "" }), /conexión con la base/);
  assert.throws(
    () =>
      revisarConfiguracion({ ...base, db_url: "postgresql://postgres:x@127.0.0.1:54322/postgres" }),
    /usuario facturacion_app/,
  );
  assert.throws(
    () => revisarConfiguracion({ ...base, db_url: URL_NUBE }),
    /falta el certificado SSL/,
    "la nube exige el certificado",
  );
  assert.throws(
    () => revisarConfiguracion({ ...base, db_url: URL_NUBE, ca: "cualquier cosa" }),
    /certificado SSL no es válido/,
  );
  const nube = revisarConfiguracion({ ...base, db_url: URL_NUBE, ca: PEM });
  assert.equal(nube.ca, `${PEM}\n`);
});

test("con el .env completo arranca la app y la impresión integrada, y anuncia la dirección", async () => {
  const { env } = entorno();
  fs.writeFileSync(
    env.FACTURACION_ENV,
    `SUPABASE_URL=http://127.0.0.1:54321\nSUPABASE_ANON_KEY=clave\nFACTURACION_DB_URL=${URL_LOCAL}\nPUERTO=3011\n`,
  );
  const falso = iniciarFalso();
  const anunciadas = [];
  const agentes = [];
  const r = await arrancarEscritorio({
    env,
    iniciar: falso.iniciar,
    agente: async (url) => {
      agentes.push(url);
      return agenteFalso();
    },
    anunciar: (u) => anunciadas.push(u),
    avisar: () => {},
    log: () => {},
  });
  try {
    assert.equal(r.configurando, false);
    assert.equal(falso.llamadas[0].puerto, 3011);
    assert.equal(falso.llamadas[0].anonKey, "clave");
    assert.deepEqual(agentes, ["http://localhost:3011"]);
    assert.deepEqual(anunciadas, ["http://localhost:3011"]);
  } finally {
    await r.cerrar();
  }
});

test("si el puerto de la impresión está ocupado, la app arranca igual y avisa", async () => {
  const { env } = entorno();
  fs.writeFileSync(
    env.FACTURACION_ENV,
    `SUPABASE_URL=http://127.0.0.1:54321\nSUPABASE_ANON_KEY=clave\nFACTURACION_DB_URL=${URL_LOCAL}\n`,
  );
  const avisos = [];
  const anunciadas = [];
  const r = await arrancarEscritorio({
    env,
    iniciar: iniciarFalso().iniciar,
    agente: async () => ({ servidor: null, aviso: "El puerto 9100 ya está en uso" }),
    anunciar: (u) => anunciadas.push(u),
    avisar: (t) => avisos.push(t),
    log: () => {},
  });
  await r.cerrar();
  assert.deepEqual(anunciadas, ["http://localhost:3000"]);
  assert.ok(avisos.some((a) => /9100 ya está en uso/.test(a)));
});

test("arrancarAgente: el agente real deja pasar solo a la app y avisa si el puerto está ocupado", async () => {
  const ocupado = await servidorVacio();
  const enUso = await arrancarAgente("http://localhost:3012", {
    puerto: ocupado.address().port,
  });
  assert.equal(enUso.servidor, null);
  assert.match(enUso.aviso, /ya está en uso: si es el agente de impresión de antes/);
  await new Promise((r) => ocupado.close(r));

  const libre = await servidorVacio();
  const puerto = libre.address().port;
  await new Promise((r) => libre.close(r));
  const { servidor } = await arrancarAgente("http://localhost:3012", {
    puerto,
    crear: (config, opciones) => crearServidorAgente(config, opciones),
  });
  try {
    const pedir = (origen) =>
      fetch(`http://127.0.0.1:${puerto}/estado`, {
        headers: { Origin: origen, "X-Agente-VTV": "1" },
      });
    const deLaApp = await pedir("http://localhost:3012");
    assert.equal(deLaApp.status, 200);
    assert.match(
      (await deLaApp.json()).error,
      /no tiene una impresora por defecto: elegila en Configuración/,
    );
    assert.equal((await pedir("http://127.0.0.1:3012")).status, 200);
    assert.equal((await pedir("http://localhost:3000")).status, 403, "otra dirección no");
    assert.equal((await pedir("https://pagina-cualquiera.com")).status, 403);
  } finally {
    await new Promise((r) => servidor.close(r));
  }
});

async function enConfiguracion({ probarBd = async () => {}, contenido } = {}) {
  const { dir, env } = entorno();
  if (contenido !== undefined) fs.writeFileSync(env.FACTURACION_ENV, contenido);
  const falso = iniciarFalso();
  const anunciadas = [];
  const avisos = [];
  const r = await arrancarEscritorio({
    env,
    iniciar: falso.iniciar,
    agente: agenteFalso,
    anunciar: (u) => anunciadas.push(u),
    avisar: (t) => avisos.push(t),
    log: () => {},
    probarBd,
    puertoConfigurar: 0,
  });
  const base = r.url.replace("localhost", "127.0.0.1");
  return { dir, env, r, base, falso, anunciadas, avisos };
}

const guardar = (base, cuerpo, cabeceras = { [CABECERA_CONFIGURAR]: "1" }) =>
  fetch(`${base}/api/escritorio/configurar`, {
    method: "POST",
    headers: { "Content-Type": "application/json", ...cabeceras },
    body: JSON.stringify(cuerpo),
  });

const VALIDOS = {
  supabase_url: "http://127.0.0.1:54321",
  anon_key: "sb_publishable_x",
  db_url: URL_LOCAL,
};

test("sin .env: pantalla de configuración, guarda el .env y arranca la app en el mismo proceso", async () => {
  const pruebas = [];
  const { env, r, base, falso, anunciadas } = await enConfiguracion({
    probarBd: async (d) => pruebas.push(d),
  });
  try {
    assert.equal(r.configurando, true);
    assert.equal(anunciadas.length, 1, "anuncia la pantalla de configuración");

    const pagina = await fetch(`${base}/`);
    assert.equal(pagina.status, 200);
    assert.match(await pagina.text(), /Configurar la facturación/);
    assert.match(pagina.headers.get("content-security-policy"), /default-src 'self'/);
    assert.equal((await fetch(`${base}/api/salud`)).status, 503);
    const estado = await (await fetch(`${base}/api/escritorio/estado`)).json();
    assert.match(estado.motivo, /primera vez/);
    assert.equal(estado.ruta, env.FACTURACION_ENV);

    const respuesta = await guardar(base, VALIDOS);
    assert.equal(respuesta.status, 200);
    const url = await r.appListo;
    assert.equal(url, "http://localhost:3000");
    assert.deepEqual(
      pruebas,
      [{ url: URL_LOCAL, caTexto: null }],
      "probó la base antes de guardar",
    );

    const guardado = fs.readFileSync(env.FACTURACION_ENV, "utf8");
    assert.match(guardado, /^SUPABASE_URL=http:\/\/127\.0\.0\.1:54321$/m);
    assert.match(guardado, /^SUPABASE_ANON_KEY=sb_publishable_x$/m);
    assert.match(
      guardado,
      /^FACTURACION_DB_URL=postgresql:\/\/facturacion_app:facturacion_local@/m,
    );
    assert.equal(falso.llamadas[0].anonKey, "sb_publishable_x");
    assert.equal(anunciadas.at(-1), "http://localhost:3000", "anuncia la app");
  } finally {
    await r.cerrar();
  }
});

test("configuración en la nube: guarda el certificado SSL junto al .env", async () => {
  const { dir, r, base } = await enConfiguracion();
  try {
    const respuesta = await guardar(base, { ...VALIDOS, db_url: URL_NUBE, ca: PEM });
    assert.equal(respuesta.status, 200);
    await r.appListo;
    assert.equal(
      fs.readFileSync(path.join(dir, "FacturacionVTV", "supabase-ca.crt"), "utf8"),
      `${PEM}\n`,
    );
  } finally {
    await r.cerrar();
  }
});

test("configuración: sin la cabecera propia, con datos inválidos o sin conexión no guarda nada", async () => {
  const { env, r, base, falso } = await enConfiguracion({
    probarBd: async () => {
      throw new Error("password authentication failed");
    },
  });
  try {
    assert.equal((await guardar(base, VALIDOS, {})).status, 403, "otra página no puede guardar");
    const invalido = await guardar(base, { ...VALIDOS, anon_key: "" });
    assert.equal(invalido.status, 400);
    assert.match((await invalido.json()).error, /clave publicable/);
    const sinConexion = await guardar(base, VALIDOS);
    assert.equal(sinConexion.status, 400);
    assert.match(
      (await sinConexion.json()).error,
      /No se pudo conectar con la base: password authentication failed/,
    );
    assert.equal(fs.existsSync(env.FACTURACION_ENV), false);
    assert.equal(falso.llamadas.length, 0);
    const otroHost = await new Promise((resolve, reject) => {
      const u = new URL(base);
      http
        .get(
          { host: "127.0.0.1", port: u.port, path: "/", headers: { Host: "evil.example" } },
          (res) => {
            res.resume();
            resolve(res.statusCode);
          },
        )
        .on("error", reject);
    });
    assert.equal(otroHost, 403, "DNS rebinding");
  } finally {
    await r.cerrar();
  }
});

test("un .env incompleto muestra qué falta y conserva el resto al completarlo", async () => {
  const { env, r, base } = await enConfiguracion({
    contenido: "SUPABASE_URL=http://127.0.0.1:54321\nSUPABASE_ANON_KEY=\nPUERTO=3000\n# nota\n",
  });
  try {
    const estado = await (await fetch(`${base}/api/escritorio/estado`)).json();
    assert.match(estado.motivo, /Falta completar .*SUPABASE_ANON_KEY/);
    assert.equal(estado.actuales.supabase_url, "http://127.0.0.1:54321");
    assert.equal((await guardar(base, VALIDOS)).status, 200);
    await r.appListo;
    const guardado = fs.readFileSync(env.FACTURACION_ENV, "utf8");
    assert.match(guardado, /^# nota$/m);
    assert.match(guardado, /^SUPABASE_ANON_KEY=sb_publishable_x$/m);
  } finally {
    await r.cerrar();
  }
});

test("la línea que espera la ventana de escritorio", () => {
  assert.equal(LINEA_LISTA, "FACTURACION_ESCRITORIO_LISTA");
});
