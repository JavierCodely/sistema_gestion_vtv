// Tests de `supabase/produccion/50_reiniciar_datos.sql` y `52_borrar_usuarios.sql` contra la BD local.
// Cada caso arma datos en una transacción, corre los scripts como se pegan en el SQL Editor (solo con
// la confirmación escrita y sin su propio BEGIN/COMMIT, para que todo quede dentro de la transacción
// del test) y termina en ROLLBACK: la base queda igual.
// Caso de la auditoría de facturación (migración 61, FK a perfiles sin ON DELETE): el 52 solo no borra
// a un admin auditado y el 50 la vacía, así el 52 después no queda trabado.
// Ejecutar: npm run test:produccion
import { test } from "node:test";
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";

const raiz = new URL("../../../", import.meta.url);
const leer = (ruta) => readFileSync(new URL(ruta, raiz), "utf8").replace(/\r\n/g, "\n");

const proyecto = /^project_id\s*=\s*"([^"]+)"/m.exec(leer("supabase/config.toml"))[1];
const CONTENEDOR = `supabase_db_${proyecto}`;
const HELPERS = leer("supabase/tests/database/_helpers.psql");

/** El script tal cual, con la confirmación escrita y sin su BEGIN/COMMIT. */
function script(ruta, cambios = {}) {
  let sql = leer(ruta)
    .replace(/:= 'NO';(\s*-- <<< escribí exactamente: )(.+)$/m, ":= '$2';")
    .replace(/^\s*(begin|commit);\s*$/gm, "-- (test) $1 de la transacción del test");
  for (const [desde, hasta] of Object.entries(cambios)) {
    assert.ok(sql.includes(desde), `el script ${ruta} no tiene: ${desde}`);
    sql = sql.replace(desde, hasta);
  }
  return sql;
}

const BORRAR_USUARIOS = script("supabase/produccion/52_borrar_usuarios.sql", {
  "v_conservar_email text := '';": "v_conservar_email text := 'admin@test.local';",
});
const REINICIAR = script("supabase/produccion/50_reiniciar_datos.sql");

// Un segundo admin que solo generó y descargó la clave de ARCA (auditoría), el admin que configuró el
// emisor (el que se conserva) y un cajero facturador con una venta y el tutorial empezado.
const ESCENARIO = String.raw`
select * from pg_temp.escenario() \gset
select pg_temp.crear_usuario('auditor@test.local', 'admin') as auditor \gset
update public.perfiles set puede_facturar = true where id = :'cajero';
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno \gset
select registrar_venta(:turno, :servicio, 'qr', 'PRD111');
reset role;
-- Una transferencia de empresa pendiente en una factura A que creó el auditor (migraciones 64 y 65).
select pg_temp.como(:'admin');
insert into public.empresas (razon_social, cuit) values ('Empresa PRD', '30712345671') returning id as emp \gset
reset role;
select pg_temp.como(:'cajero');
select (registrar_venta(:turno, :servicio, 'transferencia', 'PRD222', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_emp \gset
reset role;
select pg_temp.como(:'auditor');
select crear_factura_a(:emp, array[:v_emp]::bigint[], public.fecha_local(now()));
reset role;
select public._facturacion_auditar(:'auditor', 'generar_clave', 'homologacion');
select public._facturacion_auditar(:'auditor', 'descargar_clave', 'homologacion');
select public._facturacion_guardar_config('{"razon_social": "VTV Test SA"}', :'admin');
select public._facturacion_tutorial_guardar(:'cajero', 2, '{}', false);
-- En la app cada venta es su propia transacción: el control diferido ventas ↔ pagos ya corrió cuando
-- se ejecuta el script (si no, TRUNCATE rechaza la tabla con eventos pendientes).
set constraints all immediate;
`;

/** Corre todo en una transacción con ROLLBACK; devuelve stdout o lanza con stderr. */
function correr(...partes) {
  const sql = [
    "\\set ON_ERROR_STOP 1",
    "\\o /dev/null",
    "begin;",
    HELPERS,
    ESCENARIO,
    ...partes,
    "\\o",
    "\\pset format unaligned",
    "\\pset tuples_only on",
    "select 'auditoria', count(*) from public.facturacion_auditoria;",
    "select 'facturas_a', count(*) from public.facturas_a;",
    "select 'empresas', count(*) from public.empresas;",
    "select 'usuarios', string_agg(email, ',' order by email) from auth.users;",
    "rollback;",
  ].join("\n");
  try {
    return execFileSync(
      "docker",
      ["exec", "-i", CONTENEDOR, "psql", "-U", "postgres", "-d", "postgres", "-X", "-q"],
      { input: sql, encoding: "utf8", stdio: ["pipe", "pipe", "pipe"] },
    );
  } catch (e) {
    throw new Error(String(e.stderr || e.message), { cause: e });
  }
}

const valor = (salida, clave) => {
  const linea = salida.split(/\r?\n/).find((l) => l.startsWith(`${clave}|`));
  assert.ok(linea, `falta "${clave}" en la salida:\n${salida}`);
  return linea.slice(clave.length + 1);
};

test("52 solo: no borra a un admin con auditoría de facturación y dice dónde figura", () => {
  assert.throws(
    () => correr(BORRAR_USUARIOS),
    (e) => {
      assert.match(e.message, /No se borró nadie: hay usuarios con operaciones registradas en:/);
      assert.match(e.message, /facturacion_auditoria\.usuario_id \(2\)/);
      assert.match(e.message, /facturas_a\.creada_por \(1\)/);
      assert.match(e.message, /Corré primero 50_reiniciar_datos\.sql/);
      return true;
    },
  );
});

test("50 borra la auditoría de facturación, las facturas A y las empresas y conserva los usuarios", () => {
  const salida = correr(REINICIAR);
  assert.equal(valor(salida, "auditoria"), "0");
  assert.equal(valor(salida, "facturas_a"), "0");
  assert.equal(valor(salida, "empresas"), "0");
  assert.match(valor(salida, "usuarios"), /admin@test\.local/);
  assert.match(valor(salida, "usuarios"), /auditor@test\.local/);
  assert.match(valor(salida, "usuarios"), /cajero@test\.local/);
});

test("50 y después 52: el 52 no queda trabado y conserva solo al admin indicado", () => {
  const salida = correr(REINICIAR, BORRAR_USUARIOS);
  assert.equal(valor(salida, "auditoria"), "0");
  assert.equal(valor(salida, "usuarios"), "admin@test.local");
});
