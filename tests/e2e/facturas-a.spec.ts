import { expect, type Locator, type Page, test } from "@playwright/test";
import {
  abrirTurnoComoAdmin,
  ADMIN,
  CAJERO,
  cerrarTurnoDesdeBarra,
  confirmarVenta,
  escribirPatente,
  ingresar,
  ingresarEfectivo,
  irAlFondoDelSocio,
  trabajarEnCaja,
  unico,
  venderEnCaja,
} from "./utilidades";

async function elegir(page: Page, contenedor: Locator, etiqueta: string, opcion: RegExp | string) {
  await contenedor.getByLabel(etiqueta).click();
  await page.getByRole("option", { name: opcion }).click();
}

/** CUIT válido y distinto en cada corrida (mismo dígito verificador que `cuit_valido`). */
function cuitAlAzar(): string {
  const pesos = [5, 4, 3, 2, 7, 6, 5, 4, 3, 2];
  for (;;) {
    const base = `30${String(Math.floor(Math.random() * 1e8)).padStart(8, "0")}`;
    const suma = pesos.reduce((total, peso, i) => total + Number(base[i]) * peso, 0);
    const verificador = 11 - (suma % 11);
    if (verificador === 10) continue;
    return `${base}${String(verificador === 11 ? 0 : verificador)}`;
  }
}

/** PDF mínimo (unos bytes) para la factura. */
const PDF = {
  name: "factura.pdf",
  mimeType: "application/pdf",
  buffer: Buffer.from("%PDF-1.4\n1 0 obj<<>>endobj\ntrailer<<>>\n%%EOF\n"),
};

