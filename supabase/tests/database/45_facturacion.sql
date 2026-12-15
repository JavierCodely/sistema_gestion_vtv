-- Migraciones 59, 60 y 61: facturación nueva (columnas factura_* / nc_* en ventas, tablas facturacion_* y
-- RPC internas _facturacion_* solo para la app Facturacion/) y sus correcciones (solo un admin configura,
-- auditoría, 5 minutos antes de descartar un número, textos sin caracteres de control, agente solo
-- local). Desde la migración 62 la app usa el rol propio facturacion_app (no la service_role) y el
-- cajero factura solo si está habilitado (perfiles.puede_facturar); lo nuevo de la 62, en 46.
begin;
\ir _helpers.psql
select plan(148);

select * from pg_temp.escenario() \gset
select pg_temp.crear_usuario('inactivo@test.local', 'cajero') as inactivo \gset
update perfiles set activo = false where id = :'inactivo';
-- El cajero factura (migración 62: habilitado por el admin).
update perfiles set puede_facturar = true where id = :'cajero';
-- postgres actúa como la app (solo en esta transacción de prueba).
grant facturacion_app to postgres with inherit false, set true;
-- pgTAP vive en extensions: la app no lo necesita, el test sí.
grant usage on schema extensions to facturacion_app;
-- Los asserts usan fecha_local(now()) actuando como la app (las RPC no lo necesitan: son security definer).
grant execute on function public.fecha_local(timestamptz) to facturacion_app;
insert into servicios (nombre, categoria_id, precio, requiere_certificado)
  values ('Centavos', :categoria, 100.01, false) returning id as barato \gset
insert into servicios (nombre, categoria_id, precio, requiere_certificado)
  values ('Tercio', :categoria, 333.33, false) returning id as tercio \gset
insert into servicios (nombre, categoria_id, precio, requiere_certificado)
  values ('Sin cargo', :categoria, 0, false) returning id as gratis \gset

select pg_temp.abrir_turno_para(:'admin', :'cajero', :caja, 1000) as turno \gset
select (registrar_venta(:turno, :servicio, 'efectivo', 'AA111AA')).id as v1 \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'AA222BB')).id as v2 \gset
select (registrar_venta(:turno, :barato, 'transferencia', 'AA333CC')).id as v3 \gset
select (registrar_venta(:turno, :tercio, 'transferencia', 'AA444DD')).id as v4 \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'AA555EE')).id as v5 \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'AA666FF')).id as v6 \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'AA777GG')).id as v7 \gset
select (registrar_venta(:turno, :gratis, 'transferencia', 'AA888HH')).id as v_cero \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'AA999II')).id as v_anulada \gset
reset role;
select pg_temp.como(:'admin');
select anular_venta(:v_anulada, 'Prueba');
select (registrar_venta_pasada(fecha_local(now()) - 3, '10:00', :caja, :servicio, 'transferencia', 5000)).id as v_pasada \gset
reset role;

-- =========================================================================================== permisos
select is(
  (select count(*)::int from pg_proc p where p.pronamespace = 'public'::regnamespace
     and p.proname like '\_facturacion\_%'
     and (has_function_privilege('authenticated', p.oid, 'execute')
          or has_function_privilege('anon', p.oid, 'execute'))),
  0, 'authenticated y anon no ejecutan ninguna _facturacion_*');
select is(
  (select count(*)::int from pg_proc p where p.pronamespace = 'public'::regnamespace
     and p.proname like '\_facturacion\_%' and has_function_privilege('facturacion_app', p.oid, 'execute')),
  25, 'facturacion_app ejecuta las 25 RPC de la app de facturación');
select ok(not has_function_privilege('facturacion_app', 'public._facturacion_enviando(bigint)', 'execute')
      and not has_function_privilege('facturacion_app', 'public._facturacion_config_lista()', 'execute')
      and not has_function_privilege('service_role', 'public._facturacion_enviando(bigint)', 'execute'),
  'las auxiliares quedan solo para las RPC');
select is(
  (select count(*)::int from pg_class c, unnest(array['authenticated', 'anon', 'service_role', 'facturacion_app']) r(rol),
     unnest(array['select', 'insert', 'update', 'delete']) pr(priv)
   where c.relnamespace = 'public'::regnamespace and c.relname like 'facturacion\_%' and c.relkind = 'r'
     and has_table_privilege(r.rol, c.oid, pr.priv)),
  0, 'nadie lee ni escribe las tablas facturacion_* directo');
select is(
  (select count(*)::int from pg_class c where c.relnamespace = 'public'::regnamespace
     and c.relname like 'facturacion\_%' and c.relkind = 'r' and c.relrowsecurity),
  5, 'las 5 tablas nuevas tienen RLS');
select ok(
  (select bool_and(not has_table_privilege('service_role', c.oid, 'truncate')
                   and not has_table_privilege('service_role', c.oid, 'references')
                   and not has_table_privilege('service_role', c.oid, 'trigger'))
   from pg_class c where c.relnamespace = 'public'::regnamespace and c.relname like 'facturacion\_%'
     and c.relkind = 'r'),
  'service_role no tiene TRUNCATE, REFERENCES ni TRIGGER sobre las tablas facturacion_*');
select ok(
  (select bool_and(has_column_privilege('authenticated', 'public.ventas', col, 'select')
                   and not has_column_privilege('authenticated', 'public.ventas', col, 'update'))
   from unnest(array['factura_tipo', 'factura_pto_vta', 'factura_numero', 'factura_cae', 'factura_cae_vto',
     'factura_fecha', 'factura_cliente_id', 'factura_neto', 'factura_iva', 'facturado_at',
     'factura_emision_id', 'nc_tipo', 'nc_pto_vta', 'nc_numero', 'nc_cae', 'nc_cae_vto', 'nc_fecha',
     'nc_neto', 'nc_iva', 'nc_at', 'nc_emision_id']) col),
  'authenticated lee las 21 columnas nuevas de ventas y no las escribe');
