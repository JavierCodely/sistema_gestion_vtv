import { execSync } from "node:child_process";
import { expect, type Locator, type Page } from "@playwright/test";

/**
 * SQL de preparación contra la BD **local** (la CLI de Supabase, como postgres), para lo que la app no
 * puede hacer en un test: ej. dejar vencida una condicional sin esperar sus días. Nunca la nube.
 */
export function sqlLocal(sql: string) {
  // En una línea, como `consultaLocal`: en Windows la shell corta el argumento en los saltos.
  const enUnaLinea = sql.replace(/\s+/g, " ").trim();
  execSync(`npx supabase db query ${JSON.stringify(enUnaLinea)}`, {
    stdio: ["ignore", "ignore", "pipe"],
  });
}

/** Consulta de solo lectura contra la BD **local** (como postgres): devuelve las filas. Nunca la nube. */
export function consultaLocal<T>(sql: string): T[] {
  // En una línea: JSON.stringify convierte los saltos en "\n", que la shell pasa tal cual a Postgres.
  const enUnaLinea = sql.replace(/\s+/g, " ").trim();
  const salida = execSync(`npx supabase db query ${JSON.stringify(enUnaLinea)} -o json`, {
    stdio: ["ignore", "pipe", "pipe"],
    encoding: "utf8",
  });
  const json = salida.slice(salida.indexOf("{"), salida.lastIndexOf("}") + 1);
  return (JSON.parse(json) as { rows: T[] }).rows;
}

/**
 * Efectivo que el sistema espera en el cajón del turno abierto de `caja`, en el formato que escribe
 * el admin ("24100,00"). Para que los E2E que no prueban el conteo cierren cuadrando.
 */
export function efectivoEsperadoLocal(caja: string): string {
  const literal = `'${caja.replace(/'/g, "''")}'`;
  const fila = consultaLocal<{ esperado: string | number }>(
    `select public._efectivo_en_caja(t.id) as esperado from public.turnos t
     join public.cajas c on c.id = t.caja_id
     where c.nombre = ${literal} and t.cerrado_en is null`,
  ).at(0);
  if (!fila) throw new Error(`La caja "${caja}" no tiene un turno abierto`);
  return Number(fila.esperado).toFixed(2).replace(".", ",");
}

/**
 * QR/Móvil que espera el sistema en el turno abierto de `caja` (`v_turnos.ventas_qr`, migración 71),
 * en formato argentino: lo que anota `cerrarTurnoDesdeBarra` si no se le pasa `qr`.
 */
export function qrEsperadoLocal(caja: string): string {
  const literal = `'${caja.replace(/'/g, "''")}'`;
  const fila = consultaLocal<{ esperado: string | number }>(
    `select v.ventas_qr as esperado from public.v_turnos v
     where v.caja_nombre = ${literal} and v.abierto`,
  ).at(0);
  if (!fila) throw new Error(`La caja "${caja}" no tiene un turno abierto`);
  return Number(fila.esperado).toFixed(2).replace(".", ",");
}

export const ADMIN = { email: "admin@vtv.local", password: "admin1234" };
export const CAJERO = { email: "cajero@vtv.local", password: "cajero1234" };

export async function ingresar(page: Page, credenciales: { email: string; password: string }) {
  await page.goto("/login");
  await page.getByLabel("Email").fill(credenciales.email);
  await page.getByLabel("Contraseña", { exact: true }).fill(credenciales.password);
  await page.getByRole("button", { name: "Ingresar" }).click();
}

export async function salir(page: Page) {
  await page.getByRole("button", { name: "Salir" }).click();
  await expect(page).toHaveURL("/login");
}

/**
 * Ejecuta `accion` y espera la respuesta de la Edge Function `nombre`. Las funciones locales
 * arrancan un worker por petición (config.toml: policy = "oneshot") y pueden tardar varios
 * segundos: las aserciones posteriores no deben depender del timeout corto de `expect`.
 */
