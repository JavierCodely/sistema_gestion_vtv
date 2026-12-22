import { test, beforeEach, afterEach } from "node:test";
import assert from "node:assert/strict";
import { crearNavegador, almacenEnMemoria } from "./_dom.js";
import { crearAsistente, CLAVE_RESPALDO } from "../../public/tutorial/asistente.js";
import { crearVerificadorCapturas } from "../../public/tutorial/capturas.js";
import { PASOS, indiceDe } from "../../public/tutorial/pasos.js";

let nav;
beforeEach(() => {
  nav = crearNavegador();
});
afterEach(async () => {
  await nav.cerrar();
});

/** API falsa de /api/tutorial. */
function apiFalsa({ inicial = null, falla = false } = {}) {
  const guardados = [];
  let actual = inicial;
  return {
    guardados,
    async get(ruta) {
      assert.equal(ruta, "/api/tutorial");
      if (falla) throw new Error("sin conexión");
      return actual;
    },
    async put(ruta, cuerpo) {
      assert.equal(ruta, "/api/tutorial");
      if (falla) throw new Error("sin conexión");
      guardados.push(structuredClone(cuerpo));
      actual = cuerpo;
      return cuerpo;
    },
  };
}

function armar({
  api = apiFalsa(),
  almacen = almacenEnMemoria(),
  capturas = new Set(),
  datos = {},
  portapapeles,
} = {}) {
  const raiz = nav.document.createElement("div");
  nav.document.body.append(raiz);
  const navegaciones = [];
  const asistente = crearAsistente({
    raiz,
    api,
    almacen,
    existeCaptura: async (nombre) => capturas.has(nombre),
    obtenerDatos: async () => datos,
    alNavegar: (r) => navegaciones.push(r),
    portapapeles,
  });
  return { asistente, raiz, api, almacen, navegaciones };
}

const titulo = (raiz) => raiz.querySelector(".tutorial-paso h2")?.textContent;
const clic = async (raiz, accion) => {
  raiz.querySelector(`[data-accion="${accion}"]`).click();
  await new Promise((r) => setTimeout(r, 0));
};

test("se abre solo si el tutorial no se terminó (y empieza en el paso 1)", async () => {
  const { asistente, raiz } = armar();
  const abrio = await asistente.abrirSiCorresponde({ falta: [] });
  assert.equal(abrio, true);
  assert.equal(titulo(raiz), PASOS[0].titulo);
  assert.match(
    raiz.querySelector(".texto-progreso").textContent,
    new RegExp(`Paso 1 de ${PASOS.length} · Parte 1 de 7`),
  );
  assert.equal(raiz.querySelector('[role="progressbar"]').getAttribute("aria-valuenow"), "1");
  assert.equal(raiz.querySelector('[data-accion="anterior"]').disabled, true);
});

test("no se abre si está terminado y no falta nada; si falta algo, va al paso que corresponde", async () => {
  const terminado = { paso: 5, hechos: {}, terminado: true };
  const a = armar({ api: apiFalsa({ inicial: terminado }) });
  assert.equal(await a.asistente.abrirSiCorresponde({ falta: [] }), false);
  assert.equal(a.asistente.abierto(), false);

  const b = armar({ api: apiFalsa({ inicial: terminado }) });
  assert.equal(await b.asistente.abrirSiCorresponde({ falta: ["certificado"] }), true);
  assert.equal(b.asistente.progreso().paso, indiceDe("csr-app"));
});

test("Siguiente / Anterior navegan y guardan el progreso en la API y en localStorage", async () => {
  const { asistente, raiz, api, almacen } = armar();
  await asistente.abrir();
  await clic(raiz, "siguiente");
  await asistente.esperarGuardado();
  assert.equal(titulo(raiz), PASOS[1].titulo);
  assert.equal(api.guardados.at(-1).paso, 1);
  assert.equal(JSON.parse(almacen.getItem(CLAVE_RESPALDO)).paso, 1);
  await clic(raiz, "siguiente");
  await clic(raiz, "anterior");
  await asistente.esperarGuardado();
  assert.equal(titulo(raiz), PASOS[1].titulo);
  assert.equal(api.guardados.at(-1).paso, 1);
  assert.equal(raiz.querySelector('[data-accion="anterior"]').disabled, false);
});

