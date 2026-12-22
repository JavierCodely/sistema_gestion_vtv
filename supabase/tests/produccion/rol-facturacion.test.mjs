// Tests de `supabase/produccion/61_rol_facturacion.sql` (contraseña y LOGIN del rol facturacion_app,
// migración 62) contra la BD local, en una transacción con ROLLBACK (ALTER ROLE es transaccional).
// También comprueba la conexión local documentada (la contraseña la pone supabase/seed.sql).
// Ejecutar: npm run test:produccion
import { test } from "node:test";
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";

const raiz = new URL("../../../", import.meta.url);
const leer = (ruta) => readFileSync(new URL(ruta, raiz), "utf8").replace(/\r\n/g, "\n");

const proyecto = /^project_id\s*=\s*"([^"]+)"/m.exec(leer("supabase/config.toml"))[1];
const CONTENEDOR = `supabase_db_${proyecto}`;
const SCRIPT = leer("supabase/produccion/61_rol_facturacion.sql");

function psql(sql, conexion = ["-U", "postgres", "-d", "postgres"]) {
  try {
    return execFileSync("docker", ["exec", "-i", CONTENEDOR, "psql", ...conexion, "-X", "-q"], {
      input: ["\\set ON_ERROR_STOP 1", sql].join("\n"),
      encoding: "utf8",
      stdio: ["pipe", "pipe", "pipe"],
    });
  } catch (e) {
    throw new Error(String(e.stderr || e.message), { cause: e });
  }
}

/** El script con la contraseña dada, en una transacción que empieza con el rol sin login. */
function correr(clave) {
  const sql = SCRIPT.replace("v_clave text := '<cambiar>';", `v_clave text := '${clave}';`);
  return psql(
    [
      "begin;",
      "alter role facturacion_app nologin;",
      "\\pset format unaligned",
      "\\pset tuples_only on",
      sql,
      "rollback;",
    ].join("\n"),
  );
}

test("sin cambiar la contraseña no hace nada", () => {
  assert.throws(() => correr("<cambiar>"), /Poné en v_clave una contraseña de al menos 32 letras/);
  assert.throws(() => correr("corta123"), /Poné en v_clave una contraseña de al menos 32 letras/);
  assert.throws(() => correr(`${"a".repeat(32)}!`), /Poné en v_clave/, "sin símbolos");
});

test("con una contraseña válida habilita el login, sin privilegios de más y con las 25 RPC", () => {
  const salida = correr("Abc123".repeat(6));
  assert.match(salida, /^t\|f\|25$/m, salida);
});

test("en local la app entra con la cadena documentada y solo usa las RPC", () => {
  const conexion = ["postgresql://facturacion_app:facturacion_local@127.0.0.1:5432/postgres"];
  const salida = psql(
    "\\pset tuples_only on\n\\pset format unaligned\nselect current_user, ambiente from public._facturacion_estado_base();",
    conexion,
  );
  assert.match(salida, /^facturacion_app\|homologacion$/m);
  assert.throws(() => psql("select count(*) from public.ventas;", conexion), /permission denied/);
});

test("la sesión de la app tiene los topes de tiempo de la migración 63 y la base corta una consulta larga", () => {
  const conexion = ["postgresql://facturacion_app:facturacion_local@127.0.0.1:5432/postgres"];
  const salida = psql(
    "\\pset tuples_only on\n\\pset format unaligned\nselect current_setting('statement_timeout'), current_setting('lock_timeout'), current_setting('idle_in_transaction_session_timeout');",
    conexion,
  );
  assert.match(salida, /^30s\|10s\|1min$/m);
  // pg_sleep es de pg_catalog (todos la ejecutan): con un tope chico en la sesión, la base la cancela.
  assert.throws(
    () => psql("set statement_timeout = '100ms';\nselect pg_sleep(2);", conexion),
    /canceling statement due to statement timeout/,
  );
});
