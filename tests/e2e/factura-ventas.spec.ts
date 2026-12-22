import { expect, type Locator, type Page, test } from "@playwright/test";
import {
  abrirTurnoComoAdmin,
  ADMIN,
  cerrarTurnoDesdeBarra,
  consultaLocal,
  ingresar,
  ingresarEfectivo,
  sqlLocal,
  trabajarEnCaja,
  unico,
  venderEnCaja,
} from "./utilidades";

async function elegir(page: Page, contenedor: Locator, etiqueta: string, opcion: string) {
  await contenedor.getByLabel(etiqueta).click();
  await page.getByRole("option", { name: opcion, exact: true }).click();
}

/** Caja, categoría y servicio de $ 12.100 nuevos (como admin). */
async function crearCajaYServicio(
  page: Page,
  { caja, categoria, servicio }: { caja: string; categoria: string; servicio: string },
) {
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
  await nuevoServicio.getByLabel("Precio ($)").fill("12.100");
  await nuevoServicio.getByRole("button", { name: "Crear servicio" }).click();
  await expect(page.getByText(`Servicio “${servicio}” creado`)).toBeVisible();
}

function idDeVenta(patente: string): number {
  const fila = consultaLocal<{ id: number | string }>(
    `select id from public.ventas where patente = '${patente}' order by id desc limit 1`,
  ).at(0);
  if (!fila) throw new Error(`No hay venta con la patente ${patente}`);
  return Number(fila.id);
}

/**
 * Lo que haría la app `Facturacion/` al autorizar (con la service_role): la emisión autorizada y las
 * columnas `factura_*` de la venta. La app principal no factura: acá se prepara por SQL local.
 */
function facturarLocal(ventaId: number, puntoVenta: number, numero: number) {
  sqlLocal(`
    with e as (
      insert into public.facturacion_emisiones (tipo, cbte_tipo, ambiente, cuit_emisor, pto_vta, numero,
        estado, venta_ids, doc_tipo, doc_nro, condicion_iva_id, neto, iva, total, fecha,
        fecha_serv_desde, fecha_serv_hasta, cae, cae_vto, numero_registrado_en, usuario_id)
      values ('factura', 6, 'homologacion', '30712345671', ${String(puntoVenta)}, ${String(numero)},
        'autorizada', array[${String(ventaId)}]::bigint[], 99, 0, 5, 10000, 2100, 12100, current_date,
        current_date, current_date, '76123456789012', current_date + 10, now(),
        (select id from public.perfiles where email = 'admin@vtv.local'))
      returning id)
    update public.ventas set factura_tipo = 6, factura_pto_vta = ${String(puntoVenta)},
      factura_numero = ${String(numero)}, factura_cae = '76123456789012',
      factura_cae_vto = current_date + 10, factura_fecha = current_date, factura_neto = 10000,
      factura_iva = 2100, facturado_at = now(), factura_emision_id = (select id from e)
    where id = ${String(ventaId)}`);
}

/** La nota de crédito de la venta anulada, como la emitiría la app `Facturacion/`. */
function emitirNotaLocal(ventaId: number, puntoVenta: number, numero: number) {
  sqlLocal(`
    with e as (
      insert into public.facturacion_emisiones (tipo, cbte_tipo, ambiente, cuit_emisor, pto_vta, numero,
        estado, venta_ids, doc_tipo, doc_nro, condicion_iva_id, neto, iva, total, fecha,
        fecha_serv_desde, fecha_serv_hasta, cae, cae_vto, numero_registrado_en, asociada_id, usuario_id)
      select 'nota_credito', 8, 'homologacion', '30712345671', ${String(puntoVenta)}, ${String(numero)},
        'autorizada', array[v.id], 99, 0, 5, 10000, 2100, 12100, current_date, current_date,
        current_date, '76123456789013', current_date + 10, now(), v.factura_emision_id,
        (select id from public.perfiles where email = 'admin@vtv.local')
      from public.ventas v where v.id = ${String(ventaId)}
      returning id)
    update public.ventas set nc_tipo = 8, nc_pto_vta = ${String(puntoVenta)},
      nc_numero = ${String(numero)}, nc_cae = '76123456789013', nc_cae_vto = current_date + 10,
      nc_fecha = current_date, nc_neto = 10000, nc_iva = 2100, nc_at = now(),
      nc_emision_id = (select id from e)
    where id = ${String(ventaId)}`);
}

