-- Migración 73: la factura de ARCA de las ventas de una empresa queda en "Facturas A" (facturas_a) para
-- que el admin marque el depósito; _facturacion_preparar controla las ventas de empresa; las facturas A
-- emitidas en ARCA no cambian sus ventas, número ni fecha; _facturacion_empresas y el filtro por empresa
-- de _facturacion_ventas; al pasar a producción se limpian las de homologación.
begin;
\ir _helpers.psql
select plan(45);

select * from pg_temp.escenario() \gset
grant facturacion_app to postgres with inherit false, set true;
grant usage on schema extensions to facturacion_app;
grant execute on function public.fecha_local(timestamptz) to facturacion_app;

-- Empresas, clientes de facturación y ventas -------------------------------------------------------------
select pg_temp.como(:'cajero');
select id as e1 from crear_empresa('Transportes del Sur SA', '30-71111111-1') \gset
select id as e2 from crear_empresa('Otra Empresa SRL', '30-80000000-5') \gset
reset role;
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno \gset
reset role;
select pg_temp.como(:'cajero');
select (registrar_venta(:turno, :servicio, 'transferencia', 'EMP001', p_cliente_transferencia => 'empresa',
  p_empresa_id => :e1, p_transferencia_pagada => false)).id as a1 \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'EMP002', p_cliente_transferencia => 'empresa',
  p_empresa_id => :e1, p_transferencia_pagada => false)).id as a2 \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'EMP003', p_cliente_transferencia => 'empresa',
  p_empresa_id => :e1, p_transferencia_pagada => true)).id as a3 \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'EMP004', p_cliente_transferencia => 'empresa',
  p_empresa_id => :e1, p_transferencia_pagada => false)).id as a4 \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'EMP005', p_cliente_transferencia => 'empresa',
  p_empresa_id => :e1, p_transferencia_pagada => false)).id as a5 \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'OTR001', p_cliente_transferencia => 'empresa',
  p_empresa_id => :e2, p_transferencia_pagada => false)).id as b1 \gset
select (registrar_venta(:turno, :servicio, 'efectivo', 'CF0001')).id as cf \gset
reset role;

set local role facturacion_app;
select _facturacion_guardar_config(jsonb_build_object('cuit', '30-71234567-1', 'razon_social', 'VTV Test SA',
  'domicilio', 'Ruta 3 km 10', 'iibb', '901-123456-7', 'inicio_actividades', '2020-01-01',
  'punto_venta', '3'), :'admin');
