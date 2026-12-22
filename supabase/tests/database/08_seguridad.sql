begin;
\ir _helpers.psql
select plan(26);

select * from pg_temp.escenario() \gset
select pg_temp.crear_usuario('cajero2@test.local') as cajero2 \gset
insert into certificados (todos_servicios, nombre, hojas_por_unidad) values (true, 'Hoja VTV', 25);

-- Todas las tablas de public tienen RLS
select is(
  (select array_agg(c.relname::text order by c.relname) from pg_class c
   join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relkind = 'r' and not c.relrowsecurity),
  null, 'todas las tablas de public tienen RLS habilitada');

-- Todas las vistas son security_invoker
select is(
  (select array_agg(c.relname::text) from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relkind = 'v'
     and not coalesce('security_invoker=true' = any (c.reloptions), false)),
  null, 'todas las vistas respetan la RLS de quien consulta');

-- Funciones internas no expuestas
select ok(not has_function_privilege('authenticated',
  'public._mover_efectivo(public.tipo_mov_efectivo, numeric, text, bigint, bigint, bigint)', 'execute'),
  '_mover_efectivo no se puede llamar desde el cliente');
select ok(not has_function_privilege('authenticated',
  'public._insertar_gasto(bigint, numeric, public.fuente_fondos, text, bigint)', 'execute'),
  '_insertar_gasto no se puede llamar desde el cliente');
select ok(not has_function_privilege('anon', 'public.registrar_venta(bigint, bigint, public.medio_pago, text, jsonb, bigint, numeric, boolean, boolean, bigint, public.cliente_transferencia, bigint, boolean)', 'execute'),
  'anon no puede vender');

-- Pagos de ventas y disponibilidad de descuentos: solo por RPC (migraciones 30 y 31)
select ok(not exists (
    select 1 from unnest(array['public.venta_pagos', 'public.descuento_servicios']) t
    where has_table_privilege('authenticated', t, 'insert')
       or has_table_privilege('authenticated', t, 'update')
       or has_table_privilege('authenticated', t, 'delete')),
  'venta_pagos y descuento_servicios no se escriben directo');

-- service_role: no lee ninguna tabla ni vista entera (migración 28; la facturación usa RPC, migración 60)
select is(
  (select array_agg(c.relname::text order by c.relname) from pg_class c
   where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'v')
     and has_table_privilege('service_role', c.oid, 'select')),
  null,
  'service_role no lee tablas ni vistas enteras');
-- ventas: ninguna columna (la migración 59 quitó las que usaba v_comprobantes)
select is(
  (select array_agg(a.attname::text order by a.attname) from pg_attribute a
   where a.attrelid = 'public.ventas'::regclass and a.attnum > 0 and not a.attisdropped
     and has_column_privilege('service_role', a.attrelid, a.attnum, 'select')),
  null,
  'service_role no lee columnas de ventas');
set local role service_role;
select throws_ok('select costo_certificado from public.ventas', '42501', null,
  'service_role no lee el costo de certificado de las ventas');
select throws_ok('select _facturacion_estado_base()', '42501', null,
  'service_role ya no usa las RPC _facturacion_* (la app Facturacion/ tiene su rol, migración 62)');
reset role;
select ok(
  not exists (select 1 from pg_class c
              where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'v')
                and (has_table_privilege('service_role', c.oid, 'insert')
                  or has_table_privilege('service_role', c.oid, 'update')
                  or has_table_privilege('service_role', c.oid, 'delete'))),
  'service_role no escribe tablas enteras (las escrituras de arca son por RPC)');
select ok(
  has_column_privilege('service_role', 'public.perfiles', 'apellido', 'select')
  and has_column_privilege('service_role', 'public.perfiles', 'nombre_completo', 'select')
  and has_column_privilege('service_role', 'public.perfiles', 'rol', 'update')
  and has_column_privilege('service_role', 'public.perfiles', 'activo', 'update'),
  'admin-usuarios lee el perfil y cambia nombre, apellido, rol y activación');
select ok(not has_column_privilege('service_role', 'public.perfiles', 'email', 'update'),
  'admin-usuarios no cambia el email del perfil (lo maneja auth)');
select ok(has_column_privilege('service_role', 'public.perfiles', 'puede_facturar', 'update'),
  'admin-usuarios habilita a quién factura (migración 62)');

