// Corre `npm run verificar` por partes, una por vez, cada una en su propio proceso: al terminar
// una parte su memoria se libera antes de empezar la siguiente (la máquina tiene poca RAM y
// Vitest, el build y Playwright juntos la agotaban). Se detiene en la primera parte que falla.
//
// Uso:
//   npm run verificar                 todas las partes, en orden
//   npm run verificar -- --desde 4    retoma desde la parte 4 (las anteriores ya pasaron)
//   npm run verificar -- --solo 2     solo la parte 2
//   npm run verificar -- --lista      muestra las partes
// Cada parte también existe suelta: `npm run verificar:<n>-<nombre>` (ver package.json).
import { spawnSync } from "node:child_process";

const PARTES = [
  { n: 1, script: "verificar:1-estatico", que: "tipos, lint, formato y SQL de producción al día" },
  { n: 2, script: "verificar:2-unit", que: "tests unitarios (Vitest, 2 workers)" },
  { n: 3, script: "verificar:3-build", que: "build de la app" },
  {
    n: 4,
    script: "verificar:4-base",
    que: "db:reset, pgTAP, scripts de producción y Edge Functions",
  },
  { n: 5, script: "verificar:5-facturacion", que: "app Facturacion/ (ARCA falso)" },
  { n: 6, script: "verificar:6-e2e", que: "E2E (Playwright)" },
];

function numeroDe(flag) {
  const i = process.argv.indexOf(flag);
  if (i === -1) return null;
  const n = Number(process.argv[i + 1]);
  if (!PARTES.some((p) => p.n === n)) {
    console.error(`${flag} necesita un número de parte entre 1 y ${PARTES.length}.`);
    process.exit(2);
  }
  return n;
}

if (process.argv.includes("--lista")) {
  for (const p of PARTES) console.log(`${p.n}. ${p.que}  (npm run ${p.script})`);
  process.exit(0);
}

const solo = numeroDe("--solo");
const desde = numeroDe("--desde") ?? 1;
const aCorrer = PARTES.filter((p) => (solo ? p.n === solo : p.n >= desde));
const npm = process.platform === "win32" ? "npm.cmd" : "npm";

for (const p of aCorrer) {
  console.log(`\n━━━ Parte ${p.n}/${PARTES.length}: ${p.que} ━━━`);
  const inicio = Date.now();
  const r = spawnSync(npm, ["run", p.script], {
    stdio: "inherit",
    shell: process.platform === "win32",
  });
  const segundos = Math.round((Date.now() - inicio) / 1000);
  if (r.status !== 0) {
    console.error(`\n✘ Falló la parte ${p.n} (${p.que}) a los ${segundos} s.`);
    console.error(`  Corregí y retomá con: npm run verificar -- --desde ${p.n}`);
    process.exit(r.status ?? 1);
  }
  console.log(`✔ Parte ${p.n} en ${segundos} s.`);
}
console.log(`\n✔ Verificación completa (${aCorrer.map((p) => p.n).join(", ")}).`);
