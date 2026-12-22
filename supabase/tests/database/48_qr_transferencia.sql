-- Migración 64: medios efectivo | qr | transferencia, empresas, cobro de las transferencias y reportes
-- por medio. (El paso de los datos viejos —transferencia → qr— se verificó aplicando la migración sobre
-- una base con datos de la 63: después de la 64 ya no se puede escribir una "transferencia" vieja.)
begin;
\ir _helpers.psql
select plan(61);

select * from pg_temp.escenario() \gset
select pg_temp.crear_usuario('cajero2@test.local') as cajero2 \gset

-- Tipos y esquema ------------------------------------------------------------------------------------
select is((select array_agg(enumlabel::text order by enumsortorder) from pg_enum where enumtypid = 'public.medio_pago'::regtype),
  array['efectivo', 'qr', 'transferencia'], 'medio_pago: efectivo, qr y transferencia');
select is((select array_agg(enumlabel::text order by enumsortorder) from pg_enum where enumtypid = 'public.cuenta_fondos'::regtype),
  array['efectivo', 'transferencia'], 'cuenta_fondos sigue con dos cuentas (QR y transferencia van a transferencia)');
select is((select array_agg(enumlabel::text order by enumsortorder) from pg_enum where enumtypid = 'public.cliente_transferencia'::regtype),
  array['consumidor_final', 'empresa'], 'cliente_transferencia: consumidor final o empresa');
select is((select count(*)::int from pg_type where typnamespace = 'public'::regnamespace and typname like '%sin_qr%'), 0,
  'no quedan los tipos viejos');
select has_column('public', 'turnos', 'total_qr', 'turnos guarda la foto del QR');
select has_column('public', 'turnos', 'cerrado_por', 'turnos guarda quién cerró');
select hasnt_function('public', 'registrar_venta',
  array['bigint', 'bigint', 'medio_pago', 'text', 'jsonb', 'bigint', 'numeric', 'boolean', 'boolean', 'bigint'],
  'la firma anterior de registrar_venta ya no existe');
select ok(has_column_privilege('authenticated', 'public.ventas', 'cobrada_en', 'select')
  and has_column_privilege('authenticated', 'public.ventas', 'cliente_transferencia', 'select')
  and has_column_privilege('authenticated', 'public.ventas', 'empresa_id', 'select')
  and has_column_privilege('authenticated', 'public.ventas', 'factura_a_id', 'select')
  and not has_column_privilege('authenticated', 'public.ventas', 'cobrada_en', 'update'),
  'las columnas de cobro de ventas se leen (con la RLS de siempre) y no se escriben');

-- Empresas (CRUD del admin) ---------------------------------------------------------------------------
select pg_temp.como(:'admin');
insert into empresas (razon_social, cuit, telefono, email) values ('  Transportes   del  Sur SA ', '30-71234567-1', ' ', 'pagos@sur.com.ar')
  returning id as emp \gset
select is((select row(razon_social, cuit, telefono, email, activa)::text from empresas where id = :emp),
  row('Transportes del Sur SA', '30712345671', null, 'pagos@sur.com.ar', true)::text,
  'la empresa se guarda normalizada (razón social, CUIT solo dígitos, opcionales vacíos = NULL)');
insert into empresas (razon_social, cuit) values ('Logística Norte', '30500000003') returning id as emp2 \gset
insert into empresas (razon_social, cuit, activa) values ('Inactiva SRL', '30699999993', false) returning id as emp_off \gset
select throws_ok($$insert into empresas (razon_social, cuit) values ('TRANSPORTES DEL SUR SA', '30700000016')$$,
  '23505', null, 'la razón social es única sin distinguir mayúsculas');
select throws_ok($$insert into empresas (razon_social, cuit) values ('Otra', '30-71234567-1')$$,
  '23505', null, 'el CUIT es único');
select throws_ok($$insert into empresas (razon_social, cuit) values ('Otra', '30712345670')$$,
  '23514', null, 'un CUIT con dígito verificador inválido se rechaza');
select throws_ok(format($$insert into empresas (razon_social, cuit) values (%L, '30700000016')$$, repeat('x', 201)),
  '23514', null, 'razón social de más de 200 caracteres');