select (_facturacion_guardar_cliente(null, '{"nombre": "Transportes del Sur SA", "doc_tipo": 80,
  "doc_nro": "30711111111", "condicion_iva_id": 1}', :'admin')).id as c1 \gset
select (_facturacion_guardar_cliente(null, '{"nombre": "Otra Empresa SRL", "doc_tipo": 80,
  "doc_nro": "30800000005", "condicion_iva_id": 1}', :'admin')).id as c2 \gset
reset role;

-- Contrato y permisos ------------------------------------------------------------------------------------
select is(
  (select count(*)::int from pg_proc p where p.pronamespace = 'public'::regnamespace
     and p.proname like '\_facturacion\_%' and has_function_privilege('facturacion_app', p.oid, 'execute')),
  26, 'la app ejecuta 26 RPC (se suma _facturacion_empresas)');
select ok(not has_function_privilege('authenticated', 'public._facturacion_empresas(text, bigint)', 'execute')
      and not has_function_privilege('service_role', 'public._facturacion_empresas(text, bigint)', 'execute'),
  '_facturacion_empresas: solo la app');
select ok(not has_function_privilege('facturacion_app', 'public._facturacion_factura_a_de_emision(bigint)', 'execute')
      and not has_function_privilege('authenticated', 'public._facturacion_factura_a_de_emision(bigint)', 'execute'),
  'la interna que crea la factura A no la ejecuta nadie más que las RPC');
select ok(pg_get_function_result('public._facturacion_ventas(text, date, date, uuid, bigint, integer, bigint)'::regprocedure)
    like '%empresa_cliente_id bigint, factura_a_id bigint, factura_a_numero text, factura_a_depositada boolean)',
  '_facturacion_ventas: las columnas de la factura A al final');

-- Estado de las empresas -------------------------------------------------------------------------------
set local role facturacion_app;
select is((select row(sin_facturar_cantidad, pendientes_cantidad, cliente_id, facturas_cantidad, facturas)::text
           from _facturacion_empresas() where id = :e1),
  format('(5,4,%s,0,)', :c1), 'Transportes: 5 ventas sin facturar, 4 sin cobrar, su cliente, sin facturas');
select is((select count(*)::int from _facturacion_empresas('otra')), 1, 'busca por razón social');
select is((select id from _facturacion_empresas('3071111')), :e1::bigint, 'busca por CUIT');
select is((select array_agg(id order by id) from _facturacion_ventas('sin_facturar', p_empresa_id => :e1)),
  array[:a1, :a2, :a3, :a4, :a5]::bigint[], 'filtra las ventas por empresa');
select throws_ok(format($$select _facturacion_empresas(repeat('x', 201))$$), '22023', null, 'búsqueda demasiado larga');

-- Preparar: ventas de empresa ---------------------------------------------------------------------------
select throws_ok(format('select _facturacion_preparar(array[%s, %s], %s, null, %L)', :a1, :b1, :c1, :'admin'),
  'P0001', 'Elegiste ventas de distintas empresas (o mezcladas con ventas sin empresa): cada factura va a un solo cliente, facturá una empresa por vez',
  'no mezcla empresas');
select throws_ok(format('select _facturacion_preparar(array[%s, %s], %s, null, %L)', :a1, :cf, :c1, :'admin'),
  'P0001', null, 'no mezcla ventas de empresa con otras');
select throws_ok(format('select _facturacion_preparar(array[%s], null, null, %L)', :a1, :'admin'),
  'P0001', 'Estas ventas son de Transportes del Sur SA (CUIT 30-71111111-1): facturalas a esa empresa, con su CUIT',
  'una venta de empresa no va a consumidor final');
select throws_ok(format('select _facturacion_preparar(array[%s], %s, null, %L)', :a1, :c2, :'admin'),
  'P0001', null, 'ni a un cliente con otro CUIT');

-- Emitida: queda en Facturas A --------------------------------------------------------------------------
select (_facturacion_preparar(array[:a1, :a2], :c1, 'A', :'admin') ->> 'id')::bigint as f1 \gset
select _facturacion_tomar(:f1, :'admin');
select _facturacion_registrar_numero(:f1, 1, fecha_local(now()));
select is(_facturacion_autorizar(:f1, 1, fecha_local(now()), '75123456789012', fecha_local(now()) + 10) ->> 'estado',
  'autorizada', 'factura A autorizada');
reset role;
select id as fa1 from facturas_a where emision_id = :f1 \gset
select is((select row(empresa_id, numero, fecha = fecha_local(now()), creada_por, emision_cae, emision_ambiente,
                      depositada_en)::text from facturas_a where id = :fa1),
  row(:e1::bigint, 'A 00003-00000001', true, :'admin'::uuid, '75123456789012', 'homologacion',
      null::timestamptz)::text,
  'la factura A tiene el número de ARCA, la empresa y quién la emitió, sin depositar');
select is((select array_agg(id order by id) from ventas where factura_a_id = :fa1), array[:a1, :a2]::bigint[],
  'con las dos ventas');
select pg_temp.como(:'admin');
select is((select row(estado, cantidad_ventas, emision_id, emision_ambiente)::text from v_facturas_a where id = :fa1),
  row('pendiente', 2, :f1::bigint, 'homologacion')::text, 'el admin la ve pendiente, con la emisión');
reset role;

set local role facturacion_app;
select is((select row(factura_a_id, factura_a_numero, factura_a_depositada)::text
           from _facturacion_ventas('facturadas', p_empresa_id => :e1) where id = :a1),
  row(:fa1::bigint, 'A 00003-00000001', false)::text, 'la venta facturada trae su factura A');
select is((select row(sin_facturar_cantidad, facturas_cantidad, jsonb_array_length(facturas),
                      facturas -> 0 ->> 'estado', (facturas -> 0 ->> 'emision_id')::bigint)::text
           from _facturacion_empresas(p_empresa_id => :e1)),
  row(3, 1, 1, 'pendiente', :f1::bigint)::text, 'el estado de la empresa: 3 sin facturar y la factura pendiente');
reset role;

-- El admin no cambia lo que emitió ARCA, pero marca el depósito ---------------------------------------
select pg_temp.como(:'admin');
select throws_ok(format('select fijar_ventas_factura_a(%s, array[%s]::bigint[])', :fa1, :a1), 'P0001',
  'La factura A 00003-00000001 se emitió en ARCA desde la facturación: sus ventas no se cambian', 'no cambia sus ventas');
select throws_ok(format('select eliminar_factura_a(%s)', :fa1), 'P0001', null, 'no se elimina');
select throws_ok(format($$select actualizar_factura_a(%s, fecha_local(now()), 'otro número')$$, :fa1), 'P0001', null,
  'no cambia el número');
select throws_ok(format($$select actualizar_factura_a(%s, fecha_local(now()) - 1, 'A 00003-00000001')$$, :fa1),
  'P0001', null, 'ni la fecha');
select is((actualizar_factura_a(:fa1, fecha_local(now()), 'A 00003-00000001', 'Se manda por mail')).nota,
  'Se manda por mail', 'la nota sí');
select is((marcar_factura_a_depositada(:fa1)).depositada_en is not null, true, 'marca el depósito');
select is((select estado from v_facturas_a where id = :fa1), 'pagada', 'y queda pagada');
select is((select count(*)::int from ventas where id in (:a1, :a2) and cobrada_en is not null and cobro_factura_a_id = :fa1),
  2, 'el depósito cobró las dos ventas');
reset role;
set local role facturacion_app;
select is((select facturas -> 0 ->> 'estado' from _facturacion_empresas(p_empresa_id => :e1)), 'pagada',
  'la app la ve pagada');
reset role;

-- Una factura A cargada a mano: se completa al emitirla con todas sus ventas ----------------------------
select pg_temp.como(:'admin');
select (crear_factura_a(:e1, array[:a3], fecha_local(now()))).id as fa_mano \gset
select (crear_factura_a(:e1, array[:a4, :a5], fecha_local(now()), 'X-1')).id as fa_dos \gset
reset role;
set local role facturacion_app;
select throws_ok(format('select _facturacion_preparar(array[%s], %s, null, %L)', :a4, :c1, :'admin'), 'P0001',
  format('La factura A N° %s de Transportes del Sur SA (cargada por el administrador) tiene más ventas: elegilas todas y facturalas en una sola factura', :fa_dos),
  'no parte una factura A cargada a mano');
select throws_ok(format('select _facturacion_preparar(array[%s, %s], %s, null, %L)', :a3, :a4, :c1, :'admin'), 'P0001',
  null, 'ni mezcla ventas de dos facturas A');
select (_facturacion_preparar(array[:a3], :c1, null, :'admin') ->> 'id')::bigint as f2 \gset
select _facturacion_tomar(:f2, :'admin');
select _facturacion_registrar_numero(:f2, 2, fecha_local(now()));
select _facturacion_autorizar(:f2, 2, fecha_local(now()), '75123456789013', fecha_local(now()) + 10);
reset role;
select is((select row(emision_id, numero, emision_cae)::text from facturas_a where id = :fa_mano),
  row(:f2::bigint, 'A 00003-00000002', '75123456789013')::text,
  'la factura A cargada a mano se completa con la de ARCA');
select is((select count(*)::int from facturas_a where empresa_id = :e1), 3, 'no se crea otra');
select is(_facturacion_factura_a_de_emision(:f2), :fa_mano::bigint, 'volver a llamarla no cambia nada');

-- Las dos ventas de la otra factura A, juntas: también se completa.
set local role facturacion_app;
select (_facturacion_preparar(array[:a4, :a5], :c1, null, :'admin') ->> 'id')::bigint as f3 \gset
select _facturacion_tomar(:f3, :'admin');
select _facturacion_registrar_numero(:f3, 3, fecha_local(now()));
select _facturacion_autorizar(:f3, 3, fecha_local(now()), '75123456789014', fecha_local(now()) + 10);
reset role;
select is((select row(emision_id, numero)::text from facturas_a where id = :fa_dos),
  row(:f3::bigint, 'A 00003-00000003')::text, 'la de dos ventas también');

-- Una venta que no es de empresa no crea factura A.
set local role facturacion_app;
select (_facturacion_preparar(array[:cf], null, null, :'admin') ->> 'id')::bigint as f4 \gset
select _facturacion_tomar(:f4, :'admin');
select _facturacion_registrar_numero(:f4, 1, fecha_local(now()));
select is(_facturacion_autorizar(:f4, 1, fecha_local(now()), '75123456789015', fecha_local(now()) + 10) ->> 'estado',
  'autorizada', 'factura B a consumidor final');
reset role;
select is((select count(*)::int from facturas_a where emision_id = :f4), 0, 'sin factura A');
select is((select factura_a_id from ventas where id = :cf), null, 'la venta sigue sin factura A');

-- Una venta anulada mientras se enviaba queda en la factura A (sin sumar), como en las cargadas a mano.
select pg_temp.como(:'cajero');
select (registrar_venta(:turno, :servicio, 'transferencia', 'OTR002', p_cliente_transferencia => 'empresa',
  p_empresa_id => :e2, p_transferencia_pagada => false)).id as b2 \gset
reset role;
set local role facturacion_app;
select (_facturacion_preparar(array[:b1, :b2], :c2, null, :'admin') ->> 'id')::bigint as f5 \gset
select _facturacion_tomar(:f5, :'admin');
reset role;
select pg_temp.como(:'admin');
select anular_venta(:b2, 'Se cobró mal');
reset role;
set local role facturacion_app;
select _facturacion_registrar_numero(:f5, 4, fecha_local(now()));
select _facturacion_autorizar(:f5, 4, fecha_local(now()), '75123456789016', fecha_local(now()) + 10);
reset role;
select pg_temp.como(:'admin');
select is((select row(empresa_id, cantidad_ventas, cantidad_anuladas, estado)::text from v_facturas_a where emision_id = :f5),
  row(:e2::bigint, 1, 1, 'pendiente')::text, 'la anulada queda en la factura A sin sumar');
reset role;

-- Pasar a producción: las de homologación sin depositar se borran; la depositada queda sin número ----
set local role facturacion_app;
select is(_facturacion_cambiar_ambiente('produccion', 'Las facturas tendrán validez fiscal', :'admin') ->> 'ambiente',
  'produccion', 'pasa a producción');
reset role;
select is((select count(*)::int from facturas_a where id in (:fa_mano, :fa_dos) or emision_id = :f5), 0,
  'las facturas A de homologación sin depositar se borraron');
select is((select count(*)::int from ventas where id in (:a3, :a4, :a5, :b1, :b2) and factura_a_id is not null), 0,
  'y sus ventas quedaron libres');
select is((select row(emision_id, emision_cae, emision_ambiente, numero, depositada_en is not null)::text
           from facturas_a where id = :fa1),
  row(null::bigint, null::text, null::text, null::text, true)::text,
  'la depositada queda como cargada a mano, sin número');
select is((select array_agg(id order by id) from ventas where factura_a_id = :fa1), array[:a1, :a2]::bigint[],
  'con sus ventas cobradas');

-- En producción, facturar juntas las ventas de la depositada la completa con el número real.
set local role facturacion_app;
select (_facturacion_preparar(array[:a1, :a2], :c1, null, :'admin') ->> 'id')::bigint as f6 \gset
select _facturacion_tomar(:f6, :'admin');
select _facturacion_registrar_numero(:f6, 1, fecha_local(now()));
select _facturacion_autorizar(:f6, 1, fecha_local(now()), '75123456789017', fecha_local(now()) + 10);
reset role;
select is((select row(emision_id, emision_ambiente, numero)::text from facturas_a where id = :fa1),
  row(:f6::bigint, 'produccion', 'A 00003-00000001')::text,
  'en producción la depositada recibe el número real');
select is((select count(*)::int from facturas_a where empresa_id = :e1), 1, 'Transportes tiene una sola factura A');

select * from finish();
rollback;
