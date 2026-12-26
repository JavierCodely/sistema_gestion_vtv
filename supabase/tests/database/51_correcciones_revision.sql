-- Migración 67: correcciones de la revisión de código de las migraciones 64 a 66.
begin;
\ir _helpers.psql
select plan(50);

select * from pg_temp.escenario() \gset
select id as categoria_gasto from categorias_gasto where nombre = 'Comida' \gset

select pg_temp.como(:'admin');
insert into empresas (razon_social, cuit) values ('Transportes del Sur SA', '30712345671') returning id as emp \gset
insert into empresas (razon_social, cuit) values ('Logística Norte', '30500000003') returning id as emp2 \gset
select movimiento_efectivo('ingreso', 100000, 'Fondo para las anulaciones del test');
-- Las anulaciones después del cierre salen del efectivo del socio del turno (migración 74).
select movimiento_fondos('efectivo', 'ingreso', 100000, 'Fondo del socio para las anulaciones del test', :socio);
select (registrar_gasto(:categoria_gasto, 50, 'efectivo', 'Gasto sin anular')).id as g_vivo \gset
reset role;

-- Esquema y privilegios ---------------------------------------------------------------------------
select has_column('public', 'ventas', 'anulada_tras_cierre', 'ventas.anulada_tras_cierre');
select has_column('public', 'gastos', 'anulado_tras_cierre', 'gastos.anulado_tras_cierre');
select has_column('public', 'turnos', 'total_transferencia_pendiente', 'turnos.total_transferencia_pendiente');
select ok(not has_function_privilege('authenticated', 'public._ventas_anulada_tras_cierre()', 'execute')
  and not has_function_privilege('authenticated', 'public._gastos_anulado_tras_cierre()', 'execute')
  and not has_function_privilege('authenticated', 'public._archivo_factura_a(text, bigint, bigint, boolean)', 'execute'),
  'las internas nuevas no se llaman desde el cliente');
select hasnt_function('public', '_archivo_factura_a', array['text'], 'la firma anterior de _archivo_factura_a ya no existe');
select ok(has_function_privilege('authenticated', 'public.archivos_facturas_a_sin_uso()', 'execute')
  and not has_function_privilege('anon', 'public.archivos_facturas_a_sin_uso()', 'execute'),
  'archivos_facturas_a_sin_uso: authenticated sí (exige admin), anon no');

-- 1. Anulada después del cierre por marca (el orden real: cerrar el turno y después anular) -----------
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno \gset
select (registrar_venta(:turno, :servicio, 'qr', 'QR111AA')).id as v_antes \gset
select (registrar_venta(:turno, :servicio, 'qr', 'QR222BB')).id as v_despues \gset
select (registrar_venta(:turno, :servicio, null, 'MX111AA',
  p_pagos => '[{"medio":"efectivo","monto":5000},{"medio":"qr","monto":15000}]')).id as v_mx \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'EM111AA', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_pend \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'EM222BB', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => true)).id as v_cobr \gset
select (registrar_gasto(:categoria_gasto, 300, 'efectivo', 'Gasto que se anula después', :turno)).id as g_despues \gset
select anular_venta(:v_antes, 'Antes del cierre');
reset role;
select is((select anulada_tras_cierre from ventas where id = :v_antes), false, 'anulada con el turno abierto: sin marca');
select ok((select anulada_en >= now() from ventas where id = :v_antes), 'anulada_en es la hora real (clock_timestamp)');

-- Live: transferencia solo cobrada, pendiente aparte, neto sin lo pendiente.
select pg_temp.como(:'admin');
select is((select row(ventas_qr, ventas_transferencia, ventas_transferencia_pendiente, ventas_total, gastos_total, neto)::text
           from v_turnos where id = :turno),
  row(35000.00, 20000.00, 20000.00, 80000.00, 300.00, 59700.00)::text,
  'v_turnos en vivo: transferencia cobrada, pendiente aparte, total vendido con todo y neto = total − pendiente − gastos');
select is((select row(ventas_transferencia, ventas_transferencia_pendiente, ventas_total, neto)::text
           from resumen_turnos(fecha_local(now()), fecha_local(now()))),
  row(20000.00, 20000.00, 80000.00, 59700.00)::text, 'resumen_turnos: lo mismo sumado');
select is((select row(total_transferencia, total_transferencia_pendiente, total_ventas, flujo_neto)::text
           from resumen_diario(fecha_local(now()), fecha_local(now()))),
  row(20000.00, 20000.00, 80000.00, 59650.00)::text,
  'resumen_diario: transferencia cobrada y flujo neto sin lo pendiente (gastos del día: 300 del turno + 50 del admin)');
