-- Migración 65: empresas (búsqueda y patente), facturas A con depósito, Storage, libro de transferencia
-- (QR por cierre, transferencias, depósitos), detalle de Fondos, alerta de 7 días y transferencias del turno.
begin;
\ir _helpers.psql
select plan(84);

select * from pg_temp.escenario() \gset
select pg_temp.crear_usuario('admin2@test.local', 'admin') as admin2 \gset

select pg_temp.como(:'admin');
insert into empresas (razon_social, cuit) values ('Transportes Córdoba SA', '30712345671') returning id as emp \gset
insert into empresas (razon_social, cuit) values ('Logística Norte', '30500000003') returning id as emp2 \gset
insert into empresas (razon_social, cuit, activa) values ('Cordobesa Inactiva', '30699999993', false) returning id as emp_off \gset
reset role;

-- Privilegios -------------------------------------------------------------------------------------------
select ok((select bool_and(has_function_privilege('authenticated', p.oid, 'execute')
                           and not has_function_privilege('anon', p.oid, 'execute'))
           from pg_proc p where p.pronamespace = 'public'::regnamespace
             and p.proname in ('buscar_empresas', 'empresa_de_patente', 'crear_factura_a', 'fijar_ventas_factura_a',
                               'actualizar_factura_a', 'adjuntar_archivo_factura_a', 'marcar_factura_a_depositada',
                               'adjuntar_comprobante_factura_a', 'eliminar_factura_a', 'resumen_empresas',
                               'ventas_empresa_vencidas', 'cantidad_ventas_empresa_vencidas',
                               'transferencias_de_turno', 'detalle_movimiento_fondos')),
  'las RPC nuevas: authenticated sí, anon no');
select ok(not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace
                        and p.proname in ('_archivo_factura_a', '_texto_busqueda', '_ventas_para_factura_a',
                                          '_fecha_factura_a', '_texto_opcional', '_factura_a_para_cambiar',
                                          '_empresas_normalizar')
                        and has_function_privilege('authenticated', p.oid, 'execute')),
  'las internas no se llaman desde el cliente');
select ok(not has_table_privilege('authenticated', 'public.facturas_a', 'insert')
  and not has_table_privilege('authenticated', 'public.facturas_a', 'update')
  and not has_table_privilege('authenticated', 'public.facturas_a', 'delete'),
  'facturas_a solo se escribe por RPC');

-- Storage -------------------------------------------------------------------------------------------------
select is((select row(public, file_size_limit, allowed_mime_types)::text from storage.buckets where id = 'facturas-a'),
  row(false, 10485760::bigint, array['application/pdf', 'image/jpeg', 'image/png', 'image/webp'])::text,
  'bucket privado de 10 MB con PDF e imágenes');
select pg_temp.como(:'admin');
select lives_ok(format($$insert into storage.objects (bucket_id, name) values ('facturas-a', 'empresa/%s/factura-1.pdf')$$, :emp),
  'el admin sube un archivo al bucket');
insert into storage.objects (bucket_id, name) values ('facturas-a', 'empresa/' || :emp || '/factura-1b.pdf');
insert into storage.objects (bucket_id, name) values ('facturas-a', 'empresa/' || :emp || '/deposito-1.jpg');
select is((select count(*)::int from storage.objects where bucket_id = 'facturas-a'), 3, 'el admin lee los archivos del bucket');
reset role;
select pg_temp.como(:'cajero');
select throws_ok($$insert into storage.objects (bucket_id, name) values ('facturas-a', 'del-cajero.pdf')$$,
  '42501', null, 'el cajero no sube archivos');
select is((select count(*)::int from storage.objects where bucket_id = 'facturas-a'), 0, 'el cajero no ve los archivos');
update storage.objects set name = 'x' where bucket_id = 'facturas-a';
reset role;
select is((select count(*)::int from storage.objects where bucket_id = 'facturas-a' and name = 'x'), 0,
  'el cajero no reemplaza archivos');