select throws_ok($$insert into empresas (razon_social, cuit, email) values ('Otra', '30700000016', 'no-es-email')$$,
  '23514', null, 'email inválido');
reset role;

select pg_temp.como(:'cajero');
select is((select count(*)::int from empresas), 0, 'el cajero no lee la tabla de empresas (solo por RPC)');
select throws_ok($$insert into empresas (razon_social, cuit) values ('Del cajero', '30700000016')$$,
  '42501', null, 'el cajero no crea empresas');
reset role;
select pg_temp.como_anonimo();
select throws_ok('select * from empresas', '42501', null, 'anon no lee empresas');
reset role;

-- Venta por transferencia: consumidor final, empresa pagada y empresa pendiente ----------------------
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'CF111AA', p_cliente_transferencia => 'consumidor_final')).id as v_cf \gset
select is((select row(medio_pago, cliente_transferencia, empresa_id, cobrada_en is not null, cobrada_por = :'cajero')::text from ventas where id = :v_cf),
  row('transferencia', 'consumidor_final', null, true, true)::text,
  'consumidor final: queda cobrada en el momento por quien vendió');
select is((select array_agg(row(medio, monto)::text) from venta_pagos where venta_id = :v_cf),
  array[row('transferencia', 20000.00)::text], 'la transferencia se cobra entera');
select (registrar_venta(:turno, :servicio, 'transferencia', 'EM111AA', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => true)).id as v_pagada \gset
select is((select row(cliente_transferencia, empresa_id, cobrada_en = creado_en)::text from ventas where id = :v_pagada),
  row('empresa', :emp, true)::text, 'empresa que ya depositó: cobrada al vender (cobrada_en = creado_en)');
