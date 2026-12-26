-- =====================================================================
-- Sistema VTV — CONTRASEÑA DEL ROL DE LA APP DE FACTURACIÓN (facturacion_app)
--
-- La migración 62 crea el rol `facturacion_app` SIN login: es el usuario de Postgres con el que la app
-- `Facturacion/` se conecta a la base. Solo puede ejecutar las RPC `_facturacion_*` (no lee ni escribe
-- ninguna tabla, no tiene BYPASSRLS ni hereda de otro rol). Este script le pone la contraseña y lo
-- habilita para conectarse. La contraseña NO va en las migraciones ni en git.
--
-- Requiere la migración 62 (facturacion_rol_propio).
--
-- Uso:
--   1. Generá una contraseña larga y aleatoria, solo con letras y números (así no hay que escaparla en
--      la cadena de conexión), por ejemplo en PowerShell:
--        -join ((48..57) + (65..90) + (97..122) | Get-Random -Count 40 | % {[char]$_})
--   2. Pegala en v_clave (línea marcada con <<<) y ejecutá TODO el script en el SQL Editor.
--      No guardes la consulta en el SQL Editor (queda en su historial): borrala después de correrla.
--   3. Armá la cadena de conexión de la app con el pooler de Supabase (Dashboard → Connect → Transaction
--      pooler: de ahí salen <project_ref> y <pooler>, ej. aws-0-sa-east-1.pooler.supabase.com):
--        postgresql://facturacion_app.<project_ref>:<contraseña>@<pooler>:6543/postgres
--      (con el pooler el usuario lleva el ref del proyecto después de un punto). Va en el .env de la app
--      `Facturacion/` (ver su README), nunca en git.
--   Para cambiar la contraseña, volvé a correrlo con la nueva y actualizá el .env de la app.
--   Para cortarle el acceso a la app: alter role facturacion_app nologin;
--
-- En local no hace falta: `supabase/seed.sql` ya la pone (contraseña `facturacion_local`):
--   postgresql://facturacion_app:facturacion_local@127.0.0.1:54322/postgres
-- =====================================================================

do $$
declare
  v_clave text := '<cambiar>';   -- <<< la contraseña (40 letras y números)
begin
  if not exists (select 1 from pg_roles where rolname = 'facturacion_app') then
    raise exception 'No existe el rol facturacion_app: aplicá antes la migración 62 (facturacion_rol_propio).';
  end if;
  if v_clave = '<cambiar>' or v_clave !~ '^[A-Za-z0-9]{32,}$' then
    raise exception 'Poné en v_clave una contraseña de al menos 32 letras y números (sin espacios ni símbolos). No se cambió nada.';
  end if;
  execute format('alter role facturacion_app login password %L', v_clave);
  raise notice 'Listo: facturacion_app ya puede conectarse. Borrá esta consulta del SQL Editor.';
end;
$$;

-- Verificación: puede entrar, sin superusuario, BYPASSRLS ni herencia, y solo con las RPC de facturación.
select rolcanlogin as puede_entrar,
       rolsuper or rolbypassrls or rolinherit as tiene_de_mas,   -- tiene que dar false
       (select count(*) from pg_proc p
        where p.pronamespace = 'public'::regnamespace
          and has_function_privilege('facturacion_app', p.oid, 'execute')) as funciones_que_ejecuta   -- 26 (desde la migración 73)
from pg_roles
where rolname = 'facturacion_app';
