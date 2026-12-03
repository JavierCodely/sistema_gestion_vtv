-- Migración 57: al cerrar un turno el admin carga obligatoriamente el efectivo que contó en la caja.
-- Vuelve a la caja de cambio lo contado y queda la diferencia (faltante o sobrante).
begin;
\ir _helpers.psql
select plan(27);

select * from pg_temp.escenario() \gset

select ok(has_function_privilege('authenticated', 'public.cerrar_turno(bigint, numeric, text)', 'execute')
  and not has_function_privilege('anon', 'public.cerrar_turno(bigint, numeric, text)', 'execute'),
  'cerrar_turno con conteo: authenticated sí, anon no');
select is((select array_agg(p.oid::regprocedure::text) from pg_proc p
           where p.pronamespace = 'public'::regnamespace and p.proname = 'cerrar_turno'),
  array['cerrar_turno(bigint,numeric,text)'], 'la firma sin conteo ya no existe');

-- Turno con efectivo inicial 100 y una venta de 20.000 en efectivo: se esperan 20.100.
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno \gset
select registrar_venta(:turno, :servicio, 'efectivo', 'CC111AA');
select throws_ok(format('select cerrar_turno(%s, 20100)', :turno), '42501', null,
  'el cajero no cierra (aunque cuente)');
reset role;

select pg_temp.como(:'admin');
select throws_ok(format('select cerrar_turno(%s, null)', :turno), '22023',
  'Contá el efectivo de la caja e ingresá cuánto hay', 'sin conteo no se cierra');
select throws_ok(format('select cerrar_turno(%s, -1)', :turno), '22023', 'El efectivo contado no puede ser negativo',
  'un conteo negativo se rechaza');
select throws_ok(format('select cerrar_turno(%s, 10.005)', :turno), '22023', null,
  'más de dos decimales se rechaza');
select throws_ok(format('select cerrar_turno(%s, %L::numeric)', :turno, 'NaN'), '22023', null,
  'NaN se rechaza');
reset role;
select is((select cerrado_en from turnos where id = :turno), null, 'tras los rechazos el turno sigue abierto');

-- Faltante: contó 19.600 de 20.100.
select saldo as saldo_antes from caja_efectivo \gset
select pg_temp.como(:'admin');
select lives_ok(format('select cerrar_turno(%s, 19600, %L)', :turno, 'Faltan 500'),
  'el admin cierra con el conteo');
select is(efectivo_esperado, 20100.00::numeric, 'v_turnos: lo esperado') from v_turnos where id = :turno;
select is(efectivo_contado, 19600.00::numeric, 'v_turnos: lo contado') from v_turnos where id = :turno;
select is(diferencia_cierre, -500.00::numeric, 'v_turnos: faltante de 500 (negativo)')
  from v_turnos where id = :turno;
select is(efectivo_en_caja, 19600.00::numeric, 'el efectivo devuelto es lo contado')
  from v_turnos where id = :turno;
reset role;
select is((select efectivo_cierre from turnos where id = :turno), 19600.00::numeric,
  'efectivo_cierre = lo contado');
select is((select saldo from caja_efectivo), :saldo_antes + 19600.00,
  'a la caja de cambio vuelve lo contado, no lo esperado');
select is((select nota from movimientos_efectivo where turno_id = :turno and tipo = 'cierre_turno'),
  format('Cierre del turno #%s (faltante de $ 500,00)', :turno),
  'el libro de la caja de cambio anota el faltante');
select is((select monto from movimientos_efectivo where turno_id = :turno and tipo = 'cierre_turno'),
  19600.00::numeric, 'el movimiento es por lo contado');

-- Sobrante: contó 150 de 100.
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno2 \gset
reset role;
select pg_temp.como(:'admin');
select cerrar_turno(:turno2, 150.5);
reset role;
select is((select diferencia_cierre from turnos where id = :turno2), 50.50::numeric, 'sobrante positivo');
select is((select nota from movimientos_efectivo where turno_id = :turno2 and tipo = 'cierre_turno'),
  format('Cierre del turno #%s (sobrante de $ 50,50)', :turno2), 'el libro anota el sobrante');

-- Cuadra: la nota no dice nada más.
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno3 \gset
reset role;
select pg_temp.como(:'admin');
select cerrar_turno(:turno3, 100);
reset role;
select is((select diferencia_cierre from turnos where id = :turno3), 0.00::numeric, 'cuadra: diferencia 0');
select is((select nota from movimientos_efectivo where turno_id = :turno3 and tipo = 'cierre_turno'),
  format('Cierre del turno #%s', :turno3), 'sin diferencia, la nota de siempre');

-- Cajón vacío: contó 0, no vuelve nada a la caja de cambio.
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno4 \gset
reset role;
select saldo as saldo_antes4 from caja_efectivo \gset
select pg_temp.como(:'admin');
select lives_ok(format('select cerrar_turno(%s, 0)', :turno4), 'se puede cerrar con el cajón vacío');
reset role;
select is((select diferencia_cierre from turnos where id = :turno4), -100.00::numeric, 'faltante de todo');
select is((select count(*)::int from movimientos_efectivo where turno_id = :turno4 and tipo = 'cierre_turno'),
  0, 'con 0 contado no hay movimiento de cierre');
select is((select saldo from caja_efectivo), :saldo_antes4, 'y la caja de cambio no cambia');

-- Integridad: un conteo solo existe en un turno cerrado y coincide con lo devuelto.
select throws_ok(format('update turnos set efectivo_contado = 1 where id = %s', :turno4), '23514', null,
  'el conteo tiene que coincidir con lo devuelto (CHECK)');

-- El cajero sigue sin leer nada del cierre.
select pg_temp.como(:'cajero');
select is((select count(*)::int from v_turnos) + (select count(*)::int from turnos), 0,
  'el cajero no lee los turnos ni su conteo');
reset role;

select * from finish();
rollback;
