import { expect, test } from "@playwright/test";
import { ADMIN, conFuncion, consultaLocal, ingresar, salir, unico } from "./utilidades";

const F = "admin-usuarios";

function puedeFacturar(email: string): boolean {
  const fila = consultaLocal<{ puede_facturar: boolean }>(
    `select puede_facturar from public.perfiles where email = '${email}'`,
  ).at(0);
  if (!fila) throw new Error(`No existe el perfil ${email}`);
  return fila.puede_facturar;
}

test("ciclo completo de un usuario: crear, editar, contraseña, desactivar y reactivar", async ({
  page,
  browser,
}) => {
  // Siete llamadas a la Edge Function (cada una puede arrancar en frío) más dos sesiones.
  test.setTimeout(90_000);
  const email = `ana${unico()}@vtv.local`;
  await ingresar(page, ADMIN);
  await page.getByRole("link", { name: "Usuarios" }).click();
  await expect(page.getByRole("heading", { name: "Usuarios" })).toBeVisible();

  // Validación en el formulario
  await page.getByRole("button", { name: "Nuevo usuario" }).click();
  const nuevo = page.getByRole("dialog", { name: "Nuevo usuario" });
  await nuevo.getByRole("button", { name: "Crear usuario" }).click();
  await expect(nuevo.getByText("Ingresá el nombre.")).toBeVisible();
  await expect(nuevo.getByText("Ingresá el apellido.")).toBeVisible();
  await expect(nuevo.getByText("Ingresá el email.")).toBeVisible();

  // Crear
  await nuevo.getByLabel("Nombre").fill("Ana");
  await nuevo.getByLabel("Apellido").fill("Pérez");
  await nuevo.getByLabel("Email").fill(email);
  await nuevo.getByLabel("Contraseña", { exact: true }).fill("clave1234");
  // Habilitada para facturar en la app de facturación
  await nuevo.getByRole("switch", { name: "Puede facturar" }).click();
  await conFuncion(page, F, () => nuevo.getByRole("button", { name: "Crear usuario" }).click());
  await expect(page.getByText("Usuario Ana Pérez creado")).toBeVisible();
  const fila = page.getByTestId(`usuario-${email}`);
  await expect(fila).toContainText("Ana Pérez");
  await expect(fila).toContainText("Cajero");
  const facturacion = fila.locator('td[data-label="Facturación"]');
  await expect(facturacion).toHaveText("Puede facturar");
  expect(puedeFacturar(email)).toBe(true);

  // Quitarle el permiso
  await fila.getByRole("button", { name: "Editar Ana Pérez" }).click();
  const editarPermiso = page.getByRole("dialog", { name: "Editar usuario" });
  const permiso = editarPermiso.getByRole("switch", { name: "Puede facturar" });
  await expect(permiso).toBeChecked();
  await permiso.click();
  await conFuncion(page, F, () => editarPermiso.getByRole("button", { name: "Guardar" }).click());
  await expect(editarPermiso).toBeHidden();
  await expect(facturacion).toHaveText("No factura");
  expect(puedeFacturar(email)).toBe(false);

  // Email repetido: error del servidor en español
  await page.getByRole("button", { name: "Nuevo usuario" }).click();
  await nuevo.getByLabel("Nombre").fill("Otra");
  await nuevo.getByLabel("Apellido").fill("Persona");
  await nuevo.getByLabel("Email").fill(email);
  await nuevo.getByLabel("Contraseña", { exact: true }).fill("clave1234");
  await conFuncion(page, F, () => nuevo.getByRole("button", { name: "Crear usuario" }).click());
  await expect(nuevo.getByRole("alert")).toHaveText("Ya existe un usuario con ese email");
  await page.keyboard.press("Escape");

  // Editar apellido y rol
  await fila.getByRole("button", { name: "Editar Ana Pérez" }).click();
  const editar = page.getByRole("dialog", { name: "Editar usuario" });
  await expect(editar.getByLabel("Nombre")).toHaveValue("Ana");
  await editar.getByLabel("Apellido").fill("P.");
  await editar.getByLabel("Rol").click();
  await page.getByRole("option", { name: "Administrador" }).click();
  await expect(editar.getByRole("switch", { name: "Puede facturar" })).toHaveCount(0);
  await expect(
    editar.getByText("Los administradores siempre pueden facturar en la app de facturación."),
  ).toBeVisible();
  await conFuncion(page, F, () => editar.getByRole("button", { name: "Guardar" }).click());
  await expect(fila).toContainText("Ana P.");
  await expect(fila).toContainText("Administrador");
  // Un admin factura siempre
  await expect(facturacion).toHaveText("Siempre (administrador)");

  // Cambiar contraseña
  await fila.getByRole("button", { name: "Cambiar contraseña de Ana P." }).click();
  const clave = page.getByRole("dialog", { name: "Cambiar contraseña" });
  await clave.getByLabel("Nueva contraseña").fill("nueva12345");
  await clave.getByLabel("Repetir contraseña").fill("otra12345");
  await clave.getByRole("button", { name: "Cambiar contraseña" }).click();
  await expect(clave.getByText("Las contraseñas no coinciden.")).toBeVisible();
  await clave.getByLabel("Repetir contraseña").fill("nueva12345");
  await conFuncion(page, F, () =>
    clave.getByRole("button", { name: "Cambiar contraseña" }).click(),
  );
  await expect(page.getByText("Contraseña de Ana P. actualizada")).toBeVisible();

  // Desactivar: no puede ingresar y ve un mensaje claro
  await conFuncion(page, F, () =>
    fila.getByRole("switch", { name: "Usuario Ana P. activo" }).click(),
  );
  await expect(page.getByText("Ana P. desactivado")).toBeVisible();
  await expect(fila.getByRole("switch")).not.toBeChecked();

  const otro = await browser.newContext();
  const paginaAna = await otro.newPage();
  await ingresar(paginaAna, { email, password: "nueva12345" });
  await expect(
    paginaAna.getByText("Tu usuario está desactivado. Consultá con el administrador."),
  ).toBeVisible();

  // Reactivar: ahora sí ingresa (como admin, por el cambio de rol)
  await conFuncion(page, F, () =>
    fila.getByRole("switch", { name: "Usuario Ana P. activo" }).click(),
  );
  await expect(fila.getByRole("switch")).toBeChecked();
  await ingresar(paginaAna, { email, password: "nueva12345" });
  await expect(paginaAna).toHaveURL("/admin");
  await otro.close();

  await salir(page);
});

test("el admin no puede desactivarse ni cambiarse el rol a sí mismo", async ({ page }) => {
  await ingresar(page, ADMIN);
  await expect(page).toHaveURL("/admin");
  await page.goto("/admin/usuarios");
  const fila = page.getByTestId(`usuario-${ADMIN.email}`);
  await expect(fila).toContainText("(vos)");
  await expect(fila.getByRole("switch")).toBeDisabled();
  await fila.getByRole("button", { name: /^Editar/ }).click();
  const editar = page.getByRole("dialog", { name: "Editar usuario" });
  await expect(editar.getByLabel("Rol")).toBeDisabled();
  await expect(editar.getByText("No podés cambiar tu propio rol.")).toBeVisible();
});