test("las ventas muestran la factura que emitió la app de facturación y la nota de crédito pendiente al anular", async ({
  page,
}) => {
  test.setTimeout(150_000);
  const sufijo = unico();
  const caja = `Caja factura ${sufijo}`;
  const categoria = `Cat factura ${sufijo}`;
  const servicio = `Servicio factura ${sufijo}`;
  const patenteFacturada = `FA${sufijo.slice(-6)}`;
  const patenteSinFactura = `FB${sufijo.slice(-6)}`;
  // Punto de venta propio de esta corrida (la numeración es única por punto de venta y tipo).
  const puntoVenta = 90000 + (Number(sufijo.slice(-4)) % 9000);
  const numero = Number(sufijo.slice(-7)) % 99999999 || 1;

  // --- Admin: caja, servicio de $ 12.100 y turno abierto
  await ingresar(page, ADMIN);
  await expect(page).toHaveURL("/admin");
  // Sin pantallas de la facturación vieja
  await expect(page.getByRole("link", { name: "Facturación" })).toHaveCount(0);
  await expect(page.getByRole("link", { name: "Configuración ARCA" })).toHaveCount(0);
  await crearCajaYServicio(page, { caja, categoria, servicio });
  await ingresarEfectivo(page, "2.000", `Cambio ${sufijo}`);
  await abrirTurnoComoAdmin(page, { caja, efectivo: "2.000" });

  // --- Dos ventas por transferencia en la caja
  await trabajarEnCaja(page, caja);
  await venderEnCaja(page, {
    categoria,
    servicio,
    medio: "Transferencia",
    patente: patenteFacturada,
  });
  await venderEnCaja(page, {
    categoria,
    servicio,
    medio: "Transferencia",
    patente: patenteSinFactura,
  });
  const facturada = idDeVenta(patenteFacturada);
  const sinFactura = idDeVenta(patenteSinFactura);
  const textoFactura = `Factura B ${String(puntoVenta).padStart(5, "0")}-${String(numero).padStart(8, "0")}`;

  // --- Historial de la caja abierto: todavía sin facturas
  await page.getByRole("tab", { name: "Historial" }).click();
  const historial = page.getByRole("region", { name: "Ventas de la caja" });
  const celdaFactura = (contenedor: Locator, id: number) =>
    contenedor.getByTestId(`venta-${String(id)}`).locator('td[data-label="Factura"]');
  await expect(historial.getByRole("columnheader", { name: "Factura" })).toBeVisible();
  await expect(celdaFactura(historial, facturada)).toHaveText("—");

  // --- La app de facturación factura una de las dos mientras se mira el historial: la columna se
  // actualiza sola (Realtime de `ventas` en la caja), sin recargar
  facturarLocal(facturada, puntoVenta, numero);
  await expect(celdaFactura(historial, facturada)).toContainText(textoFactura, {
    timeout: 15_000,
  });
  // La base local está en homologación (sin configurar): la factura es de prueba
  await expect(celdaFactura(historial, facturada)).toContainText("Prueba (homologación)");
  await expect(celdaFactura(historial, sinFactura)).toHaveText("—");
  await expect(historial.getByRole("button", { name: /Facturar/ })).toHaveCount(0);

  // --- El admin anula la venta facturada: el aviso sale de releer la venta al abrir el diálogo
  await historial.getByRole("button", { name: `Anular venta N° ${String(facturada)}` }).click();
  const anular = page.getByRole("dialog", { name: `Anular venta N° ${String(facturada)}` });
  await expect(anular).toContainText(
    `Está facturada (${textoFactura} (de prueba, homologación)): la nota de crédito queda pendiente y se emite desde la app de facturación.`,
  );
  await anular.getByLabel("Motivo").fill("Se cobró dos veces");
  await anular.getByRole("button", { name: "Anular venta" }).click();
  await expect(anular).toBeHidden();
  await expect(celdaFactura(historial, facturada)).toContainText(textoFactura);
  await expect(celdaFactura(historial, facturada)).toContainText("NC pendiente");

  // --- La app de facturación emite la NC: el turno del admin la ve sin recargar (Realtime de ventas)
  await page.goto("/admin/ventas");
  await expect(page.getByTestId("estado-en-vivo")).toHaveText("En vivo");
  const pestanas = page.getByRole("tablist", { name: "Turnos abiertos" });
  const turno = page.locator('[data-testid^="turno-abierto-"]').filter({ hasText: caja });
  await expect(pestanas.or(turno).first()).toBeVisible();
  if (await pestanas.isVisible()) {
    await pestanas.getByRole("tab", { name: caja, exact: true }).click();
  }
  await expect(celdaFactura(turno, facturada)).toContainText("NC pendiente");
  emitirNotaLocal(facturada, puntoVenta, numero);
  await expect(celdaFactura(turno, facturada)).toContainText("NC emitida", { timeout: 15_000 });
  await expect(celdaFactura(turno, facturada)).not.toContainText("NC pendiente");
  await expect(celdaFactura(turno, sinFactura)).toHaveText("—");

  await cerrarTurnoDesdeBarra(page, { caja });
});

