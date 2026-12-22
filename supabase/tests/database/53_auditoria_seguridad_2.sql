-- Migración 69: segunda auditoría de seguridad de las migraciones 64 a 68.
begin;
\ir _helpers.psql
select plan(52);

select * from pg_temp.escenario() \gset
select pg_temp.crear_usuario('cajero2@test.local') as cajero2 \gset

select pg_temp.como(:'admin');
insert into empresas (razon_social, cuit) values ('Transportes del Sur SA', '30712345671') returning id as emp \gset
reset role;

-- 1. anular_venta: el cajero no anula una venta que está en una factura A ------------------------------
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'FA111AA', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => true)).id as v_pagada \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'FA222BB', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_pend \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'FA333CC', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_libre \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'FA444DD', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_pend2 \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'FA555EE', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => true)).id as v_pagada2 \gset
reset role;

select pg_temp.como(:'admin');
-- Factura depositada con una venta que se cobró al vender (el depósito no la cobra: sin cobro_factura_a_id).
select id as fac_dep from crear_factura_a(:emp, array[:v_pagada], public.fecha_local(now()), '0001-00000001') \gset
select marcar_factura_a_depositada(:fac_dep);
-- Factura sin depositar con una venta pendiente.
select id as fac_sin from crear_factura_a(:emp, array[:v_pend], public.fecha_local(now()), '0001-00000002') \gset
reset role;
select is((select cobro_factura_a_id from ventas where id = :v_pagada), null::bigint,
  'la venta cobrada al vender no la cobró el depósito');

select pg_temp.como(:'cajero');
select throws_ok(format($$select anular_venta(%s, 'Me equivoqué')$$, :v_pagada), '42501',
  'Esta venta está en una factura A: la anula el administrador',
  'el cajero no anula una venta cobrada al vender que está en una factura depositada');
select is((select anulada from ventas where id = :v_pagada), false, 'y no quedó anulada');
select throws_ok(format($$select anular_venta(%s, 'Me equivoqué')$$, :v_pend), '42501',
  'Esta venta está en una factura A: la anula el administrador',
  'el cajero no anula una venta de una factura sin depositar');
select is((select anulada from ventas where id = :v_pend), false, 'y no quedó anulada');
select lives_ok(format($$select anular_venta(%s, 'Me equivoqué')$$, :v_libre),
  'una venta de empresa que no está en ninguna factura la sigue anulando el cajero');
reset role;
select pg_temp.como_anonimo();
select throws_ok(format($$select anular_venta(%s, 'x')$$, :v_pend), '42501', null, 'anon no anula');
reset role;
update perfiles set activo = false where id = :'cajero2';
select pg_temp.como(:'cajero2');
select throws_ok(format($$select anular_venta(%s, 'x')$$, :v_pend), '42501',
  'Usuario no autenticado o desactivado', 'un usuario desactivado no anula');
reset role;

-- 2. v_facturas_a.estado -------------------------------------------------------------------------------
select pg_temp.como(:'admin');
select is((select estado from v_facturas_a where id = :fac_sin), 'pendiente', 'con una venta pendiente: pendiente');
select is((select estado from v_facturas_a where id = :fac_dep), 'pagada', 'depositada: pagada');
select id as fac_cobrada from crear_factura_a(:emp, array[:v_pagada2], public.fecha_local(now())) \gset
select is((select estado from v_facturas_a where id = :fac_cobrada), 'pagada',
  'sin depositar con todas sus ventas sin anular cobradas: pagada');
select lives_ok(format($$select anular_venta(%s, 'Error de carga')$$, :v_pend), 'el admin sí anula la venta de una factura sin depositar');
select is((select row(estado, cantidad_ventas, cantidad_anuladas, depositada)::text from v_facturas_a where id = :fac_sin),
  row('sin_ventas', 0, 1, false)::text, 'sin depositar y sin ventas sin anular: sin_ventas (antes decía pagada)');
select throws_ok(format('select marcar_factura_a_depositada(%s)', :fac_sin), 'P0001',
  'La factura no tiene ventas sin anular: no hay nada que depositar', 'y no se puede depositar');
select lives_ok(format($$select anular_venta(%s, 'Error de carga')$$, :v_pagada), 'el admin sí anula la venta de una factura depositada');
select is((select row(estado, cantidad_ventas)::text from v_facturas_a where id = :fac_dep),
  row('pagada', 0)::text, 'una depositada sigue pagada aunque se anulen sus ventas');