select pg_temp.como(:'cajero');
select throws_ok('select * from facturacion_clientes', '42501', null, 'el cajero no lee clientes');
select throws_ok('select _facturacion_config()', '42501', null, 'ni llama las RPC internas');
select throws_ok(format('update ventas set factura_cae = %L where id = %s', '12345678901234', :v1),
  '42501', null, 'ni escribe la factura de una venta');
reset role;
select pg_temp.como_anonimo();
select throws_ok('select _facturacion_estado_base()', '42501', null, 'anon no llama las RPC internas');
select throws_ok('select * from facturacion_emisiones', '42501', null, 'ni lee las emisiones');
reset role;

-- Lo viejo ya no está (migración 59)
select ok(to_regclass('public.comprobantes') is null and to_regclass('public.v_comprobantes') is null
      and to_regclass('public.arca_configuracion') is null and to_regtype('public.ambiente_arca') is null
      and to_regprocedure('public.preparar_factura(bigint, integer, smallint, bigint, text)') is null,
  'la facturación anterior se borró');
select ok(public.cuit_valido('30712345671') and not public.cuit_valido('30712345670'),
  'cuit_valido se conserva');

set local role facturacion_app;

-- =========================================================================================== usuario
select is((select email from _facturacion_usuario(:'admin')), 'admin@test.local',
  '_facturacion_usuario devuelve el usuario activo');
select throws_ok(format('select _facturacion_usuario(%L)', :'inactivo'), '42501',
  'Tu usuario no existe o está desactivado en el sistema de ventas: pedile al administrador que lo active',
  'un usuario desactivado no entra');
select throws_ok('select _facturacion_usuario(null)', '42501', null, 'sin usuario tampoco');
select throws_ok(format('select _facturacion_preparar(array[%s]::bigint[], null, null, %L)', :v1, :'inactivo'),
  '42501', null, 'un desactivado no factura');

-- ===================================================================================== configuración
select is(_facturacion_config() -> 'faltan',
  '["CUIT", "Razón social", "Domicilio", "Inicio de actividades", "Punto de venta"]'::jsonb,
  'la configuración nueva dice qué falta');
select is(_facturacion_config() ->> 'ambiente', 'homologacion', 'empieza en homologación');
select throws_ok(format('select _facturacion_preparar(array[%s]::bigint[], null, null, %L)', :v1, :'admin'),
  'P0001', 'Completá la configuración del emisor antes de facturar: falta CUIT, Razón social, Domicilio, Inicio de actividades, Punto de venta',
  'sin configuración no se factura');
select throws_ok(format($$select _facturacion_guardar_config('{"cuit": "30712345670"}', %L)$$, :'admin'),
  '22023', 'El CUIT del emisor no es válido: revisá los 11 números', 'CUIT inválido');
select throws_ok(format($$select _facturacion_guardar_config('{"ambiente": "produccion"}', %L)$$, :'admin'),
  '22023', null, 'el ambiente no se cambia guardando la configuración');
select throws_ok(format($$select _facturacion_guardar_config('{"color": "rojo"}', %L)$$, :'admin'),
  '22023', 'Dato de configuración desconocido: color', 'clave desconocida');
select throws_ok(format($$select _facturacion_guardar_config('{"punto_venta": 0}', %L)$$, :'admin'),
  '22023', 'El punto de venta tiene que ser un número entre 1 y 99998', 'punto de venta inválido');
select throws_ok(format($$select _facturacion_guardar_config('{"logo": "data:text/html;base64,AAAA"}', %L)$$, :'admin'),
  '22023', 'El logo tiene que ser una imagen PNG, JPG, GIF o WEBP', 'logo que no es imagen');
select throws_ok(format($$select _facturacion_guardar_config('{"inicio_actividades": "2999-01-01"}', %L)$$, :'admin'),
  '22023', 'La fecha de inicio de actividades no puede ser futura', 'inicio de actividades futuro');
select throws_ok(format($$select _facturacion_guardar_config('{"tope_identificacion": "NaN"}', %L)$$, :'admin'),
  '22023', null, 'tope NaN');
select is(
  (select row(c ->> 'cuit', c ->> 'razon_social', (c ->> 'completa')::boolean, (c ->> 'papel_mm')::int,
              c ->> 'actualizado_por_nombre')::text
   from _facturacion_guardar_config(jsonb_build_object('cuit', '30-71234567-1',
     'razon_social', '  VTV   Test SA ', 'domicilio', 'Ruta 3 km 10', 'iibb', '901-123456-7',
     'inicio_actividades', '2020-01-01', 'punto_venta', '3', 'papel_mm', 58,
     'logo', 'data:image/png;base64,iVBORw0KGgo='), :'admin') c),
  row('30712345671', 'VTV Test SA', true, 58, 'Usuario admin@test.local')::text,
  'guarda la configuración normalizada y queda completa');
select is(_facturacion_guardar_config('{"logo": null}', :'admin') ->> 'razon_social', 'VTV Test SA',
  'guardar es parcial: solo cambia las claves enviadas');
select is(_facturacion_config() ->> 'logo', null, 'y null borra un dato opcional');