test("anular: el aviso de la factura no depende de la lista (se relee al abrir)", async ({
  page,
}) => {
  test.setTimeout(150_000);
  const sufijo = unico();
  const caja = `Caja relee ${sufijo}`;
  const categoria = `Cat relee ${sufijo}`;
  const servicio = `Servicio relee ${sufijo}`;
  const patente = `FC${sufijo.slice(-6)}`;
  const puntoVenta = 90000 + ((Number(sufijo.slice(-4)) + 4500) % 9000);
  const numero = (Number(sufijo.slice(-7)) % 99999999) + 1;

  // Sin Realtime (como si la conexión en vivo se hubiera cortado): la lista no se entera sola.
  await page.routeWebSocket(/realtime/, (ws) => {
    void ws.close();
  });
  await ingresar(page, ADMIN);
  await expect(page).toHaveURL("/admin");
  await crearCajaYServicio(page, { caja, categoria, servicio });
  await ingresarEfectivo(page, "2.000", `Cambio ${sufijo}`);
  await abrirTurnoComoAdmin(page, { caja, efectivo: "2.000" });
  await trabajarEnCaja(page, caja);
  await venderEnCaja(page, { categoria, servicio, medio: "Transferencia", patente });
  const venta = idDeVenta(patente);
  const textoFactura = `Factura B ${String(puntoVenta).padStart(5, "0")}-${String(numero).padStart(8, "0")}`;

  await page.getByRole("tab", { name: "Historial" }).click();
  const historial = page.getByRole("region", { name: "Ventas de la caja" });
  const celda = historial.getByTestId(`venta-${String(venta)}`).locator('td[data-label="Factura"]');
  await expect(celda).toHaveText("—");
  facturarLocal(venta, puntoVenta, numero);
  // La lista quedó vieja…
  await expect(celda).toHaveText("—");
  await historial.getByRole("button", { name: `Anular venta N° ${String(venta)}` }).click();
  const anular = page.getByRole("dialog", { name: `Anular venta N° ${String(venta)}` });
  // …pero el diálogo relee la venta al abrirse y avisa igual.
  await expect(anular).toContainText(`Está facturada (${textoFactura}`);
  await page.keyboard.press("Escape");
  await expect(anular).toBeHidden();

  await cerrarTurnoDesdeBarra(page, { caja });
});