test("salir y retomar: vuelve al paso guardado en la API", async () => {
  const api = apiFalsa({
    inicial: {
      paso: indiceDe("wsass-certificado"),
      hechos: { requisitos: [0, 1] },
      terminado: false,
    },
  });
  const { asistente, raiz } = armar({ api });
  await asistente.abrirSiCorresponde({ falta: ["emisor"] });
  assert.equal(titulo(raiz), PASOS[indiceDe("wsass-certificado")].titulo);
  await clic(raiz, "salir");
  assert.equal(asistente.abierto(), false);
  assert.equal(raiz.querySelector(".tutorial"), null);
  await asistente.abrirIndice();
  assert.equal(titulo(raiz), PASOS[indiceDe("wsass-certificado")].titulo, "retoma donde quedó");
  assert.equal(raiz.querySelector(".tutorial-indice").hidden, false);
});

test("si la API no responde, retoma desde el respaldo de localStorage y avisa al guardar", async () => {
  const almacen = almacenEnMemoria({
    [CLAVE_RESPALDO]: JSON.stringify({ paso: 4, hechos: {}, terminado: false }),
  });
  const { asistente, raiz } = armar({ api: apiFalsa({ falla: true }), almacen });
  await asistente.abrirSiCorresponde({ falta: [] });
  assert.equal(asistente.progreso().paso, 4);
  await clic(raiz, "siguiente");
  await asistente.esperarGuardado();
  assert.equal(JSON.parse(almacen.getItem(CLAVE_RESPALDO)).paso, 5);
  assert.match(raiz.querySelector(".tutorial-aviso-guardado").textContent, /guardado en esta PC/);
});

test("funciona aunque localStorage tire error", async () => {
  const roto = {
    getItem() {
      throw new Error("bloqueado");
    },
    setItem() {
      throw new Error("bloqueado");
    },
  };
  const { asistente, raiz } = armar({ almacen: roto });
  await asistente.abrir();
  await clic(raiz, "siguiente");
  assert.equal(asistente.progreso().paso, 1);
});

test("índice: salta a cualquier paso de cualquier parte", async () => {
  const { asistente, raiz } = armar();
  await asistente.abrirIndice();
  const nav = raiz.querySelector(".tutorial-indice");
  assert.equal(nav.querySelectorAll("h3").length, 7);
  assert.equal(nav.querySelectorAll("[data-paso]").length, PASOS.length);
  nav.querySelector('[data-paso="prod-punto-venta"]').click();
  await new Promise((r) => setTimeout(r, 0));
  assert.equal(titulo(raiz), PASOS[indiceDe("prod-punto-venta")].titulo);
});

test("abrir una sección (botón '?') muestra ese paso", async () => {
  const { asistente, raiz } = armar();
  await asistente.abrir({ seccion: "uso-facturar" });
  assert.equal(raiz.querySelector(".tutorial-paso h2").dataset.paso, "uso-facturar");
});

test("checklist '☐ Hice esto' se guarda y el índice lo marca ✅ al completarlo", async () => {
  const { asistente, raiz, api } = armar();
  await asistente.abrir({ seccion: "modos", indice: true });
  const cajas = raiz.querySelectorAll(".checklist input[type=checkbox]");
  assert.equal(cajas.length, 1);
  assert.match(raiz.querySelector(".checklist label").textContent, /Hice esto:/);
  cajas[0].checked = true;
  cajas[0].dispatchEvent(new nav.window.Event("change"));
  await asistente.esperarGuardado();
  assert.deepEqual(api.guardados.at(-1).hechos.modos, [0]);
  assert.match(raiz.querySelector('[data-paso="modos"]').textContent, /^✅/);
});

