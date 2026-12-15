-- Migración 47: el cajero ve el efectivo del cajón y anula sus ventas de un turno abierto.
begin;
\ir _helpers.psql
select plan(21);

select * from pg_temp.escenario() \gset
select pg_temp.crear_usuario('cajero2@test.local', 'cajero') as cajero2 \gset

select ok(has_function_privilege('authenticated', 'public.efectivo_en_caja_de_turno(bigint)', 'execute')
  and not has_function_privilege('anon', 'public.efectivo_en_caja_de_turno(bigint)', 'execute'),
  'authenticated ve el efectivo de la caja; anon no');

-- Efectivo del cajón ------------------------------------------------------------------------------------
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno \gset
select (registrar_venta(:turno, :servicio, 'efectivo', 'TE111AA')).id as v_efectivo \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'TE222BB')).id as v_transf \gset
select is(efectivo_en_caja_de_turno(:turno), 20100.00::numeric,
  'el cajero ve el efectivo de la caja: inicial + ventas en efectivo (no la transferencia)');
select throws_ok('select efectivo_en_caja_de_turno(999999)', '22023', 'El turno elegido no existe',
  'un turno inexistente se rechaza');
select throws_ok('select efectivo_en_caja_de_turno(null)', '22023',
  'Elegí la caja en la que estás trabajando', 'sin turno se rechaza');
select is(nombre_usuario(:'admin'), null, 'el cajero no ve el nombre del admin si no hizo nada en la caja');
reset role;

-- Ventas de otros: solo el admin ---------------------------------------------------------------------------
select pg_temp.como(:'cajero2');
select (registrar_venta(:turno, :servicio, 'transferencia', 'TE333CC')).id as v_otro \gset
reset role;
select pg_temp.como(:'cajero');
select throws_ok(format('select anular_venta(%s, %L)', :v_otro, 'error'), '42501',
  'Solo podés anular las ventas que registraste vos: pedile al administrador que la anule',
  'el cajero no anula la venta de un compañero');
reset role;
select pg_temp.como(:'admin');
select anular_venta(:v_otro, 'Cobro duplicado');
reset role;
select pg_temp.como(:'cajero');
select is(nombre_usuario(:'admin'), 'Usuario admin@test.local',
  'el cajero ve el nombre de quien anuló una venta de un turno abierto');

-- Sus ventas: queda registrado quién, cuándo y por qué ------------------------------------------------------
select throws_ok(format('select anular_venta(%s, %L)', :v_efectivo, ''), '22023',
  'El motivo es obligatorio', 'anular exige motivo');
select is((anular_venta(:v_efectivo, 'Se cargó mal')).anulada, true, 'el cajero anula su venta');
reset role;
select is((select row(anulada, anulada_por, anulada_motivo, anulada_en is not null)::text
           from ventas where id = :v_efectivo),
  row(true, :'cajero'::uuid, 'Se cargó mal', true)::text, 'queda registrado quién anuló, cuándo y por qué');
select pg_temp.como(:'cajero');
select is(efectivo_en_caja_de_turno(:turno), 100.00::numeric, 'el efectivo de la venta anulada sale del cajón');
select throws_ok(format('select anular_venta(%s, %L)', :v_efectivo, 'otra vez'), 'P0001',
  'La venta ya estaba anulada', 'no se anula dos veces');
reset role;

-- La venta del admin en la caja: el cajero no la anula --------------------------------------------------
select pg_temp.como(:'admin');
select (registrar_venta(:turno, :servicio, 'transferencia', 'TE444DD')).id as v_admin \gset
reset role;
select pg_temp.como(:'cajero');
select throws_ok(format('select anular_venta(%s, %L)', :v_admin, 'error'), '42501',
  'Solo podés anular las ventas que registraste vos: pedile al administrador que la anule',
  'tampoco la del admin');
reset role;

-- Facturada: la nota de crédito queda pendiente para el admin -------------------------------------------
select pg_temp.como(:'cajero');
select (registrar_venta(:turno, :servicio, 'transferencia', 'TE555EE')).id as v_facturada \gset
reset role;
update facturacion_configuracion set cuit = '30712345671', razon_social = 'VTV Test SA',
  domicilio = 'Ruta 3 km 10', inicio_actividades = '2020-01-01', punto_venta = 3 where id;
-- Como la app Facturacion/ (rol facturacion_app, migración 62), solo dentro de la transacción del test.
grant facturacion_app to postgres with inherit false, set true;
grant usage on schema extensions to facturacion_app;
select fecha_local(now()) as hoy \gset
set local role facturacion_app;
select (_facturacion_preparar(array[:v_facturada]::bigint[], null, 'B', :'admin') ->> 'id')::bigint as factura \gset
select _facturacion_tomar(:factura, :'admin');
select _facturacion_registrar_numero(:factura, 1, :'hoy');
select _facturacion_autorizar(:factura, 1, :'hoy', '75123456789012', :'hoy'::date + 10);
reset role;
select pg_temp.como(:'cajero');
select lives_ok(format('select anular_venta(%s, %L)', :v_facturada, 'Error de servicio'),
  'el cajero anula su venta facturada');
reset role;
select is((select row(anulada, factura_emision_id, nc_cae)::text from ventas where id = :v_facturada),
  row(true, :factura::bigint, null::text)::text,
  'la nota de crédito queda pendiente (anulada, facturada y sin NC)');
select pg_temp.como(:'cajero');
select throws_ok(format('select _facturacion_preparar_nc(%s, %L)', :v_facturada, :'cajero'),
  '42501', null, 'y la emite la app de facturación, no el cajero');
reset role;

-- Turno cerrado: ni efectivo ni anular ----------------------------------------------------------------------
select pg_temp.como(:'admin');
select cerrar_turno(:turno, efectivo_en_caja_de_turno(:turno));
reset role;
select pg_temp.como(:'cajero');
select throws_ok(format('select efectivo_en_caja_de_turno(%s)', :turno), 'P0001',
  'El turno de la caja "Caja Test" ya se cerró: elegí una caja abierta',
  'el efectivo de un turno cerrado no se ve');
select throws_ok(format('select anular_venta(%s, %L)', :v_transf, 'error'), '42501',
  'Solo el administrador anula ventas de un turno cerrado', 'el cajero no anula ventas de un turno cerrado');
reset role;
select pg_temp.como(:'admin');
select lives_ok(format('select anular_venta(%s, %L)', :v_transf, 'Cobro duplicado'),
  'el admin sí');
select (registrar_venta_pasada('2026-11-01', '10:00', :caja, :servicio, 'transferencia', 20000)).id as v_pasada \gset
reset role;
select pg_temp.como(:'cajero');
select throws_ok(format('select anular_venta(%s, %L)', :v_pasada, 'error'), '42501',
  'Solo el administrador anula ventas de un turno cerrado', 'ni una venta con fecha pasada');
reset role;

select pg_temp.como_anonimo();
select throws_ok(format('select efectivo_en_caja_de_turno(%s)', :turno), '42501', null,
  'anon no ve el efectivo');
reset role;

select * from finish();
rollback;
