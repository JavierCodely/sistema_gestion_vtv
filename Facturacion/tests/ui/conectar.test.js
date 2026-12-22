// Asistente "Conectar con ARCA": lógica pura (public/lib/conexion.js) y la pantalla de punta a punta
// con una API falsa (happy-dom).
import { test, beforeEach, afterEach } from "node:test";
import assert from "node:assert/strict";
import { crearNavegador } from "./_dom.js";
import {
  aliasPropuesto,
  aliasValido,
  conectado,
  pasoInicial,
  pasosEnArca,
  revisarCertificado,
  rutaInicial,
} from "../../public/lib/conexion.js";
import { indiceDe } from "../../public/tutorial/pasos.js";

const CUIT = "20123456786";
const PEM = "-----BEGIN CERTIFICATE-----\nMIIBabc\n-----END CERTIFICATE-----";

let nav;
beforeEach(() => {
  nav = crearNavegador();
});
afterEach(async () => {
  await nav.cerrar();
});

const esperar = (ms = 0) => new Promise((r) => setTimeout(r, ms));
async function hasta(condicion, ms = 2000) {
  const fin = Date.now() + ms;
  while (!condicion()) {
    if (Date.now() > fin) throw new Error("No llegó a la condición esperada");
    await esperar(5);
  }
}

// --- Lógica pura ----------------------------------------------------------------------------------

test("pasoInicial: CUIT → pedido → certificado → probar; certificado vencido o de otro CUIT", () => {
  assert.equal(pasoInicial({ config: {} }), 1);
  assert.equal(pasoInicial({ config: { cuit: CUIT }, certificado: null }), 2);
  assert.equal(pasoInicial({ config: { cuit: CUIT }, certificado: { csr: true } }), 3);
  const vigente = { csr: true, certificado: true, cuit: CUIT, dias_para_vencer: 300 };
  assert.equal(pasoInicial({ config: { cuit: CUIT }, certificado: vigente }), 4);
  assert.equal(
    pasoInicial({ config: { cuit: CUIT }, certificado: { ...vigente, dias_para_vencer: -1 } }),
    3,
  );
  assert.equal(
    pasoInicial({ config: { cuit: CUIT }, certificado: { ...vigente, cuit: "20111111112" } }),
    2,
  );
  assert.equal(conectado({ config: { cuit: CUIT }, certificado: vigente }), false);
  assert.equal(conectado({ config: { cuit: CUIT, completa: true }, certificado: vigente }), true);
});

test("rutaInicial: arranca en el asistente si falta certificado, emisor o punto de venta", () => {
  assert.equal(rutaInicial({ falta: ["certificado"] }), "conectar");
  assert.equal(rutaInicial({ falta: ["punto_venta", "impresora"] }), "conectar");
  assert.equal(rutaInicial({ falta: ["impresora"] }), null);
  assert.equal(rutaInicial({ falta: [] }), null);
  assert.equal(rutaInicial(null), null);
});

test("pasos en ARCA por ambiente, con el alias y la sección del tutorial que existe", () => {
  const homo = pasosEnArca("homologacion", { alias: "factura20prueba" });
  assert.ok(homo.pasos.some((p) => /WSASS/.test(p.texto)));
  assert.ok(homo.pasos.some((p) => /wsfe/.test(p.texto)));
  assert.ok(homo.pasos.some((p) => /factura20prueba/.test(p.texto)));
  assert.ok(homo.pasos[0].enlace.startsWith("https://"));
  const prod = pasosEnArca("produccion");
  assert.ok(prod.pasos.some((p) => /Administración de Certificados Digitales/.test(p.texto)));
  assert.ok(prod.pasos.some((p) => /Factura Electrónica - Web Services/.test(p.texto)));
  for (const { seccion } of [homo, prod]) assert.ok(indiceDe(seccion) >= 0, seccion);
});