test("ilustración SVG si no hay captura; captura real si existe; clic = zoom", async () => {
  const id = "arca-ingresar";
  const captura = PASOS[indiceDe(id)].captura;
  const sin = armar({ datos: { cuit: "20123456786" } });
  await sin.asistente.abrir({ seccion: id });
  const fig = sin.raiz.querySelector(".tutorial-figura");
  assert.equal(fig.dataset.tipo, "ilustracion");
  assert.ok(fig.querySelector("svg"));
  assert.match(fig.innerHTML, /20123456786/, "el CUIT aparece en la ilustración");
  fig.click();
  assert.ok(sin.raiz.querySelector(".tutorial-zoom svg"), "zoom con la ilustración");
  sin.raiz.querySelector(".cerrar-zoom").click();
  assert.equal(sin.raiz.querySelector(".tutorial-zoom"), null);

  const con = armar({ capturas: new Set([captura]) });
  await con.asistente.abrir({ seccion: id });
  const fig2 = con.raiz.querySelector(".tutorial-figura");
  assert.equal(fig2.dataset.tipo, "captura");
  assert.equal(fig2.querySelector("img").getAttribute("src"), `tutorial/capturas/${captura}`);
});

test("verificador de capturas: pide el índice una sola vez (sin un 404 por captura que falta)", async () => {
  const pedidos = [];
  const existe = crearVerificadorCapturas({
    fetch: async (url) => {
      pedidos.push(url);
      return {
        ok: true,
        headers: { get: () => "application/json; charset=utf-8" },
        json: async () => ["01-a.png", 7, "03-c.png"],
      };
    },
  });
  assert.equal(await existe("01-a.png"), true);
  assert.equal(await existe("02-b.png"), false);
  assert.equal(await existe("03-c.png"), true);
  assert.deepEqual(pedidos, ["tutorial/capturas/indice.json"]);
});

test("verificador de capturas: sin índice (error, HTML o sin red) usa las ilustraciones", async () => {
  const respuestas = [
    async () => ({ ok: false, headers: { get: () => "text/plain" } }),
    async () => ({ ok: true, headers: { get: () => "text/html" }, json: async () => ["01-a.png"] }),
    async () => {
      throw new Error("sin red");
    },
  ];
  for (const fetch of respuestas) {
    assert.equal(await crearVerificadorCapturas({ fetch })("01-a.png"), false);
  }
});

test("comandos con 'Copiar' y datos del usuario completados (de la config y de 'Tus datos')", async () => {
  const copiado = [];
  const { asistente, raiz } = armar({
    datos: { cuit: "20123456786" },
    portapapeles: { writeText: async (t) => copiado.push(t) },
  });
  await asistente.abrir({ seccion: "tus-datos" });
  const razon = raiz.querySelector('[data-dato="razon_social"]');
  razon.value = "PLANTA VTV SA";
  razon.dispatchEvent(new nav.window.Event("change"));
  const alias = raiz.querySelector('[data-dato="alias"]');
  alias.value = "vtvprueba";
  alias.dispatchEvent(new nav.window.Event("change"));
  await asistente.esperarGuardado();
  assert.equal(
    raiz.querySelector('[data-dato="cuit"]').value,
    "20123456786",
    "propone el CUIT de la configuración",
  );

  await asistente.irA(indiceDe("csr-openssl"));
  const codigos = [...raiz.querySelectorAll(".comando code")].map((c) => c.textContent);
  assert.equal(
    codigos[1],
    'openssl req -new -key clave.key -subj "/C=AR/O=PLANTA VTV SA/CN=vtvprueba/serialNumber=CUIT 20123456786" -out pedido.csr',
  );
  assert.equal(raiz.querySelector(".comandos .aviso"), null, "no avisa faltantes");
  raiz.querySelectorAll('[data-accion="copiar"]')[1].click();
  await new Promise((r) => setTimeout(r, 0));
  assert.deepEqual(copiado, [codigos[1]]);
  assert.match(raiz.querySelectorAll(".copiado")[1].textContent, /Copiado/);
});