export async function conFuncion(page: Page, nombre: string, accion: () => Promise<void>) {
  const respuesta = page.waitForResponse(
    (r) => r.url().includes(`/functions/v1/${nombre}`) && r.request().method() === "POST",
    { timeout: 30_000 },
  );
  await accion();
  await respuesta;
}

/** Sufijo único por ejecución para no chocar con datos de corridas anteriores. */
export const unico = () => `${Date.now()}${Math.floor(Math.random() * 1000)}`;

/** El socio del seed (migración 74): al abrir una caja ya queda elegido (es el único activo). */
export const SOCIO_SEED = "Socio 1";

/** Fondos › fondo del socio del seed, en la pestaña `pestana` (migración 74). */
export async function irAlFondoDelSocio(
  page: Page,
  pestana: "efectivo" | "transferencia" | "mixto",
) {
  await page.goto(`/admin/fondos?pestana=${pestana}`);
  await page
    .getByTestId("fondos-tabla")
    .getByRole("button", { name: SOCIO_SEED, exact: true })
    .click();
  await expect(page.getByTestId("fondo-elegido")).toHaveText(SOCIO_SEED);
}

/**
 * Ingreso en el efectivo del socio del seed (admin, Fondos › fondo del socio › Efectivo), para tener
 * de dónde sacar el efectivo inicial de un turno (migración 74: sale del socio, no de la caja de cambio).
 */
export async function ingresarEfectivo(page: Page, monto: string, nota: string) {
  await irAlFondoDelSocio(page, "efectivo");
  await page.getByRole("button", { name: "Ingreso", exact: true }).click();
  const dialogo = page.getByRole("dialog", { name: `Ingreso · ${SOCIO_SEED}` });
  await dialogo.getByLabel("Monto ($)").fill(monto);
  await dialogo.getByLabel("Nota").fill(nota);
  await dialogo.getByRole("button", { name: "Guardar" }).click();
  await expect(
    page.getByText(`Ingreso registrado en el efectivo de ${SOCIO_SEED}.`, { exact: true }),
  ).toBeVisible();
}

/** Ingreso en la caja de cambio (el efectivo del fondo general). */
export async function ingresarEnCajaDeCambio(page: Page, monto: string, nota: string) {
  await page.goto("/admin/fondos?pestana=efectivo");
  await page.getByRole("button", { name: "Ingreso", exact: true }).click();
  const dialogo = page.getByRole("dialog", { name: "Ingreso" });
  await dialogo.getByLabel("Monto ($)").fill(monto);
  await dialogo.getByLabel("Nota").fill(nota);
  await dialogo.getByRole("button", { name: "Guardar" }).click();
  await expect(page.getByText(/^Ingreso registrado\. Saldo: /)).toBeVisible();
}

/** Para armar expresiones regulares con nombres que pueden traer caracteres especiales. */
export const escapar = (texto: string) => texto.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");

/**
 * El admin abre el turno de `caja` con el efectivo inicial (sale del efectivo del socio: con el único
 * socio del seed ya queda elegido, migración 74), con "Abrir turno" de la barra fija. No se elige
 * quién atiende: cualquier usuario activo vende en ella.
 */
export async function abrirTurnoComoAdmin(
  page: Page,
  { caja, efectivo }: { caja: string; efectivo: string },
) {
  await page.goto("/admin/ventas");
  await page.getByRole("banner").getByRole("button", { name: "Abrir turno" }).click();
  const dialogo = page.getByRole("dialog", { name: "Abrir turno" });
  await dialogo.getByLabel("Caja").click();
  await page.getByRole("option", { name: caja, exact: true }).click();
  await dialogo.getByLabel("Efectivo inicial ($)").fill(efectivo);
  await dialogo.getByRole("button", { name: "Abrir turno" }).click();
  await expect(
    page.getByText(new RegExp(`^Turno abierto en “${escapar(caja)}” para `)),
  ).toBeVisible();
}