update perfiles set activo = false where id = :'admin2';
select pg_temp.como(:'admin2');
select is((select count(*)::int from storage.objects where bucket_id = 'facturas-a'), 0, 'un admin desactivado no ve los archivos');
reset role;
select pg_temp.como_anonimo();
select is((select count(*)::int from storage.objects where bucket_id = 'facturas-a'), 0, 'anon no ve los archivos');
reset role;

-- Búsqueda de empresas y empresa de la patente -----------------------------------------------------
select pg_temp.como(:'cajero');
select is((select array_agg(razon_social order by razon_social) from buscar_empresas('cordoba')),
  array['Transportes Córdoba SA'], 'busca sin acentos ni mayúsculas y solo activas');
select is((select array_agg(razon_social) from buscar_empresas('30-500')), array['Logística Norte'], 'busca por CUIT');
select is((select array_agg(razon_social order by razon_social) from buscar_empresas('  SA ')), array['Transportes Córdoba SA'],
  'el texto se recorta');
select throws_ok($$select * from buscar_empresas('a')$$, '22023',
  'Escribí al menos 2 letras o números de la razón social o el CUIT', 'menos de 2 caracteres');
select is((select count(*)::int from empresa_de_patente('ZZ999ZZ')), 0, 'una patente sin transferencias de empresa: vacío');
select throws_ok($$select * from empresa_de_patente('  ')$$, '22023', 'Ingresá la patente del vehículo', 'patente vacía');
reset role;
select pg_temp.como_anonimo();
select throws_ok($$select * from buscar_empresas('cordoba')$$, '42501', null, 'anon no busca empresas');
reset role;

-- Ventas del turno: QR, mixta, consumidor final y de empresas ----------------------------------------
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno \gset
select (registrar_venta(:turno, :servicio, 'qr', 'QR111AA')).id as v_qr \gset
select (registrar_venta(:turno, :servicio, 'qr', 'QR222BB')).id as v_qr2 \gset
select (registrar_venta(:turno, :servicio, null, 'MX111AA',
  p_pagos => '[{"medio":"efectivo","monto":5000},{"medio":"qr","monto":15000}]')).id as v_mx \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'CF111AA', p_cliente_transferencia => 'consumidor_final')).id as v_cf \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'EM111AA', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => true)).id as v_pagada \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'EM222BB', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_p1 \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'EM333CC', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_p2 \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'EM444DD', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_p3 \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'NO111AA', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp2, p_transferencia_pagada => false)).id as v_otra \gset

select is((select array_agg(row(id, razon_social)::text) from empresa_de_patente('em-222 bb')),
  array[row(:emp, 'Transportes Córdoba SA')::text], 'empresa_de_patente propone la empresa de la última venta (patente normalizada)');

-- transferencias_de_turno (cajero: solo cantidades)
select is((select array_agg(row(cliente, empresa_razon_social, cobradas_cantidad, cobradas_total, pendientes_cantidad, pendientes_total)::text
                            order by cliente, empresa_razon_social nulls first)
           from transferencias_de_turno(:turno)),
  array[row('consumidor_final', null, 1, null, 0, null)::text,
        row('empresa', 'Logística Norte', 0, null, 1, null)::text,
        row('empresa', 'Transportes Córdoba SA', 1, null, 3, null)::text],
  'transferencias_de_turno: el cajero ve cantidades por cliente, sin montos');
select is((select count(*)::int from v_ventas_empresas) + (select count(*)::int from v_facturas_a), 0,
  'el cajero no ve las vistas de empresas ni facturas');
select throws_ok($$select * from resumen_empresas()$$, '42501', null, 'el cajero no ve el resumen de empresas');
select throws_ok($$select cantidad_ventas_empresa_vencidas()$$, '42501', null, 'el cajero no ve la alerta de cobro');
select throws_ok(format($$select crear_factura_a(%s, array[%s]::bigint[], public.fecha_local(now()))$$, :emp, :v_p1), '42501', null,
  'el cajero no crea facturas A');
