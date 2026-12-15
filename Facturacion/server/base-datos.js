// Acceso a la base: el login con la clave publicable de Supabase (Auth) y las RPC `_facturacion_*`
// por conexión directa a Postgres con el rol `facturacion_app` (migración 62), que SOLO puede
// ejecutar esas 25 funciones (ninguna tabla, ninguna otra función). Ni la service_role ni la
// contraseña de la base salen de este proceso.
import fs from "node:fs";
import { createClient } from "@supabase/supabase-js";
import pg from "pg";
import { esHostLocal } from "./config.js";
import { errorDeRpc } from "./errores-http.js";

const OPCIONES_AUTH = {
  auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
};

/** Cliente de Supabase con la clave publicable: solo login, renovación y getUser. */
export function crearClienteAuth({ supabaseUrl, anonKey }) {
  return createClient(supabaseUrl, anonKey, OPCIONES_AUTH);
}

/** Límites del pool: una sola PC, pocas operaciones a la vez. */
export const LIMITES_POOL = {
  max: 4,
  idleTimeoutMillis: 30_000,
  connectionTimeoutMillis: 10_000,
  // Tope del lado del cliente para cada consulta (las RPC tardan milisegundos).
  query_timeout: 30_000,
};

/**
 * Opciones de `pg.Pool`. Con una base que no es de esta PC, SSL obligatorio y verificando el
 * certificado (con `ca` si se dio el de Supabase); los parámetros ssl* de la URL se ignoran para que
 * no reemplacen esta configuración.
 */
export function opcionesPool({ url, ca = null, leer = (r) => fs.readFileSync(r, "utf8") }) {
  const u = new URL(url);
  for (const clave of [...u.searchParams.keys()]) {
    if (/^ssl/i.test(clave)) u.searchParams.delete(clave);
  }
  const local = esHostLocal(u.hostname);
  return {
    connectionString: u.toString(),
    ssl: local ? false : { rejectUnauthorized: true, ...(ca ? { ca: leer(ca) } : {}) },
    ...LIMITES_POOL,
  };
}

export function crearPoolBd({ url, ca = null }) {
  const pool = new pg.Pool(opcionesPool({ url, ca }));
  // Un error de una conexión ociosa (la base se reinició, se cortó la red) no tumba el proceso: la
  // próxima consulta abre otra.
  pool.on("error", () => {});
  return pool;
}

const NOMBRE_VALIDO = /^_facturacion_[a-z0-9_]+$/;
const ARGUMENTO_VALIDO = /^[a-z_][a-z0-9_]*$/;

const SQL_FUNCIONES = `
  select p.proname as nombre, p.proretset as conjunto, t.typtype as clase_retorno,
         t.typname as tipo_retorno, p.proargnames as argumentos, p.proargmodes::text[] as modos,
         array(select pg_catalog.format_type(x, null)
               from unnest(p.proargtypes) with ordinality as u(x, o) order by o) as tipos
  from pg_catalog.pg_proc p
  join pg_catalog.pg_type t on t.oid = p.prorettype
  where p.pronamespace = 'public'::regnamespace
    and p.proname like '\\_facturacion\\_%'
    and pg_catalog.has_function_privilege(p.oid, 'execute')`;

/** Firma de cada RPC que el rol puede ejecutar: argumentos de entrada (nombre → tipo) y retorno. */
export function firmasDe(filas) {
  const firmas = new Map();
  for (const f of filas) {
    if (firmas.has(f.nombre)) {
      firmas.set(f.nombre, { ambigua: true });
      continue;
    }
    const nombres = f.argumentos ?? [];
    const modos = f.modos ?? nombres.map(() => "i");
    const entrada = nombres.filter((_n, i) => ["i", "b", "v"].includes(modos[i]));
    const tipos = new Map(entrada.map((n, i) => [n, f.tipos[i]]));
    const retorno = f.conjunto
      ? "filas"
      : f.clase_retorno === "c"
        ? "fila"
        : f.tipo_retorno === "void"
          ? "nada"
          : "valor";
    firmas.set(f.nombre, { tipos, retorno });
  }
  return firmas;
}

/** SQL de la llamada con argumentos con nombre y el resultado como JSON (como lo devolvía PostgREST). */
export function sqlDeLlamada(nombre, firma, args) {
  const claves = Object.keys(args).filter((k) => args[k] !== undefined);
  const valores = [];
  const partes = claves.map((clave, i) => {
    const tipo = firma.tipos.get(clave);
    if (!ARGUMENTO_VALIDO.test(clave) || !tipo) {
      throw new Error(`La función ${nombre} no tiene el argumento ${clave}`);
    }
    const valor = args[clave];
    valores.push(
      (tipo === "jsonb" || tipo === "json") && valor !== null ? JSON.stringify(valor) : valor,
    );
    return `${clave} => $${i + 1}::${tipo}`;
  });
  const llamada = `public.${nombre}(${partes.join(", ")})`;
  const sql = {
    // El orden de las filas se conserva (with ordinality); `ordinality` no viaja.
    filas: `select coalesce(jsonb_agg(to_jsonb(t) - 'ordinality' order by t.ordinality), '[]'::jsonb) as r from ${llamada} with ordinality as t`,
    fila: `select to_jsonb(t) as r from ${llamada} as t`,
    nada: `select ${llamada}`,
    valor: `select to_jsonb(${llamada}) as r`,
  }[firma.retorno];
  return { sql, valores };
}

/**
 * Llamador de RPC con argumentos con nombre (necesario: `_facturacion_clientes` y
 * `_facturacion_emisiones` chocan con el tipo array de sus tablas si se llaman con un literal suelto).
 * Solo `_facturacion_*`: cualquier otro nombre se rechaza antes de tocar la base. Devuelve lo mismo
 * que devolvía PostgREST: filas → arreglo de objetos, una fila → objeto, un valor → el valor (JSON),
 * void → null. Los errores de Postgres se traducen con `errorDeRpc` (SQLSTATE → HTTP).
 * @param {{ query: (sql: string, valores?: any[]) => Promise<{rows: any[]}> }} pool
 * @returns {(nombre: string, args?: object) => Promise<any>}
 */
export function crearRpc(pool) {
  let firmas = null;
  async function firma(nombre) {
    if (!firmas) {
      try {
        firmas = firmasDe((await pool.query(SQL_FUNCIONES)).rows);
      } catch (error) {
        throw errorDeRpc(error, "firmas de las RPC");
      }
    }
    const f = firmas.get(nombre);
    if (!f) {
      firmas = null; // Quizás la base cambió (migración nueva): se vuelve a leer la próxima vez.
      throw errorDeRpc(
        { code: "42883", message: `El rol facturacion_app no puede ejecutar ${nombre}` },
        nombre,
      );
    }
    if (f.ambigua) throw new Error(`Hay más de una función ${nombre}: no se sabe cuál llamar`);
    return f;
  }

  return async function rpc(nombre, args = {}) {
    if (typeof nombre !== "string" || !NOMBRE_VALIDO.test(nombre)) {
      throw new Error(`RPC no permitida: ${nombre}`);
    }
    const f = await firma(nombre);
    const { sql, valores } = sqlDeLlamada(nombre, f, args ?? {});
    let resultado;
    try {
      resultado = await pool.query(sql, valores);
    } catch (error) {
      if (error?.code === "42883") firmas = null;
      throw errorDeRpc(error, nombre);
    }
    return f.retorno === "nada" ? null : (resultado.rows[0]?.r ?? null);
  };
}
