-- Migración 68: correcciones de la auditoría de seguridad de las migraciones 64 a 67.
begin;
\ir _helpers.psql
select plan(36);

select * from pg_temp.escenario() \gset
select pg_temp.crear_usuario('cajero2@test.local') as cajero2 \gset

select pg_temp.como(:'admin');
insert into empresas (razon_social, cuit) values ('Transportes del Sur SA', '30712345671') returning id as emp \gset
reset role;

-- 1. ventas_transferencia_de_turno ------------------------------------------------------------------
select ok(has_function_privilege('authenticated', 'public.ventas_transferencia_de_turno(bigint)', 'execute')
  and not has_function_privilege('anon', 'public.ventas_transferencia_de_turno(bigint)', 'execute'),
  'ventas_transferencia_de_turno: authenticated (exige admin), anon no');

select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'EM111AA', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_pend \gset
select (registrar_venta(:turno, :servicio, 'qr', 'QR111AA')).id as v_qr \gset
reset role;
select pg_temp.como(:'cajero2');
select (registrar_venta(:turno, :servicio, 'transferencia', 'CF111AA', p_cliente_transferencia => 'consumidor_final')).id as v_cf \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'EM222BB', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => true)).id as v_pag \gset
select anular_venta(:v_pag, 'Era en efectivo');
reset role;

select pg_temp.como(:'admin');
select is((select array_agg(row(id, patente, cliente, empresa_razon_social, pendiente, usuario_nombre, anulada)::text order by creado_en, id)
           from ventas_transferencia_de_turno(:turno)),
  array[row(:v_pend, 'EM111AA', 'empresa', 'Transportes del Sur SA', true, 'Usuario cajero@test.local', false)::text,
        row(:v_cf, 'CF111AA', 'consumidor_final', null, false, 'Usuario cajero2@test.local', false)::text,
        row(:v_pag, 'EM222BB', 'empresa', 'Transportes del Sur SA', false, 'Usuario cajero2@test.local', true)::text],
  'cada transferencia del turno (sin el QR), en orden, con quién la registró, si está pendiente y si se anuló');
select is((select row(precio, servicio_nombre, empresa_id, cobrada_en is not null, cobrada_por = :'cajero2', cobrada_por_nombre, factura_a_id)::text
           from ventas_transferencia_de_turno(:turno) where id = :v_cf),
  row(20000.00, 'Servicio Test', null, true, true, 'Usuario cajero2@test.local', null)::text,
  'precio, servicio, quién cobró y sin factura');
select id as fac from crear_factura_a(:emp, array[:v_pend], public.fecha_local(now()), '0001-00000033') \gset
select is((select row(factura_a_id, factura_numero, factura_depositada)::text from ventas_transferencia_de_turno(:turno) where id = :v_pend),
  row(:fac, '0001-00000033', false)::text, 'con la factura A (sin depositar)');
select cerrar_turno(:turno, efectivo_en_caja_de_turno(:turno), (select ventas_qr from v_turnos where id = :turno));
select is((select count(*)::int from ventas_transferencia_de_turno(:turno)), 3, 'también de un turno cerrado');
select throws_ok('select * from ventas_transferencia_de_turno(null)', '22023', 'Elegí el turno', 'sin turno');
select throws_ok('select * from ventas_transferencia_de_turno(99999999)', '22023', 'El turno elegido no existe', 'turno inexistente');
reset role;
select pg_temp.como(:'cajero');
select throws_ok(format('select * from ventas_transferencia_de_turno(%s)', :turno), '42501', null, 'el cajero no la ve');
reset role;
select pg_temp.como_anonimo();
select throws_ok(format('select * from ventas_transferencia_de_turno(%s)', :turno), '42501', null, 'anon tampoco');
reset role;