reset role;

-- Admin: transferencias del turno con montos y libro de transferencia antes del cierre ---------------
select pg_temp.como(:'admin');
select is((select array_agg(row(cliente, empresa_razon_social, cobradas_total, pendientes_total)::text
                            order by cliente, empresa_razon_social nulls first)
           from transferencias_de_turno(:turno)),
  array[row('consumidor_final', null, 20000.00, 0.00)::text,
        row('empresa', 'Logística Norte', 0.00, 20000.00)::text,
        row('empresa', 'Transportes Córdoba SA', 20000.00, 60000.00)::text],
  'transferencias_de_turno: el admin ve los montos cobrados y pendientes');
select is((select array_agg(row(origen, monto, descripcion)::text order by venta_id) from v_movimientos_fondos
           where cuenta = 'transferencia' and venta_id in (:v_cf, :v_pagada, :v_p1)),
  array[row('venta', 20000.00, 'Venta #' || :v_cf || ' · Consumidor final · Servicio Test — CF111AA')::text,
        row('venta', 20000.00, 'Venta #' || :v_pagada || ' · Empresa Transportes Córdoba SA · Servicio Test — EM111AA')::text],
  'transferencia: una fila por venta cobrada al vender; la pendiente no entra');
select is((select count(*)::int from v_movimientos_fondos where venta_id in (:v_qr, :v_mx)), 0,
  'el QR de un turno abierto todavía no entra al libro');
select is((select row(pendiente, cobrada_al_vender, vencida, dias_sin_cobrar, certificado_nombre, caja_nombre, usuario_nombre)::text
           from v_ventas_empresas where id = :v_p1),
  row(true, false, false, 0, null, 'Caja Test', 'Usuario cajero@test.local')::text,
  'v_ventas_empresas: pendiente, de hoy, con caja y quién vendió');

-- Alerta de 7 días: una de hace 7 días (vencida) y otra de hace 6 (no) -----------------------------
reset role;
update ventas set creado_en = now() - interval '7 days' where id = :v_p2;
update ventas set creado_en = now() - interval '6 days' where id = :v_p3;
select pg_temp.como(:'admin');
select is((select array_agg(row(venta_id, dias, empresa_razon_social)::text) from ventas_empresa_vencidas()),
  array[row(:v_p2, 7, 'Transportes Córdoba SA')::text], 'ventas_empresa_vencidas: 7 días o más desde la venta');
select is(cantidad_ventas_empresa_vencidas(), 1, 'el contador para el badge');
select is((select row(vencida, dias_sin_cobrar)::text from v_ventas_empresas where id = :v_p2), row(true, 7)::text,
  'v_ventas_empresas marca la vencida');
select is((select array_agg(row(r.razon_social, r.pendientes_cantidad, r.pendientes_total, r.cobradas_cantidad, r.vencidas_cantidad)::text
                            order by r.n)
           from resumen_empresas() with ordinality as r(empresa_id, razon_social, cuit, activa, pendientes_cantidad,
             pendientes_total, cobradas_cantidad, cobradas_total, sin_factura_cantidad, vencidas_cantidad, ultima_venta, n)),
  array[row('Transportes Córdoba SA', 3, 60000.00, 1, 1)::text, row('Logística Norte', 1, 20000.00, 0, 0)::text,
        row('Cordobesa Inactiva', 0, 0.00, 0, 0)::text],
  'resumen_empresas: primero las que deben, de mayor deuda');
reset role;

-- Facturas A ---------------------------------------------------------------------------------------------
select pg_temp.como(:'admin');
select throws_ok(format($$select crear_factura_a(%s, '{}', public.fecha_local(now()))$$, :emp), '22023', 'Elegí al menos una venta para la factura',
  'sin ventas');