/** Opción de `caja` en la lista de turnos abiertos de "Cerrar turno" (caja, desde cuándo, quiénes). */
export function opcionTurno(contenedor: Locator, caja: string) {
  return contenedor.getByRole("radio", { name: new RegExp(`^${escapar(caja)}\\s*Desde`) });
}

/** El admin cierra, con "Cerrar turno" de la barra fija, el turno abierto de `caja`. */
export async function cerrarTurnoDesdeBarra(
  page: Page,
  {
    caja,
    observaciones = "",
    contado,
    qr,
  }: {
    caja: string;
    observaciones?: string;
    /** Efectivo contado en el cajón (obligatorio en la app). Sin él, cuenta lo que espera el sistema. */
    contado?: string;
    /** QR/Móvil anotado (obligatorio, migración 71). Sin él, anota lo que espera el sistema. */
    qr?: string;
  },
) {
  const conteo = contado ?? efectivoEsperadoLocal(caja);
  const conteoQr = qr ?? qrEsperadoLocal(caja);
  await page.getByRole("banner").getByRole("button", { name: "Cerrar turno" }).click();
  const dialogo = page.getByRole("dialog", { name: "Cerrar turno" });
  await opcionTurno(dialogo, caja).check();
  await dialogo.getByLabel("Efectivo contado en la caja ($)").fill(conteo);
  await dialogo.getByLabel("Entró por QR/Móvil ($)").fill(conteoQr);
  if (observaciones) await dialogo.getByLabel("Observaciones (opcional)").fill(observaciones);
  await dialogo.getByRole("button", { name: "Cerrar turno" }).click();
  await expect(
    page.getByText(
      contado === undefined && qr === undefined
        ? `Turno de ${caja} cerrado: el efectivo y el QR/Móvil cuadran`
        : `Turno de ${caja} cerrado`,
      {
        exact: contado === undefined && qr === undefined,
      },
    ),
  ).toBeVisible();
}

/**
 * Entra a `/caja` y queda trabajando en `caja` (abierta): si es la única queda elegida; si hay
 * varias (de otras pruebas), la elige en la lista o con el selector de arriba.
 */
export async function trabajarEnCaja(page: Page, caja: string) {
  await page.goto("/caja");
  const eleccion = page.getByRole("heading", { name: "¿En qué caja estás trabajando?" });
  const selector = page.getByLabel("Estás trabajando en");
  const titulo = page.getByRole("heading", { name: caja, exact: true });
  await expect(eleccion.or(selector).or(titulo).first()).toBeVisible();
  if (await eleccion.isVisible()) {
    await page
      .getByRole("button", { name: new RegExp(`^${escapar(caja)}\\s*Abierta desde`) })
      .click();
  } else if ((await selector.isVisible()) && !(await selector.textContent())?.includes(caja)) {
    await selector.click();
    await page.getByRole("option", { name: caja, exact: true }).click();
  }
  await esperarCaja(page, caja);
}

/** La pantalla de la caja muestra que se trabaja en `caja` (título, o selector si hay varias). */
export async function esperarCaja(page: Page, caja: string) {
  const selector = page.getByLabel("Estás trabajando en");
  const titulo = page.getByRole("heading", { name: caja, exact: true });
  await expect(selector.or(titulo).first()).toContainText(caja);
}

/** Medios en el orden de la caja (migración 64): 1 Efectivo, 2 QR/Móvil, 3 Transferencia, 4 Mixto. */
const ORDEN_MEDIOS = ["Efectivo", "QR/Móvil", "Transferencia"] as const;

/**
 * Quién paga una transferencia bancaria: por defecto, un consumidor final (pagada en el momento).
 * Con `empresa`, el texto a buscar (2 letras o más; elige la primera que aparece) y si ya depositó.
 */
export interface ClienteTransferenciaE2E {
  empresa: string;
  pagada?: boolean;
}