select is((select row(transferencia_cantidad, transferencia_total, transferencia_pendiente_cantidad, transferencia_pendiente_total)::text
           from certificados_servicios_de_turno(:turno) where agrupacion = 'servicio' and id = :servicio),
  row(1, 20000.00, 1, 20000.00)::text, 'certificados y servicios (admin): transferencia cobrada y pendiente aparte');

-- Cierre (el admin) y después las anulaciones, en el orden real.
select cerrar_turno(:turno, efectivo_en_caja_de_turno(:turno), (select ventas_qr from v_turnos where id = :turno));
select is((select row(total_qr, total_transferencia, total_transferencia_pendiente, total_gastos)::text from turnos where id = :turno),
  row(35000.00, 20000.00, 20000.00, 300.00)::text, 'la foto del cierre: transferencia cobrada y pendiente aparte');
select is((select row(total_transferencia, total_transferencia_pendiente)::text from v_turnos where id = :turno),
  row(20000.00, 20000.00)::text, 'v_turnos muestra la foto del pendiente');
select anular_venta(:v_despues, 'Después del cierre');
select anular_venta(:v_mx, 'Mixta después del cierre');
select anular_gasto(:g_despues, 'Gasto después del cierre');
select is((select array_agg(row(id, anulada_tras_cierre)::text order by id) from ventas where id in (:v_despues, :v_mx)),
  array[row(:v_despues, true)::text, row(:v_mx, true)::text], 'anuladas con el turno cerrado: con la marca');
select ok((select bool_and(v.anulada_en > t.cerrado_en) from ventas v join turnos t on t.id = v.turno_id where v.id in (:v_despues, :v_mx)),
  'y con la hora real, posterior al cierre (sin UPDATE a mano)');
select is((select anulado_tras_cierre from gastos where id = :g_despues), true, 'el gasto anulado después del cierre también');
select is((select total_gastos from turnos where id = :turno), 300.00::numeric(12,2), 'la foto no cambia');
select is((select array_agg(row(clave, monto)::text order by clave) from v_movimientos_fondos
           where origen = 'venta_anulada' and cuenta = 'transferencia' and venta_id in (:v_antes, :v_despues, :v_mx)),
  array[row(format('venta_anulada:%s:qr', lpad(:v_despues::text, 19, '0')), -20000.00)::text,
        row(format('venta_anulada:%s:qr', lpad(:v_mx::text, 19, '0')), -15000.00)::text],
  'Fondos: reverso del QR de las anuladas después del cierre (la anulada antes no tiene)');
select is((select array_agg((v ->> 'id')::bigint order by (v ->> 'id')::bigint)
           from detalle_movimiento_fondos(format('cierre_qr:%s', lpad(:turno::text, 19, '0'))) d, jsonb_array_elements(d -> 'ventas') v),
  array[:v_despues, :v_mx]::bigint[], 'el detalle del cierre de QR lista las que estaban al cerrar (no la anulada antes)');

-- 7. Detalle de la fila de efectivo de una mixta: su parte en efectivo, no el precio.
select clave as clave_ef from v_movimientos_fondos where cuenta = 'efectivo' and venta_id = :v_mx \gset
select is((select row((d -> 'ventas' -> 0 ->> 'monto')::numeric, (d -> 'ventas' -> 0 ->> 'precio')::numeric)::text
           from detalle_movimiento_fondos(:'clave_ef') d),
  row(5000.00, 20000.00)::text, 'detalle de la anulación en efectivo de una mixta: monto = parte en efectivo');
select is((select (d -> 'ventas' -> 0 ->> 'monto')::numeric
           from detalle_movimiento_fondos(format('venta_anulada:%s:qr', lpad(:v_mx::text, 19, '0'))) d),
  15000.00, 'y en la fila de QR, la parte en QR');
select is((select (d -> 'ventas' -> 0 ->> 'monto')::numeric
           from detalle_movimiento_fondos(format('venta:%s:transferencia', lpad(:v_cobr::text, 19, '0'))) d),
  20000.00, 'una transferencia: el total');

-- Depósito posterior: lo en vivo sube, la foto no.
select id as fac from crear_factura_a(:emp, array[:v_pend], public.fecha_local(now())) \gset
select marcar_factura_a_depositada(:fac);
select is((select row(ventas_transferencia, ventas_transferencia_pendiente, total_transferencia, total_transferencia_pendiente)::text
           from v_turnos where id = :turno),
  row(40000.00, 0.00, 20000.00, 20000.00)::text, 'después del depósito: en vivo cobrada, la foto del cierre igual');