select throws_ok(format($$select crear_factura_a(%s, array[%s, %s], public.fecha_local(now()))$$, :emp, :v_p1, :v_otra), '22023',
  format('La venta #%s no es una transferencia de Transportes Córdoba SA', :v_otra), 'venta de otra empresa');
select throws_ok(format($$select crear_factura_a(%s, array[%s], public.fecha_local(now()))$$, :emp, :v_qr), '22023',
  format('La venta #%s no es una transferencia de Transportes Córdoba SA', :v_qr), 'una venta que no es transferencia');
select throws_ok(format($$select crear_factura_a(%s, array[%s], public.fecha_local(now()) + 1)$$, :emp, :v_p1), '22023',
  'La fecha de la factura tiene que estar entre el 01/01/2000 y hoy', 'fecha futura');
select throws_ok(format($$select crear_factura_a(%s, array[%s], null)$$, :emp, :v_p1), '22023',
  'Ingresá la fecha de la factura', 'sin fecha');
select throws_ok(format($$select crear_factura_a(%s, array[%s], public.fecha_local(now()), p_archivo_path => 'empresa/%s/no-existe.pdf')$$, :emp, :v_p1, :emp), '22023',
  'El archivo no está subido: volvé a subirlo', 'archivo que no está en el bucket');
select throws_ok(format($$select crear_factura_a(%s, array[%s, 99999999], public.fecha_local(now()))$$, :emp, :v_p1), '22023',
  'Hay una venta que no existe en la lista', 'venta inexistente');

select id as fac from crear_factura_a(:emp, array[:v_p1, :v_p2, :v_pagada, :v_p1], public.fecha_local(now()), ' A-0001-00000012 ',
  ' Marzo ', 'empresa/' || :emp || '/factura-1.pdf') \gset
select is((select row(empresa_razon_social, numero, nota, archivo_path, cantidad_ventas, total, cobrado, pendiente, estado, depositada)::text
           from v_facturas_a where id = :fac),
  row('Transportes Córdoba SA', 'A-0001-00000012', 'Marzo', 'empresa/' || :emp || '/factura-1.pdf', 3, 60000.00, 20000.00, 40000.00,
      'pendiente', false)::text,
  'la factura junta 3 ventas (repetidas una vez): total, cobrado, pendiente y estado');
select throws_ok(format($$select crear_factura_a(%s, array[%s], public.fecha_local(now()))$$, :emp, :v_p1), 'P0001',
  format('La venta #%s ya está en otra factura', :v_p1), 'una venta no va en dos facturas');

-- Agregar y quitar ventas
select lives_ok(format($$select fijar_ventas_factura_a(%s, array[%s, %s, %s])$$, :fac, :v_p1, :v_p2, :v_p3),
  'fijar_ventas_factura_a reemplaza el conjunto');
select is((select array_agg(id order by id) from ventas where factura_a_id = :fac), array[:v_p1, :v_p2, :v_p3]::bigint[],
  'sale la cobrada y entra otra pendiente');
select throws_ok(format($$select fijar_ventas_factura_a(%s, '{}')$$, :fac), '22023', 'Elegí al menos una venta para la factura',
  'una factura no queda sin ventas (para quitarla: eliminar_factura_a)');
select is((select row(numero, fecha, nota)::text from actualizar_factura_a(:fac, public.fecha_local(now()) - 1, null, ' ')),
  row(null, public.fecha_local(now()) - 1, null)::text, 'actualizar_factura_a: número y nota opcionales');
select is((select archivo_path from adjuntar_archivo_factura_a(:fac, 'empresa/' || :emp || '/factura-1b.pdf')), 'empresa/' || :emp || '/factura-1b.pdf',
  'se reemplaza el archivo de la factura');
select throws_ok(format($$select adjuntar_comprobante_factura_a(%s, 'empresa/%s/deposito-1.jpg')$$, :fac, :emp), 'P0001',
  'El comprobante es del depósito: primero marcá la factura como depositada', 'sin depósito no hay comprobante');

