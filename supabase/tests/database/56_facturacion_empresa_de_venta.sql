-- Migración 72: _facturacion_ventas devuelve la empresa de la venta (razón social, CUIT) y el cliente de
-- facturación activo con ese CUIT, para que la app Facturacion/ facture a la misma empresa sin cargarla
-- a mano.
begin;
\ir _helpers.psql
select plan(17);

select * from pg_temp.escenario() \gset
grant facturacion_app to postgres with inherit false, set true;
grant usage on schema extensions to facturacion_app;

-- Datos: una empresa que crea el cajero desde la caja y tres ventas (empresa, consumidor final, efectivo).
select pg_temp.como(:'cajero');
select id as empresa from crear_empresa('Transportes del Sur SA', '30-71111111-1') \gset
reset role;
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno \gset
reset role;
select pg_temp.como(:'cajero');
select (registrar_venta(:turno, :servicio, 'transferencia', 'EMP001', p_cliente_transferencia => 'empresa',
  p_empresa_id => :empresa, p_transferencia_pagada => false)).id as v_emp \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'CF0001',
  p_cliente_transferencia => 'consumidor_final')).id as v_cf \gset
select (registrar_venta(:turno, :servicio, 'efectivo', 'EFE001')).id as v_ef \gset
reset role;

-- Contrato y permisos ------------------------------------------------------------------------------------
select ok(pg_get_function_result('public._facturacion_ventas(text, date, date, uuid, bigint, integer, bigint)'::regprocedure)
    like '%emision_en_curso_estado text, cliente_transferencia text, empresa_id bigint, empresa_razon_social text, empresa_cuit text, empresa_cliente_id bigint, %',
  'las columnas nuevas van al final, después de las de antes');
select ok(has_function_privilege('facturacion_app', 'public._facturacion_ventas(text, date, date, uuid, bigint, integer, bigint)', 'execute'),
  'facturacion_app la ejecuta');
select ok(not has_function_privilege('authenticated', 'public._facturacion_ventas(text, date, date, uuid, bigint, integer, bigint)', 'execute')
      and not has_function_privilege('anon', 'public._facturacion_ventas(text, date, date, uuid, bigint, integer, bigint)', 'execute')
      and not has_function_privilege('service_role', 'public._facturacion_ventas(text, date, date, uuid, bigint, integer, bigint)', 'execute'),
  'authenticated, anon y service_role no la ejecutan');
select is(
  (select count(*)::int from pg_proc p where p.pronamespace = 'public'::regnamespace
     and p.proname like '\_facturacion\_%' and has_function_privilege('facturacion_app', p.oid, 'execute')),
  26, 'son 26 las RPC de la app (la 73 suma _facturacion_empresas)');

-- La empresa de la venta ---------------------------------------------------------------------------------
set local role facturacion_app;
select is((select row(cliente_transferencia, empresa_id, empresa_razon_social, empresa_cuit, empresa_cliente_id)::text
           from _facturacion_ventas('sin_facturar') where id = :v_emp),
  format('(empresa,%s,"Transportes del Sur SA",30711111111,)', :empresa),
  'venta de empresa: razón social y CUIT de la empresa, todavía sin cliente de facturación');
select is((select row(cliente_transferencia, empresa_id, empresa_cuit, empresa_cliente_id)::text
           from _facturacion_ventas('sin_facturar') where id = :v_cf),
  '(consumidor_final,,,)', 'transferencia de consumidor final: sin empresa');
select is((select row(cliente_transferencia, empresa_id, empresa_cliente_id)::text
           from _facturacion_ventas('sin_facturar') where id = :v_ef),
  '(,,)', 'venta en efectivo: sin cliente ni empresa');
select is((select medio from _facturacion_ventas('sin_facturar') where id = :v_emp), 'transferencia',
  'el medio sigue igual');

-- Un cliente de facturación con otro CUIT no se asocia.
select (_facturacion_guardar_cliente(null, '{"nombre": "Otro SRL", "doc_tipo": 80, "doc_nro": "30800000005",
  "condicion_iva_id": 1}', :'admin')).id as otro \gset
select is((select empresa_cliente_id from _facturacion_ventas('sin_facturar') where id = :v_emp), null,
  'un cliente con otro CUIT no es el de la empresa');

-- Cargada la empresa como cliente (mismo CUIT), la venta lo trae.
select (_facturacion_guardar_cliente(null, '{"nombre": "Transportes del Sur SA", "doc_tipo": 80,
  "doc_nro": "30-71111111-1", "condicion_iva_id": 1}', :'admin')).id as cliente \gset
select is((select empresa_cliente_id from _facturacion_ventas('sin_facturar') where id = :v_emp), :cliente::bigint,
  'con el cliente cargado con el mismo CUIT, la venta trae su id');
select is((select count(*)::int from _facturacion_ventas('sin_facturar') where id = :v_emp), 1,
  'la venta aparece una sola vez');
select is((select empresa_cliente_id from _facturacion_ventas('sin_facturar') where id = :v_cf), null,
  'la de consumidor final sigue sin cliente');

-- Un cliente desactivado no se propone.
select _facturacion_guardar_cliente(:cliente, '{"activo": false}', :'admin');
select is((select empresa_cliente_id from _facturacion_ventas('sin_facturar') where id = :v_emp), null,
  'un cliente desactivado no se propone');
select _facturacion_guardar_cliente(:cliente, '{"activo": true}', :'admin');
reset role;

-- La razón social es la actual de la empresa.
update empresas set razon_social = 'Transportes del Sur S.A.' where id = :empresa;
set local role facturacion_app;
select is((select empresa_razon_social from _facturacion_ventas('sin_facturar') where id = :v_emp),
  'Transportes del Sur S.A.', 'muestra la razón social actual de la empresa');

-- También en las facturadas y en las de NC pendiente (mismas columnas).
select is((select count(*)::int from _facturacion_ventas('facturadas') where empresa_id is not null), 0,
  'facturadas: todavía ninguna');
select lives_ok($$select * from _facturacion_ventas('nc_pendiente')$$, 'nc_pendiente sigue andando');
select is((select empresa_cliente_id from _facturacion_ventas('sin_facturar') where id = :v_emp), :cliente::bigint,
  'reactivado, vuelve a proponerse');
reset role;

select * from finish();
rollback;
