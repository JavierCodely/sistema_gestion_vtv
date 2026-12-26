// Arma src-tauri/recursos/ para la app de escritorio (lo empaqueta el instalador):
//   recursos/app/   la app de facturación (server, public, el agente de impresión y el ejemplo del
//                   .env) con sus dependencias de producción (npm ci --omit=dev)
//   recursos/node/  el node.exe con el que se corre este script (la misma versión que los tests)
// Nunca copia un .env, certificados ni tests: el .env y los certificados viven en
// %LOCALAPPDATA%\FacturacionVTV de cada PC (la app los pide la primera vez).
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const AQUI = path.dirname(fileURLToPath(import.meta.url));
const FACTURACION = path.resolve(AQUI, "..");
const RECURSOS = path.join(AQUI, "src-tauri", "recursos");
const APP = path.join(RECURSOS, "app");

/** Qué se copia de Facturacion/ (carpetas enteras o archivos sueltos). */
export const COPIAR = [
  "package.json",
  "package-lock.json",
  ".env.example",
  "server",
  "public",
  "scripts/configurar.js",
  "print-agent/package.json",
  "print-agent/package-lock.json",
  "print-agent/agente.js",
  "print-agent/servicio.js",
  "print-agent/ticket.js",
  "print-agent/windows-raw.js",
  "print-agent/enviar-raw.ps1",
  "print-agent/listar-impresoras.ps1",
];

/** Lo que nunca puede terminar en el instalador. */
export const PROHIBIDOS = [/(^|[\\/])\.env$/i, /\.(key|pem|crt|p12|pfx)$/i, /(^|[\\/])certs[\\/]/i];

function copiar(relativo) {
  const origen = path.join(FACTURACION, relativo);
  const destino = path.join(APP, relativo);
  if (!fs.existsSync(origen)) throw new Error(`No existe ${origen}`);
  fs.mkdirSync(path.dirname(destino), { recursive: true });
  fs.cpSync(origen, destino, {
    recursive: true,
    filter: (f) => !PROHIBIDOS.some((p) => p.test(path.relative(FACTURACION, f))),
  });
}

/** npm con el mismo Node (sin pasar por la consola: los argumentos van tal cual). */
function npmCi(dir) {
  const npmCli = path.join(
    path.dirname(process.execPath),
    "node_modules",
    "npm",
    "bin",
    "npm-cli.js",
  );
  if (!fs.existsSync(npmCli)) throw new Error(`No se encontró npm junto a Node (${npmCli})`);
  execFileSync(
    process.execPath,
    [npmCli, "ci", "--omit=dev", "--ignore-scripts", "--no-audit", "--no-fund"],
    { cwd: dir, stdio: "inherit" },
  );
}

/** Archivos que quedaron en `dir` y no deberían estar (control final). */
export function prohibidosEn(dir) {
  const encontrados = [];
  const recorrer = (d) => {
    for (const e of fs.readdirSync(d, { withFileTypes: true })) {
      const ruta = path.join(d, e.name);
      if (e.isDirectory()) {
        if (e.name !== "node_modules") recorrer(ruta);
      } else if (PROHIBIDOS.some((p) => p.test(path.relative(dir, ruta)))) encontrados.push(ruta);
    }
  };
  recorrer(dir);
  return encontrados;
}

function principal() {
  fs.rmSync(RECURSOS, { recursive: true, force: true });
  fs.mkdirSync(APP, { recursive: true });
  for (const r of COPIAR) copiar(r);
  console.log("Instalando las dependencias de producción de la app…");
  npmCi(APP);
  npmCi(path.join(APP, "print-agent"));

  const node = path.join(RECURSOS, "node", "node.exe");
  fs.mkdirSync(path.dirname(node), { recursive: true });
  fs.copyFileSync(process.execPath, node);

  const malos = prohibidosEn(APP);
  if (malos.length) throw new Error(`No se pueden empaquetar: ${malos.join(", ")}`);
  console.log(`✔ Recursos listos en ${RECURSOS} (Node ${process.version})`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    principal();
  } catch (error) {
    console.error(`✖ ${error.message}`);
    process.exit(1);
  }
}