-- facturacion_app (migración 62): ningún privilegio sobre tablas, vistas ni secuencias de ningún
-- esquema (solo las RPC _facturacion_*, ver 12_privilegios_funciones.sql), sin BYPASSRLS ni herencia.
select is(
  (select coalesce(string_agg(n.nspname || '.' || c.relname, ', ' order by 1), '')
   from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where c.relkind in ('r', 'p', 'v', 'm', 'f', 'S')
     and n.nspname not in ('pg_catalog', 'information_schema') and n.nspname !~ '^pg_(temp|toast)'
     and not exists (select 1 from pg_depend d where d.objid = c.oid and d.deptype = 'e')
     and has_table_privilege('facturacion_app', c.oid,
           'select, insert, update, delete, truncate, references, trigger, maintain')),
  '', 'facturacion_app no tiene privilegios sobre ninguna tabla, vista ni secuencia');
-- service_role: sin TRUNCATE, REFERENCES, TRIGGER ni MAINTAIN sobre ninguna tabla o vista de public
-- (migración 69; la 68 lo hacía solo con empresas y facturas_a) ni privilegios sobre las secuencias.
select is(
  (select coalesce(string_agg(c.relname, ', ' order by c.relname), '') from pg_class c
   where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p', 'v', 'm')
     and has_table_privilege('service_role', c.oid, 'truncate, references, trigger, maintain')),
  '', 'service_role no tiene TRUNCATE, REFERENCES, TRIGGER ni MAINTAIN sobre ninguna tabla o vista');
select is(
  (select coalesce(string_agg(c.relname, ', ' order by c.relname), '') from pg_class c
   where c.relnamespace = 'public'::regnamespace
     and case when c.relkind = 'S' then has_sequence_privilege('service_role', c.oid, 'usage, select, update') end),
  '', 'service_role no usa ninguna secuencia (no inserta en ninguna tabla)');
-- Y las tablas y secuencias que cree postgres más adelante tampoco se los dan (privilegios por defecto).
select is(
  (select coalesce(string_agg(d.defaclobjtype::text || ':' || a.privilege_type, ', ' order by 1), '')
   from pg_default_acl d, aclexplode(d.defaclacl) a
   where d.defaclrole = 'postgres'::regrole and d.defaclnamespace = 'public'::regnamespace
     and d.defaclobjtype in ('r', 'S') and a.grantee = 'service_role'::regrole),
  '', 'los privilegios por defecto de public no le dan nada a service_role sobre tablas ni secuencias');
select ok(
  (select not (rolsuper or rolbypassrls or rolinherit) from pg_roles where rolname = 'facturacion_app')
  and not exists (select 1 from pg_auth_members m
                  where m.member = (select oid from pg_roles where rolname = 'facturacion_app')),
  'facturacion_app sin BYPASSRLS ni herencia y sin pertenecer a ningún rol');

-- Anónimo
select pg_temp.como_anonimo();
select throws_ok('select * from servicios', '42501', null, 'anon no lee servicios');
select throws_ok('select * from v_movimientos_caja', '42501', null, 'anon no lee movimientos');
reset role;

-- Aislamiento: de un turno cerrado el cajero no ve nada (migración 33)
reset role;
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja) as turno1 \gset
select registrar_venta(:turno1, :servicio, 'qr', p_patente => $p$AB123CD$p$);
reset role;
select pg_temp.como(:'admin');
select cerrar_turno(:turno1, efectivo_en_caja_de_turno(:turno1), (select ventas_qr from v_turnos where id = :turno1));
reset role;
select pg_temp.abrir_turno_para(:'admin', :'cajero2', :caja2) as turno2 \gset
select is((select count(*)::int from ventas where turno_id = :turno1), 0, 'un cajero no ve ventas de turnos cerrados');
select is((select count(*)::int from v_movimientos_caja where turno_id = :turno1), 0, 'ni en la vista de movimientos');
select is((select count(*)::int from movimientos_certificado), 0, 'un cajero no ve el kardex');
select throws_ok($$insert into ventas (turno_id, caja_id, usuario_id, servicio_id, servicio_nombre, categoria_id, precio, medio_pago)
                   values (1, 1, auth.uid(), 1, 'x', 1, 1, 'transferencia')$$,
  '42501', null, 'no se insertan ventas directo en la tabla');
reset role;

-- Usuario desactivado no opera
update perfiles set activo = false where id = :'cajero2';
select pg_temp.como(:'cajero2');
select throws_ok(format($$select registrar_venta(%s, %s, 'qr', p_patente => $p$AB123CD$p$)$$, :turno2, :servicio),
  '42501', 'Usuario no autenticado o desactivado', 'un usuario desactivado no puede vender');
reset role;

select * from finish();
rollback;
