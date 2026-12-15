import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import {
  PARTES,
  PASOS,
  rellenar,
  faltantes,
  unirDatos,
  indiceDe,
  PASO_POR_FALTANTE,
} from "../../public/tutorial/pasos.js";
import { ilustracion, TIPOS } from "../../public/tutorial/ilustraciones.js";

const leer = (ruta) => readFileSync(new URL(ruta, import.meta.url), "utf8");

test("las 7 partes de factura.md, cada una con pasos", () => {
  assert.equal(PARTES.length, 7);
  for (const parte of PARTES)
    assert.ok(
      PASOS.some((p) => p.parte === parte.numero),
      `parte ${parte.numero}`,
    );
});

test("cada paso tiene título, explicación, ilustración que existe, captura NN-nombre.png y checklist", () => {
  const ids = new Set();
  PASOS.forEach((p, i) => {
    assert.ok(p.titulo && p.texto.length > 0, p.id);
    assert.ok(TIPOS.includes(p.ilustracion.tipo), `${p.id}: ${p.ilustracion.tipo}`);
    assert.equal(p.captura, `${String(i + 1).padStart(2, "0")}-${p.id}.png`);
    assert.ok(p.checklist.length > 0, `${p.id} sin checklist`);
    assert.ok(p.pantalla, `${p.id} sin descripción de captura`);
    assert.ok(!ids.has(p.id), `id repetido ${p.id}`);
    ids.add(p.id);
  });
});

test("cubre los puntos obligatorios del tutorial", () => {
  const todo = JSON.stringify(PASOS);
  for (const frase of [
    "clave fiscal nivel 3",
    "WSASS - Autogestión Certificados Homologación",
    "Crear autorización a servicio",
    "ws_sr_constancia_inscripcion",
    "Administración de Certificados Digitales",
    "Factura Electrónica - Web Services",
    "--kiosk-printing",
    "print-agent",
    "instalar-inicio-windows.ps1",
    "Ejecutar con PowerShell",
    "Agente de impresion VTV",
    "-Quitar",
    "Imprimir ticket de prueba",
    "Verificar todo",
    "Emitir factura B de prueba ($121)",
    "Las facturas tendrán validez fiscal. ¿Continuar?",
    "Mis Comprobantes",
    "se comparte nunca",
    "Puede facturar",
    "npm run configurar",
    "FACTURACION_DB_URL",
    "Reintentar",
  ]) {
    assert.ok(todo.includes(frase.replaceAll('"', '\\"')), `falta: ${frase}`);
  }
});

test("los datos del usuario se completan solos en los comandos openssl", () => {
  const paso = PASOS[indiceDe("csr-openssl")];
  const datos = { cuit: "20123456786", razon_social: "PLANTA VTV SA", alias: "vtvprueba" };
  const comandos = paso.comandos.map((c) => rellenar(c, datos));
  assert.equal(comandos[0], "openssl genrsa -out clave.key 2048");
  assert.equal(
    comandos[1],
    'openssl req -new -key clave.key -subj "/C=AR/O=PLANTA VTV SA/CN=vtvprueba/serialNumber=CUIT 20123456786" -out pedido.csr',
  );
  const prod = PASOS[indiceDe("prod-clave")].comandos.map((c) =>
    rellenar(c, { ...datos, alias_produccion: "vtvprod" }),
  );
  assert.match(prod[1], /CN=vtvprod\//);
});

test("sin datos quedan marcadores visibles y se avisa qué falta", () => {
  const cmd = PASOS[indiceDe("csr-openssl")].comandos[1];
  assert.match(
    rellenar(cmd, {}),
    /O=TU RAZON SOCIAL\/CN=facturacionvtvprueba\/serialNumber=CUIT TUCUIT/,
  );
  assert.deepEqual(faltantes(cmd, {}).sort(), ["cuit", "razon_social"]);
  assert.deepEqual(faltantes(cmd, { cuit: "20123456786", razon_social: "X" }), []);
  assert.equal(rellenar("Hola {desconocido}", {}), "Hola {desconocido}");
});

test("unirDatos: la configuración gana a lo cargado en el tutorial y los vacíos no pisan", () => {
  const d = unirDatos(
    { cuit: "20111111112", razon_social: "Del tutorial", alias: "a" },
    { cuit: "20123456786", razon_social: "", alias: undefined },
  );
  assert.deepEqual(d, { cuit: "20123456786", razon_social: "Del tutorial", alias: "a" });
});

test("cada faltante de /api/estado lleva a un paso que existe", () => {
  for (const id of Object.values(PASO_POR_FALTANTE)) assert.ok(indiceDe(id) >= 0, id);
});

test("las ayudas '?' de cada pantalla apuntan a pasos que existen", () => {
  const app = leer("../../public/app.js");
  const ayudas = [...app.matchAll(/ayuda: "([\w-]+)"/g)].map((m) => m[1]);
  assert.equal(ayudas.length, 8);
  for (const id of ayudas) assert.ok(indiceDe(id) >= 0, id);
});

test("ilustraciones: SVG con recuadros rojos numerados y los datos del usuario (escapados)", () => {
  for (const tipo of TIPOS) {
    const svg = ilustracion(tipo, {
      cuit: "20123456786",
      razon_social: "A & B <SA>",
      alias: "vtvprueba",
    });
    assert.match(svg, /^<svg xmlns="http:\/\/www.w3.org\/2000\/svg"/, tipo);
    assert.match(svg, /<title>/, tipo);
    assert.doesNotMatch(svg, /<SA>/, `${tipo} no escapa`);
  }
  const login = ilustracion("arca-login", { cuit: "20123456786" });
  assert.match(login, /20123456786/);
  assert.equal((login.match(/class="marca"/g) ?? []).length, 4);
  assert.match(ilustracion("wsass-nuevo", { alias: "vtvprueba" }), /vtvprueba/);
  assert.match(ilustracion("arca-puntos-venta"), /Factura Electrónica - Web Services/);
  assert.match(ilustracion("no-existe"), /sin ilustración/);
});

test("LEEME de capturas y README listan exactamente las capturas de los pasos", () => {
  const leeme = leer("../../public/tutorial/capturas/LEEME.md");
  const readme = leer("../../README.md");
  const enLeeme = [...leeme.matchAll(/`(\d{2}-[\w-]+\.png)`/g)].map((m) => m[1]);
  const seccion = readme.slice(readme.indexOf("### Capturas reales"));
  const enReadme = [...seccion.matchAll(/`(\d{2}-[\w-]+\.png)`/g)].map((m) => m[1]);
  const esperadas = PASOS.map((p) => p.captura);
  assert.deepEqual(enLeeme, esperadas);
  assert.deepEqual(enReadme, esperadas);
});
