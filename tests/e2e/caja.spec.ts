import { expect, type Locator, type Page, test } from "@playwright/test";
import {
  abrirTurnoComoAdmin,
  ADMIN,
  cerrarTurnoDesdeBarra,
  conFuncion,
  iniciarVentaEnCaja,
  ingresar,
  ingresarEfectivo,
  irAlFondoDelSocio,
  SOCIO_SEED,
  trabajarEnCaja,
  unico,
  venderEnCaja,
} from "./utilidades";

async function elegir(page: Page, contenedor: Locator, etiqueta: string, opcion: RegExp | string) {
  await contenedor.getByLabel(etiqueta).click();
  await page.getByRole("option", { name: opcion }).click();
}

test("turno completo: el admin abre la caja con efectivo inicial, el cajero vende viendo solo el efectivo en caja, busca por patente y anula su venta; el admin ve totales y efectivo, anula y cierra", async ({
  page,
  browser,
}) => {
  test.setTimeout(120_000);
  const sufijo = unico();
  const caja = `Caja ${sufijo}`;
  const categoria = `Cat caja ${sufijo}`;
  const servicio = `Servicio caja ${sufijo}`;
  const cajero = { email: `cajero${sufijo}@vtv.local`, password: "clave1234" };

  // --- Admin: prepara un cajero, una caja y un servicio propios de esta corrida
  await ingresar(page, ADMIN);
  await expect(page).toHaveURL("/admin");
  await page.goto("/admin/usuarios");
  await page.getByRole("button", { name: "Nuevo usuario" }).click();
  const nuevoUsuario = page.getByRole("dialog", { name: "Nuevo usuario" });
  await nuevoUsuario.getByLabel("Nombre").fill("Cajero");
  await nuevoUsuario.getByLabel("Apellido").fill(sufijo);
  await nuevoUsuario.getByLabel("Email").fill(cajero.email);
  await nuevoUsuario.getByLabel("Contraseña", { exact: true }).fill(cajero.password);
  await conFuncion(page, "admin-usuarios", () =>
    nuevoUsuario.getByRole("button", { name: "Crear usuario" }).click(),
  );
  await expect(page.getByText(`Usuario Cajero ${sufijo} creado`)).toBeVisible();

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
  await nuevoServicio.getByLabel("Precio ($)").fill("25.000");
  await nuevoServicio.getByLabel("Usa hoja de certificado").click();
  await nuevoServicio.getByRole("button", { name: "Crear servicio" }).click();
  await expect(page.getByText(`Servicio “${servicio}” creado`)).toBeVisible();

  // --- Cajero: no abre ni cierra turnos (sin acciones de turno en la barra)
  const contextoCajero = await browser.newContext();
  const pc = await contextoCajero.newPage();
  await ingresar(pc, cajero);
  await expect(pc).toHaveURL("/caja");
  await expect(pc.getByRole("button", { name: "Abrir turno" })).toHaveCount(0);
  await expect(pc.getByRole("button", { name: "Cerrar turno" })).toHaveCount(0);

  // --- Admin: abre la caja con efectivo inicial (obligatorio, sale del efectivo del socio)
  await ingresarEfectivo(page, "15.000", `Cambio ${sufijo}`);
  await page.goto("/admin/ventas");
  await page.getByRole("banner").getByRole("button", { name: "Abrir turno" }).click();
  const apertura = page.getByRole("dialog", { name: "Abrir turno" });
  await apertura.getByRole("button", { name: "Abrir turno" }).click();
  await expect(apertura.getByText("Ingresá el efectivo inicial.")).toBeVisible();
  await page.keyboard.press("Escape");
  await abrirTurnoComoAdmin(page, { caja, efectivo: "10.000" });
  await irAlFondoDelSocio(page, "efectivo");
  await expect(page.getByRole("row").filter({ hasText: `(${caja})` })).toContainText(
    /−\$\s?10\.000,00/,
  );

  // --- Cajero: trabaja en la caja abierta
  await trabajarEnCaja(pc, caja);

  // Dos ventas con el teclado: en efectivo muestra el vuelto
  await expect(pc.getByLabel("1. Patente")).toBeFocused();
  await venderEnCaja(pc, {
    categoria,
    servicio,
    medio: "Efectivo",
    patente: "ab 123 cd",
    recibido: "30000",
  });
  await expect(pc.getByTestId("ultima-venta")).toContainText(/Vuelto \$\s?5\.000,00/);
  await venderEnCaja(pc, { categoria, servicio, medio: "Transferencia" });
  await pc.getByRole("tab", { name: "Historial" }).click();
  const ventasCajero = pc.getByRole("region", { name: "Ventas de la caja" });
  await expect(ventasCajero.getByRole("row").filter({ hasText: servicio })).toHaveCount(2);
  await expect(ventasCajero).toContainText("AB123CD");
  // Decisión del negocio: en la caja no se ven totales por medio ni gastos; solo el efectivo inicial, en caja
  // (10.000 + 25.000) y el total de realizadas y anuladas (2026-11-25, lo calcula la BD)
  await expect(pc.getByText(/total/i)).toHaveCount(0);
  await expect(pc.getByTestId("efectivo-inicial")).toHaveText(/Efectivo inicial\s*\$\s?10\.000,00/);
  await expect(pc.getByTestId("efectivo-en-caja")).toHaveText(/Efectivo en caja\s*\$\s?35\.000,00/);
  await expect(pc.getByTestId("total-realizadas")).toHaveText(/\$\s?50\.000,00\s*2 ventas/);
  await expect(pc.getByTestId("total-anuladas")).toHaveText(/\$\s?0,00\s*0 ventas/);

  // Ventana "Certificados y servicios" (migración 53): precio y cuántas en efectivo, por QR/Móvil y
  // por transferencia; el cajero no ve lo cobrado en $
  await pc.getByRole("button", { name: "Certificados y servicios" }).click();
  const ventanaCajero = pc.getByRole("dialog", { name: "Certificados y servicios" });
  await expect(
    ventanaCajero.getByRole("row").filter({ hasText: servicio }).getByRole("cell"),
  ).toHaveText([new RegExp(servicio), /\$\s?25\.000,00/, "1", "0", "1", "0"]);
  await expect(
    ventanaCajero.getByRole("columnheader", { name: "Cobrado en efectivo" }),
  ).toHaveCount(0);
  await pc.keyboard.press("Escape");
  await expect(ventanaCajero).toBeHidden();

  // Busca por patente: desde 3 caracteres, las ventas del turno con esa patente
  const buscar = ventasCajero.getByLabel("Buscar patente");
  await buscar.fill("ab 1");
  await expect(ventasCajero.getByRole("row").filter({ hasText: servicio })).toHaveCount(1);
  await expect(ventasCajero).toContainText("AB123CD");
  await buscar.fill("zz9");
  await expect(ventasCajero).toContainText("No hay ventas en este turno con esos filtros.");
  await buscar.fill("");

  // Filtra por medio de pago y por categoría (las de las ventas del turno)
  await elegir(pc, ventasCajero, "Medio de pago", "Transferencia");
  await expect(ventasCajero.getByRole("row").filter({ hasText: servicio })).toHaveCount(1);
  await expect(ventasCajero).not.toContainText("AB123CD");
  // Contador de lo filtrado (solo cantidades)
  await expect(ventasCajero.getByTestId("contador-ventas")).toHaveText(
    "Con estos filtros: 1 venta de 2",
  );
  await elegir(pc, ventasCajero, "Categoría", categoria);
  await expect(ventasCajero.getByRole("row").filter({ hasText: servicio })).toHaveCount(1);
  await ventasCajero.getByRole("button", { name: "Limpiar filtros" }).click();
  await expect(ventasCajero.getByRole("row").filter({ hasText: servicio })).toHaveCount(2);
  await expect(ventasCajero.getByTestId("contador-ventas")).toHaveCount(0);

  // El cajero anula una venta suya en efectivo: queda quién, por qué, y el efectivo sale del cajón
  await pc.getByRole("tab", { name: "Ventas" }).click();
  await venderEnCaja(pc, { categoria, servicio, medio: "Efectivo", patente: "ZZ 999 YY" });
  await pc.getByRole("tab", { name: "Historial" }).click();
  await expect(pc.getByTestId("efectivo-inicial")).toHaveText(/\$\s?10\.000,00/);
  await expect(pc.getByTestId("efectivo-en-caja")).toHaveText(/\$\s?60\.000,00/);
  const ventaZZ = ventasCajero.getByRole("row").filter({ hasText: "ZZ999YY" });
  await ventaZZ.getByRole("button", { name: /^Anular venta/ }).click();
  const anularCajero = pc.getByRole("dialog", { name: /^Anular venta/ });
  await anularCajero.getByLabel("Motivo").fill("Se cargó dos veces");
  await anularCajero.getByRole("button", { name: "Anular venta" }).click();
  await expect(pc.getByText(/^Venta N° \d+ anulada$/)).toBeVisible();
  await expect(ventaZZ).toContainText("Anulada");
  await expect(ventaZZ).toContainText("Se cargó dos veces");
  await expect(ventaZZ).toContainText(`Anuló: Cajero ${sufijo}`);
  await expect(ventaZZ.getByRole("button", { name: /^Anular venta/ })).toHaveCount(0);
  await expect(pc.getByTestId("efectivo-en-caja")).toHaveText(/\$\s?35\.000,00/);
  await expect(pc.getByTestId("total-realizadas")).toHaveText(/\$\s?50\.000,00\s*2 ventas/);
  await expect(pc.getByTestId("total-anuladas")).toHaveText(/\$\s?25\.000,00\s*1 venta/);

  // --- Admin: ve el turno con sus totales
  await page.goto("/admin/ventas");
  const filaTurno = page
    .getByRole("region", { name: "Historial de turnos" })
    .getByRole("row")
    .filter({ hasText: caja });
  // Caja, apertura, cierre ("Abierto"), efectivo en caja, transferencia, gastos y conteo
  await expect(filaTurno).toContainText("Abierto");
  await expect(filaTurno).toContainText("35.000,00");
  await expect(filaTurno).toContainText("25.000,00");
  // Tocar la fila (no hace falta el botón "Ver") abre el detalle del turno
  await filaTurno.getByText("Abierto").click();
  await expect(page).toHaveURL(/\/admin\/ventas\/turnos\/\d+$/);
  // Atendió el cajero; lo abrió el admin (en el detalle)
  await expect(page.getByText(new RegExp(`Atendieron: .*Cajero ${sufijo}`))).toBeVisible();
  await expect(page.getByText(/por Ana Administradora/)).toBeVisible();
  await expect(page.getByTestId("total-Efectivo")).toHaveText(/25\.000,00/);
  await expect(page.getByTestId("total-Transferencia")).toHaveText(/25\.000,00/);
  await expect(page.getByTestId("total-Tarjeta")).toHaveCount(0);
  await expect(page.getByTestId("total-Total ventas")).toHaveText(/50\.000,00/);
  // Efectivo de la caja: 10.000 inicial + 25.000 en efectivo
  await expect(page.getByTestId("efectivo-inicial")).toHaveText(/10\.000,00/);
  await expect(page.getByTestId("efectivo-en-caja")).toHaveText(/35\.000,00/);

  // Anular la venta por transferencia: deja de sumar
  const ventaTransferencia = page
    .getByRole("region", { name: "Ventas y gastos" })
    .getByRole("row")
    .filter({ hasText: "AA111AA" });
  await expect(ventaTransferencia).toContainText("Transferencia");
  // Control de las transferencias (migración 68): la venta con quién la registró
  const control = page
    .getByRole("region", { name: "Control de las transferencias" })
    .getByRole("row")
    .filter({ hasText: "AA111AA" });
  await expect(control).toContainText(`Cajero ${sufijo}`);
  await expect(control).toContainText("Pagado");
  await ventaTransferencia.getByRole("button", { name: /^Anular venta/ }).click();
  const anular = page.getByRole("dialog", { name: /^Anular venta/ });
  await anular.getByRole("button", { name: "Anular venta" }).click();
  await expect(anular.getByText("Escribí el motivo.")).toBeVisible();
  await anular.getByLabel("Motivo").fill("Cobro duplicado");
  await anular.getByRole("button", { name: "Anular venta" }).click();
  await expect(page.getByText(/^Venta N° \d+ anulada$/)).toBeVisible();
  await expect(ventaTransferencia).toContainText("Anulada");
  await expect(ventaTransferencia).toContainText("Cobro duplicado");
  await expect(page.getByTestId("total-Transferencia")).toHaveText(/0,00/);
  await expect(page.getByTestId("total-Total ventas")).toHaveText(/25\.000,00/);

  // La ventana del admin trae además lo cobrado en $ (sin las anuladas)
  await page.getByRole("button", { name: "Certificados y servicios" }).click();
  const ventanaAdmin = page.getByRole("dialog", { name: "Certificados y servicios" });
  await expect(
    ventanaAdmin.getByRole("row").filter({ hasText: servicio }).getByRole("cell"),
  ).toHaveText([
    new RegExp(servicio),
    /\$\s?25\.000,00/,
    "1",
    "0",
    "0",
    "0",
    /\$\s?25\.000,00/,
    /\$\s?0,00/,
    /\$\s?0,00/,
    /\$\s?0,00/,
  ]);
  await page.keyboard.press("Escape");
  await expect(ventanaAdmin).toBeHidden();

  // --- Cajero: ve la anulación (sin totales)
  await pc.reload();
  await pc.getByRole("tab", { name: "Historial" }).click();
  await expect(ventasCajero.getByRole("row").filter({ hasText: "Anulada" })).toHaveCount(2);
  await expect(pc.getByTestId("efectivo-en-caja")).toHaveText(/\$\s?35\.000,00/);

  // --- Admin: cierra el turno desde el detalle ("Cerrar este turno"). El diálogo ocupa la pantalla
  // sin scroll, con los totales y el efectivo inicial; el conteo es obligatorio y, al escribirlo, se ve
  // la diferencia: cuenta $ 500 menos de lo que espera el sistema.
  await page.getByRole("button", { name: "Cerrar este turno" }).click();
  const cierre = page.getByRole("dialog", { name: "Cerrar turno" });
  await expect(cierre.getByTestId("cierre-efectivo-inicial")).toHaveText(/\$\s?10\.000,00/);
  await expect(cierre.getByTestId("cierre-efectivo-esperado")).toHaveText(/\$\s?35\.000,00/);
  // Sin scroll: el contenido entra entero. Tipado a mano: los tests E2E no cargan los tipos del DOM.
  interface Medidas {
    scrollHeight: number;
    clientHeight: number;
    scrollWidth: number;
    clientWidth: number;
  }
  expect(
    await cierre.evaluate(
      (d: Medidas) => d.scrollHeight <= d.clientHeight && d.scrollWidth <= d.clientWidth,
    ),
  ).toBe(true);
  await cierre.getByLabel("Observaciones (opcional)").fill("Sin novedades");
  await cierre.getByRole("button", { name: "Cerrar turno" }).click();
  await expect(
    cierre.getByText("Contá el efectivo de la caja e ingresá cuánto hay."),
  ).toBeVisible();
  await expect(
    cierre.getByText("Anotá cuánto entró por QR/Móvil (0 si no hubo cobros por QR)."),
  ).toBeVisible();
  await cierre.getByLabel("Efectivo contado en la caja ($)").fill("34.500");
  await expect(cierre.getByTestId("cierre-diferencia")).toHaveText(/^Faltan \$\s?500,00$/);
  // Sin ventas por QR: se esperan $ 0 y se anotan $ 1.000 (sobrante de QR, migración 71).
  await cierre.getByLabel("Entró por QR/Móvil ($)").fill("1.000");
  await expect(cierre.getByTestId("cierre-diferencia-qr")).toHaveText(/^Sobran \$\s?1\.000,00$/);
  await cierre.getByRole("button", { name: "Cerrar turno" }).click();
  await expect(
    page.getByText(
      /^Turno cerrado · efectivo: faltan \$\s?500,00 · QR\/Móvil: sobran \$\s?1\.000,00$/,
    ),
  ).toBeVisible();

  // --- Admin: el turno figura cerrado, con las observaciones, lo esperado, lo contado y el faltante
  await page.reload();
  await expect(page.getByRole("heading", { name: new RegExp(caja) })).toContainText("Cerrado");
  await expect(page.getByText("Observaciones: Sin novedades")).toBeVisible();
  await expect(page.getByTestId("efectivo-esperado")).toHaveText(/35\.000,00/);
  await expect(page.getByText("Efectivo contado y devuelto")).toBeVisible();
  await expect(page.getByTestId("efectivo-en-caja")).toHaveText(/34\.500,00/);
  await expect(page.getByTestId("diferencia-cierre")).toHaveText(/^Faltan \$\s?500,00$/);
  await expect(page.getByTestId("diferencia-qr")).toHaveText(/^Sobran \$\s?1\.000,00$/);

  // --- Fondos › efectivo del socio: el cierre entra por lo esperado y el faltante sale aparte
  await irAlFondoDelSocio(page, "efectivo");
  const libroCaja = page.getByRole("row").filter({ hasText: caja });
  await expect(libroCaja.filter({ hasText: "Cierre de turno" })).toContainText("35.000,00");
  const faltante = libroCaja.filter({ hasText: "Faltante de caja" });
  await expect(faltante).toContainText("500,00");
  await expect(faltante).toContainText(
    /se esperaban \$\s?35\.000,00 y se contaron \$\s?34\.500,00/,
  );

  // --- Fondos › transferencia del socio: el sobrante de QR/Móvil entra aparte (migración 71)
  await irAlFondoDelSocio(page, "transferencia");
  const sobranteQr = page
    .getByRole("row")
    .filter({ hasText: "Sobrante de QR/Móvil" })
    .filter({ hasText: caja });
  await expect(sobranteQr).toContainText("1.000,00");

  // --- Socios › Turnos por socio: el turno con lo contado y las diferencias, en la tabla del socio
  // (mes actual). Los socios arriba; abajo una tabla por socio, de a dos por fila desde 1440 px, sin
  // desplazarse de costado.
  await page.setViewportSize({ width: 1440, height: 900 });
  await page.goto("/admin/socios");
  await expect(page.getByTestId(`socio-${SOCIO_SEED}`)).toBeVisible();
  const tablaSocio = page.getByRole("region", { name: SOCIO_SEED, exact: true });
  const turnoSocio = tablaSocio.getByRole("row").filter({
    has: page.getByRole("link", { name: new RegExp(`de ${caja}$`) }),
  });
  await expect(turnoSocio).toContainText(/34\.500,00/);
  await expect(turnoSocio).toContainText(/Faltan \$\s?500,00/);
  await expect(turnoSocio).toContainText(/Sobran \$\s?1\.000,00/);
  const lista = await page.getByTestId("socios-lista").boundingBox();
  const turnos = await tablaSocio.boundingBox();
  expect(lista && turnos && lista.y + lista.height <= turnos.y).toBe(true);
  // Ni la tarjeta de cada socio ni la tabla de adentro se pasan del ancho.
  const tablas = page.locator('[data-testid^="turnos-socio-tabla-"]');
  for (const recuadro of [tablas, tablas.locator('[data-slot="table-container"]')]) {
    const sobras = await recuadro.evaluateAll(
      (els: { scrollWidth: number; clientWidth: number }[]) =>
        els.map((el) => el.scrollWidth - el.clientWidth),
    );
    expect(Math.max(...sobras), "una tabla de turnos se desplaza de costado").toBeLessThanOrEqual(
      0,
    );
  }

  // --- La caja se vuelve a abrir; el admin la cierra mientras el cajero trabaja en ella
  await abrirTurnoComoAdmin(page, { caja, efectivo: "5.000" });
  await trabajarEnCaja(pc, caja);
  await page.goto("/admin/ventas");
  await page
    .getByRole("row")
    .filter({ hasText: caja })
    .filter({ hasText: "Abierto" })
    .getByRole("link", { name: /^Ver turno/ })
    .click();
  await page.getByRole("button", { name: "Cerrar este turno" }).click();
  const cierreAdmin = page.getByRole("dialog", { name: "Cerrar turno" });
  await cierreAdmin.getByLabel("Efectivo contado en la caja ($)").fill("5.000");
  await cierreAdmin.getByLabel("Entró por QR/Móvil ($)").fill("0");
  await cierreAdmin.getByRole("button", { name: "Cerrar turno" }).click();
  await expect(page.getByText("Turno cerrado: el efectivo y el QR/Móvil cuadran")).toBeVisible();
  // El cajero, sin recargar, intenta vender: la BD lo rechaza y la pantalla vuelve a la elección
  // de caja con el aviso (sin la venta).
  await iniciarVentaEnCaja(pc, { categoria, servicio, medio: "Efectivo" });
  await expect(pc.getByRole("alert").filter({ hasText: caja })).toContainText("se cerró");
  await expect(pc.getByRole("tablist", { name: "Secciones de la caja" })).toHaveCount(0);
  await page.reload();
  await expect(page.getByTestId("total-Total ventas")).toHaveText(/0,00/);
  await contextoCajero.close();
});