test("facturas A: el cajero vende por transferencia a una empresa con el teclado (pendiente), la patente propone la empresa, el admin factura con PDF y la deposita; Fondos muestra el depósito y un solo cierre de QR", async ({
  page,
  browser,
}) => {
  test.setTimeout(180_000);
  const sufijo = unico();
  const caja = `Caja facturas ${sufijo}`;
  const categoria = `Cat facturas ${sufijo}`;
  const servicio = `Servicio facturas ${sufijo}`;
  const busqueda = sufijo.slice(-6);
  const razonSocial = `Transportes E2E ${busqueda}`;
  const cuit = cuitAlAzar();
  const patente = `FA${sufijo.slice(-5)}`;
  const patenteQr = `QR${sufijo.slice(-5)}`;

  // --- Admin: caja, servicio de $ 20.000, la empresa y la caja abierta
  await ingresar(page, ADMIN);
  await expect(page).toHaveURL("/admin");
  await page.goto("/admin/cajas");
  await page.getByRole("button", { name: "Nueva caja" }).click();
  const nuevaCaja = page.getByRole("dialog", { name: "Nueva caja" });
  await nuevaCaja.getByLabel("Nombre").fill(caja);
  await nuevaCaja.getByRole("button", { name: "Crear caja" }).click();
  await expect(page.getByText(`Caja “${caja}” creada`)).toBeVisible();

  await page.goto("/admin/servicios");
  await page.getByRole("button", { name: "Nueva categoría" }).click();
  const nuevaCategoria = page.getByRole("dialog", { name: "Nueva categoría" });
  await nuevaCategoria.getByLabel("Nombre").fill(categoria);
  await nuevaCategoria.getByRole("button", { name: "Crear categoría" }).click();
  await expect(page.getByText(`Categoría “${categoria}” creada`)).toBeVisible();
  await page.getByRole("button", { name: "Nuevo servicio" }).click();
  const nuevoServicio = page.getByRole("dialog", { name: "Nuevo servicio" });
  await nuevoServicio.getByLabel("Nombre").fill(servicio);
  await elegir(page, nuevoServicio, "Categoría", categoria);
  await nuevoServicio.getByLabel("Precio ($)").fill("20.000");
  await nuevoServicio.getByLabel("Usa hoja de certificado").click();
  await nuevoServicio.getByRole("button", { name: "Crear servicio" }).click();
  await expect(page.getByText(`Servicio “${servicio}” creado`)).toBeVisible();

  await page
    .getByRole("navigation", { name: "Menú de administración" })
    .getByRole("link", { name: /^Facturas A/ })
    .click();
  await expect(page.getByRole("heading", { level: 1, name: "Facturas A" })).toBeVisible();
  await page.getByRole("button", { name: "Nueva empresa" }).click();
  const nuevaEmpresa = page.getByRole("dialog", { name: "Nueva empresa" });
  await nuevaEmpresa.getByLabel("Razón social").fill(razonSocial);
  await nuevaEmpresa.getByLabel("CUIT").fill(cuit);
  await nuevaEmpresa.getByRole("button", { name: "Guardar" }).click();
  await expect(page.getByText(`Empresa “${razonSocial}” creada.`)).toBeVisible();

  await ingresarEfectivo(page, "5.000", `Cambio ${sufijo}`);
  await abrirTurnoComoAdmin(page, { caja, efectivo: "5.000" });

  // --- Cajero: transferencia a la empresa solo con el teclado, pendiente de cobro
  const contextoCajero = await browser.newContext();
  const pc = await contextoCajero.newPage();
  await ingresar(pc, CAJERO);
  await expect(pc).toHaveURL("/caja");
  await trabajarEnCaja(pc, caja);
  await venderEnCaja(pc, {
    categoria,
    servicio,
    medio: "Transferencia",
    patente,
    transferencia: { empresa: busqueda },
  });
  const ultima = pc.getByTestId("ultima-venta");
  await expect(ultima).toContainText(razonSocial);
  await expect(ultima).toContainText("Pendiente de cobro");

  // --- La misma patente propone la empresa: Enter sigue con ella, Enter registra
  await escribirPatente(pc, patente);
  await pc
    .getByRole("listbox", { name: "2. Categoría" })
    .getByRole("option", { name: categoria, exact: true })
    .click();
  await pc
    .getByRole("listbox", { name: /^3\. Servicio/ })
    .getByRole("option", { name: new RegExp(`^${servicio}`) })
    .click();
  await expect(pc.getByRole("listbox", { name: "4. Medio de pago" })).toBeFocused();
  await pc.keyboard.press("3");
  await pc.keyboard.press("Enter");
  const propuesta = pc.getByTestId("empresa-elegida");
  await expect(propuesta).toContainText("Última empresa de esta patente");
  await expect(propuesta).toContainText(razonSocial);
  await pc.keyboard.press("Enter");
  await expect(pc.getByTestId("pago-transferencia")).toHaveText("Pendiente de cobro");
  await confirmarVenta(pc, patente);
  await expect(pc.getByText(new RegExp(`^Venta N° \\d+: ${servicio}`)).first()).toBeVisible();

  // --- Y una por QR/Móvil: entra a Transferencia con el cierre de la caja
  await venderEnCaja(pc, { categoria, servicio, medio: "QR/Móvil", patente: patenteQr });
  // El historial del cajero marca las pendientes (no lee la razón social: "Empresa").
  await pc.getByRole("tab", { name: "Historial" }).click();
  const filasPendientes = pc
    .getByRole("region", { name: "Ventas de la caja" })
    .getByRole("row")
    .filter({ hasText: patente });
  await expect(filasPendientes).toHaveCount(2);
  await expect(filasPendientes.first()).toContainText("Pendiente");
  await contextoCajero.close();

  // --- Admin: cierra la caja (el bloque de transferencias del turno muestra la pendiente)
  await page.goto("/admin/ventas");
  await cerrarTurnoDesdeBarra(page, { caja });

  // --- Control de las transferencias (migración 68): el detalle del turno cerrado lista cada venta
  // por transferencia con quién la registró
  await page.reload();
  await page
    .getByRole("row")
    .filter({ hasText: caja })
    .getByRole("link", { name: /^Ver turno/ })
    .click();
  const control = page.getByRole("region", { name: "Control de las transferencias" });
  const filasControl = control.getByRole("row").filter({ hasText: patente });
  await expect(filasControl).toHaveCount(2);
  await expect(filasControl.first()).toContainText("Pendiente");
  await expect(filasControl.first()).toContainText("Carlos Demo");

  // --- Fondos › transferencia del socio del turno (migración 74): una sola fila de cierre de QR de
  // esta caja, con su detalle
  await irAlFondoDelSocio(page, "transferencia");
  const libro = page.getByRole("region", { name: "Movimientos de Transferencia" });
  const cierresQr = libro
    .getByRole("row")
    .filter({ hasText: "Cierre de QR/Móvil" })
    .filter({ hasText: caja });
  await expect(cierresQr).toHaveCount(1);
  await expect(cierresQr).toContainText(/\+\$\s?20\.000,00/);
  // Las ventas pendientes de la empresa todavía no entran.
  await expect(libro.getByRole("row").filter({ hasText: patente })).toHaveCount(0);
  await cierresQr.getByRole("button", { name: /^Ver de qué es/ }).click();
  const detalleCierre = page.getByTestId("detalle-movimiento");
  await expect(detalleCierre.getByRole("heading", { name: `Turno de ${caja}` })).toBeVisible();
  await expect(detalleCierre).toContainText(patenteQr);
  await page.keyboard.press("Escape");
  await expect(detalleCierre).toBeHidden();

  // --- Admin: factura A con las dos ventas y un PDF chico; la marca depositada sin comprobante
  await page.goto("/admin/facturas-a");
  const tarjeta = page.getByTestId(/^empresa-deudora-/).filter({ hasText: razonSocial });
  await expect(tarjeta).toContainText(/\$\s?40\.000,00/);
  await tarjeta.getByRole("link", { name: `Ver ${razonSocial}` }).click();
  await expect(page.getByRole("heading", { level: 1, name: razonSocial })).toBeVisible();
  await expect(
    page.getByTestId("ventas-sin-factura").getByRole("row").filter({ hasText: patente }),
  ).toHaveCount(2);
  await page.getByRole("button", { name: "Nueva factura A" }).click();
  const crear = page.getByRole("dialog", { name: "Nueva factura A" });
  await expect(crear.getByTestId("crear-factura-elegidas")).toContainText(/Elegidas: 2/);
  await crear.getByLabel("Número (opcional)").fill(`0003-${busqueda}`);
  await crear.getByLabel("Archivo de la factura (opcional)").setInputFiles(PDF);
  await crear.getByRole("button", { name: "Crear factura" }).click();
  await expect(page.getByText(`Factura A 0003-${busqueda} creada.`)).toBeVisible();

  const factura = page.getByTestId(/^factura-a-\d+$/).filter({ hasText: `0003-${busqueda}` });
  await expect(factura).toContainText("Sin depositar");
  await expect(factura.getByRole("button", { name: /^Ver la factura/ })).toBeVisible();
  await factura.getByRole("button", { name: "Depositado" }).click();
  const depositar = page.getByRole("dialog", { name: "Marcar como depositada" });
  await expect(depositar).toContainText(/Se cobran 2 ventas pendientes por \$\s?40\.000,00/);
  await depositar.getByRole("button", { name: "Depositado" }).click();
  await expect(
    page.getByText(/depositada: el cobro quedó en Fondos › Transferencia\.$/),
  ).toBeVisible();
  await expect(factura).toContainText("Depositada");

  // --- Fondos › fondo general: el depósito (las transferencias de empresas siempre van al general),
  // y su detalle con la empresa, la factura y las ventas
  await page.goto("/admin/fondos?pestana=transferencia");
  await expect(page.getByTestId("fondo-elegido")).toHaveText("Fondo general");
  const deposito = libro
    .getByRole("row")
    .filter({ hasText: "Depósito de factura A" })
    .filter({ hasText: razonSocial });
  await expect(deposito).toHaveCount(1);
  await expect(deposito).toContainText(/\+\$\s?40\.000,00/);
  await deposito.getByText("Depósito de factura A").click();
  const detalle = page.getByTestId("detalle-movimiento");
  await expect(
    detalle.getByRole("heading", { name: new RegExp(`Factura A 0003-${busqueda}`) }),
  ).toBeVisible();
  await expect(detalle.getByRole("button", { name: "Ver la factura" })).toBeVisible();
  await expect(detalle).toContainText("Sin comprobante");
  await expect(detalle.getByRole("row").filter({ hasText: patente })).toHaveCount(2);
});