-- Una venta anulada antes del depósito queda en la factura sin sumar
select anular_venta(:v_p3, 'Se cargó mal');
select is((select row(cantidad_ventas, cantidad_anuladas, total, pendiente)::text from v_facturas_a where id = :fac),
  row(2, 1, 40000.00, 40000.00)::text, 'la anulada no suma al total');

-- Depósito
select is((select row(depositada_en is not null, depositada_por = :'admin', comprobante_path, deposito_nota)::text
           from marcar_factura_a_depositada(:fac, null, ' Transferencia del Galicia ')),
  row(true, true, null, 'Transferencia del Galicia')::text, 'el depósito se marca sin comprobante (es opcional)');
select is((select array_agg(row(id, cobrada_en is not null, cobro_factura_a_id)::text order by id) from ventas where factura_a_id = :fac),
  array[row(:v_p1, true, :fac)::text, row(:v_p2, true, :fac)::text, row(:v_p3, false, null)::text],
  'el depósito cobra las pendientes sin anular');
select is((select row(estado, cobrado, pendiente)::text from v_facturas_a where id = :fac), row('pagada', 40000.00, 0.00)::text,
  'la factura queda pagada');
select is((select row(cuenta::text, origen, monto, factura_a_id, empresa_id, nota, descripcion)::text from v_movimientos_fondos
           where clave = format('deposito:%s', lpad(:fac::text, 19, '0'))),
  row('transferencia', 'deposito', 40000.00, :fac, :emp, 'Transferencia del Galicia',
      'Depósito Transportes Córdoba SA · Factura #' || :fac || ' · 2 ventas')::text,
  'el depósito es UNA fila en el libro de transferencia por lo que cobró');
select is(cantidad_ventas_empresa_vencidas(), 0, 'cobrada, deja de estar vencida');
select throws_ok(format($$select marcar_factura_a_depositada(%s)$$, :fac), 'P0001', 'La factura ya estaba marcada como depositada',
  'no se deposita dos veces');
select throws_ok(format($$select fijar_ventas_factura_a(%s, array[%s])$$, :fac, :v_p1), 'P0001',
  'La factura ya está depositada: no se pueden cambiar sus ventas ni quitarla', 'depositada: no cambian sus ventas');
select throws_ok(format($$select eliminar_factura_a(%s)$$, :fac), 'P0001',
  'La factura ya está depositada: no se pueden cambiar sus ventas ni quitarla', 'depositada: no se quita');
select is((select comprobante_path from adjuntar_comprobante_factura_a(:fac, 'empresa/' || :emp || '/deposito-1.jpg')), 'empresa/' || :emp || '/deposito-1.jpg',
  'el comprobante se adjunta después del depósito');

-- Detalle del depósito
select is((select row(d -> 'factura' ->> 'empresa_razon_social', d -> 'factura' ->> 'archivo_path', d -> 'factura' ->> 'comprobante_path',
                      jsonb_array_length(d -> 'ventas'))::text
           from detalle_movimiento_fondos(format('deposito:%s', lpad(:fac::text, 19, '0'))) d),
  row('Transportes Córdoba SA', 'empresa/' || :emp || '/factura-1b.pdf', 'empresa/' || :emp || '/deposito-1.jpg', 3)::text,
  'detalle del depósito: la empresa, la factura con sus archivos y sus ventas');
select is((select array_agg(row((v ->> 'id')::bigint, v ->> 'patente', v ->> 'servicio_nombre', (v ->> 'cobrada_en_este_deposito')::boolean)::text
                            order by (v ->> 'id')::bigint)
           from detalle_movimiento_fondos(format('deposito:%s', lpad(:fac::text, 19, '0'))) d, jsonb_array_elements(d -> 'ventas') v),
  array[row(:v_p1, 'EM222BB', 'Servicio Test', true)::text, row(:v_p2, 'EM333CC', 'Servicio Test', true)::text,
        row(:v_p3, 'EM444DD', 'Servicio Test', false)::text],
  'cada venta de la factura, con las que cobró este depósito');

