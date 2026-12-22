// Tests de integración de la Edge Function admin-usuarios contra Supabase local.
// Requiere `supabase start` y el seed (admin@vtv.local / cajero@vtv.local).
// Ejecutar: npm run test:functions
import { test, before, after } from "node:test";
import assert from "node:assert/strict";
import { execSync } from "node:child_process";

const env = JSON.parse(
  execSync("npx supabase status -o json", {
    encoding: "utf8",
    stdio: ["ignore", "pipe", "ignore"],
  }),
);
const API = env.API_URL;
const ANON = env.ANON_KEY;
const SERVICE = env.SERVICE_ROLE_KEY;
const FN = `${env.FUNCTIONS_URL}/admin-usuarios`;
const sufijo = Date.now();
const creados = [];

async function login(email, password) {
  const r = await fetch(`${API}/auth/v1/token?grant_type=password`, {
    method: "POST",
    headers: { apikey: ANON, "Content-Type": "application/json" },
    body: JSON.stringify({ email, password }),
  });
  const body = await r.json();
  return { status: r.status, token: body.access_token, body };
}

async function llamar(token, payload) {
  const r = await fetch(FN, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${token ?? ANON}`,
      apikey: ANON,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(payload),
  });
  return { status: r.status, body: await r.json() };
}

let tokenAdmin;
let tokenCajero;

before(async () => {
  tokenAdmin = (await login("admin@vtv.local", "admin1234")).token;
  tokenCajero = (await login("cajero@vtv.local", "cajero1234")).token;
  assert.ok(tokenAdmin, "el admin del seed debe poder iniciar sesión");
  assert.ok(tokenCajero, "el cajero del seed debe poder iniciar sesión");
});

after(async () => {
  for (const id of creados) {
    await fetch(`${API}/auth/v1/admin/users/${id}`, {
      method: "DELETE",
      headers: { apikey: SERVICE, Authorization: `Bearer ${SERVICE}` },
    });
  }
});

test("un cajero no puede gestionar usuarios", async () => {
  const r = await llamar(tokenCajero, {
    accion: "crear",
    nombre: "X",
    apellido: "Y",
    email: `x${sufijo}@t.local`,
    password: "12345678",
    rol: "cajero",
  });
  assert.equal(r.status, 403);
  assert.equal(r.body.error, "Solo un administrador puede gestionar usuarios");
});

test("sin sesión válida se rechaza", async () => {
  const r = await llamar(undefined, { accion: "crear" });
  assert.equal(r.status, 401);
});

test("valida datos obligatorios, rol y contraseña", async () => {
  let r = await llamar(tokenAdmin, {
    accion: "crear",
    nombre: "",
    apellido: "B",
    email: "a@b.c",
    password: "12345678",
    rol: "cajero",
  });
  assert.equal(r.body.error, "El nombre es obligatorio");
  r = await llamar(tokenAdmin, {
    accion: "crear",
    nombre: "A",
    apellido: "  ",
    email: "a@b.c",
    password: "12345678",
    rol: "cajero",
  });
  assert.equal(r.body.error, "El apellido es obligatorio");
  r = await llamar(tokenAdmin, {
    accion: "crear",
    nombre: "A",
    apellido: "B",
    email: "a@b.c",
    password: "12345678",
    rol: "jefe",
  });
  assert.equal(r.body.error, "El rol debe ser admin o cajero");
  r = await llamar(tokenAdmin, {
    accion: "crear",
    nombre: "A",
    apellido: "B",
    email: "a@b.c",
    password: "123",
    rol: "cajero",
  });
  assert.equal(r.body.error, "La contraseña debe tener al menos 8 caracteres");
  r = await llamar(tokenAdmin, { accion: "volar" });
  assert.equal(r.body.error, "Acción desconocida");
});

test("ciclo completo: crear, login, editar, desactivar, reactivar, cambiar contraseña", async () => {
  const email = `cajero${sufijo}@t.local`;

  let r = await llamar(tokenAdmin, {
    accion: "crear",
    nombre: "  Ana   María ",
    apellido: "Pérez",
    email,
    password: "clave1234",
    rol: "cajero",
  });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  const { id } = r.body.usuario;
  creados.push(id);
  assert.deepEqual(
    {
      nombre: r.body.usuario.nombre,
      apellido: r.body.usuario.apellido,
      nombre_completo: r.body.usuario.nombre_completo,
      rol: r.body.usuario.rol,
      activo: r.body.usuario.activo,
      puede_facturar: r.body.usuario.puede_facturar,
    },
    {
      nombre: "Ana María",
      apellido: "Pérez",
      nombre_completo: "Ana María Pérez",
      rol: "cajero",
      activo: true,
      puede_facturar: false,
    },
  );

  r = await llamar(tokenAdmin, {
    accion: "crear",
    nombre: "Otra",
    apellido: "Persona",
    email,
    password: "clave1234",
    rol: "cajero",
  });
  assert.equal(r.status, 400);
  assert.equal(r.body.error, "Ya existe un usuario con ese email");

  assert.equal(
    (await login(email, "clave1234")).status,
    200,
    "el usuario creado puede iniciar sesión",
  );

  r = await llamar(tokenAdmin, { accion: "actualizar", id, apellido: "", rol: "admin" });
  assert.equal(r.status, 400);
  assert.equal(r.body.error, "El apellido es obligatorio");
  r = await llamar(tokenAdmin, {
    accion: "actualizar",
    id,
    nombre: "Ana",
    apellido: "Pérez Gómez",
    rol: "admin",
  });
  assert.equal(r.status, 200);
  assert.equal(r.body.usuario.nombre, "Ana");
  assert.equal(r.body.usuario.nombre_completo, "Ana Pérez Gómez");
  assert.equal(r.body.usuario.rol, "admin");

  r = await llamar(tokenAdmin, { accion: "activar", id, activo: false });
  assert.equal(r.status, 200);
  assert.equal(r.body.usuario.activo, false);
  assert.equal(
    (await login(email, "clave1234")).status,
    400,
    "un usuario desactivado no puede iniciar sesión",
  );

  r = await llamar(tokenAdmin, { accion: "activar", id, activo: true });
  assert.equal(r.body.usuario.activo, true);

  r = await llamar(tokenAdmin, { accion: "cambiar_password", id, password: "nueva12345" });
  assert.equal(r.status, 200);
  assert.equal(
    (await login(email, "clave1234")).status,
    400,
    "la contraseña vieja deja de funcionar",
  );
  assert.equal((await login(email, "nueva12345")).status, 200, "la contraseña nueva funciona");
});

test("permiso para facturar: al crear, al editar y validado", async () => {
  const email = `facturador${sufijo}@t.local`;
  const alta = {
    accion: "crear",
    nombre: "Fede",
    apellido: "Factura",
    email,
    password: "clave1234",
    rol: "cajero",
  };

  let r = await llamar(tokenAdmin, { ...alta, puede_facturar: "si" });
  assert.equal(r.status, 400);
  assert.equal(r.body.error, "Indicá si el usuario puede facturar");
  assert.equal(
    (await login(email, "clave1234")).status,
    400,
    "con el dato inválido no se crea nada",
  );

  r = await llamar(tokenAdmin, { ...alta, puede_facturar: true });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  const { id } = r.body.usuario;
  creados.push(id);
  assert.equal(r.body.usuario.puede_facturar, true, "se crea ya habilitado para facturar");

  r = await llamar(tokenAdmin, { accion: "actualizar", id, puede_facturar: 1 });
  assert.equal(r.status, 400);
  assert.equal(r.body.error, "Indicá si el usuario puede facturar");

  r = await llamar(tokenAdmin, { accion: "actualizar", id, puede_facturar: false });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  assert.equal(r.body.usuario.puede_facturar, false, "se le quita el permiso");
  assert.equal(r.body.usuario.nombre_completo, "Fede Factura", "sin tocar lo demás");

  r = await llamar(tokenAdmin, { accion: "actualizar", id, puede_facturar: true });
  assert.equal(r.body.usuario.puede_facturar, true, "y se le vuelve a dar");

  r = await llamar(tokenCajero, { accion: "actualizar", id, puede_facturar: false });
  assert.equal(r.status, 403, "un cajero no habilita ni deshabilita a nadie");
});

test("el admin no puede desactivarse ni quitarse el rol a sí mismo", async () => {
  const yo = JSON.parse(Buffer.from(tokenAdmin.split(".")[1], "base64url").toString()).sub;
  let r = await llamar(tokenAdmin, { accion: "activar", id: yo, activo: false });
  assert.equal(r.body.error, "No podés desactivarte a vos mismo");
  r = await llamar(tokenAdmin, { accion: "actualizar", id: yo, rol: "cajero" });
  assert.equal(r.body.error, "No podés quitarte el rol de administrador a vos mismo");
});

test("un usuario sin apellido (alta desde el Dashboard) tiene que completarlo al editarse", async () => {
  const email = `sinapellido${sufijo}@test.local`;
  const alta = await fetch(`${API}/auth/v1/admin/users`, {
    method: "POST",
    headers: {
      apikey: SERVICE,
      Authorization: `Bearer ${SERVICE}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      email,
      password: "clave1234",
      email_confirm: true,
      user_metadata: { nombre: "Solo" },
      app_metadata: { rol: "cajero" },
    }),
  });
  assert.equal(alta.status, 200);
  const { id } = await alta.json();
  creados.push(id);

  let r = await llamar(tokenAdmin, { accion: "actualizar", id, rol: "admin" });
  assert.equal(r.status, 400);
  assert.equal(r.body.error, "Completá el apellido");

  r = await llamar(tokenAdmin, { accion: "actualizar", id, nombre: "Solo", apellido: "Pérez" });
  assert.equal(r.status, 200);
  assert.equal(r.body.usuario.nombre_completo, "Solo Pérez");
});