test("revisarCertificado: limpia el PEM y reconoce la clave o el pedido pegados por error", () => {
  assert.deepEqual(revisarCertificado(`  basura\n${PEM}\n más basura `), {
    certificado: `${PEM}\n`,
  });
  assert.match(revisarCertificado("").error, /Pegá el certificado/);
  assert.match(
    revisarCertificado("-----BEGIN PRIVATE KEY-----\nx\n-----END PRIVATE KEY-----").error,
    /clave privada/,
  );
  assert.match(
    revisarCertificado("-----BEGIN CERTIFICATE REQUEST-----\nx\n-----END CERTIFICATE REQUEST-----")
      .error,
    /pedido \(CSR\)/,
  );
  assert.match(revisarCertificado("hola").error, /No parece un certificado/);
});

test("alias: propuesto con el CUIT, solo letras y números", () => {
  assert.equal(aliasPropuesto("homologacion", "20-12345678-6"), "factura20123456786prueba");
  assert.equal(aliasPropuesto("produccion", CUIT), "factura20123456786");
  assert.equal(aliasValido("factura20123456786prueba"), true);
  assert.equal(aliasValido("con espacio"), false);
  assert.equal(aliasValido(""), false);
});

// --- Pantalla -------------------------------------------------------------------------------------

/** API falsa con estado: lo que se guarda se vuelve a leer. */
function apiConectar({ probar }) {
  const pedidos = [];
  let config = { ambiente: "homologacion", completa: false };
  let cert = {
    clave_generada: false,
    csr: false,
    certificado: false,
    alias: null,
    cuit: null,
    dias_para_vencer: null,
  };
  const api = {
    pedidos,
    config: () => config,
    async get(ruta) {
      pedidos.push({ metodo: "GET", ruta });
      if (ruta === "/api/certificados") return { homologacion: { ...cert }, produccion: null };
      throw new Error(`ruta no simulada: GET ${ruta}`);
    },
    async put(ruta, cuerpo) {
      pedidos.push({ metodo: "PUT", ruta, cuerpo });
      if (ruta !== "/api/configuracion") throw new Error(`ruta no simulada: PUT ${ruta}`);
      config = { ...config, ...cuerpo };
      config.completa = Boolean(
        config.cuit && config.razon_social && config.inicio_actividades && config.punto_venta,
      );
      return config;
    },
    async post(ruta, cuerpo) {
      pedidos.push({ metodo: "POST", ruta, cuerpo });
      if (ruta === "/api/certificados/generar") {
        cert = { ...cert, clave_generada: true, csr: true, alias: cuerpo.alias };
        return {
          csr: "-----BEGIN CERTIFICATE REQUEST-----\nPEDIDO\n-----END CERTIFICATE REQUEST-----",
        };
      }
      if (ruta === "/api/certificados/subir") {
        cert = { ...cert, certificado: true, cuit: config.cuit, dias_para_vencer: 700 };
        return cert;
      }
      if (ruta === "/api/conexion/probar") return probar();
      if (ruta === "/api/facturas/prueba")
        return {
          emision: {
            estado: "autorizada",
            tipo: "factura",
            clase: "B",
            cbte_tipo: 6,
            pto_vta: 1,
            numero: 1,
            numero_formateado: "00001-00000001",
            cae: "70000000000001",
            cae_vto: "2026-12-20",
          },
        };
      throw new Error(`ruta no simulada: POST ${ruta}`);
    },
    async descargar() {
      throw new Error("sin descargas en el test");
    },
  };
  return api;
}

function ctxDe(api) {
  let cache = null;
  const ctx = {
    api,
    ayudas: [],
    rutas: [],
    estado: () => ({ ambiente: "homologacion", falta: [] }),
    configuracion: async () => (cache ??= structuredClone(api.config())),
    invalidarConfiguracion() {
      cache = null;
    },
    recargarEstado: async () => ({ ambiente: "homologacion" }),
    irA: (r) => ctx.rutas.push(r),
    ayuda: (s) => ctx.ayudas.push(s),
  };
  return ctx;
}

const $ = (sel) => nav.document.querySelector(sel);
const boton = (texto) =>
  [...nav.document.querySelectorAll("button")].find((b) => b.textContent.includes(texto));
function escribir(sel, valor) {
  const el = $(sel);
  el.value = valor;
  el.dispatchEvent(new nav.window.Event("input", { bubbles: true }));
}
function enviar(sel = "form") {
  $(sel).dispatchEvent(new nav.window.Event("submit", { bubbles: true, cancelable: true }));
}