select lives_ok(format('select fijar_ventas_factura_a(%s, array[%s])', :fac_sin, :v_pend2),
  'a una sin ventas se le pueden poner otras');
select is((select estado from v_facturas_a where id = :fac_sin), 'pendiente', 'y vuelve a pendiente');
select is((select pg_get_viewdef('public.v_facturas_a'::regclass) like '%es_admin()%'), true, 'la vista filtra por es_admin()');
select ok((select coalesce('security_invoker=true' = any (reloptions), false) from pg_class where oid = 'public.v_facturas_a'::regclass),
  'la vista sigue con security_invoker');
reset role;
select pg_temp.como(:'cajero');
select is((select count(*)::int from v_facturas_a where empresa_id = :emp), 0, 'el cajero no ve facturas A');
reset role;

-- 3. service_role sin MAINTAIN ni secuencias --------------------------------------------------------------
select ok(not has_table_privilege('service_role', 'public.empresas', 'maintain')
  and not has_table_privilege('service_role', 'public.facturas_a', 'maintain')
  and not has_table_privilege('service_role', 'public.ventas', 'maintain')
  and not has_table_privilege('service_role', 'public.perfiles', 'maintain'),
  'service_role sin MAINTAIN sobre empresas, facturas_a, ventas ni perfiles');
select ok(not has_sequence_privilege('service_role', 'public.empresas_id_seq', 'usage, select, update')
  and not has_sequence_privilege('service_role', 'public.facturas_a_id_seq', 'usage, select, update')
  and not has_sequence_privilege('service_role', 'public.ventas_id_seq', 'usage, select, update'),
  'service_role sin privilegios sobre las secuencias');
select ok(has_column_privilege('service_role', 'public.perfiles', 'rol', 'update')
  and has_column_privilege('service_role', 'public.perfiles', 'email', 'select'),
  'admin-usuarios conserva lo que usa de perfiles');

-- 4. empresas sin invisibles --------------------------------------------------------------------------
select pg_temp.como(:'admin');
select throws_ok(format('insert into empresas (razon_social, cuit) values (%L, %L)', E'Raz​on', '30500000003'),
  '22023', 'La razón social tiene caracteres que no se pueden guardar: escribila de nuevo sin pegarla',
  'razón social con un espacio de ancho cero');
select throws_ok(format('insert into empresas (razon_social, cuit) values (%L, %L)', E'‮AS rus', '30500000003'),
  '22023', 'La razón social tiene caracteres que no se pueden guardar: escribila de nuevo sin pegarla',
  'razón social con un cambio de dirección del texto');
select throws_ok(format('update empresas set razon_social = %L where id = %s', E'Transportes­del Sur', :emp),
  '22023', 'La razón social tiene caracteres que no se pueden guardar: escribila de nuevo sin pegarla',
  'razón social con un guion invisible');
select throws_ok(format('update empresas set telefono = %L where id = %s', E'351⁠555', :emp),
  '22023', 'El teléfono tiene caracteres que no se pueden guardar: escribilo de nuevo sin pegarlo', 'teléfono con invisible');
select throws_ok(format('update empresas set email = %L where id = %s', E'﻿pagos@sur.com', :emp),
  '22023', 'El email tiene caracteres que no se pueden guardar: escribilo de nuevo sin pegarlo', 'email con BOM');
select throws_ok(format('update empresas set nota = %L where id = %s', E'Llamar⁦antes', :emp),
  '22023', 'La nota tiene caracteres que no se pueden guardar (solo se admiten saltos de línea)', 'nota con aislamiento bidi');
select lives_ok(format('update empresas set nota = %L, razon_social = %L where id = %s',
  E'Pagan los viernes\nCon señá', 'Transportes del Sur Ñandú SA', :emp), 'letras con acentos, ñ y saltos de línea sí');
reset role;
alter table empresas disable trigger empresas_normalizar;
select throws_ok(format('update empresas set razon_social = %L where id = %s', E'A​B', :emp), '23514', null, 'CHECK de la razón social');
select throws_ok(format('update empresas set telefono = %L where id = %s', E'1‎2', :emp), '23514', null, 'CHECK del teléfono');
select throws_ok(format('update empresas set email = %L where id = %s', E'a⁤@b.com', :emp), '23514', null, 'CHECK del email');
select throws_ok(format('update empresas set nota = %L where id = %s', E'a⁩b', :emp), '23514', null, 'CHECK de la nota');
alter table empresas enable trigger empresas_normalizar;