reset role;

-- Las restricciones de la marca
select throws_ok(format('update ventas set anulada_tras_cierre = true where id = %s', :v_cobr), '23514', null,
  'una venta sin anular no lleva la marca');
select throws_ok(format('update gastos set anulado_tras_cierre = true where id = %s', :g_vivo),
  '23514', null, 'un gasto sin anular tampoco');

-- Cajero: sin montos en las pendientes
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno2 \gset
select (registrar_venta(:turno2, :servicio, 'transferencia', 'EM333CC', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp2, p_transferencia_pagada => false)).id as v_pend2 \gset
select is((select row(transferencia_cantidad, transferencia_total, transferencia_pendiente_cantidad, transferencia_pendiente_total)::text
           from certificados_servicios_de_turno(:turno2) where agrupacion = 'servicio' and id = :servicio),
  row(0, null, 1, null)::text, 'el cajero ve cuántas quedan pendientes, sin montos');
reset role;

-- 4. cerrado_por siempre, también con esperado $ 0 (sin movimiento de cierre) ---------------------
select pg_temp.como(:'admin');
select registrar_gasto(:categoria_gasto, 100, 'efectivo', 'Se lleva el inicial', :turno2);
select is(efectivo_en_caja_de_turno(:turno2), 0.00::numeric, 'cajón en $ 0');
select cerrar_turno(:turno2, 0, (select ventas_qr from v_turnos where id = :turno2));
select is((select cerrado_por from turnos where id = :turno2), :'admin'::uuid,
  'cerrar_turno guarda cerrado_por aunque no haya ningún movimiento de cierre');
select is((select count(*)::int from movimientos_efectivo where turno_id = :turno2 and tipo::text in ('cierre_turno','faltante_cierre','sobrante_cierre')),
  0, 'esperado y contado en $ 0: no hay movimiento');
select is((select total_transferencia_pendiente from turnos where id = :turno2), 20000.00::numeric(12,2),
  'la foto guarda lo pendiente al cerrar');
reset role;

-- 3. Impuestos: el paso de la migración (mismo UPDATE) y las fotos no cambian ------------------------
select pg_temp.como(:'admin');
insert into impuestos (nombre, tipo, valor, medios) values ('Tasa QR', 'porcentaje', 1, '{qr}') returning id as imp \gset
select fijar_servicios_impuesto(:imp, true, '{}');
reset role;
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno3 \gset
select (registrar_venta(:turno3, :servicio, 'qr', 'IM111AA')).id as v_imp_qr \gset
select (registrar_venta(:turno3, :servicio, 'transferencia', 'IM222BB', p_cliente_transferencia => 'consumidor_final')).id as v_imp_tr_antes \gset
reset role;
select is((select count(*)::int from venta_impuestos where impuesto_id = :imp and venta_id = :v_imp_tr_antes), 0,
  'antes del paso: la transferencia bancaria no lleva el impuesto de QR');
select is((select count(*)::int from impuestos where 'qr' = any (medios) and not 'transferencia' = any (medios) and id <> :imp), 0,
  'después de la migración no queda ningún impuesto de QR sin transferencia (salvo el del test)');
update public.impuestos i
set medios = (select array_agg(m order by m) from unnest(i.medios || 'transferencia'::public.medio_pago) as u(m))
where 'qr' = any (i.medios) and not 'transferencia' = any (i.medios);
select is((select medios::text from impuestos where id = :imp), '{qr,transferencia}', 'el paso suma la transferencia (en orden)');
select is((select array_agg(row(venta_id, medio, monto)::text order by venta_id) from venta_impuestos where impuesto_id = :imp),
  array[row(:v_imp_qr, 'qr', 200.00)::text], 'las fotos de venta_impuestos no cambian');
select pg_temp.como(:'cajero');
select (registrar_venta(:turno3, :servicio, 'transferencia', 'IM333CC', p_cliente_transferencia => 'consumidor_final')).id as v_imp_tr \gset
reset role;
select is((select array_agg(row(medio, monto)::text) from venta_impuestos where impuesto_id = :imp and venta_id = :v_imp_tr),
  array[row('transferencia', 200.00)::text], 'las ventas nuevas por transferencia llevan el impuesto');

-- 5. Archivos de facturas A ---------------------------------------------------------------------------
insert into storage.objects (bucket_id, name) values
  ('facturas-a', 'empresa/' || :emp || '/a.pdf'), ('facturas-a', 'empresa/' || :emp || '/b.pdf'),
  ('facturas-a', 'empresa/' || :emp || '/c.pdf'), ('facturas-a', 'empresa/' || :emp2 || '/x.pdf'),
  ('facturas-a', 'suelto.pdf');