/** Cómo paga una condicional: el total o el 50% (el resto, al volver). */
type PagoCondicional = "Total" | "50%";

interface VentaEnCaja {
  categoria: string;
  servicio: string;
  medio: (typeof ORDEN_MEDIOS)[number];
  patente?: string;
  recibido?: string;
  /**
   * Solo si el servicio tiene un certificado condicional: la caja pregunta cuál entrega, el de
   * siempre ("aprobado") o el condicional.
   */
  certificado?: "aprobado" | "condicional";
  /** Solo en una condicional sin descuento: el total o el 50%. */
  pagoCondicional?: PagoCondicional;
  /** Solo por Transferencia: la empresa (Factura A). Sin esto, consumidor final. */
  transferencia?: ClienteTransferenciaE2E;
}

/**
 * Venta en la caja como la hace el cajero: patente (sin condicional pendiente), categoría y servicio
 * (clic), si el servicio tiene certificado condicional cuál entrega, en una condicional cuánto paga,
 * medio de pago con su número y Enter, en efectivo cuánto entregó (vacío = pagó justo) y la
 * confirmación con la patente en grande. Espera el aviso de la venta.
 */
export async function venderEnCaja(page: Page, venta: VentaEnCaja) {
  await iniciarVentaEnCaja(page, venta);
  await expect(
    page.getByText(new RegExp(`^Venta N° \\d+: ${venta.servicio}`)).first(),
  ).toBeVisible();
}

/** Aviso de patente repetida: la patente ya se vendió hoy (migraciones 45 y 49). */
export function dialogoPatenteRepetida(page: Page) {
  return page.getByTestId("dialogo-patente-repetida");
}

/**
 * Paso 1: escribe la patente y Enter (la caja revisa si se vendió hoy o tiene una condicional). Si la
 * patente ya se vendió hoy aparece el aviso de patente repetida y el cajero sigue con la venta (Enter,
 * "Continuar con la venta"); para revisar el aviso, `escribirPatenteRepetida`.
 */
export async function escribirPatente(page: Page, patente: string) {
  await page.getByRole("tab", { name: "Ventas" }).click();
  const campoPatente = page.getByLabel("1. Patente");
  await campoPatente.fill(patente);
  await campoPatente.press("Enter");
  // Lo que puede venir después de la patente: el aviso o directamente el paso siguiente (o el error).
  const aviso = dialogoPatenteRepetida(page);
  await expect(
    aviso
      .or(page.getByRole("listbox", { name: "2. Categoría" }))
      .or(page.getByTestId("paso-condicional"))
      .or(page.getByTestId("paso-condicional-vencida"))
      .or(page.locator("#venta-patente-error")),
  ).toBeVisible();
  if (await aviso.isVisible()) {
    await expect(aviso.getByRole("button", { name: "Continuar con la venta" })).toBeFocused();
    await page.keyboard.press("Enter");
    await expect(aviso).toBeHidden();
  }
}

/** Paso 1 con una patente que ya se vendió hoy: deja el aviso abierto y lo devuelve. */
export async function escribirPatenteRepetida(page: Page, patente: string) {
  await page.getByRole("tab", { name: "Ventas" }).click();
  const campoPatente = page.getByLabel("1. Patente");
  await campoPatente.fill(patente);
  await campoPatente.press("Enter");
  const aviso = dialogoPatenteRepetida(page);
  await expect(aviso).toBeVisible();
  return aviso;
}

/** Último paso: la patente en grande; Enter registra la venta. */
export async function confirmarVenta(page: Page, patente: string) {
  // Como la caja: solo letras y números, en mayúsculas.
  await expect(page.getByTestId("patente-a-confirmar")).toHaveText(
    patente.replace(/[^a-z0-9]/gi, "").toUpperCase(),
  );
  await expect(page.getByRole("button", { name: "Confirmar venta" })).toBeFocused();
  await page.keyboard.press("Enter");
}