test("el admin abre una caja desde la barra (sin elegir quién atiende), se queda en el panel y va a la caja con 'Ir a la caja'", async ({
  page,
}) => {
  test.setTimeout(90_000);
  const sufijo = unico();
  const caja = `Caja admin ${sufijo}`;
  await ingresar(page, ADMIN);
  await expect(page).toHaveURL("/admin");
  await page.goto("/admin/cajas");
  await page.getByRole("button", { name: "Nueva caja" }).click();
  const nuevaCaja = page.getByRole("dialog", { name: "Nueva caja" });
  await nuevaCaja.getByLabel("Nombre").fill(caja);
  await nuevaCaja.getByRole("button", { name: "Crear caja" }).click();
  await expect(page.getByText(`Caja “${caja}” creada`)).toBeVisible();
  await ingresarEfectivo(page, "2.000", `Cambio ${sufijo}`);

  await page.getByRole("banner").getByRole("button", { name: "Abrir turno" }).click();
  const apertura = page.getByRole("dialog", { name: "Abrir turno" });
  await expect(apertura.getByLabel("Atiende")).toHaveCount(0);
  await apertura.getByLabel("Caja").click();
  await page.getByRole("option", { name: caja, exact: true }).click();
  await apertura.getByLabel("Efectivo inicial ($)").fill("2.000");
  await apertura.getByRole("button", { name: "Abrir turno" }).click();
  await expect(page.getByText(new RegExp(`^Turno abierto en “${caja}” para `))).toBeVisible();
  // Después de abrir no navega (sigue en el fondo del socio donde se cargó el efectivo)
  await expect(page).toHaveURL(/\/admin\/fondos\?pestana=efectivo&fondo=\d+$/);

  await page.getByRole("banner").getByRole("link", { name: "Ir a la caja" }).click();
  await expect(page).toHaveURL("/caja");
  await trabajarEnCaja(page, caja);

  // Cierra para no dejar la caja abierta
  await cerrarTurnoDesdeBarra(page, { caja });
});

test("el cajero no entra a ventas del admin", async ({ browser }) => {
  const contexto = await browser.newContext();
  const page = await contexto.newPage();
  await ingresar(page, { email: "cajero@vtv.local", password: "cajero1234" });
  await expect(page).toHaveURL("/caja");
  await page.goto("/admin/ventas");
  await expect(page).not.toHaveURL("/admin/ventas");
  await contexto.close();
});