select pg_temp.como(:'cajero');
select (registrar_venta(:turno3, :servicio, 'transferencia', 'FA111AA', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_fa1 \gset
select (registrar_venta(:turno3, :servicio, 'transferencia', 'FA222BB', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_fa2 \gset
reset role;
select pg_temp.como(:'admin');
select throws_ok(format($$select crear_factura_a(%s, array[%s], public.fecha_local(now()), p_archivo_path => 'empresa/%s/x.pdf')$$, :emp, :v_fa1, :emp2),
  '22023', 'El archivo no es de la carpeta de esta empresa: subilo de nuevo desde la factura', 'archivo de otra empresa');
select throws_ok(format($$select crear_factura_a(%s, array[%s], public.fecha_local(now()), p_archivo_path => 'suelto.pdf')$$, :emp, :v_fa1),
  '22023', 'El archivo no es de la carpeta de esta empresa: subilo de nuevo desde la factura', 'archivo fuera de la carpeta');
select throws_ok(format($$select crear_factura_a(%s, array[%s], public.fecha_local(now()), p_archivo_path => 'empresa/%s/')$$, :emp, :v_fa1, :emp),
  '22023', 'El archivo no es de la carpeta de esta empresa: subilo de nuevo desde la factura', 'solo la carpeta');
select throws_ok(format($$select crear_factura_a(%s, array[%s], public.fecha_local(now()), p_archivo_path => 'empresa/%s/../%s/x.pdf')$$, :emp, :v_fa1, :emp, :emp2),
  '22023', 'El archivo no es de la carpeta de esta empresa: subilo de nuevo desde la factura', 'sin ".." para salir de la carpeta');
select id as fa1 from crear_factura_a(:emp, array[:v_fa1], public.fecha_local(now()), p_archivo_path => 'empresa/' || :emp || '/a.pdf') \gset
select throws_ok(format($$select crear_factura_a(%s, array[%s], public.fecha_local(now()), p_archivo_path => 'empresa/%s/a.pdf')$$, :emp, :v_fa2, :emp),
  '22023', 'Ese archivo ya está en otra factura: subí uno nuevo', 'el archivo de otra factura');
select id as fa2 from crear_factura_a(:emp, array[:v_fa2], public.fecha_local(now())) \gset
select throws_ok(format($$select adjuntar_archivo_factura_a(%s, 'empresa/%s/a.pdf')$$, :fa2, :emp),
  '22023', 'Ese archivo ya está en otra factura: subí uno nuevo', 'adjuntar el archivo de otra factura');
select lives_ok(format($$select adjuntar_archivo_factura_a(%s, 'empresa/%s/a.pdf')$$, :fa1, :emp),
  'volver a adjuntar el mismo archivo a su factura');
select throws_ok(format($$select marcar_factura_a_depositada(%s, 'empresa/%s/a.pdf')$$, :fa1, :emp),
  '22023', 'La factura y el comprobante del depósito tienen que ser archivos distintos', 'el comprobante no puede ser el archivo de la factura');
select is((select depositada_en from facturas_a where id = :fa1), null, 'y no se depositó');
select lives_ok(format($$select marcar_factura_a_depositada(%s, 'empresa/%s/b.pdf')$$, :fa1, :emp), 'depositada con otro archivo');
select throws_ok(format($$select adjuntar_archivo_factura_a(%s, 'empresa/%s/b.pdf')$$, :fa1, :emp),
  '22023', 'La factura y el comprobante del depósito tienen que ser archivos distintos', 'ni al revés');

-- 6. Archivos sueltos
reset role;
update storage.objects set created_at = now() - interval '2 days' where bucket_id = 'facturas-a';
insert into storage.objects (bucket_id, name) values ('facturas-a', 'empresa/' || :emp || '/reciente.pdf');
select pg_temp.como(:'admin');
select is((select array_agg(path order by path) from archivos_facturas_a_sin_uso()),
  array['empresa/' || :emp || '/c.pdf', 'empresa/' || :emp2 || '/x.pdf', 'suelto.pdf'],
  'los sueltos de más de 1 día: nunca el archivo ni el comprobante de una factura, ni uno recién subido');
reset role;
select pg_temp.como(:'cajero');
select throws_ok('select * from archivos_facturas_a_sin_uso()', '42501', null, 'el cajero no los lista');
reset role;
select pg_temp.como_anonimo();
select throws_ok('select * from archivos_facturas_a_sin_uso()', '42501', null, 'anon tampoco');
reset role;

select * from finish();
rollback;