-- Anular una venta cobrada: reverso en transferencia
select anular_venta(:v_p1, 'Error de servicio');
select is((select row(origen, monto, factura_a_id)::text from v_movimientos_fondos where clave = format('venta_anulada:%s:transferencia', lpad(:v_p1::text, 19, '0'))),
  row('venta_anulada', -20000.00, :fac)::text, 'anular una venta cobrada por el depósito genera el reverso');
select is((select monto from v_movimientos_fondos where clave = format('deposito:%s', lpad(:fac::text, 19, '0'))), 40000.00::numeric(12,2),
  'el depósito no cambia (el pasado no cambia)');
select anular_venta(:v_cf, 'Consumidor arrepentido');
select is((select array_agg(monto order by monto) from v_movimientos_fondos where venta_id = :v_cf), array[-20000.00, 20000.00]::numeric[],
  'consumidor final anulado: la venta y su reverso');

-- Factura con todo ya cobrado: se marca igual, sin movimiento; y una que se elimina
select id as fac2 from crear_factura_a(:emp, array[:v_pagada], public.fecha_local(now())) \gset
select lives_ok(format($$select marcar_factura_a_depositada(%s)$$, :fac2), 'una factura con todo cobrado se marca igual');
select is((select count(*)::int from v_movimientos_fondos where factura_a_id = :fac2 and origen = 'deposito'), 0,
  'sin movimiento de dinero (ya entró al vender)');
select id as fac3 from crear_factura_a(:emp2, array[:v_otra], public.fecha_local(now())) \gset
select is((select id from eliminar_factura_a(:fac3)), :fac3::bigint, 'eliminar_factura_a devuelve la factura quitada');
select is((select factura_a_id from ventas where id = :v_otra), null::bigint, 'y libera sus ventas');
select throws_ok(format($$select marcar_factura_a_depositada(%s)$$, :fac3), '22023', 'La factura no existe', 'ya no existe');

-- Factura cuyas ventas están todas anuladas: no se deposita
reset role;
select pg_temp.como(:'cajero');
select (registrar_venta(:turno, :servicio, 'transferencia', 'AN111AA', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp2, p_transferencia_pagada => false)).id as v_an \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'AN222BB', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp2, p_transferencia_pagada => false)).id as v_an2 \gset
select anular_venta(:v_an2, 'Cargada por error');
reset role;
select pg_temp.como(:'admin');
select id as fac4 from crear_factura_a(:emp2, array[:v_an], public.fecha_local(now())) \gset
select anular_venta(:v_an, 'x');
select throws_ok(format($$select marcar_factura_a_depositada(%s)$$, :fac4), 'P0001',
  'La factura no tiene ventas sin anular: no hay nada que depositar', 'sin ventas sin anular no hay depósito');
select throws_ok(format($$select crear_factura_a(%s, array[%s], public.fecha_local(now()))$$, :emp2, :v_an2), 'P0001',
  format('La venta #%s está anulada: no se puede facturar', :v_an2), 'una venta anulada no se factura');
reset role;

-- Cierre del turno: QR en la cuenta transferencia ----------------------------------------------------
select pg_temp.como(:'admin');
select cerrar_turno(:turno, efectivo_en_caja_de_turno(:turno), (select ventas_qr from v_turnos where id = :turno));
select is((select row(cuenta::text, origen, monto, turno_id, usuario_nombre)::text from v_movimientos_fondos
           where clave = format('cierre_qr:%s', lpad(:turno::text, 19, '0'))),
  row('transferencia', 'cierre_turno', 55000.00, :turno, 'Usuario admin@test.local')::text,
  'el cierre trae el QR del turno (20.000 + 20.000 + 15.000 de la mixta) a transferencia');
