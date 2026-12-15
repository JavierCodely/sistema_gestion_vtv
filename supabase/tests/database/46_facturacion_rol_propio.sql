-- Migración 62: rol propio facturacion_app para la app Facturacion/ (en vez de la service_role),
-- permiso para facturar por usuario (perfiles.puede_facturar), orden de bloqueo de
-- _facturacion_autorizar / _facturacion_cambiar_ambiente, vendedores según el contrato, logo sin SVG y
-- facturacion_en_homologacion().
begin;
\ir _helpers.psql
select plan(43);

select * from pg_temp.escenario() \gset
select pg_temp.crear_usuario('facturador@test.local', 'cajero') as facturador \gset
select pg_temp.crear_usuario('anula@test.local', 'cajero') as anula \gset
select pg_temp.crear_usuario('gratis@test.local', 'cajero') as gratis \gset
select pg_temp.crear_usuario('nc@test.local', 'cajero') as vende_nc \gset
select pg_temp.crear_usuario('inactivo@test.local', 'cajero') as inactivo \gset
update perfiles set puede_facturar = true where id in (:'facturador', :'inactivo');
update perfiles set activo = false where id = :'inactivo';
insert into servicios (nombre, categoria_id, precio, requiere_certificado)
  values ('Sin cargo', :categoria, 0, false) returning id as srv_gratis \gset
select fecha_local(now()) as hoy \gset

-- postgres actúa como la app solo en esta transacción de prueba; pgTAP vive en extensions.
grant facturacion_app to postgres with inherit false, set true;
grant usage on schema extensions to facturacion_app;

-- ================================================================================== el rol
select is(
  (select row(rolsuper, rolinherit, rolcreaterole, rolcreatedb, rolreplication, rolbypassrls)::text
   from pg_roles where rolname = 'facturacion_app'),
  row(false, false, false, false, false, false)::text,
  'facturacion_app: sin superusuario, herencia, crear roles o bases, replicación ni BYPASSRLS');
select is(
  (select count(*)::int from pg_auth_members m
   where m.member = (select oid from pg_roles where rolname = 'facturacion_app')
     and m.roleid <> 'facturacion_app'::regrole),
  0, 'facturacion_app no pertenece a ningún rol');
select is(
  (select coalesce(string_agg(p.proname, ', ' order by p.proname), '')
   from pg_proc p where p.pronamespace = 'public'::regnamespace
     and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')
     and has_function_privilege('facturacion_app', p.oid, 'execute')
     and p.proname not in ('_facturacion_usuario', '_facturacion_exigir_admin', '_facturacion_auditar',
       '_facturacion_config', '_facturacion_guardar_config', '_facturacion_cambiar_ambiente',
       '_facturacion_vendedores', '_facturacion_ventas', '_facturacion_total_seleccion',
       '_facturacion_clientes', '_facturacion_guardar_cliente', '_facturacion_emision',
       '_facturacion_emisiones', '_facturacion_preparar', '_facturacion_preparar_nc',
       '_facturacion_preparar_prueba', '_facturacion_tomar', '_facturacion_registrar_numero',
       '_facturacion_autorizar', '_facturacion_rechazar', '_facturacion_sin_respuesta',
       '_facturacion_descartar_numero', '_facturacion_tutorial_leer', '_facturacion_tutorial_guardar',
       '_facturacion_estado_base')),
  '', 'facturacion_app no ejecuta ninguna otra función de public');
select is(
  (select count(*)::int from pg_proc p where p.pronamespace = 'public'::regnamespace
     and p.proname like '\_facturacion\_%' and has_function_privilege('facturacion_app', p.oid, 'execute')),
  25, 'y ejecuta las 25 del contrato');
select is(
  (select count(*)::int from pg_proc p where p.pronamespace = 'public'::regnamespace
     and p.proname like '\_facturacion\_%' and has_function_privilege('service_role', p.oid, 'execute')),
  0, 'la service_role ya no ejecuta ninguna _facturacion_*');
select is(
  (select coalesce(string_agg(n.nspname || '.' || c.relname, ', ' order by 1), '')
   from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where c.relkind in ('r', 'p', 'v', 'm', 'f', 'S')
     and n.nspname not in ('pg_catalog', 'information_schema') and n.nspname !~ '^pg_(temp|toast)'
     and not exists (select 1 from pg_depend d where d.objid = c.oid and d.deptype = 'e')
     and has_table_privilege('facturacion_app', c.oid,
           'select, insert, update, delete, truncate, references, trigger')),
  '', 'facturacion_app no tiene ningún privilegio sobre tablas, vistas ni secuencias');
select is(
  (select coalesce(string_agg(s, ', ' order by s), '')
   from unnest(array['auth', 'storage', 'vault', 'realtime', 'supabase_migrations', 'graphql_public']) s
   where to_regnamespace(s) is not null and has_schema_privilege('facturacion_app', s, 'usage')),
  '', 'ni usa los esquemas internos de Supabase');
select ok(has_schema_privilege('facturacion_app', 'public', 'usage')
      and not has_schema_privilege('facturacion_app', 'public', 'create'),
  'usa el esquema public sin poder crear objetos');