const conexionOk = () => ({
  ambiente: "homologacion",
  autenticacion: { ok: true, detalle: "ARCA aceptó el certificado." },
  puntos_venta: [],
  punto_sugerido: 1,
  aviso_puntos: "En homologación ARCA no lista puntos de venta: se usa el 1.",
  emisor: {
    razon_social: "PLANTA VTV SA",
    domicilio: "RUTA 9 KM 1, SALTA",
    condicion_iva_id: 1,
    condicion_iva: "IVA Responsable Inscripto",
  },
  aviso_emisor: null,
});

test("Conectar: de cero a la factura de prueba (CUIT, pedido, certificado, datos de ARCA, CAE)", async () => {
  const { montar } = await import("../../public/pantallas/conectar.js");
  const api = apiConectar({ probar: conexionOk });
  const ctx = ctxDe(api);
  const contenedor = nav.document.createElement("div");
  nav.document.body.append(contenedor);
  await montar(contenedor, ctx);

  // Paso 1: CUIT inválido avisa; válido (con guiones) se guarda sin guiones.
  assert.match($("h2").textContent, /Paso 1 de 5: Tu CUIT/);
  escribir('[data-campo="cuit"]', "20-12345678-7");
  enviar();
  assert.match($(".error").textContent, /no es válido/);
  assert.equal(api.pedidos.filter((p) => p.metodo === "PUT").length, 0);
  escribir('[data-campo="cuit"]', "20-12345678-6");
  enviar();
  await hasta(() => /Paso 2/.test($("h2")?.textContent ?? ""));
  assert.deepEqual(api.pedidos.find((p) => p.metodo === "PUT").cuerpo, { cuit: CUIT });

  // Paso 2: alias propuesto; alias inválido no genera; el pedido se muestra con los pasos en ARCA.
  assert.equal($('[data-campo="alias"]').value, "factura20123456786prueba");
  $('[data-campo="alias"]').value = "con espacio";
  $('[data-accion="generar"]').click();
  assert.match($(".error").textContent, /sin espacios/);
  $('[data-campo="alias"]').value = "facturavtvprueba";
  $('[data-accion="generar"]').click();
  await hasta(() => $('[data-campo="csr"]'));
  assert.deepEqual(api.pedidos.find((p) => p.ruta === "/api/certificados/generar").cuerpo, {
    ambiente: "homologacion",
    alias: "facturavtvprueba",
  });
  assert.match($('[data-campo="csr"]').value, /PEDIDO/);
  assert.match($(".lista-arca").textContent, /WSASS/);
  assert.match($(".lista-arca").textContent, /facturavtvprueba/);
  assert.equal($(".lista-arca a").getAttribute("rel"), "noopener noreferrer");
  boton("Ver los pasos con imágenes").click();
  assert.deepEqual(ctx.ayudas, ["arca-ingresar"]);
  $('[data-accion="ya-tengo"]').click();

  // Paso 3: pegar la clave por error avisa y no sube; el certificado (con basura alrededor) sube limpio.
  assert.match($("h2").textContent, /Paso 3/);
  $('[data-campo="certificado"]').value =
    "-----BEGIN PRIVATE KEY-----\nx\n-----END PRIVATE KEY-----";
  enviar();
  assert.match($(".error").textContent, /clave privada/);
  assert.equal(
    api.pedidos.some((p) => p.ruta === "/api/certificados/subir"),
    false,
  );
  $('[data-campo="certificado"]').value = `copiado de WSASS:\n${PEM}\n`;
  enviar();

  // Paso 4: prueba la conexión sola y propone los datos de ARCA.
  await hasta(() => $('[data-estado="conectado"]'));
  assert.deepEqual(api.pedidos.find((p) => p.ruta === "/api/certificados/subir").cuerpo, {
    ambiente: "homologacion",
    certificado: `${PEM}\n`,
  });
  assert.equal($('[data-campo="razon_social"]').value, "PLANTA VTV SA");
  assert.equal($('[data-campo="domicilio"]').value, "RUTA 9 KM 1, SALTA");
  assert.equal($('[data-campo="condicion_iva"]').value, "IVA Responsable Inscripto");
  assert.equal($('[data-campo="punto_venta"]').value, "1");
  assert.match($('[data-aviso="puntos"]').textContent, /homologación/);
  // Sin inicio de actividades no guarda.
  enviar(".conectar-emisor");
  assert.match($(".conectar-emisor .error").textContent, /inicio de actividades/);
  $('[data-campo="inicio_actividades"]').value = "2020-03-01";
  enviar(".conectar-emisor");
  await hasta(() => /Paso 5/.test($("h2")?.textContent ?? ""));
  assert.deepEqual(api.pedidos.filter((p) => p.metodo === "PUT").at(-1).cuerpo, {
    razon_social: "PLANTA VTV SA",
    domicilio: "RUTA 9 KM 1, SALTA",
    condicion_iva: "IVA Responsable Inscripto",
    inicio_actividades: "2020-03-01",
    iibb: null,
    punto_venta: 1,
  });

  // Paso 5: factura B de prueba con CAE; "Ir a facturar" lleva a Ventas.
  $('[data-accion="factura-prueba"]').click();
  await hasta(() => $('[data-estado="prueba-autorizada"]'));
  assert.deepEqual(api.pedidos.find((p) => p.ruta === "/api/facturas/prueba").cuerpo, {
    clase: "B",
  });
  assert.match($('[data-estado="prueba-autorizada"]').textContent, /70000000000001/);
  boton("Ir a facturar").click();
  assert.deepEqual(ctx.rutas, ["ventas"]);
});

