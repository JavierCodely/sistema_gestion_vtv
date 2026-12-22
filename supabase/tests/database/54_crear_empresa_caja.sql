-- Migración 70: la caja crea empresas (crear_empresa) y empresas.creada_por.
begin;
\ir _helpers.psql
select plan(28);

select * from pg_temp.escenario() \gset

-- Firma, acceso y columna nueva --------------------------------------------------------------------------
select has_function('public', 'crear_empresa', array['text', 'text'], 'existe crear_empresa(text, text)');
select ok(has_function_privilege('authenticated', 'public.crear_empresa(text, text)', 'execute'),
  'authenticated ejecuta crear_empresa');
select ok(not has_function_privilege('anon', 'public.crear_empresa(text, text)', 'execute'),
  'anon no ejecuta crear_empresa');
select is((select provolatile::text from pg_proc where oid = 'public.crear_empresa(text, text)'::regprocedure),
  'v', 'crear_empresa es volatile (escribe)');
select has_column('public', 'empresas', 'creada_por', 'empresas.creada_por existe');

-- 1. El cajero crea una empresa: normaliza, devuelve lo mismo que buscar_empresas y anota quién -------
select pg_temp.como(:'cajero');
select row(razon_social, cuit)::text as nueva from crear_empresa('  Logística   Andina  SA ', '30-71000003-0') \gset
select is(:'nueva'::text, '("Logística Andina SA",30710000030)'::text, 'devuelve razón social normalizada y CUIT solo dígitos');
select is((select count(*)::int from buscar_empresas('andina')), 1, 'el cajero la encuentra con buscar_empresas');
reset role;
select is((select creada_por from empresas where cuit = '30710000030'), :'cajero'::uuid,
  'creada_por = el cajero que la cargó');
select is((select activa from empresas where cuit = '30710000030'), true, 'queda activa');

-- La puede usar enseguida en una venta por transferencia.
select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 100) as turno \gset
reset role;
select pg_temp.como(:'cajero');
select lives_ok(format($$select registrar_venta(%s, %s, 'transferencia', 'EMP001', p_cliente_transferencia => 'empresa',
  p_empresa_id => (select id from buscar_empresas('30710000030')), p_transferencia_pagada => false)$$, :turno, :servicio),
  'la empresa recién creada se usa en una venta');

-- 2. Validaciones ----------------------------------------------------------------------------------------
select throws_ok($$select crear_empresa('   ', '30710000170')$$, '22023',
  'Ingresá la razón social de la empresa', 'razón social vacía');
select throws_ok($$select crear_empresa(null, '30710000170')$$, '22023',
  'Ingresá la razón social de la empresa', 'razón social NULL');
select throws_ok(format('select crear_empresa(%L, %L)', repeat('a', 201), '30710000170'), '22023',
  'La razón social no puede superar los 200 caracteres', 'razón social de más de 200');
select throws_ok($$select crear_empresa('Nueva SA', ' - ')$$, '22023',
  'Ingresá el CUIT de la empresa', 'CUIT vacío');
select throws_ok($$select crear_empresa('Nueva SA', '30710000171')$$, '22023',
  'El CUIT no es válido: revisá los 11 números', 'CUIT con dígito verificador mal');
select throws_ok($$select crear_empresa('Nueva SA', '3071000017')$$, '22023',
  'El CUIT no es válido: revisá los 11 números', 'CUIT corto');
select throws_ok(format('select crear_empresa(%L, %L)', 'Nueva' || chr(8203) || ' SA', '30710000170'), '22023',
  'La razón social tiene caracteres que no se pueden guardar: escribila de nuevo sin pegarla',
  'razón social con un carácter invisible (trigger de la 69)');

-- 3. Duplicados ------------------------------------------------------------------------------------------
select throws_ok($$select crear_empresa('Otra SA', '30-71000003-0')$$, 'P0001',
  'Ya existe la empresa Logística Andina SA con ese CUIT: buscala por el CUIT', 'CUIT de una activa');
select throws_ok($$select crear_empresa('LOGÍSTICA ANDINA SA', '30710000170')$$, 'P0001',
  'Ya existe una empresa con la razón social Logística Andina SA (CUIT 30710000030): revisá el CUIT o buscala',
  'razón social de una activa (sin mayúsculas)');
reset role;

select pg_temp.como(:'admin');
insert into empresas (razon_social, cuit, activa) values ('Fletes Viejos SRL', '30710000200', false);
reset role;
select is((select creada_por from empresas where cuit = '30710000200'), :'admin'::uuid,
  'el alta directa del admin también anota creada_por (default auth.uid())');

select pg_temp.como(:'cajero');
select throws_ok($$select crear_empresa('Fletes Nuevos SRL', '30710000200')$$, 'P0001',
  'La empresa Fletes Viejos SRL con ese CUIT está desactivada: pedile al administrador que la active',
  'CUIT de una desactivada');
select throws_ok($$select crear_empresa('fletes viejos srl', '30710000340')$$, 'P0001',
  'La empresa Fletes Viejos SRL (CUIT 30710000200) está desactivada: pedile al administrador que la active',
  'razón social de una desactivada');
reset role;
select is((select count(*)::int from empresas), 2, 'los rechazos no crearon nada');

-- 4. El cajero sigue sin leer ni escribir la tabla directo ------------------------------------------------
select pg_temp.como(:'cajero');
select is((select count(*)::int from empresas), 0, 'el cajero no lee empresas (RLS)');
select throws_ok($$insert into empresas (razon_social, cuit) values ('Directa SA', '30710000340')$$, '42501',
  null, 'el cajero no inserta directo en empresas');
reset role;

-- 5. Usuario desactivado ---------------------------------------------------------------------------------
update perfiles set activo = false where id = :'cajero';
select pg_temp.como(:'cajero');
select throws_ok($$select crear_empresa('Inactivo SA', '30710000340')$$, '42501', null,
  'un usuario desactivado no crea empresas');
reset role;

-- 6. El admin también crea desde la caja ------------------------------------------------------------------
select pg_temp.como(:'admin');
select lives_ok($$select crear_empresa('Admin Caja SA', '30710000340')$$, 'el admin crea desde la caja');
reset role;
select is((select creada_por from empresas where cuit = '30710000340'), :'admin'::uuid,
  'creada_por = el admin');

select * from finish();
rollback;
