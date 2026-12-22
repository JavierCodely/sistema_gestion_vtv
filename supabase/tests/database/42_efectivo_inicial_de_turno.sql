-- Migración 56: el cajero ve el efectivo con el que se inició la caja donde trabaja.
begin;
\ir _helpers.psql
select plan(11);

select * from pg_temp.escenario() \gset

select ok(has_function_privilege('authenticated', 'public.efectivo_inicial_de_turno(bigint)', 'execute')
  and not has_function_privilege('anon', 'public.efectivo_inicial_de_turno(bigint)', 'execute'),
  'authenticated ve el efectivo inicial; anon no');

select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno \gset
select is(efectivo_inicial_de_turno(:turno), 100.00::numeric, 'el cajero ve el efectivo inicial de la caja');
select registrar_venta(:turno, :servicio, 'efectivo', 'EI111AA');
select is(efectivo_inicial_de_turno(:turno), 100.00::numeric, 'vender en efectivo no cambia el efectivo inicial');
select is(efectivo_en_caja_de_turno(:turno), 20100.00::numeric, 'y el efectivo en caja sí suma la venta');
select is((select count(*)::int from turnos) + (select count(*)::int from v_turnos), 0,
  'el cajero sigue sin leer los turnos');
select throws_ok('select efectivo_inicial_de_turno(999999)', '22023', 'El turno elegido no existe',
  'un turno inexistente se rechaza');
select throws_ok('select efectivo_inicial_de_turno(null)', '22023',
  'Elegí la caja en la que estás trabajando', 'sin turno se rechaza');
reset role;

select pg_temp.como(:'admin');
select is(efectivo_inicial_de_turno(:turno), 100.00::numeric, 'el admin también, atendiendo la caja');
select cerrar_turno(:turno, efectivo_en_caja_de_turno(:turno), (select ventas_qr from v_turnos where id = :turno));
reset role;

select pg_temp.como(:'cajero');
select throws_ok(format('select efectivo_inicial_de_turno(%s)', :turno), 'P0001',
  'El turno de la caja "Caja Test" ya se cerró: elegí una caja abierta',
  'el de un turno cerrado no se ve');
reset role;

update perfiles set activo = false where id = :'cajero';
select pg_temp.como(:'cajero');
select throws_ok(format('select efectivo_inicial_de_turno(%s)', :turno), '42501', null,
  'un usuario desactivado no lo ve');
reset role;

select pg_temp.como_anonimo();
select throws_ok(format('select efectivo_inicial_de_turno(%s)', :turno), '42501', null, 'anon no lo ve');
reset role;

select * from finish();
rollback;