-- ========================================================================= puede_facturar (perfiles)
select is((select puede_facturar from perfiles where id = :'cajero'), false,
  'un usuario nuevo no factura hasta que el admin lo habilite');
select ok(has_column_privilege('service_role', 'public.perfiles', 'puede_facturar', 'select')
      and has_column_privilege('service_role', 'public.perfiles', 'puede_facturar', 'update'),
  'admin-usuarios lee y cambia puede_facturar');
select ok(has_column_privilege('authenticated', 'public.perfiles', 'puede_facturar', 'select')
      and not has_column_privilege('authenticated', 'public.perfiles', 'puede_facturar', 'update'),
  'el cliente lo lee (con la RLS de perfiles) y no lo escribe');
select pg_temp.como(:'admin');
select throws_ok(format('update perfiles set puede_facturar = true where id = %L', :'cajero'), '42501', null,
  'ni el admin lo cambia directo en la tabla (solo admin-usuarios)');
reset role;

-- =================================================================================== ventas de prueba
select pg_temp.abrir_turno_para(:'admin', :'facturador', :caja, 1000) as turno \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'FA111AA')).id as v_fact \gset
reset role;
select pg_temp.como(:'anula');
select (registrar_venta(:turno, :servicio, 'transferencia', 'FA222BB')).id as v_anula \gset
select anular_venta(:v_anula, 'Error de carga');
reset role;
select pg_temp.como(:'gratis');
select registrar_venta(:turno, :srv_gratis, 'transferencia', 'FA333CC');
reset role;
select pg_temp.como(:'vende_nc');
select (registrar_venta(:turno, :servicio, 'transferencia', 'FA444DD')).id as v_nc \gset
reset role;
select pg_temp.como(:'admin');
select registrar_venta_pasada(fecha_local(now()) - 2, '10:00', :caja, :servicio, 'transferencia', 5000);
reset role;

-- ================================================================== como la app (rol facturacion_app)
set local role facturacion_app;
select is(current_user::text, 'facturacion_app', 'las pruebas siguientes corren como el rol de la app');

select is((select row(rol, activo, puede_facturar)::text from _facturacion_usuario(p_usuario_id => :'admin')),
  row('admin'::rol_usuario, true, true)::text, 'el admin factura siempre');
select throws_ok(format('select * from _facturacion_usuario(p_usuario_id => %L)', :'cajero'), '42501',
  'Tu usuario no está habilitado para facturar: pedile al administrador que lo habilite en Usuarios',
  'un cajero sin habilitar no factura');
select is((select row(email, puede_facturar)::text from _facturacion_usuario(p_usuario_id => :'facturador')),
  row('facturador@test.local', true)::text, 'un cajero habilitado sí');
select throws_ok(format('select * from _facturacion_usuario(p_usuario_id => %L)', :'inactivo'), '42501',
  'Tu usuario no existe o está desactivado en el sistema de ventas: pedile al administrador que lo active',
  'habilitado pero desactivado: no');
select throws_ok(format('select _facturacion_tutorial_leer(p_usuario_id => %L)', :'cajero'), '42501',
  'Tu usuario no está habilitado para facturar: pedile al administrador que lo habilite en Usuarios',
  'todas las RPC con p_usuario_id lo exigen (tutorial)');
select throws_ok(format('select _facturacion_preparar(array[%s]::bigint[], null, null, %L)', :v_fact, :'cajero'),
  '42501', null, 'ni prepara facturas');

-- Las RPC (security definer) funcionan con solo el EXECUTE; lo demás, no.
select lives_ok('select * from public._facturacion_estado_base()', 'estado_base anda como facturacion_app');
select lives_ok($$select * from public._facturacion_ventas(p_estado => 'sin_facturar')$$,
  'listar ventas anda como facturacion_app');
select throws_ok('select id from public.ventas', '42501', null, 'la app no lee ventas directo');
select throws_ok('select * from public.facturacion_emisiones', '42501', null, 'ni las emisiones');
select throws_ok('select * from public.perfiles', '42501', null, 'ni los perfiles');
select throws_ok('select public.fecha_local(now())', '42501', null, 'ni ejecuta funciones fuera del contrato');
select throws_ok('select public._facturacion_enviando(1)', '42501', null, 'ni las auxiliares');

-- Logo sin SVG
select throws_ok(format($$select _facturacion_guardar_config('{"logo": "data:image/svg+xml;base64,PHN2Zz4="}', %L)$$, :'admin'),
  '22023', 'El logo tiene que ser una imagen PNG, JPG, GIF o WEBP', 'un logo SVG se rechaza');
select is(_facturacion_guardar_config('{"logo": "data:image/webp;base64,UklGRg=="}', :'admin') ->> 'logo',
  'data:image/webp;base64,UklGRg==', 'WEBP sí');

-- Configuración completa y una venta facturada y anulada (NC pendiente) del vendedor vende_nc.
select _facturacion_guardar_config(jsonb_build_object('cuit', '30712345671', 'razon_social', 'VTV Test SA',
  'domicilio', 'Ruta 3 km 10', 'inicio_actividades', '2020-01-01', 'punto_venta', 3), :'admin');