test("sin CUIT ni razón social, el comando avisa qué falta", async () => {
  const { asistente, raiz } = armar();
  await asistente.abrir({ seccion: "csr-openssl" });
  assert.match(raiz.querySelector(".comandos .aviso").textContent, /CUIT y razón social/);
});

test("el botón de la pantalla navega y cierra el tutorial (queda guardado en ese paso)", async () => {
  const { asistente, raiz, navegaciones } = armar();
  await asistente.abrir({ seccion: "app-emisor" });
  raiz.querySelector('[data-accion="ir"]').click();
  assert.deepEqual(navegaciones, ["configuracion"]);
  assert.equal(asistente.abierto(), false);
  assert.equal(asistente.progreso().paso, indiceDe("app-emisor"));
});

test("en el último paso, 'Terminar' marca el tutorial como terminado y lo cierra", async () => {
  const { asistente, raiz, api } = armar();
  await asistente.abrir({ paso: PASOS.length - 1 });
  assert.match(raiz.querySelector('[data-accion="siguiente"]').textContent, /Terminar/);
  await clic(raiz, "siguiente");
  await asistente.esperarGuardado();
  assert.equal(api.guardados.at(-1).terminado, true);
  assert.equal(asistente.abierto(), false);
});

test("Esc cierra el tutorial", async () => {
  const { asistente, raiz } = armar();
  await asistente.abrir();
  raiz
    .querySelector(".tutorial")
    .dispatchEvent(new nav.window.KeyboardEvent("keydown", { key: "Escape", bubbles: true }));
  assert.equal(asistente.abierto(), false);
});

test("el checklist también lee el formato [true, false] y lo guarda como índices", async () => {
  const { indicesMarcados } = await import("../../public/tutorial/asistente.js");
  assert.deepEqual(indicesMarcados([true, false, true]), [0, 2]);
  assert.deepEqual(indicesMarcados([0, 2]), [0, 2]);
  assert.deepEqual(indicesMarcados(null), []);
  const api = apiFalsa({
    inicial: {
      paso: indiceDe("csr-app"),
      hechos: { "csr-app": [true, false, false] },
      terminado: false,
    },
  });
  const { asistente, raiz } = armar({ api });
  await asistente.abrirSiCorresponde({ falta: [] });
  const cajas = raiz.querySelectorAll(".checklist input[type=checkbox]");
  assert.deepEqual(
    [...cajas].map((c) => c.checked),
    [true, false, false],
  );
  cajas[1].checked = true;
  cajas[1].dispatchEvent(new nav.window.Event("change"));
  await asistente.esperarGuardado();
  assert.deepEqual(api.guardados.at(-1).hechos["csr-app"], [0, 1]);
});

test("la clase 'tutorial' es solo de la ventana del tutorial (pantalla completa)", async () => {
  // `.tutorial` es position: fixed + inset: 0: un botón con esa clase tapaba toda la app (página
  // en blanco con solo "📘 Tutorial" arriba). Ningún otro elemento la puede usar.
  const { readdir, readFile } = await import("node:fs/promises");
  const path = await import("node:path");
  const raizPublic = new URL("../../public/", import.meta.url);
  const archivos = (await readdir(raizPublic, { recursive: true })).filter((f) =>
    f.endsWith(".js"),
  );
  const usos = [];
  for (const archivo of archivos) {
    const texto = await readFile(new URL(archivo.replaceAll(path.sep, "/"), raizPublic), "utf8");
    for (const m of texto.matchAll(/class:\s*[`"']([^`"']*)[`"']/g)) {
      if (m[1].split(/\s+/).includes("tutorial")) usos.push(archivo.replaceAll(path.sep, "/"));
    }
  }
  assert.deepEqual(usos, ["tutorial/asistente.js"]);
});
