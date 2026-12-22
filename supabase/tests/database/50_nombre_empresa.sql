-- Migración 66: nombre_empresa() y v_movimientos_caja.empresa_razon_social. El cajero ve la razón social
-- de la empresa de una venta de un turno abierto (no lee `empresas`); de un turno cerrado, no.
begin;
\ir _helpers.psql
select plan(15);

select * from pg_temp.escenario() \gset
select pg_temp.crear_usuario('cajero2@test.local') as cajero2 \gset

select pg_temp.como(:'admin');
insert into cajas (nombre) values ('Caja Dos') returning id as caja2 \gset
insert into empresas (razon_social, cuit) values ('Transportes del Sur SA', '30712345671') returning id as emp_abierta \gset
insert into empresas (razon_social, cuit) values ('Logística Norte', '30500000003') returning id as emp_cerrada \gset
insert into empresas (razon_social, cuit) values ('Sin Ventas SRL', '30699999993') returning id as emp_sin \gset
reset role;

select ok(has_function_privilege('authenticated', 'public.nombre_empresa(bigint)', 'execute')
  and not has_function_privilege('anon', 'public.nombre_empresa(bigint)', 'execute'),
  'nombre_empresa: authenticated sí, anon no');

-- Turno que se cierra con una venta de Logística Norte; turno abierto con una de Transportes del Sur.
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja2, 100) as turno_cerrado \gset
select (registrar_venta(:turno_cerrado, :servicio, 'transferencia', 'NO111AA', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp_cerrada, p_transferencia_pagada => false)).id as v_cerrada \gset
reset role;
select pg_temp.como(:'admin');
select cerrar_turno(:turno_cerrado, efectivo_en_caja_de_turno(:turno_cerrado), (select ventas_qr from v_turnos where id = :turno_cerrado));
reset role;
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'SU111AA', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp_abierta, p_transferencia_pagada => true)).id as v_abierta \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'CF111AA', p_cliente_transferencia => 'consumidor_final')).id as v_cf \gset
reset role;

-- Cajero
select pg_temp.como(:'cajero');
select is(nombre_empresa(:emp_abierta), 'Transportes del Sur SA', 'el cajero ve la empresa de una venta de un turno abierto');
select is(nombre_empresa(:emp_cerrada), null, 'el cajero no ve la empresa de una venta de un turno cerrado');
select is(nombre_empresa(:emp_sin), null, 'ni la de una empresa sin ventas en turnos abiertos');
select is(nombre_empresa(999999), null, 'una empresa inexistente: NULL');
select is(nombre_empresa(null), null, 'NULL: NULL');
select is((select empresa_razon_social from v_movimientos_caja where tipo = 'venta' and id = :v_abierta), 'Transportes del Sur SA',
  'v_movimientos_caja trae la razón social para el cajero');
select is((select empresa_razon_social from v_movimientos_caja where tipo = 'venta' and id = :v_cf), null,
  'consumidor final: sin empresa');
reset role;

-- Otro cajero (no vendió): igual la ve, porque la venta es de un turno abierto (como nombre_usuario).
select pg_temp.como(:'cajero2');
select is(nombre_empresa(:emp_abierta), 'Transportes del Sur SA', 'cualquier usuario activo ve la de un turno abierto');
reset role;

-- Admin: todas
select pg_temp.como(:'admin');
select is(nombre_empresa(:emp_cerrada), 'Logística Norte', 'el admin ve la empresa de un turno cerrado');
select is(nombre_empresa(:emp_sin), 'Sin Ventas SRL', 'y la de cualquier empresa');
select is((select empresa_razon_social from v_movimientos_caja where tipo = 'venta' and id = :v_cerrada), 'Logística Norte',
  'v_movimientos_caja para el admin, también de turnos cerrados');
select is((select count(*)::int from v_movimientos_caja where tipo = 'gasto' and empresa_razon_social is not null), 0,
  'los gastos no llevan empresa');
reset role;

-- Desactivado y anon
update perfiles set activo = false where id = :'cajero2';
select pg_temp.como(:'cajero2');
select throws_ok(format('select nombre_empresa(%s)', :emp_abierta), '42501', null, 'un usuario desactivado no la ve');
reset role;
select pg_temp.como_anonimo();
select throws_ok(format('select nombre_empresa(%s)', :emp_abierta), '42501', null, 'anon no la ve');
reset role;

select * from finish();
rollback;
