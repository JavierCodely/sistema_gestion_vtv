-- Migraciones 57 y 58: al cerrar un turno el admin carga obligatoriamente el efectivo que contó en la
-- caja. En la caja de cambio queda lo contado: entra lo esperado y la diferencia va aparte (faltante o
-- sobrante de caja).
begin;
\ir _helpers.psql
select plan(30);

select * from pg_temp.escenario() \gset

select ok(has_function_privilege('authenticated', 'public.cerrar_turno(bigint, numeric, numeric, text)', 'execute')
  and not has_function_privilege('anon', 'public.cerrar_turno(bigint, numeric, numeric, text)', 'execute'),
  'cerrar_turno con conteo: authenticated sí, anon no');
select is((select array_agg(p.oid::regprocedure::text) from pg_proc p
           where p.pronamespace = 'public'::regnamespace and p.proname = 'cerrar_turno'),
  array['cerrar_turno(bigint,numeric,numeric,text)'], 'la firma sin conteo ya no existe');

-- Turno con efectivo inicial 100 y una venta de 20.000 en efectivo: se esperan 20.100.
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno \gset
select registrar_venta(:turno, :servicio, 'efectivo', 'CC111AA');
select throws_ok(format('select cerrar_turno(%s, 20100, 0)', :turno), '42501', null,
  'el cajero no cierra (aunque cuente)');
reset role;

select pg_temp.como(:'admin');
select throws_ok(format('select cerrar_turno(%s, null, 0)', :turno), '22023',
  'Contá el efectivo de la caja e ingresá cuánto hay', 'sin conteo no se cierra');
select throws_ok(format('select cerrar_turno(%s, -1, 0)', :turno), '22023', 'El efectivo contado no puede ser negativo',
  'un conteo negativo se rechaza');
select throws_ok(format('select cerrar_turno(%s, 10.005, 0)', :turno), '22023', null,
  'más de dos decimales se rechaza');
select throws_ok(format('select cerrar_turno(%s, %L::numeric, 0)', :turno, 'NaN'), '22023', null,
  'NaN se rechaza');
reset role;
select is((select cerrado_en from turnos where id = :turno), null, 'tras los rechazos el turno sigue abierto');

-- Faltante: contó 19.600 de 20.100.
select saldo_efectivo as saldo_antes from socios where id = :socio \gset
select pg_temp.como(:'admin');
select lives_ok(format('select cerrar_turno(%s, 19600, 0, %L)', :turno, 'Faltan 500'),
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
select is((select saldo_efectivo from socios where id = :socio), :saldo_antes + 19600.00,
  'al efectivo del socio del turno va lo contado, no lo esperado');
-- Migración 58: el cierre entra por lo esperado y el faltante sale como movimiento propio.
select is((select array_agg(row(tipo, monto, nota)::text order by id) from movimientos_efectivo
           where turno_id = :turno and tipo in ('cierre_turno', 'faltante_cierre', 'sobrante_cierre')),
  array[row('cierre_turno', 20100.00, format('Cierre del turno #%s', :turno))::text,
        row('faltante_cierre', -500.00,
            format('Turno #%s: se esperaban $ 20.100,00 y se contaron $ 19.600,00', :turno))::text],
  'el libro: cierre por lo esperado y después el faltante, con lo esperado y lo contado');
select pg_temp.como(:'admin');
select is((select array_agg(row(origen, sentido, descripcion, monto)::text order by clave)
           from v_movimientos_fondos where cuenta = 'efectivo' and turno_id = :turno
             and origen in ('cierre_turno', 'faltante_cierre')),
  array[row('cierre_turno', 'ingreso', 'Cierre de turno', 20100.00)::text,
        row('faltante_cierre', 'egreso', 'Faltante de caja', -500.00)::text],
  'Fondos muestra el faltante de caja como egreso aparte');
select is((select ingresos - egresos from resumen_fondos(fecha_local(now()), fecha_local(now()))
           where cuenta = 'efectivo' and socio_id = :socio)
          - (select coalesce(sum(monto), 0) from v_movimientos_fondos
             where cuenta = 'efectivo' and socio_id = :socio and fecha_local = fecha_local(now())),
  0.00::numeric, 'resumen_fondos suma el faltante (neto = suma del libro)');
reset role;

-- Sobrante: contó 150,50 de 100.
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno2 \gset
reset role;
select saldo_efectivo as saldo_antes2 from socios where id = :socio \gset
select pg_temp.como(:'admin');
select cerrar_turno(:turno2, 150.5, (select ventas_qr from v_turnos where id = :turno2));
reset role;
select is((select diferencia_cierre from turnos where id = :turno2), 50.50::numeric, 'sobrante positivo');
select is((select array_agg(row(tipo, monto)::text order by id) from movimientos_efectivo
           where turno_id = :turno2 and tipo in ('cierre_turno', 'faltante_cierre', 'sobrante_cierre')),
  array[row('cierre_turno', 100.00)::text, row('sobrante_cierre', 50.50)::text],
  'el sobrante entra como movimiento propio');
select is((select saldo_efectivo from socios where id = :socio), :saldo_antes2 + 150.50, 'y el efectivo del socio suma lo contado');
select pg_temp.como(:'admin');
select is((select row(sentido, descripcion)::text from v_movimientos_fondos
           where cuenta = 'efectivo' and turno_id = :turno2 and origen = 'sobrante_cierre'),
  row('ingreso', 'Sobrante de caja')::text, 'Fondos muestra el sobrante como ingreso');
reset role;

-- Cuadra: solo el cierre, con la nota de siempre.
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno3 \gset
reset role;
select pg_temp.como(:'admin');
select cerrar_turno(:turno3, 100, (select ventas_qr from v_turnos where id = :turno3));
reset role;
select is((select diferencia_cierre from turnos where id = :turno3), 0.00::numeric, 'cuadra: diferencia 0');
select is((select array_agg(row(tipo, nota)::text) from movimientos_efectivo
           where turno_id = :turno3 and tipo in ('cierre_turno', 'faltante_cierre', 'sobrante_cierre')),
  array[row('cierre_turno', format('Cierre del turno #%s', :turno3))::text],
  'sin diferencia, solo el cierre');

-- Cajón vacío: contó 0. Entra lo esperado y sale todo como faltante (el efectivo del socio no cambia).
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno4 \gset
reset role;
select saldo_efectivo as saldo_antes4 from socios where id = :socio \gset
select pg_temp.como(:'admin');
select lives_ok(format('select cerrar_turno(%s, 0, 0)', :turno4), 'se puede cerrar con el cajón vacío');
reset role;
select is((select diferencia_cierre from turnos where id = :turno4), -100.00::numeric, 'faltante de todo');
select is((select array_agg(row(tipo, monto)::text order by id) from movimientos_efectivo
           where turno_id = :turno4 and tipo in ('cierre_turno', 'faltante_cierre', 'sobrante_cierre')),
  array[row('cierre_turno', 100.00)::text, row('faltante_cierre', -100.00)::text],
  'con 0 contado: cierre por lo esperado y faltante por todo');
select is((select saldo_efectivo from socios where id = :socio), :saldo_antes4, 'y el efectivo del socio no cambia');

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
