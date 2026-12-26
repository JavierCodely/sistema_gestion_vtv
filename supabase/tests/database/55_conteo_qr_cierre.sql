-- Migración 71: conteo obligatorio del QR/Móvil al cerrar el turno. Fondos › Transferencia: el cierre
-- de QR por lo esperado y, aparte, el faltante o sobrante de QR.
begin;
\ir _helpers.psql
select plan(30);

select * from pg_temp.escenario() \gset

-- Firma y columnas ---------------------------------------------------------------------------------------
select is((select array_agg(p.oid::regprocedure::text) from pg_proc p
           where p.pronamespace = 'public'::regnamespace and p.proname = 'cerrar_turno'),
  array['cerrar_turno(bigint,numeric,numeric,text)'], 'una sola firma de cerrar_turno, con el QR contado');
select has_column('public', 'turnos', 'qr_contado', 'turnos.qr_contado');
select has_column('public', 'turnos', 'diferencia_qr', 'turnos.diferencia_qr');
select has_column('public', 'v_turnos', 'qr_contado', 'v_turnos.qr_contado');
select has_column('public', 'v_turnos', 'diferencia_qr', 'v_turnos.diferencia_qr');

-- Turno 1: dos ventas de 20.000 por QR (40.000 esperado) y una en efectivo ---------------------------------
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno \gset
select registrar_venta(:turno, :servicio, 'qr', 'QR111AA');
select registrar_venta(:turno, :servicio, 'qr', 'QR222BB');
select registrar_venta(:turno, :servicio, 'efectivo', 'EF333CC');
reset role;

select pg_temp.como(:'admin');
select is((select ventas_qr from v_turnos where id = :turno), 40000.00::numeric(14,2),
  'v_turnos: el QR que espera el sistema');
select throws_ok(format('select cerrar_turno(%s, 20100, null)', :turno), '22023',
  'Anotá cuánto entró por QR/Móvil (0 si no hubo cobros por QR)', 'sin QR contado no se cierra');
select throws_ok(format('select cerrar_turno(%s, 20100, -1)', :turno), '22023',
  'El QR/Móvil contado no puede ser negativo', 'QR contado negativo');
select throws_ok(format('select cerrar_turno(%s, 20100, 10.005)', :turno), '22023', null,
  'QR contado con más de dos decimales');
select throws_ok(format('select cerrar_turno(%s, 20100, %L::numeric)', :turno, 'NaN'), '22023', null,
  'QR contado NaN');
reset role;
select is((select cerrado_en from turnos where id = :turno), null, 'tras los rechazos el turno sigue abierto');

-- Faltante de QR: se anotaron 39.000 de 40.000.
select pg_temp.como(:'admin');
select lives_ok(format('select cerrar_turno(%s, 20100, 39000)', :turno), 'cierra con el QR contado');
select is(total_qr, 40000.00::numeric, 'v_turnos: total_qr = lo esperado') from v_turnos where id = :turno;
select is(qr_contado, 39000.00::numeric, 'v_turnos: lo anotado') from v_turnos where id = :turno;
select is(diferencia_qr, -1000.00::numeric, 'v_turnos: faltante de 1.000 (negativo)')
  from v_turnos where id = :turno;
select is(diferencia_cierre, 0.00::numeric, 'el efectivo cuadra: el QR no lo toca')
  from v_turnos where id = :turno;

select is((select array_agg(row(origen, sentido, descripcion, monto)::text order by clave)
           from v_movimientos_fondos where cuenta = 'transferencia' and turno_id = :turno),
  array[row('cierre_turno', 'ingreso', format('Cierre de caja Caja Test (turno #%s) · QR/Móvil', :turno), 40000.00)::text,
        row('faltante_cierre', 'egreso', format('Faltante de QR/Móvil · caja Caja Test (turno #%s)', :turno), -1000.00)::text],
  'Fondos: el cierre de QR por lo esperado y el faltante aparte');
select is((select sum(monto) from v_movimientos_fondos where cuenta = 'transferencia' and turno_id = :turno),
  39000.00::numeric, 'juntos suman lo anotado');
select is((select saldo from resumen_fondos() where cuenta = 'transferencia' and socio_id = :socio), 39000.00::numeric,
  'resumen_fondos: el saldo de transferencia del socio del turno es lo anotado');
select is((select egresos from resumen_fondos() where cuenta = 'transferencia' and socio_id = :socio), 1000.00::numeric,
  'resumen_fondos: el faltante es un egreso');
select is((detalle_movimiento_fondos(format('diferencia_qr:%s', lpad(:turno::text, 19, '0'))) -> 'turno' ->> 'total_qr')::numeric,
  40000.00::numeric, 'el detalle del faltante trae el turno con lo esperado');
select is(jsonb_array_length(detalle_movimiento_fondos(format('diferencia_qr:%s', lpad(:turno::text, 19, '0'))) -> 'ventas'),
  0, 'el detalle del faltante no lista ventas');
reset role;

-- Turno 2: sobrante de QR -----------------------------------------------------------------------------
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja2, 100) as turno2 \gset
select registrar_venta(:turno2, :servicio, 'qr', 'QR444DD');
reset role;
select pg_temp.como(:'admin');
select lives_ok(format('select cerrar_turno(%s, 100, 20500.50)', :turno2), 'cierra con un sobrante de QR');
select is((select array_agg(row(origen, sentido, monto)::text order by clave)
           from v_movimientos_fondos where cuenta = 'transferencia' and turno_id = :turno2),
  array[row('cierre_turno', 'ingreso', 20000.00)::text, row('sobrante_cierre', 'ingreso', 500.50)::text],
  'Fondos: el sobrante de QR entra aparte, como ingreso');
reset role;

-- Turno 3: cuadra → sin fila de diferencia; turno 4: sin QR, se anota 0 ---------------------------------
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno3 \gset
select registrar_venta(:turno3, :servicio, 'qr', 'QR555EE');
reset role;
select pg_temp.como(:'admin');
select lives_ok(format('select cerrar_turno(%s, 100, 20000)', :turno3), 'cierra con el QR que cuadra');
select is((select count(*)::int from v_movimientos_fondos where turno_id = :turno3 and clave like 'diferencia_qr:%'),
  0, 'si cuadra no hay fila de diferencia');
select is((select diferencia_qr from v_turnos where id = :turno3), 0.00::numeric, 'diferencia 0');
reset role;

select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja2, 100) as turno4 \gset
reset role;
select pg_temp.como(:'admin');
select lives_ok(format('select cerrar_turno(%s, 100, 0)', :turno4), 'sin cobros por QR se anota 0');
select is((select count(*)::int from v_movimientos_fondos where turno_id = :turno4 and cuenta = 'transferencia'),
  0, 'sin QR ni diferencia: nada en transferencia');
reset role;

-- Restricciones de la tabla -----------------------------------------------------------------------------
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno5 \gset
reset role;
select throws_ok(format('update turnos set qr_contado = 5 where id = %s', :turno5), '23514', null,
  'un turno abierto no lleva qr_contado (CHECK)');

select * from finish();
rollback;