-- 6. anular_venta de una venta cobrada por un depósito -----------------------------------------------
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno2 \gset
select (registrar_venta(:turno2, :servicio, 'transferencia', 'DE111AA', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_dep \gset
select (registrar_venta(:turno2, :servicio, 'transferencia', 'DE222BB', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_dep2 \gset
select (registrar_venta(:turno2, :servicio, 'transferencia', 'DE333CC', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => true)).id as v_pagada_al_vender \gset
reset role;
select pg_temp.como(:'admin');
select id as fac2 from crear_factura_a(:emp, array[:v_dep, :v_dep2], public.fecha_local(now())) \gset
select marcar_factura_a_depositada(:fac2);
reset role;
select pg_temp.como(:'cajero');
select throws_ok(format($$select anular_venta(%s, 'Me equivoqué')$$, :v_dep), '42501',
  'Esta venta ya se cobró con el depósito de una factura A: la anula el administrador',
  'el cajero no anula una venta cobrada por un depósito');
select is((select anulada from ventas where id = :v_dep), false, 'y no quedó anulada');
select lives_ok(format($$select anular_venta(%s, 'Me equivoqué')$$, :v_pagada_al_vender),
  'una transferencia cobrada al vender (sin depósito) la sigue anulando el cajero');
reset role;
select pg_temp.como(:'admin');
select lives_ok(format($$select anular_venta(%s, 'Error de carga')$$, :v_dep), 'el admin sí la anula');
select is((select anulada from ventas where id = :v_dep), true, 'anulada por el admin');
reset role;

-- 2. Storage: sin UPDATE; DELETE solo de lo que no se usa ------------------------------------------
select is((select count(*)::int from pg_policies where schemaname = 'storage' and tablename = 'objects'
             and policyname like 'facturas-a%' and cmd = 'UPDATE'), 0, 'no hay política UPDATE en facturas-a');
insert into storage.objects (bucket_id, name) values
  ('facturas-a', 'empresa/' || :emp || '/vieja.pdf'), ('facturas-a', 'empresa/' || :emp || '/nueva.pdf'),
  ('facturas-a', 'empresa/' || :emp || '/suelta.pdf'), ('facturas-a', 'empresa/' || :emp || '/comprobante.pdf');
select pg_temp.como(:'admin');
select adjuntar_archivo_factura_a(:fac, 'empresa/' || :emp || '/vieja.pdf');
select adjuntar_comprobante_factura_a(:fac2, 'empresa/' || :emp || '/comprobante.pdf');
-- La API de Storage habilita el DELETE así (storage.protect_delete); acá se hace igual.
set local storage.allow_delete_query = 'true';
update storage.objects set name = name || '.x' where bucket_id = 'facturas-a';
reset role;
select is((select count(*)::int from storage.objects where bucket_id = 'facturas-a'
             and name like 'empresa/' || :emp || '/%.x'), 0,
  'el admin no reemplaza ni mueve archivos (sin política UPDATE)');
select pg_temp.como(:'admin');
set local storage.allow_delete_query = 'true';
delete from storage.objects where bucket_id = 'facturas-a' and name = 'empresa/' || :emp || '/vieja.pdf';
delete from storage.objects where bucket_id = 'facturas-a' and name = 'empresa/' || :emp || '/comprobante.pdf';
reset role;
select is((select count(*)::int from storage.objects where bucket_id = 'facturas-a'
           and name in ('empresa/' || :emp || '/vieja.pdf', 'empresa/' || :emp || '/comprobante.pdf')), 2,
  'el archivo y el comprobante en uso no se borran');
select pg_temp.como(:'admin');
set local storage.allow_delete_query = 'true';
delete from storage.objects where bucket_id = 'facturas-a' and name = 'empresa/' || :emp || '/suelta.pdf';
reset role;
select is((select count(*)::int from storage.objects where bucket_id = 'facturas-a' and name = 'empresa/' || :emp || '/suelta.pdf'), 0,
  'uno suelto sí se borra');
-- Reemplazo como lo hace la UI: sube el nuevo, la RPC deja de usar el viejo y recién ahí se borra.
select pg_temp.como(:'admin');
select is((select archivo_path from adjuntar_archivo_factura_a(:fac, 'empresa/' || :emp || '/nueva.pdf')),
  'empresa/' || :emp || '/nueva.pdf', 'la factura pasa al archivo nuevo');
set local storage.allow_delete_query = 'true';
delete from storage.objects where bucket_id = 'facturas-a' and name = 'empresa/' || :emp || '/vieja.pdf';
reset role;
select is((select array_agg(name order by name) from storage.objects where bucket_id = 'facturas-a'
             and name like 'empresa/' || :emp || '/%.pdf' and name <> 'empresa/' || :emp || '/comprobante.pdf'),
  array['empresa/' || :emp || '/nueva.pdf'], 'el viejo, que ya no se usa, se borró; el nuevo queda');
select pg_temp.como(:'cajero');
set local storage.allow_delete_query = 'true';
delete from storage.objects where bucket_id = 'facturas-a';
reset role;
select is((select count(*)::int from storage.objects where bucket_id = 'facturas-a'
             and name like 'empresa/' || :emp || '/%'), 2, 'el cajero no borra nada');
update perfiles set activo = false where id = :'cajero2';
reset all;

-- 4. empresas sin caracteres de control -----------------------------------------------------------------
select pg_temp.como(:'admin');
select throws_ok(format('insert into empresas (razon_social, cuit) values (%L, %L)', E'Raz\u0001on', '30500000003'),
  '22023', 'La razón social tiene caracteres que no se pueden guardar: escribila de nuevo sin pegarla', 'razón social con control');
select lives_ok(format('insert into empresas (razon_social, cuit) values (%L, %L)', E'Logística\tNorte\nSA', '30500000003'),
  'tabulación y salto de línea en la razón social se vuelven espacios');
select is((select razon_social from empresas where cuit = '30500000003'), 'Logística Norte SA', 'como siempre');
select throws_ok(format('update empresas set telefono = %L where id = %s', E'351\t555', :emp),
  '22023', 'El teléfono tiene caracteres que no se pueden guardar: escribilo de nuevo sin pegarlo', 'teléfono con tabulación');
select throws_ok(format('update empresas set email = %L where id = %s', E'pa\u0001gos@sur.com', :emp),
  '22023', 'El email tiene caracteres que no se pueden guardar: escribilo de nuevo sin pegarlo', 'email con control');
select throws_ok(format('update empresas set nota = %L where id = %s', E'Llamar\ta la tarde', :emp),
  '22023', 'La nota tiene caracteres que no se pueden guardar (solo se admiten saltos de línea)', 'nota con tabulación');
select throws_ok(format('update empresas set nota = %L where id = %s', E'Llamar\u0085antes', :emp),
  '22023', 'La nota tiene caracteres que no se pueden guardar (solo se admiten saltos de línea)', 'nota con un control C1');
select lives_ok(format('update empresas set nota = %L where id = %s', E'Línea 1\r\nLínea 2\rLínea 3', :emp),
  'la nota admite saltos de línea');
select is((select nota from empresas where id = :emp), E'Línea 1\nLínea 2\nLínea 3', 'guardados como \n');
reset role;
-- Los CHECK son la garantía aunque se saltee la normalización.
alter table empresas disable trigger empresas_normalizar;
select throws_ok(format('update empresas set razon_social = %L where id = %s', E'A\tB', :emp), '23514', null, 'CHECK de la razón social');
select throws_ok(format('update empresas set telefono = %L where id = %s', E'1\n2', :emp), '23514', null, 'CHECK del teléfono');
select throws_ok(format('update empresas set email = %L where id = %s', E'a\u0001@b.com', :emp), '23514', null, 'CHECK del email');
select throws_ok(format('update empresas set nota = %L where id = %s', E'a\tb', :emp), '23514', null, 'CHECK de la nota');
select lives_ok(format('update empresas set nota = %L where id = %s', E'a\nb', :emp), 'el CHECK de la nota deja el salto de línea');
alter table empresas enable trigger empresas_normalizar;

-- 7. service_role --------------------------------------------------------------------------------------
select ok(not has_table_privilege('service_role', 'public.empresas', 'truncate')
  and not has_table_privilege('service_role', 'public.empresas', 'references')
  and not has_table_privilege('service_role', 'public.empresas', 'trigger')
  and not has_table_privilege('service_role', 'public.facturas_a', 'truncate')
  and not has_table_privilege('service_role', 'public.facturas_a', 'references')
  and not has_table_privilege('service_role', 'public.facturas_a', 'trigger'),
  'service_role sin TRUNCATE, REFERENCES ni TRIGGER sobre empresas y facturas_a');

select * from finish();
rollback;