reset role;
-- Anulada con el turno ya cerrado: la marca anulada_tras_cierre (migración 67) decide el reverso, sin
-- tocar horas a mano.
select pg_temp.como(:'admin');
select anular_venta(:v_qr2, 'Después del cierre');
reset role;
select pg_temp.como(:'admin');
select is((select row(cuenta::text, monto)::text from v_movimientos_fondos where clave = format('venta_anulada:%s:qr', lpad(:v_qr2::text, 19, '0'))),
  row('transferencia', -20000.00)::text, 'una venta QR anulada después del cierre: reverso en transferencia');
select is((select array_agg(row((v ->> 'id')::bigint, (v ->> 'monto')::numeric, (v ->> 'anulada')::boolean)::text order by (v ->> 'id')::bigint)
           from detalle_movimiento_fondos(format('cierre_qr:%s', lpad(:turno::text, 19, '0'))) d, jsonb_array_elements(d -> 'ventas') v),
  array[row(:v_qr, 20000.00, false)::text, row(:v_qr2, 20000.00, true)::text, row(:v_mx, 15000.00, false)::text],
  'detalle del cierre de QR: las ventas QR del turno (la mixta, por su parte en QR; la anulada después, marcada)');
select is((select d -> 'turno' ->> 'caja_nombre' from detalle_movimiento_fondos(format('cierre_qr:%s', lpad(:turno::text, 19, '0'))) d),
  'Caja Test', 'el detalle trae el turno');
select is((select jsonb_array_length(d -> 'ventas') from detalle_movimiento_fondos(format('venta:%s:transferencia', lpad(:v_pagada::text, 19, '0'))) d),
  1, 'detalle de una venta: esa venta');
select is((select d -> 'ventas' from detalle_movimiento_fondos(
             (select clave from v_movimientos_fondos where origen = 'cierre_turno' and cuenta = 'efectivo' and turno_id = :turno)) d),
  '[]'::jsonb, 'detalle de un movimiento sin ventas: lista vacía');
select throws_ok($$select detalle_movimiento_fondos('no:existe')$$, '22023', 'El movimiento no existe', 'clave inexistente');
select throws_ok($$select detalle_movimiento_fondos(' ')$$, '22023', 'Elegí el movimiento', 'clave vacía');
select ok((select count(*) = count(distinct clave) from v_movimientos_fondos), 'la clave del libro sigue siendo única');
select ok((select bool_and(r.saldo = coalesce((select sum(f.monto) from v_movimientos_fondos f
                                                    where f.cuenta = r.cuenta and f.socio_id is not distinct from r.socio_id), 0))
           from resumen_fondos() r), 'los saldos son la suma del libro');
select is((select array_agg(cuenta::text order by cuenta) from resumen_fondos() where socio_id is null), array['efectivo', 'transferencia'],
  'resumen_fondos sigue con dos cuentas');
reset role;

-- transferencias_de_turno: turno cerrado para el cajero, inexistente para el admin, anon ----------
select pg_temp.como(:'cajero');
select throws_ok(format($$select * from transferencias_de_turno(%s)$$, :turno), 'P0001', null,
  'el cajero no ve las transferencias de un turno cerrado');
select throws_ok(format($$select * from detalle_movimiento_fondos('cierre_qr:%s')$$, lpad(:turno::text, 19, '0')), '42501', null,
  'el cajero no ve el detalle de Fondos');
reset role;
select pg_temp.como(:'admin');
select throws_ok($$select * from transferencias_de_turno(99999999)$$, '22023', 'El turno elegido no existe', 'turno inexistente');
reset role;
select pg_temp.como_anonimo();
select throws_ok(format($$select * from transferencias_de_turno(%s)$$, :turno), '42501', null, 'anon no ve transferencias');
reset role;

select * from finish();
rollback;