test("usuario inexistente", async () => {
  const r = await llamar(tokenAdmin, {
    accion: "cambiar_password",
    id: "00000000-0000-0000-0000-000000000999",
    password: "12345678",
  });
  assert.equal(r.status, 404);
  assert.equal(r.body.error, "El usuario no existe");
});

test("valida el id, el largo de los textos y el máximo de la contraseña", async () => {
  let r = await llamar(tokenAdmin, {
    accion: "cambiar_password",
    id: "no-es-uuid",
    password: "12345678",
  });
  assert.equal(r.status, 400);
  assert.equal(r.body.error, "El id del usuario no es válido");

  r = await llamar(tokenAdmin, {
    accion: "crear",
    nombre: "x".repeat(101),
    email: "largo@t.local",
    password: "12345678",
    rol: "cajero",
  });
  assert.equal(r.body.error, "El nombre no puede superar los 100 caracteres");

  r = await llamar(tokenAdmin, {
    accion: "crear",
    nombre: "Largo",
    apellido: "y".repeat(101),
    email: "largo@t.local",
    password: "12345678",
    rol: "cajero",
  });
  assert.equal(r.body.error, "El apellido no puede superar los 100 caracteres");

  r = await llamar(tokenAdmin, {
    accion: "crear",
    nombre: "Largo",
    apellido: "Apellido",
    email: "largo@t.local",
    password: "x".repeat(73),
    rol: "cajero",
  });
  assert.equal(r.body.error, "La contraseña no puede superar los 72 caracteres");
});

test("un usuario no puede cambiarse la contraseña a una de menos de 8 caracteres", async () => {
  const r = await fetch(`${API}/auth/v1/user`, {
    method: "PUT",
    headers: {
      apikey: ANON,
      Authorization: `Bearer ${tokenCajero}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ password: "123456" }),
  });
  assert.equal(r.status, 422);
});