-- ========================================================================================== clientes
select (_facturacion_guardar_cliente(null, '{"nombre": "Taller Pérez SRL", "doc_tipo": 80,
  "doc_nro": "20-12345678-6", "condicion_iva_id": 1, "email": " Pagos@Perez.com "}', :'admin')).id as cli_ri \gset
select is((select row(doc_nro, condicion_iva_id, email, activo)::text from _facturacion_clientes(p_buscar => 'Pérez')),
  row(20123456786::bigint, 1::smallint, 'pagos@perez.com', true)::text, 'alta de un cliente con CUIT');
select throws_ok(format($$select _facturacion_guardar_cliente(null, '{"nombre": "X", "doc_tipo": 80, "doc_nro": "20123456787", "condicion_iva_id": 1}', %L)$$, :'admin'),
  '22023', 'El CUIT del cliente no es válido: revisá los 11 números', 'CUIT del cliente inválido');
select throws_ok(format($$select _facturacion_guardar_cliente(null, '{"nombre": "X", "doc_tipo": 96, "doc_nro": "30111222", "condicion_iva_id": 1}', %L)$$, :'admin'),
  '22023', 'Con DNI solo se carga un consumidor final: para otra condición frente al IVA ingresá el CUIT',
  'DNI solo para consumidor final');
select throws_ok(format($$select _facturacion_guardar_cliente(null, '{"nombre": "X", "doc_tipo": 96, "doc_nro": "123", "condicion_iva_id": 5}', %L)$$, :'admin'),
  '22023', 'El DNI del cliente no es válido: tiene que tener 7 u 8 números', 'DNI inválido');
select throws_ok(format($$select _facturacion_guardar_cliente(null, '{"doc_tipo": 96, "doc_nro": "30111222", "condicion_iva_id": 5}', %L)$$, :'admin'),
  '22023', 'Ingresá el nombre o la razón social del cliente', 'el nombre es obligatorio');
select (_facturacion_guardar_cliente(null, '{"nombre": "Juan Cliente", "doc_tipo": 96,
  "doc_nro": "30.111.222", "condicion_iva_id": 5}', :'admin')).id as cli_dni \gset
select throws_ok(format($$select _facturacion_guardar_cliente(null, '{"nombre": "Otro", "doc_tipo": 80, "doc_nro": "20123456786", "condicion_iva_id": 6}', %L)$$, :'admin'),
  'P0001', 'Ya hay un cliente con ese CUIT : «Taller Pérez SRL»', 'documento repetido');
select is((select count(*)::int from _facturacion_clientes(p_buscar => '30111')), 1, 'busca por documento');
select is((select count(*)::int from _facturacion_clientes(p_buscar => null)), 2, 'sin búsqueda trae todos');
select is((_facturacion_guardar_cliente(:cli_dni, '{"domicilio": "Calle 1"}', :'admin')).nombre,
  'Juan Cliente', 'editar es parcial');

-- ============================================================================================ ventas
select is((select array_agg(id order by id) from _facturacion_ventas('sin_facturar')),
  array[:v1, :v2, :v3, :v4, :v5, :v6, :v7]::bigint[],
  'sin facturar: sin anuladas, ni de $ 0, ni con fecha pasada');
select is((select array_agg(id) from _facturacion_ventas('sin_facturar', p_cursor => :v4, p_limite => 2)),
  array[:v3, :v2]::bigint[], 'paginado por id desc');
select is((select row(vendedor, caja_nombre, medio, fecha)::text from _facturacion_ventas('sin_facturar') where id = :v1),
  row('Usuario cajero@test.local', 'Caja Test', 'efectivo', fecha_local(now()))::text,
  'trae vendedor, caja, medio y día de negocio');
select is((select count(*)::int from _facturacion_ventas('sin_facturar', p_vendedor => :'admin')), 0,
  'filtra por vendedor');
select throws_ok($$select * from _facturacion_ventas('todas')$$, '22023', null, 'estado desconocido');
select is((select array_agg(nombre) from _facturacion_vendedores()), array['Usuario cajero@test.local'],
  'vendedores con ventas facturables');
select is((select row(cantidad, total, neto, iva, no_facturables)::text
           from _facturacion_total_seleccion(array[:v1, :v2, :v_pasada, :v_anulada]::bigint[])),
  row(2, 40000.00, 33057.85, 6942.15, array[least(:v_anulada, :v_pasada), greatest(:v_anulada, :v_pasada)]::bigint[])::text,
  'total seleccionado: la BD suma y calcula neto e IVA');

-- ========================================================================================== preparar
select throws_ok(format($$select _facturacion_preparar('{}', null, null, %L)$$, :'admin'),
  '22023', 'Elegí al menos una venta para facturar', 'sin ventas');
select throws_ok(format($$select _facturacion_preparar(array(select generate_series(1, 51))::bigint[], null, null, %L)$$, :'admin'),
  '22023', 'Una factura agrupa hasta 50 ventas: elegiste 51', 'más de 50');
select throws_ok(format('select _facturacion_preparar(array[%s]::bigint[], null, %L, %L)', :v1, 'A', :'admin'),
  'P0001', null, 'Factura A sin cliente');
select throws_ok(format('select _facturacion_preparar(array[%s]::bigint[], %s, %L, %L)', :v1, :cli_ri, 'B', :'admin'),
  'P0001', '«Taller Pérez SRL» es IVA Responsable Inscripto: le corresponde Factura A, no B',
  'a un Responsable Inscripto no se le hace B');
select throws_ok(format('select _facturacion_preparar(array[%s]::bigint[], %s, %L, %L)', :v1, :cli_dni, 'A', :'admin'),
  'P0001', null, 'a un consumidor final no se le hace A');
select throws_ok(format('select _facturacion_preparar(array[%s]::bigint[], null, null, %L)', :v_anulada, :'admin'),
  'P0001', format('La venta N° %s está anulada: no se factura', :v_anulada), 'anulada');
select throws_ok(format('select _facturacion_preparar(array[%s]::bigint[], null, null, %L)', :v_cero, :'admin'),
  'P0001', format('La venta N° %s es de $ 0: no se factura', :v_cero), 'de $ 0');
select throws_ok(format('select _facturacion_preparar(array[%s]::bigint[], null, null, %L)', :v_pasada, :'admin'),
  'P0001', null, 'con fecha pasada');
select throws_ok('select _facturacion_preparar(array[999999]::bigint[], null, null, ''' || :'admin' || ''')',
  '22023', 'La venta N° 999999 no existe', 'inexistente');
select _facturacion_guardar_config('{"tope_identificacion": 30000}', :'admin');
select throws_ok(format('select _facturacion_preparar(array[%s, %s]::bigint[], null, null, %L)', :v1, :v2, :'admin'),
  'P0001', 'Desde $ 30.000,00 hay que identificar al consumidor final: elegí un cliente con CUIT o DNI',
  'desde el tope hay que identificar al consumidor final');
select is((_facturacion_preparar(array[:v1, :v2]::bigint[], :cli_dni, null, :'admin') ->> 'doc_tipo')::int, 96,
  'con un cliente identificado sí');
select _facturacion_guardar_config('{"tope_identificacion": 10000000}', :'admin');

-- ============================================================================== factura B simple
select (_facturacion_preparar(array[:v1]::bigint[], null, 'B', :'admin') ->> 'id')::bigint as f1 \gset
select is((select row(e ->> 'clase', (e ->> 'cbte_tipo')::int, (e ->> 'doc_tipo')::int, (e ->> 'doc_nro')::bigint,
                      (e ->> 'condicion_iva_id')::int, (e ->> 'neto')::numeric, (e ->> 'iva')::numeric,
                      (e ->> 'total')::numeric, e ->> 'estado', jsonb_array_length(e -> 'items'))::text
           from _facturacion_emision(:f1) e),
  row('B', 6, 99, 0::bigint, 5, 16528.93, 3471.07, 20000.00, 'preparada', 1)::text,
  'factura B a consumidor final: neto = total / 1,21 e IVA = total − neto');
select is((select estado from _facturacion_emisiones(p_estado => 'cancelada') limit 1), 'cancelada',
  'la preparada anterior de esas ventas (v1 + v2) quedó cancelada');
select is((_facturacion_emision(:f1) -> 'items' -> 0 ->> 'patente'), 'AA111AA', 'los ítems traen la patente');
select is((select row(e ->> 'estado', (e ->> 'intentos')::int, e -> 'emisor' ->> 'razon_social',
                      (e ->> 'pto_vta')::int)::text
           from _facturacion_tomar(:f1, :'admin') e),
  row('enviando', 1, 'VTV Test SA', 3)::text, 'tomar: enviando con la foto del emisor');
select throws_ok(format('select _facturacion_tomar(%s, %L)', :f1, :'admin'), 'P0001',
  format('La emisión N° %s se está enviando en este momento: esperá unos segundos', :f1), 'no se toma dos veces');
select throws_ok(format('select _facturacion_preparar(array[%s]::bigint[], null, null, %L)', :v1, :'admin'),
  'P0001', null, 'una venta en una emisión en curso no se prepara de nuevo');
select throws_ok(format('select _facturacion_registrar_numero(%s, 1, fecha_local(now()) + 20)', :f1),
  '22023', 'La fecha del comprobante tiene que estar dentro de los 10 días de hoy', 'fecha fuera de rango');
select is((_facturacion_registrar_numero(:f1, 1, fecha_local(now())) ->> 'numero')::bigint, 1::bigint,
  'registra el número antes de pedir el CAE');
select throws_ok(format('select _facturacion_registrar_numero(%s, 2, fecha_local(now()))', :f1), 'P0001', null,
  'no registra otro número sin reconciliar');
select throws_ok(format($$select _facturacion_autorizar(%s, 2, fecha_local(now()), '75123456789012', fecha_local(now()) + 10)$$, :f1),
  'P0001', null, 'el número autorizado tiene que ser el registrado');
select throws_ok(format($$select _facturacion_autorizar(%s, 1, fecha_local(now()), '123', fecha_local(now()) + 10)$$, :f1),
  '22023', 'El CAE tiene que tener 14 números', 'CAE inválido');
select is(_facturacion_autorizar(:f1, 1, fecha_local(now()), '75123456789012', fecha_local(now()) + 10,
            '[{"Code": 10217, "Msg": "obs"}]') ->> 'estado', 'autorizada', 'autorizada');
select is(
  (select convert_from(decode(substr(e ->> 'qr_url', length('https://www.arca.gob.ar/fe/qr/?p=') + 1), 'base64'), 'UTF8')::jsonb
   from _facturacion_emision(:f1) e),
  jsonb_build_object('ver', 1, 'fecha', to_char(fecha_local(now()), 'YYYY-MM-DD'), 'cuit', 30712345671,
    'ptoVta', 3, 'tipoCmp', 6, 'nroCmp', 1, 'importe', 20000.00, 'moneda', 'PES', 'ctz', 1,
    'tipoDocRec', 99, 'nroDocRec', 0, 'tipoCodAut', 'E', 'codAut', 75123456789012),
  'QR de ARCA armado por la BD (RG 4892)');
reset role;
select is((select row(factura_tipo, factura_pto_vta, factura_numero, factura_cae, factura_neto, factura_iva,
                      factura_emision_id, factura_cliente_id)::text from ventas where id = :v1),
  row(6::smallint, 3, 1::bigint, '75123456789012', 16528.93, 3471.07, :f1::bigint, null::bigint)::text,
  'la venta queda con su factura');
set local role facturacion_app;
select is((select factura_numero_texto from _facturacion_ventas('facturadas') where id = :v1), '00003-00000001',
  'aparece en facturadas');
select throws_ok(format('select _facturacion_preparar(array[%s]::bigint[], null, null, %L)', :v1, :'admin'),
  'P0001', format('La venta N° %s ya está facturada (Factura B 00003-00000001)', :v1), 'no se factura dos veces');
reset role;
select pg_temp.como(:'cajero');
select is((select factura_numero from ventas where id = :v1), 1::bigint,
  'el cajero ve la factura de una venta del turno abierto');
reset role;
set local role facturacion_app;

-- ============================================================================ factura A agrupada
select (_facturacion_preparar(array[:v4, :v3, :v2]::bigint[], :cli_ri, 'A', :'admin') ->> 'id')::bigint as fa \gset
select is((select row(e ->> 'clase', (e ->> 'cbte_tipo')::int, (e ->> 'doc_nro')::bigint, (e ->> 'total')::numeric,
                      (e ->> 'neto')::numeric, e ->> 'receptor_nombre', e -> 'venta_ids')::text
           from _facturacion_emision(:fa) e),
  row('A', 1, 20123456786::bigint, 20433.34, 16887.06, 'Taller Pérez SRL',
      jsonb_build_array(:v2, :v3, :v4))::text,
  'factura A agrupada: una emisión con las tres ventas');
select _facturacion_tomar(:fa, :'admin');
select is((_facturacion_registrar_numero(:fa, 1, fecha_local(now())) ->> 'numero_texto'), '00003-00000001',
  'la A tiene su propia numeración');
select _facturacion_autorizar(:fa, 1, fecha_local(now()), '75123456789013', fecha_local(now()) + 10);
reset role;
select is((select row(sum(factura_neto), sum(factura_iva), count(*))::text from ventas where factura_emision_id = :fa),
  row(16887.06, 3546.28, 3)::text, 'las partes suman exacto el neto y el IVA de la factura');
set local role facturacion_app;
reset role;
select ok((select bool_and(factura_neto + factura_iva = precio and factura_cliente_id = :cli_ri and factura_tipo = 1)
           from ventas where factura_emision_id = :fa),
  'cada venta: su parte suma su precio, con el cliente');
set local role facturacion_app;
reset role;
select is((select row(factura_neto, factura_iva)::text from ventas where id = :v3),
  row(82.65, 17.36)::text, 'una venta que no es la última: round(precio / 1,21, 2)');
set local role facturacion_app;
reset role;
select is((select factura_neto from ventas where id = :v2), 16887.06 - 82.65 - 275.48,
  'la de mayor precio absorbe el redondeo');
set local role facturacion_app;

-- ============================================================================================ rechazo
select (_facturacion_preparar(array[:v5]::bigint[], null, null, :'admin') ->> 'id')::bigint as f5 \gset
select _facturacion_tomar(:f5, :'admin');
select _facturacion_registrar_numero(:f5, 2, fecha_local(now()));
select is((select row(e ->> 'estado', e ->> 'numero', e -> 'errores' -> 0 ->> 'Code', e ->> 'mensaje')::text
           from _facturacion_rechazar(:f5, '[{"Code": 10016, "Msg": "Fecha"}]', '[]', 'ARCA rechazó') e),
  row('rechazada', null, '10016', 'ARCA rechazó')::text, 'rechazada: el número no se consumió');
select is(_facturacion_emision(:f5) ->> 'numero_registrado_en', null,
  'rechazada: tampoco queda cuándo se registró el número');
select throws_ok(format('select _facturacion_tomar(%s, %L)', :f5, :'admin'), 'P0001',
  format('ARCA rechazó la emisión N° %s: revisá el motivo y prepará la factura de nuevo', :f5),
  'una rechazada no se vuelve a enviar');
reset role;
select is((select factura_cae from ventas where id = :v5), null, 'la venta sigue sin facturar');
set local role facturacion_app;

-- ===================================================== sin respuesta → a confirmar → descartar / autorizar
select (_facturacion_preparar(array[:v5]::bigint[], null, null, :'admin') ->> 'id')::bigint as f5b \gset
select _facturacion_tomar(:f5b, :'admin');
select is(_facturacion_sin_respuesta(:f5b, 'Se cortó internet') ->> 'estado', 'preparada',
  'sin respuesta y sin número: vuelve a preparada');
select _facturacion_tomar(:f5b, :'admin');
select _facturacion_registrar_numero(:f5b, 2, fecha_local(now()));
select is(_facturacion_sin_respuesta(:f5b, 'Timeout') ->> 'estado', 'a_confirmar',
  'sin respuesta con número: a confirmar');
select (_facturacion_preparar_prueba('B', null, :'admin') ->> 'id')::bigint as prueba_b \gset
select throws_ok(format('select _facturacion_tomar(%s, %L)', :prueba_b, :'admin'), 'P0001', null,
  'con una a confirmar no se emite otra del mismo punto de venta y tipo');
select throws_ok(format('select _facturacion_cambiar_ambiente(%L, %L, %L)', 'produccion',
    'Las facturas tendrán validez fiscal', :'admin'),
  'P0001', format('La emisión N° %s está en curso: terminala o reconciliala antes de cambiar de ambiente', :f5b),
  'ni se cambia de ambiente');
select throws_ok(format($$select _facturacion_guardar_config('{"punto_venta": 4}', %L)$$, :'admin'),
  'P0001', null, 'ni el punto de venta');
select is((select array_agg(id) from _facturacion_emisiones(p_estado => 'en_curso')), array[:f5b]::bigint[],
  'las en curso se listan para reconciliar');
select is((select emision_en_curso_estado from _facturacion_ventas('sin_facturar') where id = :v5), 'a_confirmar',
  'la venta aparece con su emisión en curso');
select is((_facturacion_tomar(:f5b, :'admin') ->> 'numero')::bigint, 2::bigint,
  'se retoma conservando el número para reconciliar');
select ok(_facturacion_emision(:f5b) ->> 'numero_registrado_en' is not null
      and (select numero_registrado_en from _facturacion_emisiones(p_estado => 'en_curso') where id = :f5b) is not null,
  'queda cuándo se registró el número (en la emisión y en el historial)');
select throws_ok(format('select _facturacion_descartar_numero(%s)', :f5b), 'P0001',
  'ARCA puede estar procesando todavía el comprobante N° 00003-00000002: reintentá en unos minutos',
  'un número registrado hace menos de 5 minutos no se descarta');
reset role;
update facturacion_emisiones set numero_registrado_en = now() - interval '6 minutes' where id = :f5b;
set local role facturacion_app;
select is((select row(e ->> 'estado', e ->> 'numero', e ->> 'numero_registrado_en')::text
           from _facturacion_descartar_numero(:f5b) e),
  row('enviando', null, null)::text, 'pasados 5 minutos y sin figurar en ARCA: se descarta');
select _facturacion_registrar_numero(:f5b, 2, fecha_local(now()));
select is(_facturacion_autorizar(:f5b, 2, fecha_local(now()), '75123456789014', fecha_local(now()) + 10) ->> 'estado',
  'autorizada', 'y se autoriza con un número nuevo');

select (_facturacion_preparar(array[:v6]::bigint[], null, null, :'admin') ->> 'id')::bigint as f6 \gset
select _facturacion_tomar(:f6, :'admin');
select _facturacion_registrar_numero(:f6, 3, fecha_local(now()));
select _facturacion_sin_respuesta(:f6, 'Timeout');
select _facturacion_tomar(:f6, :'admin');
select is(_facturacion_autorizar(:f6, 3, fecha_local(now()), '75123456789015', fecha_local(now()) + 10)
  ->> 'numero_texto', '00003-00000003', 'a confirmar que sí figura en ARCA: se autoriza con su número');

-- Venta anulada mientras se enviaba: queda facturada (ARCA ya la autorizó) y con NC pendiente
select (_facturacion_preparar(array[:v7]::bigint[], null, null, :'admin') ->> 'id')::bigint as f7 \gset
select _facturacion_tomar(:f7, :'admin');
reset role;
select pg_temp.como(:'admin');
select lives_ok(format('select anular_venta(%s, %L)', :v7, 'Error'), 'anular_venta sigue funcionando');
reset role;
set local role facturacion_app;
select _facturacion_registrar_numero(:f7, 4, fecha_local(now()));
select _facturacion_autorizar(:f7, 4, fecha_local(now()), '75123456789016', fecha_local(now()) + 10);
select is((select array_agg(id) from _facturacion_ventas('nc_pendiente')), array[:v7]::bigint[],
  'la anulada mientras se enviaba queda con la NC pendiente');

-- Una sola emisión en curso por punto de venta y tipo (índice)
reset role;
select throws_ok(format($$insert into facturacion_emisiones (tipo, cbte_tipo, ambiente, cuit_emisor, pto_vta,
    estado, venta_ids, doc_tipo, doc_nro, condicion_iva_id, neto, iva, total, fecha_serv_desde,
    fecha_serv_hasta, usuario_id, enviando_desde)
  select 'factura', 6, 'homologacion', '30712345671', 3, 'enviando', array[%s]::bigint[], 99, 0, 5,
    100, 21, 121, current_date, current_date, %L, now()
  from generate_series(1, 2)$$, :v5, :'admin'),
  '23505', null, 'la base no admite dos emisiones en curso del mismo punto de venta y tipo');
select throws_ok(format($$update ventas set factura_tipo = 6 where id = %s$$, :v_cero),
  '23514', null, 'la factura de una venta va completa o no va');
set local role facturacion_app;

-- ============================================================================================ prueba
select is((select row(e ->> 'estado', e ->> 'prueba', (e ->> 'total')::numeric, e -> 'venta_ids',
                      e -> 'items' -> 0 ->> 'servicio')::text
           from _facturacion_tomar(:prueba_b, :'admin') e),
  row('enviando', 'true', 121.00, '[]'::jsonb, 'Servicio de prueba (homologación)')::text,
  'factura B de prueba de $ 121, sin ventas');
select _facturacion_registrar_numero(:prueba_b, 5, fecha_local(now()));
select is(_facturacion_autorizar(:prueba_b, 5, fecha_local(now()), '75123456789017', fecha_local(now()) + 10) ->> 'estado',
  'autorizada', 'la prueba se autoriza');
select throws_ok(format($$select _facturacion_preparar_prueba('A', '{"cuit": "20123456787"}', %L)$$, :'admin'),
  '22023', 'El CUIT del cliente de prueba no es válido: revisá los 11 números', 'prueba A con CUIT inválido');
select is((select row((e ->> 'cbte_tipo')::int, (e ->> 'doc_nro')::bigint, (e ->> 'condicion_iva_id')::int)::text
           from _facturacion_preparar_prueba('A', '{"cuit": "27-33333333-9"}', :'admin') e),
  row(1, 27333333339::bigint, 1)::text, 'prueba A a un CUIT');

-- ======================================================================================== nota de crédito
select throws_ok(format('select _facturacion_preparar_nc(%s, %L)', :v5, :'admin'), 'P0001',
  format('La venta N° %s no está anulada: la nota de crédito se emite solo al anular una venta facturada', :v5),
  'NC de una venta sin anular');
select throws_ok(format('select _facturacion_preparar_nc(%s, %L)', :v_anulada, :'admin'), 'P0001', null,
  'NC de una venta sin factura');
reset role;
select pg_temp.como(:'admin');
select anular_venta(:v1, 'Cobro duplicado');
select anular_venta(:v3, 'Error');
reset role;
set local role facturacion_app;
select is((select array_agg(id order by id) from _facturacion_ventas('nc_pendiente')), array[:v1, :v3, :v7]::bigint[],
  'anular ventas facturadas deja la NC pendiente');
select (_facturacion_preparar_nc(:v1, :'admin') ->> 'id')::bigint as nc1 \gset
select is((select row((e ->> 'cbte_tipo')::int, (e -> 'asociada' ->> 'id')::bigint, e -> 'asociada' ->> 'numero_texto',
                      (e ->> 'total')::numeric, (e ->> 'neto')::numeric, (e ->> 'doc_tipo')::int)::text
           from _facturacion_emision(:nc1) e),
  row(8, :f1::bigint, '00003-00000001', 20000.00, 16528.93, 99)::text,
  'NC B (8) asociada a su factura, por el importe de esa venta');
select _facturacion_tomar(:nc1, :'admin');
select _facturacion_registrar_numero(:nc1, 1, fecha_local(now()));
select _facturacion_autorizar(:nc1, 1, fecha_local(now()), '75123456789018', fecha_local(now()) + 10);
reset role;
select is((select row(nc_tipo, nc_numero, nc_cae, nc_neto + nc_iva)::text from ventas where id = :v1),
  row(8::smallint, 1::bigint, '75123456789018', 20000.00)::text, 'la venta queda con su NC');
set local role facturacion_app;
select throws_ok(format('select _facturacion_preparar_nc(%s, %L)', :v1, :'admin'), 'P0001', null,
  'una sola NC por venta');
select is((select row((e ->> 'cbte_tipo')::int, (e ->> 'total')::numeric, (e ->> 'neto')::numeric,
                      (e ->> 'doc_nro')::bigint)::text
           from _facturacion_preparar_nc(:v3, :'admin') e),
  row(3, 100.01, 82.65, 20123456786::bigint)::text,
  'NC A (3) de una venta de una factura agrupada: solo su parte, mismo cliente');
select is((select row(ventas_sin_facturar, nc_pendientes, emisiones_en_curso, configuracion_completa, ambiente)::text
           from _facturacion_estado_base()),
  row(0::bigint, 2::bigint, 0::bigint, true, 'homologacion')::text, 'estado base para "Verificar todo"');
reset role;
select is((select count(*)::int from _facturacion_emisiones(p_estado => null, p_limite => 500)),
  (select count(*)::int from facturacion_emisiones), 'el historial trae todas');
set local role facturacion_app;

-- ================================================================================== cambio de ambiente
select throws_ok(format('select _facturacion_cambiar_ambiente(%L, %L, %L)', 'produccion', 'si', :'admin'),
  'P0001', 'Para pasar a producción confirmá escribiendo exactamente: Las facturas tendrán validez fiscal',
  'producción exige la confirmación');
select throws_ok(format('select _facturacion_cambiar_ambiente(%L, null, %L)', 'pruebas', :'admin'),
  '22023', null, 'ambiente desconocido');
select is(_facturacion_cambiar_ambiente('produccion', 'Las facturas tendrán validez fiscal', :'admin') ->> 'ambiente',
  'produccion', 'pasa a producción');
reset role;
select is((select count(*)::int from facturacion_emisiones where estado = 'preparada'), 0,
  'lo preparado se cancela');
set local role facturacion_app;
reset role;
select is((select count(*)::int from ventas where factura_cae is not null or nc_cae is not null), 0,
  'lo facturado en homologación vuelve a quedar sin facturar');
set local role facturacion_app;
select throws_ok(format('select _facturacion_preparar_prueba(%L, null, %L)', 'B', :'admin'), 'P0001',
  'Las facturas de prueba se emiten solo en homologación', 'en producción no hay pruebas');
select is(_facturacion_cambiar_ambiente('homologacion', null, :'admin') ->> 'ambiente', 'homologacion',
  'volver a homologación no pide confirmación');

-- ============================================================================================ tutorial
select is((select row(paso, hechos, terminado)::text from _facturacion_tutorial_leer(:'cajero')),
  row(0, '{}'::jsonb, false)::text, 'tutorial sin empezar');
select is((select row(paso, hechos ->> 'certificado', terminado)::text
           from _facturacion_tutorial_guardar(:'cajero', 3, '{"certificado": true}', false)),
  row(3, 'true', false)::text, 'guarda el progreso');
select is((select paso from _facturacion_tutorial_leer(:'cajero')), 3, 'y se retoma');
select throws_ok(format($$select _facturacion_tutorial_guardar(%L, -1, '{}', false)$$, :'cajero'),
  '22023', 'El paso del tutorial no es válido', 'paso inválido');

-- ==================================================================== migración 61: solo admin configura
select throws_ok(format($$select _facturacion_guardar_config('{"papel_mm": 58}', %L)$$, :'cajero'),
  '42501', 'Solo un administrador puede cambiar la configuración de facturación',
  'un facturador que no es admin no cambia la configuración');
select throws_ok(format('select _facturacion_cambiar_ambiente(%L, null, %L)', 'homologacion', :'cajero'),
  '42501', 'Solo un administrador puede cambiar la configuración de facturación', 'ni el ambiente');
select lives_ok(format('select _facturacion_exigir_admin(%L)', :'admin'), 'exigir admin: el admin pasa');
select throws_ok(format('select _facturacion_exigir_admin(%L)', :'cajero'), '42501',
  'Solo un administrador puede cambiar la configuración de facturación', 'exigir admin: el cajero no');
select throws_ok(format('select _facturacion_exigir_admin(%L)', :'inactivo'), '42501', null,
  'exigir admin: un usuario desactivado tampoco');

-- ============================================================================================ auditoría
select throws_ok(format('select _facturacion_auditar(%L, %L, %L)', :'cajero', 'descargar_clave', 'homologacion'),
  '42501', null, 'solo se audita a un admin');
select throws_ok(format('select _facturacion_auditar(%L, %L, %L)', :'admin', 'cambiar_ambiente', 'produccion'),
  '22023', null, 'el cambio de ambiente no se audita a mano');
select throws_ok(format('select _facturacion_auditar(%L, %L, %L)', :'admin', 'borrar_todo', 'homologacion'),
  '22023', 'Acción de auditoría desconocida: borrar_todo', 'acción desconocida');
select throws_ok(format('select _facturacion_auditar(%L, %L, %L)', :'admin', 'generar_clave', 'pruebas'),
  '22023', null, 'ambiente desconocido');
select is((select row(accion, ambiente, usuario_id)::text
           from _facturacion_auditar(:'admin', 'descargar_clave', 'homologacion')),
  row('descargar_clave', 'homologacion', :'admin'::uuid)::text, 'se audita la descarga de la clave');
reset role;
select is((select array_agg(accion || ':' || ambiente order by id) from facturacion_auditoria),
  array['cambiar_ambiente:produccion', 'cambiar_ambiente:homologacion', 'descargar_clave:homologacion'],
  'quedan los cambios de ambiente y la descarga, en orden');
set local role facturacion_app;

-- ======================================================================= agente de impresión solo local
select throws_ok(format($$select _facturacion_guardar_config('{"agente_url": "http://192.168.0.5:9100"}', %L)$$, :'admin'),
  '22023', 'La dirección del agente de impresión tiene que ser http://localhost:<puerto> o http://127.0.0.1:<puerto> (por ejemplo http://localhost:9100)',
  'el agente no puede estar en otra PC');
select throws_ok(format($$select _facturacion_guardar_config('{"agente_url": "http://localhost:70000"}', %L)$$, :'admin'),
  '22023', null, 'puerto fuera de rango');
select throws_ok(format($$select _facturacion_guardar_config('{"agente_url": "https://localhost:9100"}', %L)$$, :'admin'),
  '22023', null, 'solo http');
select is(_facturacion_guardar_config('{"agente_url": " HTTP://LOCALHOST:9100/ "}', :'admin') ->> 'agente_url',
  'http://localhost:9100', 'se guarda en minúsculas y sin la barra final');
select is(_facturacion_guardar_config('{"agente_url": "http://127.0.0.1:9100"}', :'admin') ->> 'agente_url',
  'http://127.0.0.1:9100', '127.0.0.1 también');

-- ================================================================ textos sin caracteres de control
select is((select row(nombre, domicilio)::text
           from _facturacion_guardar_cliente(null,
             '{"nombre": " Taller\n\tSur ", "doc_tipo": 96, "doc_nro": "30111223", "condicion_iva_id": 5, "domicilio": "Calle\r\n1"}',
             :'admin')),
  row('Taller Sur', 'Calle 1')::text, 'los saltos de línea pegados en el cliente pasan a ser un espacio');
select throws_ok(format($$select _facturacion_guardar_cliente(null, '{"nombre": "X", "doc_tipo": 96, "doc_nro": "30111224", "condicion_iva_id": 5, "email": "a\u0007@b.com"}', %L)$$, :'admin'),
  '22023', 'El email del cliente no es válido', 'un email con caracteres de control se rechaza');
select is(_facturacion_guardar_config('{"razon_social": "VTV\nTest SA"}', :'admin') ->> 'razon_social',
  'VTV Test SA', 'también en la configuración');
reset role;
select throws_ok(format($$update facturacion_clientes set nombre = 'A' || chr(10) || 'B' where id = %s$$, :cli_ri),
  '23514', null, 'la tabla no admite caracteres de control (CHECK)');
set local role facturacion_app;

-- ============================================== cambiar el punto de venta cancela lo preparado
select (_facturacion_preparar(array[:v2]::bigint[], null, null, :'admin') ->> 'id')::bigint as f_pv \gset
select _facturacion_guardar_config('{"punto_venta": 4}', :'admin');
select is((select row(e ->> 'estado', e ->> 'mensaje')::text from _facturacion_emision(:f_pv) e),
  row('cancelada', 'Se canceló porque cambió el CUIT o el punto de venta')::text,
  'cambiar el punto de venta cancela lo preparado con el anterior');
select (_facturacion_preparar(array[:v2]::bigint[], null, null, :'admin') ->> 'id')::bigint as f_pv2 \gset
select _facturacion_guardar_config('{"papel_mm": 58}', :'admin');
select is(_facturacion_emision(:f_pv2) ->> 'estado', 'preparada', 'otros datos no cancelan nada');

reset role;
select * from finish();
rollback;
