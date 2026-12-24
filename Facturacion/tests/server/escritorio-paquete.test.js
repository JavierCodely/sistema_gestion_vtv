// Qué empaqueta el instalador de escritorio (escritorio/preparar.mjs): todo lo que importa el
// servidor tiene que estar copiado, y nunca un .env, certificados ni claves.
import { test } from "node:test";
import assert from "node:assert/strict";
import { EventEmitter } from "node:events";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { COPIAR, PROHIBIDOS, prohibidosEn } from "../../escritorio/preparar.mjs";
import { vigilarVentana } from "../../server/escritorio.js";

const RAIZ = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..", "..");

function archivosJs(relativo) {
  const ruta = path.join(RAIZ, relativo);
  if (fs.statSync(ruta).isFile()) return ruta.endsWith(".js") ? [ruta] : [];
  return fs
    .readdirSync(ruta, { recursive: true })
    .map((f) => path.join(ruta, f))
    .filter((f) => f.endsWith(".js") && fs.statSync(f).isFile());
}

const copiado = (absoluta) =>
  COPIAR.some((r) => {
    const base = path.join(RAIZ, r);
    return absoluta === base || absoluta.startsWith(base + path.sep);
  });

test("todo import relativo del servidor y del agente apunta a algo que se empaqueta", () => {
  const faltan = [];
  for (const archivo of COPIAR.flatMap(archivosJs)) {
    const texto = fs.readFileSync(archivo, "utf8");
    for (const [, destino] of texto.matchAll(/(?:from|import)\s*\(?\s*"(\.{1,2}\/[^"]+)"/g)) {
      const absoluta = path.resolve(path.dirname(archivo), destino);
      if (!copiado(absoluta)) faltan.push(`${path.relative(RAIZ, archivo)} → ${destino}`);
    }
  }
  assert.deepEqual(faltan, []);
  for (const r of COPIAR) assert.ok(fs.existsSync(path.join(RAIZ, r)), `existe ${r}`);
  for (const f of [
    "server/escritorio.js",
    "server/escritorio/configurar.html",
    "print-agent/servicio.js",
  ]) {
    assert.ok(copiado(path.join(RAIZ, f)), `se empaqueta ${f}`);
  }
});

test("nunca se empaquetan el .env, certificados ni claves", () => {
  for (const malo of [".env", "certs/cert.crt", "server/x.key", "a/b.pem", "c.pfx"]) {
    assert.ok(
      PROHIBIDOS.some((p) => p.test(malo)),
      malo,
    );
  }
  assert.ok(!PROHIBIDOS.some((p) => p.test(".env.example")), "el ejemplo sí");
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "paquete-"));
  fs.mkdirSync(path.join(dir, "certs"));
  fs.mkdirSync(path.join(dir, "node_modules", "x"), { recursive: true });
  fs.writeFileSync(path.join(dir, ".env"), "A=1");
  fs.writeFileSync(path.join(dir, ".env.example"), "A=");
  fs.writeFileSync(path.join(dir, "certs", "LEEME.md"), "x");
  fs.writeFileSync(path.join(dir, "node_modules", "x", "prueba.pem"), "x");
  const encontrados = prohibidosEn(dir).map((f) => path.relative(dir, f));
  assert.deepEqual(encontrados.sort(), [".env", path.join("certs", "LEEME.md")].sort());
});

test("vigilarVentana: si se corta la entrada (se cerró la ventana), el servidor se cierra", () => {
  for (const evento of ["end", "close", "error"]) {
    const entrada = Object.assign(new EventEmitter(), { resume() {} });
    let salidas = 0;
    vigilarVentana(entrada, () => {
      salidas += 1;
    });
    entrada.emit(evento);
    assert.equal(salidas, 1, evento);
  }
});