/**
 * Ventana de la transferencia bancaria, solo con el teclado: consumidor final (tecla 1) o empresa
 * (tecla 2 → escribe → ↓ → Enter; con `pagada`, Alt+P antes de elegirla). Queda en la confirmación.
 */
export async function elegirClienteTransferencia(
  page: Page,
  cliente: ClienteTransferenciaE2E | undefined,
) {
  const dialogo = page.getByTestId("dialogo-transferencia");
  await expect(dialogo).toBeVisible();
  const buscador = dialogo.getByRole("combobox", { name: "Buscar empresa (razón social o CUIT)" });
  // Con la empresa de la patente propuesta, la ventana abre directo en el buscador: para un
  // consumidor final, Esc vuelve a "¿Quién paga?".
  if (!cliente && (await buscador.isVisible())) await page.keyboard.press("Escape");
  if (!(await buscador.isVisible())) {
    await expect(dialogo.getByRole("listbox", { name: "¿Quién paga?" })).toBeFocused();
    await page.keyboard.press(cliente ? "2" : "1");
    await page.keyboard.press("Enter");
  }
  if (!cliente) return;
  await expect(buscador).toBeFocused();
  if (cliente.pagada) await page.keyboard.press("Alt+p");
  await page.keyboard.type(cliente.empresa);
  await expect(dialogo.getByRole("listbox", { name: "Empresas encontradas" })).toBeVisible();
  await page.keyboard.press("ArrowDown");
  await page.keyboard.press("Enter");
}

/** Elige el medio (en efectivo, cuánto entregó; en transferencia, quién paga) y confirma. */
export async function cobrarYConfirmar(
  page: Page,
  {
    medio,
    patente,
    recibido = "",
    transferencia,
  }: Pick<VentaEnCaja, "medio" | "recibido" | "transferencia"> & { patente: string },
) {
  await expect(page.getByRole("listbox", { name: "4. Medio de pago" })).toBeFocused();
  await page.keyboard.press(String(ORDEN_MEDIOS.indexOf(medio) + 1));
  await page.keyboard.press("Enter");
  if (medio === "Transferencia") await elegirClienteTransferencia(page, transferencia);
  if (medio === "Efectivo") {
    await expect(page.getByLabel("5. ¿Cuánto te entregó? ($)")).toBeFocused();
    await page.keyboard.type(recibido);
    await page.keyboard.press("Enter");
  }
  await confirmarVenta(page, patente);
}

/** Igual que `venderEnCaja` pero sin esperar el resultado (ej. cuando la BD la rechaza). */
export async function iniciarVentaEnCaja(
  page: Page,
  {
    categoria,
    servicio,
    medio,
    patente = "AA111AA",
    recibido = "",
    certificado,
    pagoCondicional,
    transferencia,
  }: VentaEnCaja,
) {
  await escribirPatente(page, patente);
  await page
    .getByRole("listbox", { name: "2. Categoría" })
    .getByRole("option", { name: categoria, exact: true })
    .click();
  await page
    .getByRole("listbox", { name: /^3\. Servicio/ })
    .getByRole("option", { name: new RegExp(`^${servicio}`) })
    .click();
  if (certificado) {
    // Cada opción termina con "Aprobado" o "Condicional · N días".
    await page
      .getByRole("listbox", { name: /^Certificado ·/ })
      .getByRole("option", {
        name: certificado === "aprobado" ? /Aprobado$/ : /Condicional · \d+ días$/,
      })
      .click();
  }
  if (pagoCondicional) {
    await page
      .getByRole("listbox", { name: /^¿Cuánto paga\?/ })
      .getByRole("option", {
        name: new RegExp(`^${pagoCondicional === "Total" ? "Total" : "50%"}`),
      })
      .click();
  }
  await cobrarYConfirmar(page, { medio, patente, recibido, transferencia });
}
