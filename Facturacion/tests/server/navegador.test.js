// En un navegador real (Chromium de Playwright, el mismo de los E2E de la app principal): todo entra en
// la pantalla y se maneja con el teclado (decisión 2026-12-10). El diseño solo se puede comprobar
// en un navegador de verdad: happy-dom no calcula tamaños.
// Las funciones de evaluate/waitForFunction corren dentro del navegador.
/* global document */
import { test, before, after, describe } from "node:test";
import assert from "node:assert/strict";
import { chromium } from "@playwright/test";
import { levantarApp, reservarBaseLocal, supabaseLocal } from "./_entorno.js";

const sb = supabaseLocal();
const TAMANOS = [
  [1280, 720],
  [1366, 768],
  [1920, 1080],
];
const PANTALLAS = [
  "ventas",
  "clientes",
  "historial",
  "notas",
  "conectar",
  "configuracion",
  "configuracion?pestana=ticket",
  "configuracion?pestana=certificados",
  "configuracion?pestana=modo",
  "verificar",
  "verificar?pestana=pruebas",
  "verificar?pestana=errores",
  "log",
];

let entorno;
let navegador;
let liberarBase;

before(async () => {
  liberarBase = reservarBaseLocal(sb);
  entorno = await levantarApp({ sb });
  navegador = await chromium.launch();
});
after(async () => {
  await navegador?.close();
  await entorno?.cerrar();
  liberarBase?.();
});

async function ingresar(pagina) {
  await pagina.goto(`${entorno.url}/`);
  await pagina.getByLabel("Email").fill("admin@vtv.local");
  await pagina.getByLabel("Contraseña", { exact: true }).fill("admin1234");
  await pagina.getByRole("button", { name: "Entrar" }).click();
  await pagina.locator("[data-menu]").waitFor();
}

async function ir(pagina, ruta) {
  await pagina.goto(`${entorno.url}/#/${ruta}`);
  await pagina.locator(".cuerpo-pantalla > *").first().waitFor();
  // Las pantallas leen datos al montarse: se espera a que no quede nada "Buscando…".
  await pagina.waitForFunction(() => !/Buscando…|Cargando…/.test(document.body.innerText), null, {
    timeout: 10_000,
  });
}

describe("todo entra en la pantalla", () => {
  for (const [ancho, alto] of TAMANOS) {
    test(`${ancho}×${alto}: ninguna pantalla tiene scroll de página ni tablas que se pasen`, async () => {
      const pagina = await navegador.newPage({ viewport: { width: ancho, height: alto } });
      try {
        await ingresar(pagina);
        for (const ruta of PANTALLAS) {
          await ir(pagina, ruta);
          const m = await pagina.evaluate(() => ({
            alto: document.documentElement.scrollHeight,
            ancho: document.documentElement.scrollWidth,
            tablas: [...document.querySelectorAll(".cuerpo-pantalla table")]
              .filter((t) => t.offsetParent)
              .map((t) => ({ tabla: t.scrollWidth, caja: t.parentElement.clientWidth })),
          }));
          assert.ok(m.alto <= alto, `${ruta}: la página mide ${m.alto} px de alto (máx. ${alto})`);
          assert.ok(m.ancho <= ancho, `${ruta}: la página mide ${m.ancho} px de ancho`);
          for (const t of m.tablas)
            assert.ok(t.tabla <= t.caja, `${ruta}: una tabla mide ${t.tabla} px en ${t.caja} px`);
        }
      } finally {
        await pagina.close();
      }
    });
  }

  test("Ventas: la lista y el panel 'Facturar' (con su botón) quedan a la vista", async () => {
    const pagina = await navegador.newPage({ viewport: { width: 1366, height: 768 } });
    try {
      await ingresar(pagina);
      await ir(pagina, "ventas");
      const boton = pagina.getByRole("button", { name: "Facturar", exact: true });
      assert.ok(await boton.isVisible());
      const caja = await boton.boundingBox();
      assert.ok(caja.y + caja.height <= 768, "el botón Facturar se ve sin desplazar nada");
    } finally {
      await pagina.close();
    }
  });
});

describe("teclado", () => {
  test("Alt+número va a cada pantalla y ←/→ recorre el menú", async () => {
    const pagina = await navegador.newPage({ viewport: { width: 1366, height: 768 } });
    try {
      await ingresar(pagina);
      await pagina.keyboard.press("Alt+2");
      await pagina.waitForURL(/#\/empresas$/);
      await pagina.keyboard.press("Alt+3");
      await pagina.waitForURL(/#\/clientes$/);
      await pagina.keyboard.press("Alt+8");
      await pagina.waitForURL(/#\/verificar$/);
      const menu = pagina.locator("[data-menu] a");
      assert.equal(await menu.nth(0).getAttribute("aria-keyshortcuts"), "Alt+1");
      await menu.nth(0).focus();
      await pagina.keyboard.press("ArrowRight");
      assert.equal(await pagina.evaluate(() => document.activeElement.dataset.ruta), "empresas");
      await pagina.keyboard.press("ArrowLeft");
      await pagina.keyboard.press("ArrowLeft");
      // Da la vuelta: del primero al último (el botón Tutorial).
      assert.match(await pagina.evaluate(() => document.activeElement.textContent), /Tutorial/);
      await pagina.keyboard.press("Home");
      await pagina.keyboard.press("Enter");
      await pagina.waitForURL(/#\/ventas$/);
    } finally {
      await pagina.close();
    }
  });

  test("pestañas con ←/→ (queda en la dirección) y filas de una tabla con ↑/↓, Inicio y Fin", async () => {
    const pagina = await navegador.newPage({ viewport: { width: 1366, height: 768 } });
    try {
      await ingresar(pagina);
      await ir(pagina, "verificar");
      await pagina.getByRole("tab", { name: "1. Revisar todo" }).focus();
      await pagina.keyboard.press("ArrowRight");
      await pagina.keyboard.press("ArrowRight");
      const errores = pagina.getByRole("tab", { name: "3. Errores comunes" });
      assert.equal(await errores.getAttribute("aria-selected"), "true");
      assert.match(pagina.url(), /#\/verificar\?pestana=errores$/);
      assert.ok(await pagina.getByRole("tabpanel").getByRole("table").isVisible());

      // Tab entra a la tabla en una sola fila (no recorre todas).
      const filas = pagina.locator("[role=tabpanel]:not([hidden]) tbody tr");
      const cantidad = await filas.count();
      assert.ok(cantidad > 3, "hay errores comunes para recorrer");
      const enTab = await filas.evaluateAll((fs) => fs.filter((f) => f.tabIndex === 0).length);
      assert.equal(enTab, 1);
      await filas.first().focus();
      await pagina.keyboard.press("ArrowDown");
      await pagina.keyboard.press("ArrowDown");
      const indice = () =>
        pagina.evaluate(() =>
          [...document.activeElement.parentElement.children].indexOf(document.activeElement),
        );
      assert.equal(await indice(), 2);
      await pagina.keyboard.press("End");
      assert.equal(await indice(), cantidad - 1);
      // La última fila quedó a la vista dentro de su recuadro.
      const ultima = await filas.last().boundingBox();
      assert.ok(ultima.y + ultima.height <= 768);
      await pagina.keyboard.press("Home");
      assert.equal(await indice(), 0);
      // Recargar mantiene la pestaña elegida.
      await pagina.reload();
      await pagina.locator("[role=tab][aria-selected=true]").waitFor();
      assert.equal(
        await pagina.locator("[role=tab][aria-selected=true]").textContent(),
        "3. Errores comunes",
      );
    } finally {
      await pagina.close();
    }
  });
});