select (_facturacion_preparar(array[:v_nc]::bigint[], null, null, :'facturador') ->> 'id')::bigint as f_nc \gset
select _facturacion_tomar(:f_nc, :'facturador');
select _facturacion_registrar_numero(:f_nc, 1, :'hoy');
select is(_facturacion_autorizar(:f_nc, 1, :'hoy', '75123456789012', :'hoy'::date + 10) ->> 'estado',
  'autorizada', 'un cajero habilitado factura de punta a punta como facturacion_app');
reset role;
select pg_temp.como(:'admin');
select anular_venta(:v_nc, 'Se cobró dos veces');
reset role;
set local role facturacion_app;

-- Vendedores: con ventas facturables (sin CAE, sin anular, con turno, precio > 0) o facturadas.
select is(
  (select array_agg(nombre order by nombre) from _facturacion_vendedores()),
  array['Usuario facturador@test.local', 'Usuario nc@test.local'],
  'vendedores: el que tiene facturables y el de la facturada anulada; no el de solo anuladas sin factura, ni el de $ 0, ni el admin de la venta con fecha pasada');

-- facturacion_en_homologacion (lo lee la app principal)
reset role;
select pg_temp.como(:'cajero');
select is(facturacion_en_homologacion(), true, 'en homologación: las facturas son de prueba');
reset role;
set local role facturacion_app;
select _facturacion_cambiar_ambiente('produccion', 'Las facturas tendrán validez fiscal', :'admin');
reset role;
select is((select factura_cae from ventas where id = :v_nc), null,
  'al pasar a producción, la factura de homologación se limpia de la venta');
select pg_temp.como(:'cajero');
select is(facturacion_en_homologacion(), false, 'en producción: false');
reset role;
select pg_temp.como(:'admin');
select is(facturacion_en_homologacion(), false, 'también para el admin');
reset role;
select pg_temp.como_anonimo();
select throws_ok('select facturacion_en_homologacion()', '42501', null, 'anon no la llama');
reset role;
select pg_temp.como(:'inactivo');
select throws_ok('select facturacion_en_homologacion()', '42501', 'Usuario no autenticado o desactivado',
  'un usuario desactivado tampoco');
reset role;
select ok(has_function_privilege('authenticated', 'public.facturacion_en_homologacion()', 'execute')
      and not has_function_privilege('anon', 'public.facturacion_en_homologacion()', 'execute')
      and not has_function_privilege('facturacion_app', 'public.facturacion_en_homologacion()', 'execute'),
  'facturacion_en_homologacion: solo authenticated');
select is((select provolatile from pg_proc where oid = 'public.facturacion_en_homologacion()'::regprocedure),
  's', 'es stable (sin bloqueos: PostgREST la corre en solo lectura)');

-- Logo: la tabla tampoco admite SVG
select throws_ok($$update facturacion_configuracion set logo = 'data:image/svg+xml;base64,PHN2Zz4=' where id$$,
  '23514', null, 'el CHECK de la tabla rechaza un logo SVG');

-- Orden de bloqueo (configuración → ventas → emisiones): las ventas se bloquean antes que la emisión.
select ok(
  (select position('perform 1 from public.ventas' in prosrc) between 1 and position('_facturacion_enviando(p_id)' in prosrc)
   from pg_proc where oid = 'public._facturacion_autorizar(bigint, bigint, date, text, date, jsonb)'::regprocedure),
  '_facturacion_autorizar bloquea las ventas antes que la emisión');
select ok(
  (select position('for update of v' in prosrc) between 1
          and position('where e.estado in (''enviando'', ''a_confirmar'') order by e.id limit 1 for update' in prosrc)
   from pg_proc where oid = 'public._facturacion_cambiar_ambiente(text, text, uuid)'::regprocedure),
  '_facturacion_cambiar_ambiente bloquea las ventas antes que las emisiones');

-- Con las ventas ya bloqueadas por la propia transacción, el for update repetido no se traba.
select pg_temp.como(:'admin');
select (registrar_venta(:turno, :servicio, 'transferencia', 'FA555EE')).id as v_otra \gset
reset role;
set local role facturacion_app;
select _facturacion_cambiar_ambiente('homologacion', null, :'admin');
select (_facturacion_preparar(array[:v_otra]::bigint[], null, null, :'admin') ->> 'id')::bigint as f_otra \gset
select _facturacion_tomar(:f_otra, :'admin');
select _facturacion_registrar_numero(:f_otra, 2, :'hoy');
reset role;
select id from ventas where id = :v_otra for update;
set local role facturacion_app;
select is(_facturacion_autorizar(:f_otra, 2, :'hoy', '75123456789013', :'hoy'::date + 10) ->> 'estado',
  'autorizada', 'autorizar con las ventas ya bloqueadas en la misma transacción no se traba');
reset role;

-- authenticated no tiene UPDATE sobre perfiles: nadie se habilita solo.
select pg_temp.como(:'cajero');
select throws_ok(format('update perfiles set puede_facturar = true where id = %L', :'cajero'), '42501', null,
  'el cajero no se habilita a sí mismo');
reset role;

select * from finish();
rollback;