test("empresa nueva desde la caja (migración 70): el cajero no la encuentra, la carga con Alt+N (razón social y CUIT) y le vende; el admin la ve en Facturas A", async ({
  page,
  browser,
}) => {
  test.setTimeout(150_000);
  const sufijo = unico();
  const caja = `Caja empresa nueva ${sufijo}`;
  const categoria = `Cat empresa nueva ${sufijo}`;
  const servicio = `Servicio empresa nueva ${sufijo}`;
  const razonSocial = `Fletes Nuevos ${sufijo.slice(-6)}`;
  const cuit = cuitAlAzar();
  const patente = `EN${sufijo.slice(-5)}`;

  // --- Admin: caja, servicio de $ 15.000 (sin hoja) y la caja abierta; la empresa NO se carga
  await ingresar(page, ADMIN);
  await expect(page).toHaveURL("/admin");
  await page.goto("/admin/cajas");
  await page.getByRole("button", { name: "Nueva caja" }).click();
  const nuevaCaja = page.getByRole("dialog", { name: "Nueva caja" });
  await nuevaCaja.getByLabel("Nombre").fill(caja);
  await nuevaCaja.getByRole("button", { name: "Crear caja" }).click();
  await expect(page.getByText(`Caja “${caja}” creada`)).toBeVisible();

  await page.goto("/admin/servicios");
  await page.getByRole("button", { name: "Nueva categoría" }).click();
  const nuevaCategoria = page.getByRole("dialog", { name: "Nueva categoría" });
  await nuevaCategoria.getByLabel("Nombre").fill(categoria);
  await nuevaCategoria.getByRole("button", { name: "Crear categoría" }).click();
  await expect(page.getByText(`Categoría “${categoria}” creada`)).toBeVisible();
  await page.getByRole("button", { name: "Nuevo servicio" }).click();
  const nuevoServicio = page.getByRole("dialog", { name: "Nuevo servicio" });
  await nuevoServicio.getByLabel("Nombre").fill(servicio);
  await elegir(page, nuevoServicio, "Categoría", categoria);
  await nuevoServicio.getByLabel("Precio ($)").fill("15.000");
  await nuevoServicio.getByLabel("Usa hoja de certificado").click();
  await nuevoServicio.getByRole("button", { name: "Crear servicio" }).click();
  await expect(page.getByText(`Servicio “${servicio}” creado`)).toBeVisible();

  await ingresarEfectivo(page, "5.000", `Cambio ${sufijo}`);
  await abrirTurnoComoAdmin(page, { caja, efectivo: "5.000" });

  // --- Cajero: Transferencia → Factura A → no la encuentra → Alt+N → CUIT → Enter → Enter → Enter
  const contextoCajero = await browser.newContext();
  const pc = await contextoCajero.newPage();
  await ingresar(pc, CAJERO);
  await expect(pc).toHaveURL("/caja");
  await trabajarEnCaja(pc, caja);
  await escribirPatente(pc, patente);
  await pc
    .getByRole("listbox", { name: "2. Categoría" })
    .getByRole("option", { name: categoria, exact: true })
    .click();
  await pc
    .getByRole("listbox", { name: /^3\. Servicio/ })
    .getByRole("option", { name: new RegExp(`^${servicio}`) })
    .click();
  await expect(pc.getByRole("listbox", { name: "4. Medio de pago" })).toBeFocused();
  await pc.keyboard.press("3");
  await pc.keyboard.press("Enter");
  const dialogo = pc.getByTestId("dialogo-transferencia");
  await expect(dialogo.getByRole("listbox", { name: "¿Quién paga?" })).toBeFocused();
  await pc.keyboard.press("2");
  await pc.keyboard.press("Enter");
  await expect(
    dialogo.getByRole("combobox", { name: "Buscar empresa (razón social o CUIT)" }),
  ).toBeFocused();
  await pc.keyboard.type(razonSocial);
  await expect(dialogo.getByText(/^No hay empresas activas con/)).toBeVisible();
  await pc.keyboard.press("Alt+n");
  const formulario = dialogo.getByTestId("nueva-empresa");
  await expect(formulario.getByLabel("Razón social")).toHaveValue(razonSocial);
  await expect(formulario.getByLabel("CUIT")).toBeFocused();
  await pc.keyboard.type(cuit);
  await pc.keyboard.press("Enter");
  const elegida = dialogo.getByTestId("empresa-elegida");
  await expect(elegida).toContainText("Empresa nueva (recién cargada)");
  await expect(elegida).toContainText(razonSocial);
  // Con el foco en una opción de "¿Ya depositó?" (tocada con el clic), Enter también sigue.
  const pendiente = dialogo.getByRole("radio", { name: "Pendiente de cobro" });
  await pendiente.click();
  await expect(pendiente).toBeFocused();
  await pc.keyboard.press("Enter");
  await expect(pc.getByTestId("pago-transferencia")).toHaveText("Pendiente de cobro");
  await confirmarVenta(pc, patente);
  const ultima = pc.getByTestId("ultima-venta");
  await expect(ultima).toContainText(razonSocial);
  await expect(ultima).toContainText("Pendiente de cobro");

  // --- La misma empresa ya no se puede cargar de nuevo: la base avisa cuál es
  await escribirPatente(pc, `${patente}B`);
  await pc
    .getByRole("listbox", { name: "2. Categoría" })
    .getByRole("option", { name: categoria, exact: true })
    .click();
  await pc
    .getByRole("listbox", { name: /^3\. Servicio/ })
    .getByRole("option", { name: new RegExp(`^${servicio}`) })
    .click();
  await pc.keyboard.press("3");
  await pc.keyboard.press("Enter");
  await pc.keyboard.press("2");
  await pc.keyboard.press("Enter");
  await expect(
    dialogo.getByRole("combobox", { name: "Buscar empresa (razón social o CUIT)" }),
  ).toBeFocused();
  await pc.keyboard.press("Alt+n");
  await formulario.getByLabel("Razón social").fill("Otra Razón Social SA");
  await formulario.getByLabel("CUIT").fill(cuit);
  await formulario.getByRole("button", { name: "Guardar empresa (Enter)" }).click();
  await expect(formulario.getByRole("alert")).toHaveText(
    `Ya existe la empresa ${razonSocial} con ese CUIT: buscala por el CUIT`,
  );
  await contextoCajero.close();

  // --- Admin: la empresa aparece en Facturas A debiendo la venta pendiente
  await page.goto("/admin/facturas-a");
  const deudora = page.getByTestId(/^empresa-deudora-\d+$/).filter({ hasText: razonSocial });
  await expect(deudora).toBeVisible();
  await expect(deudora).toContainText(/\$\s?15\.000,00/);

  await page.goto("/admin/ventas");
  await cerrarTurnoDesdeBarra(page, { caja });
});