-- 5. facturas_a: número y notas ----------------------------------------------------------------------
select pg_temp.como(:'admin');
select throws_ok(format('select crear_factura_a(%s, array[%s], public.fecha_local(now()), %L)', :emp, :v_pend2, E'0001​-1'),
  '22023', 'El número de la factura tiene caracteres que no se pueden guardar: escribilo de nuevo sin pegarlo',
  'número con invisible');
select throws_ok(format('select actualizar_factura_a(%s, public.fecha_local(now()), %L)', :fac_sin, E'0001\t1'),
  '22023', 'El número de la factura tiene caracteres que no se pueden guardar: escribilo de nuevo sin pegarlo',
  'número con tabulación');
select throws_ok(format('select actualizar_factura_a(%s, public.fecha_local(now()), null, %L)', :fac_sin, E'Nota\tcon tab'),
  '22023', 'La nota tiene caracteres que no se pueden guardar (solo se admiten saltos de línea)', 'nota con tabulación');
select throws_ok(format('select actualizar_factura_a(%s, public.fecha_local(now()), null, %L)', :fac_sin, E'Nota‮cambiada'),
  '22023', 'La nota tiene caracteres que no se pueden guardar (solo se admiten saltos de línea)', 'nota con bidi');
select is((select nota from actualizar_factura_a(:fac_sin, public.fecha_local(now()), ' 0001-9 ', E'Línea 1\r\nLínea 2\rLínea 3')),
  E'Línea 1\nLínea 2\nLínea 3', 'la nota admite saltos de línea (guardados como \n)');
select is((select numero from facturas_a where id = :fac_sin), '0001-9', 'el número se guarda sin espacios a los lados');
select throws_ok(format('select marcar_factura_a_depositada(%s, null, %L)', :fac_sin, E'Dep﻿ósito'),
  '22023', 'La nota del depósito tiene caracteres que no se pueden guardar (solo se admiten saltos de línea)',
  'nota del depósito con BOM');
select throws_ok(format('select actualizar_factura_a(%s, public.fecha_local(now()), %L)', :fac_sin, repeat('9', 51)),
  '22023', 'El número de la factura no puede superar los 50 caracteres', 'el largo se sigue controlando');
reset role;
select throws_ok(format('update facturas_a set numero = %L where id = %s', E'1​2', :fac_sin), '23514', null, 'CHECK del número (invisible)');
select throws_ok(format('update facturas_a set numero = %L where id = %s', E'1\n2', :fac_sin), '23514', null, 'CHECK del número (control)');
select throws_ok(format('update facturas_a set nota = %L where id = %s', E'a\tb', :fac_sin), '23514', null, 'CHECK de la nota');
select throws_ok(format('update facturas_a set deposito_nota = %L where id = %s', E'a‏b', :fac_dep), '23514', null, 'CHECK de la nota del depósito');

-- 6. Un no admin recibe el error de permisos, no el de largo -------------------------------------------
select pg_temp.como(:'cajero');
select throws_ok(format('select crear_factura_a(%s, array[%s], public.fecha_local(now()), %L)', :emp, :v_pend2, repeat('9', 51)),
  '42501', null, 'crear_factura_a: el cajero ve el error de permisos');
select throws_ok(format('select actualizar_factura_a(%s, public.fecha_local(now()), null, %L)', :fac_sin, repeat('x', 501)),
  '42501', null, 'actualizar_factura_a: el cajero ve el error de permisos');
select throws_ok(format('select marcar_factura_a_depositada(%s, null, %L)', :fac_sin, repeat('x', 501)),
  '42501', null, 'marcar_factura_a_depositada: el cajero ve el error de permisos');
reset role;
select pg_temp.como_anonimo();
select throws_ok(format('select crear_factura_a(%s, array[%s], public.fecha_local(now()), %L)', :emp, :v_pend2, repeat('9', 51)),
  '42501', null, 'crear_factura_a: anon tampoco');
reset role;
select ok(not has_function_privilege('authenticated', 'public._texto_libre(text, integer, text, boolean)', 'execute')
  and not exists (select 1 from pg_proc where proname = '_texto_opcional' and pronamespace = 'public'::regnamespace),
  '_texto_libre es interna y _texto_opcional ya no existe');

select * from finish();
rollback;