test("Conectar: si ARCA no acepta el certificado muestra qué hacer y deja probar de nuevo", async () => {
  const { montar } = await import("../../public/pantallas/conectar.js");
  let intentos = 0;
  const api = apiConectar({
    probar: () => {
      intentos += 1;
      return intentos === 1
        ? {
            ambiente: "homologacion",
            autenticacion: {
              ok: false,
              detalle: "Computador no autorizado a acceder al servicio",
              solucion: 'En WSASS, "Crear autorización a servicio" para wsfe.',
            },
            puntos_venta: [],
            emisor: null,
          }
        : {
            ...conexionOk(),
            emisor: null,
            aviso_emisor: "No se pudieron traer tus datos de ARCA.",
          };
    },
  });
  // Arranca con el certificado ya cargado: directo al paso 4.
  await api.put("/api/configuracion", { cuit: CUIT });
  await api.post("/api/certificados/generar", { alias: "a" });
  await api.post("/api/certificados/subir", {});
  const contenedor = nav.document.createElement("div");
  nav.document.body.append(contenedor);
  await montar(contenedor, ctxDe(api));

  await hasta(() => $('[data-estado="sin-conexion"]'));
  assert.match($('[data-estado="sin-conexion"]').textContent, /Crear autorización a servicio/);
  assert.ok($(".lista-arca"), "repite los pasos en ARCA");
  boton("Probar de nuevo").click();
  await hasta(() => $('[data-estado="conectado"]'));
  assert.equal(intentos, 2);
  assert.match($('[data-aviso="emisor"]').textContent, /No se pudieron traer/);
  assert.equal($('[data-campo="razon_social"]').value, "", "sin padrón se carga a mano");
});

test("Conectar: ya conectado arranca en el final y no vuelve a llamar a ARCA", async () => {
  const { montar } = await import("../../public/pantallas/conectar.js");
  const api = apiConectar({ probar: conexionOk });
  await api.put("/api/configuracion", {
    cuit: CUIT,
    razon_social: "X",
    inicio_actividades: "2020-01-01",
    punto_venta: 3,
  });
  await api.post("/api/certificados/generar", { alias: "a" });
  await api.post("/api/certificados/subir", {});
  api.pedidos.length = 0;
  const contenedor = nav.document.createElement("div");
  nav.document.body.append(contenedor);
  await montar(contenedor, ctxDe(api));
  assert.match($("h2").textContent, /Paso 5/);
  assert.equal(
    api.pedidos.some((p) => p.ruta === "/api/conexion/probar"),
    false,
  );
  assert.equal($(".conectar-pasos li.hecho") !== null, true);
  $('[data-accion="probar-de-nuevo"]').click();
  await hasta(() => $('[data-estado="conectado"]'));
  assert.equal($('[data-campo="razon_social"]').value, "X", "lo ya guardado gana a lo de ARCA");
});