select (registrar_venta(:turno, :servicio, 'transferencia', 'EM222BB', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_pend \gset
select is((select row(cliente_transferencia, empresa_id, cobrada_en, cobrada_por)::text from ventas where id = :v_pend),
  row('empresa', :emp, null, null)::text, 'empresa pendiente: sin cobrar');
select (registrar_venta(:turno, :servicio, 'qr', 'QR111AA')).id as v_qr \gset
select (registrar_venta(:turno, :servicio, null, 'MX111AA',
  p_pagos => '[{"medio":"efectivo","monto":5000},{"medio":"qr","monto":15000}]')).id as v_mx \gset
select is((select row(medio_pago, cliente_transferencia, cobrada_en)::text from ventas where id = :v_qr),
  row('qr', null, null)::text, 'una venta por QR no lleva cliente ni cobro');
select is((select count(*)::int from venta_pagos where venta_id = :v_mx), 2, 'el mixto efectivo + QR funciona');

-- Validaciones (como cajero)
select throws_ok(format($$select registrar_venta(%s, %s, 'transferencia', 'XX111AA')$$, :turno, :servicio),
  '22023', 'Indicá si la transferencia es de un consumidor final o de una empresa', 'transferencia sin cliente');
select throws_ok(format($$select registrar_venta(%s, %s, 'transferencia', 'XX111AA', p_cliente_transferencia => 'consumidor_final', p_empresa_id => %s)$$, :turno, :servicio, :emp),
  '22023', 'Una transferencia de consumidor final no lleva empresa', 'consumidor final con empresa');
select throws_ok(format($$select registrar_venta(%s, %s, 'transferencia', 'XX111AA', p_cliente_transferencia => 'consumidor_final', p_transferencia_pagada => false)$$, :turno, :servicio),
  '22023', 'La transferencia de un consumidor final se cobra en el momento', 'consumidor final pendiente');
select lives_ok(format($$select registrar_venta(%s, %s, 'transferencia', 'XX111AA', p_cliente_transferencia => 'consumidor_final', p_transferencia_pagada => true)$$, :turno, :servicio),
  'consumidor final con pagada = true se acepta');
select throws_ok(format($$select registrar_venta(%s, %s, 'transferencia', 'XX111AA', p_cliente_transferencia => 'empresa', p_transferencia_pagada => true)$$, :turno, :servicio),
  '22023', 'Elegí la empresa que paga la transferencia', 'empresa sin elegir');
select throws_ok(format($$select registrar_venta(%s, %s, 'transferencia', 'XX111AA', p_cliente_transferencia => 'empresa', p_empresa_id => %s)$$, :turno, :servicio, :emp),
  '22023', 'Indicá si la empresa ya hizo la transferencia o si queda pendiente de cobro', 'empresa sin decir si pagó');
select throws_ok(format($$select registrar_venta(%s, %s, 'transferencia', 'XX111AA', p_cliente_transferencia => 'empresa', p_empresa_id => %s, p_transferencia_pagada => false)$$, :turno, :servicio, :emp_off),
  '22023', 'La empresa no existe o está desactivada', 'empresa desactivada');
select throws_ok(format($$select registrar_venta(%s, %s, 'transferencia', 'XX111AA', p_cliente_transferencia => 'empresa', p_empresa_id => 999999, p_transferencia_pagada => false)$$, :turno, :servicio),
  '22023', 'La empresa no existe o está desactivada', 'empresa inexistente');
select throws_ok(format($$select registrar_venta(%s, %s, 'qr', 'XX111AA', p_cliente_transferencia => 'consumidor_final')$$, :turno, :servicio),
  '22023', 'El cliente, la empresa y si ya pagó solo se indican cuando se cobra por transferencia', 'QR con cliente');
select throws_ok(format($$select registrar_venta(%s, %s, 'efectivo', 'XX111AA', p_transferencia_pagada => true)$$, :turno, :servicio),
  '22023', 'El cliente, la empresa y si ya pagó solo se indican cuando se cobra por transferencia', 'efectivo con "pagada"');
select throws_ok(format($$select registrar_venta(%s, %s, p_patente => 'XX111AA', p_pagos => '[{"medio":"efectivo","monto":5000},{"medio":"transferencia","monto":15000}]')$$, :turno, :servicio),
  '22023', 'La transferencia bancaria se cobra entera, sin mezclar con otro medio: el pago mixto es efectivo + QR/Móvil',
  'un pago mixto no lleva transferencia');
select throws_ok(format($$select registrar_venta(%s, %s, p_patente => 'XX111AA', p_pagos => '[{"medio":"qr","monto":5000},{"medio":"transferencia","monto":15000}]', p_cliente_transferencia => 'consumidor_final')$$, :turno, :servicio),
  '22023', null, 'ni QR + transferencia');
reset role;

-- Servicio sin cargo: no se cobra por transferencia
select pg_temp.como(:'admin');
insert into servicios (nombre, categoria_id, precio, requiere_certificado) values ('Gratis', :categoria, 0, false)
  returning id as gratis \gset
reset role;
select pg_temp.como(:'cajero');
select throws_ok(format($$select registrar_venta(%s, %s, 'transferencia', 'XX111AA', p_cliente_transferencia => 'consumidor_final')$$, :turno, :gratis),
  '22023', 'Una venta sin cargo no se cobra por transferencia: elegí efectivo', 'transferencia de $ 0');
reset role;

-- Condicional al 50% por transferencia pendiente y la vuelta por transferencia -----------------------
select pg_temp.como(:'admin');
insert into servicios (nombre, categoria_id, precio, requiere_certificado)
  values ('Auto T', :categoria, 70000, true) returning id as auto \gset
insert into certificados (nombre, hojas_por_unidad) values ('Hoja E T', 1) returning id as c_e \gset
insert into certificados (nombre, hojas_por_unidad, condicional, dias_vuelta)
  values ('Hoja B T', 1, true, 30) returning id as c_b \gset
select fijar_destinos_certificado(:c_e, false, '{}', array[:auto]::bigint[]);
select fijar_destinos_certificado(:c_b, false, '{}', array[:auto]::bigint[]);
reset role;
select pg_temp.como(:'cajero');
select (registrar_venta(:turno, :auto, 'transferencia', 'CO111AA', p_condicional => true, p_condicional_mitad => true,
  p_cliente_transferencia => 'empresa', p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_cond \gset
select is((select row(precio, condicional_saldo, cobrada_en)::text from ventas where id = :v_cond),
  row(35000.00, 35000.00, null)::text, 'una condicional al 50% se puede cobrar por transferencia de una empresa (pendiente)');
select (registrar_venta(:turno, :auto, 'transferencia', 'CO111AA', p_precio_esperado => 35000,
  p_cliente_transferencia => 'consumidor_final')).id as v_vuelta \gset
select is((select row(precio, vuelta_de = :v_cond, cobrada_en is not null)::text from ventas where id = :v_vuelta),
  row(35000.00, true, true)::text, 'la vuelta con saldo se cobra por transferencia');
reset role;

-- Ventas con fecha pasada: solo efectivo o QR ---------------------------------------------------------
select pg_temp.como(:'admin');
select throws_ok(format($$select registrar_venta_pasada('2026-11-01', '10:00', %s, %s, 'transferencia', 1000)$$, :caja, :servicio),
  '22023', 'Las ventas con fecha pasada se cargan en efectivo o QR/Móvil', 'venta pasada por transferencia');
select lives_ok(format($$select registrar_venta_pasada('2026-11-01', '10:00', %s, %s, 'qr', 1000)$$, :caja, :servicio),
  'venta pasada por QR');
reset role;

-- Restricciones de la tabla (la última barrera) -------------------------------------------------------
select throws_ok(format($$update ventas set cliente_transferencia = 'consumidor_final' where id = %s$$, :v_qr),
  '23514', null, 'una venta por QR no puede tener cliente de transferencia');
select throws_ok(format($$update ventas set cobrada_en = null, cobrada_por = null where id = %s$$, :v_cf),
  '23514', null, 'un consumidor final siempre está cobrado');
select throws_ok(format($$update ventas set empresa_id = null where id = %s$$, :v_pend),
  '23514', null, 'una transferencia de empresa lleva la empresa');
select throws_ok(format($$update ventas set cobrada_en = now() where id = %s$$, :v_pend),
  '23514', null, 'cobrada_en y cobrada_por van juntas');

-- Lo que ve el cajero ---------------------------------------------------------------------------------
select pg_temp.como(:'cajero');
select is((select row(medio, cliente_transferencia, empresa_id, cobrada_en)::text from v_movimientos_caja where tipo = 'venta' and id = :v_pend),
  row('transferencia', 'empresa', :emp, null)::text, 'v_movimientos_caja muestra el cliente y si está cobrada');
select is((select count(*)::int from v_turnos), 0, 'el cajero sigue sin leer v_turnos');
select is((select row(qr_cantidad, transferencia_cantidad, transferencia_pendiente_cantidad, qr_total, transferencia_total, transferencia_pendiente_total)::text
           from certificados_servicios_de_turno(:turno) where agrupacion = 'servicio' and id = :servicio),
  row(1, 3, 1, null, null, null)::text,
  'certificados y servicios: cantidades por QR, transferencia cobrada y pendiente, sin montos para el cajero');
reset role;

-- Admin: v_turnos en vivo, reportes y cierre ----------------------------------------------------------
select pg_temp.como(:'admin');
select is((select row(ventas_efectivo, ventas_qr, ventas_transferencia, ventas_transferencia_pendiente)::text from v_turnos where id = :turno),
  row(5000.00, 35000.00, 95000.00, 55000.00)::text,
  'v_turnos: efectivo 5.000, QR 20.000 + 15.000, transferencia cobrada 3 × 20.000 + 35.000 de la vuelta = 95.000 (pendiente 20.000 + 35.000 aparte, migración 67)');
select is((select row(efectivo_cantidad, qr_cantidad, transferencia_cantidad, efectivo_total, qr_total, transferencia_total, transferencia_pendiente_total)::text
           from certificados_servicios_de_turno(:turno) where agrupacion = 'servicio' and id = :servicio),
  row(0, 1, 3, 0.00, 20000.00, 60000.00, 20000.00)::text,
  'certificados y servicios: el admin ve los montos por medio (sin la mixta) y lo pendiente aparte');
select is((select row(ventas_qr, ventas_transferencia, ventas_transferencia_pendiente)::text from resumen_turnos(fecha_local(now()), fecha_local(now()))),
  row(35000.00, 95000.00, 55000.00)::text, 'resumen_turnos: QR, transferencia cobrada y lo pendiente aparte');
select is((select row(total_qr, total_transferencia, total_transferencia_pendiente)::text from resumen_diario(fecha_local(now()), fecha_local(now()))),
  row(35000.00, 95000.00, 55000.00)::text, 'resumen_diario por medio, con la transferencia pendiente aparte');
select is((select row(cliente_transferencia, empresa_razon_social, cobrada_en)::text from ventas_por_patente('EM222BB')),
  row('empresa', 'Transportes del Sur SA', null)::text, 'ventas_por_patente muestra la empresa');

select cerrar_turno(:turno, efectivo_en_caja_de_turno(:turno), (select ventas_qr from v_turnos where id = :turno));
select is((select row(total_efectivo, total_qr, total_transferencia, cerrado_por = :'admin')::text from turnos where id = :turno),
  row(5000.00, 35000.00, 95000.00, true)::text, 'el cierre guarda la foto por medio (transferencia cobrada) y quién cerró');
select is((select row(total_qr, total_transferencia, cerrado_por_nombre)::text from v_turnos where id = :turno),
  row(35000.00, 95000.00, 'Usuario admin@test.local')::text, 'v_turnos muestra la foto y quién cerró');
reset role;

-- Impuestos con los tres medios -----------------------------------------------------------------------
select pg_temp.como(:'admin');
insert into impuestos (nombre, tipo, valor, medios) values ('Tasa banco', 'porcentaje', 1, '{transferencia}') returning id as imp \gset
select fijar_servicios_impuesto(:imp, true, '{}');
reset role;
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno2 \gset
select (registrar_venta(:turno2, :servicio, 'transferencia', 'IM111AA', p_cliente_transferencia => 'consumidor_final')).id as v_imp \gset
select (registrar_venta(:turno2, :servicio, 'qr', 'IM222BB')).id as v_imp_qr \gset
reset role;
select is((select array_agg(row(medio, monto)::text) from venta_impuestos where impuesto_id = :imp),
  array[row('transferencia', 200.00)::text], 'un impuesto de transferencia alcanza solo a la transferencia bancaria');
select pg_temp.como(:'admin');
select is((select row(total, total_efectivo, total_qr, total_transferencia)::text from resumen_impuestos(p_turno_id => :turno2) where agrupacion = 'impuesto' and id = :imp),
  row(200.00, 0.00, 0.00, 200.00)::text, 'resumen_impuestos separa efectivo, QR y transferencia');
select throws_ok($$insert into impuestos (nombre, tipo, valor, medios) values ('Repe', 'porcentaje', 1, '{qr,qr}')$$,
  '23514', null, 'un impuesto no repite medios');
reset role;

-- transferencias del cajero sin turno, usuario desactivado y anon ------------------------------------
update perfiles set activo = false where id = :'cajero2';
select pg_temp.como(:'cajero2');
select throws_ok(format($$select registrar_venta(%s, %s, 'transferencia', 'XX111AA', p_cliente_transferencia => 'consumidor_final')$$, :turno2, :servicio),
  '42501', 'Usuario no autenticado o desactivado', 'un usuario desactivado no vende');
reset role;
select pg_temp.como_anonimo();
select throws_ok(format($$select registrar_venta(%s, %s, 'transferencia', 'XX111AA', p_cliente_transferencia => 'consumidor_final')$$, :turno2, :servicio),
  '42501', null, 'anon no vende');
reset role;
select pg_temp.como(:'cajero');
select throws_ok(format($$select registrar_venta(%s, %s, 'transferencia', 'XX111AA', p_cliente_transferencia => 'consumidor_final')$$, :turno, :servicio),
  'P0001', null, 'no se vende en un turno cerrado');
select throws_ok($$select * from resumen_turnos()$$, '42501', null, 'el cajero no ve resumen_turnos');
reset role;

select * from finish();
rollback;
