begin;
\ir _helpers.psql
select plan(6);

-- Barrido general: protege también a las funciones que se agreguen en el futuro.
select is(
  (select coalesce(string_agg(p.oid::regprocedure::text, ', ' order by 1), '')
   from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public'
     and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')
     and has_function_privilege('anon', p.oid, 'execute')),
  '', 'anon no ejecuta ninguna función de public');

select is(
  (select coalesce(string_agg(p.oid::regprocedure::text, ', ' order by 1), '')
   from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public'
     and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')
     and (p.proname like '\_%' or p.prorettype = 'trigger'::regtype)
     and has_function_privilege('authenticated', p.oid, 'execute')),
  '', 'authenticated no ejecuta funciones internas (_*) ni de trigger');

select is(
  (select coalesce(string_agg(p.oid::regprocedure::text, ', ' order by 1), '')
   from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public'
     and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')
     and p.proacl is null),
  '', 'ninguna función queda con los privilegios de fábrica (EXECUTE para PUBLIC)');

-- El rol de la app Facturacion/ (migración 62) ejecuta solo las RPC _facturacion_* de su contrato
-- (las auxiliares no) y la service_role ya no ejecuta ninguna.
select is(
  (select coalesce(string_agg(p.oid::regprocedure::text, ', ' order by 1), '')
   from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public'
     and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')
     and has_function_privilege('facturacion_app', p.oid, 'execute')
     and (p.proname not like '\_facturacion\_%'
          or p.proname in ('_facturacion_texto', '_facturacion_numero_texto', '_facturacion_clase',
                           '_facturacion_condicion_nombre', '_facturacion_entero', '_facturacion_fecha',
                           '_facturacion_config_faltan', '_facturacion_config_lista',
                           '_facturacion_en_curso_de_venta', '_facturacion_enviando'))),
  '', 'facturacion_app ejecuta solo las RPC _facturacion_* del contrato');
select is(
  (select coalesce(string_agg(p.oid::regprocedure::text, ', ' order by 1), '')
   from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname like '\_facturacion\_%'
     and has_function_privilege('service_role', p.oid, 'execute')),
  '', 'service_role no ejecuta ninguna _facturacion_*');

-- Una función nueva creada por postgres nace sin EXECUTE para PUBLIC.
create function public._prueba_privilegios() returns int language sql as 'select 1';
select ok(not has_function_privilege('anon', 'public._prueba_privilegios()', 'execute'),
  'las funciones nuevas no son ejecutables por anon');

select * from finish();
rollback;
