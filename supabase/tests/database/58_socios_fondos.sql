-- Migración 74: socios y fondos por socio. El turno es de un socio: el efectivo inicial sale de su
-- efectivo y todo lo del turno (cierre de efectivo y de QR, transferencias cobradas al vender, gastos)
-- va a su fondo; lo de después del cierre también. Fondo general: lo del admin sin turno, los depósitos
-- de facturas A y los turnos anteriores. Traspasos socio ↔ general y movimientos manuales por fondo.
begin;
\ir _helpers.psql
select plan(45);

select * from pg_temp.escenario() \gset
select id as comida from categorias_gasto where nombre = 'Comida' \gset
insert into empresas (razon_social, cuit) values ('Transportes Córdoba SA', '30712345671') returning id as emp \gset

-- Firmas y privilegios -----------------------------------------------------------------------------------
select is((select array_agg(p.oid::regprocedure::text order by 1) from pg_proc p
           where p.pronamespace = 'public'::regnamespace
             and p.proname in ('abrir_turno', 'movimiento_fondos', 'resumen_fondos')),
  array['abrir_turno(bigint,bigint,numeric)',
        'movimiento_fondos(cuenta_fondos,tipo_mov_fondos,numeric,text,bigint)',
        'resumen_fondos(date,date)'],
  'abrir_turno con socio, movimiento_fondos con socio y resumen_fondos: una sola firma cada una');
select ok(not has_function_privilege('authenticated',
  'public._mover_efectivo_en(bigint, public.tipo_mov_efectivo, numeric, text, bigint, bigint, bigint, bigint)',
  'execute'), '_mover_efectivo_en es interna');
select ok(not has_function_privilege('anon',
  'public.traspaso_fondos(public.cuenta_fondos, numeric, text, bigint, bigint)', 'execute'),
  'anon no hace traspasos');

-- Socios: catálogo del admin ------------------------------------------------------------------------------
select pg_temp.como(:'cajero');
select is((select count(*)::int from socios), 0, 'el cajero no lee los socios');
select throws_ok($$insert into socios (nombre) values ('Intruso')$$, '42501', null, 'el cajero no crea socios');
select throws_ok(format('select movimiento_fondos(%L, %L, 100, %L, %s)', 'efectivo', 'ingreso', 'x', :socio),
  '42501', null, 'el cajero no mueve fondos de un socio');
reset role;

select pg_temp.como(:'admin');
insert into socios (nombre) values ('  Ana   Pérez ') returning id as ana \gset
select is((select nombre from socios where id = :ana), 'Ana Pérez', 'el nombre se normaliza');
select throws_ok($$insert into socios (nombre) values ('ana pérez')$$, '23505', null,
  'no hay dos socios con el mismo nombre (sin mayúsculas)');
select throws_ok(format('update socios set saldo_efectivo = 1000 where id = %s', :ana), '42501', null,
  'el saldo del socio no se escribe directo');
insert into socios (nombre) values ('Socio Inactivo') returning id as inactivo \gset
update socios set activo = false where id = :inactivo;

-- Abrir turno: socio obligatorio, activo y con efectivo ------------------------------------------------------
select throws_ok(format('select abrir_turno(%s, null, 100)', :caja), '22023',
  'Elegí el socio al que va la plata de esta caja', 'sin socio no se abre');
select throws_ok(format('select abrir_turno(%s, %s, 100)', :caja, :inactivo), '22023',
  'El socio no existe o está desactivado', 'un socio desactivado no abre cajas');
select throws_ok(format('select abrir_turno(%s, %s, 100)', :caja, :ana), 'P0001',
  'No alcanza el efectivo de Ana Pérez: tiene $ 0,00 y se necesitan $ 100,00', 'sin efectivo del socio no se abre');

select movimiento_efectivo('fondo_inicial', 50000, 'Caja de cambio');
select lives_ok(format('select movimiento_fondos(%L, %L, 1000, %L, %s)', 'efectivo', 'fondo_inicial',
  'Lo que puso Ana', :ana), 'saldo inicial de efectivo del socio');
select is((select saldo_efectivo from socios where id = :ana), 1000.00::numeric, 'el efectivo de Ana');
select (abrir_turno(:caja, :ana, 300)).id as turno \gset
select is((select row(socio_id, (select saldo_efectivo from socios where id = :ana),
                      (select saldo from caja_efectivo))::text from turnos where id = :turno),
  row(:ana, 700.00, 50000.00)::text, 'el efectivo inicial sale del socio, no de la caja de cambio');
select is((select socio_nombre from v_turnos where id = :turno), 'Ana Pérez', 'v_turnos: el socio del turno');
reset role;

-- Ventas y gastos del turno -----------------------------------------------------------------------------
select pg_temp.como(:'cajero');
select (registrar_venta(:turno, :servicio, 'efectivo', 'EF111AA')).id as v_ef \gset
select (registrar_venta(:turno, :servicio, 'qr', 'QR111AA')).id as v_qr \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'CF111AA',
  p_cliente_transferencia => 'consumidor_final')).id as v_cf \gset
select (registrar_venta(:turno, :servicio, 'transferencia', 'EM111AA', p_cliente_transferencia => 'empresa',
  p_empresa_id => :emp, p_transferencia_pagada => false)).id as v_pend \gset
select (registrar_gasto(:comida, 500, 'efectivo', 'Almuerzo', :turno)).id as g_ef \gset
select (registrar_gasto(:comida, 300, 'transferencia', 'Delivery', :turno)).id as g_tr \gset
reset role;

select pg_temp.como(:'admin');
select is((select array_agg(row(clave like 'venta:%', socio_id, monto)::text order by clave)
           from v_movimientos_fondos where cuenta = 'transferencia' and turno_id = :turno),
  array[row(false, :ana, -300.00)::text, row(true, :ana, 20000.00)::text],
  'turno abierto: la transferencia cobrada al vender y el gasto por transferencia ya son del socio');
select is((select socio_nombre from v_movimientos_caja where tipo = 'gasto' and id = :g_ef), 'Ana Pérez',
  'v_movimientos_caja: el gasto del turno es del socio');

-- Cierre: 300 + 20.000 − 500 = 19.800 esperado; se cuentan 19.700 (faltan 100). QR: 20.000, se anotan 20.000.
select lives_ok(format('select cerrar_turno(%s, 19700, 20000)', :turno), 'cierra el turno de Ana');
select is((select saldo_efectivo from socios where id = :ana), 20400.00::numeric,
  'al socio vuelve lo contado (700 + 19.700)');
select is((select saldo from caja_efectivo), 50000.00::numeric, 'la caja de cambio no se movió');
select is((select array_agg(row(tipo, monto, socio_id)::text order by id) from movimientos_efectivo
           where turno_id = :turno),
  array[row('apertura_turno', -300.00, :ana)::text, row('cierre_turno', 19800.00, :ana)::text,
        row('faltante_cierre', -100.00, :ana)::text],
  'apertura, cierre por lo esperado y faltante: todo en el efectivo del socio');
select is((select socio_id from v_movimientos_fondos
           where clave = format('cierre_qr:%s', lpad(:turno::text, 19, '0'))), :ana::bigint,
  'el cierre de QR va a la transferencia del socio');

select is((select row(saldo, ingresos, egresos)::text from resumen_fondos() where socio_id = :ana and cuenta = 'efectivo'),
  row(20400.00, 20800.00, 400.00)::text, 'resumen_fondos: efectivo de Ana (saldo inicial + cierre; apertura y faltante)');
select is((select saldo from resumen_fondos() where socio_id = :ana and cuenta = 'transferencia'),
  39700.00::numeric, 'resumen_fondos: transferencia de Ana (QR + consumidor final − gasto)');
select is((select row(socio_nombre, saldo)::text from resumen_fondos() where socio_id is null and cuenta = 'efectivo'),
  row('Fondo general', 50000.00)::text, 'resumen_fondos: el efectivo del fondo general es la caja de cambio');
select is((select count(*)::int from resumen_fondos()),
  (1 + (select count(*)::int from socios)) * 2, 'resumen_fondos: una fila por fondo y cuenta');

-- La transferencia pendiente de la empresa va al general cuando se deposita.
select (crear_factura_a(:emp, array[:v_pend]::bigint[], public.fecha_local(now()))).id as fac \gset
select marcar_factura_a_depositada(:fac);
select is((select socio_id from v_movimientos_fondos where clave = format('deposito:%s', lpad(:fac::text, 19, '0'))),
  null::bigint, 'el depósito de una factura A va al fondo general');

-- Después del cierre: anular sale del socio o vuelve a él ---------------------------------------------------
select lives_ok(format($$select anular_venta(%s, 'Cobro duplicado')$$, :v_ef), 'el admin anula la venta en efectivo');
select is((select saldo_efectivo from socios where id = :ana), 400.00::numeric,
  'la venta anulada después del cierre sale del efectivo del socio');
select lives_ok(format($$select anular_gasto(%s, 'No era de la planta')$$, :g_ef), 'anula el gasto en efectivo');
select is((select saldo_efectivo from socios where id = :ana), 900.00::numeric, 'el gasto vuelve al socio');
select lives_ok(format($$select anular_venta(%s, 'Error')$$, :v_cf), 'anula la transferencia cobrada al vender');
select is((select socio_id from v_movimientos_fondos
           where clave = format('venta_anulada:%s:transferencia', lpad(:v_cf::text, 19, '0'))), :ana::bigint,
  'el reverso sale de la transferencia del socio');

-- Traspasos -------------------------------------------------------------------------------------------
select throws_ok(format($$select traspaso_fondos('efectivo', 100, 'x')$$), '22023',
  'Un traspaso es entre un socio y el fondo general: elegí el socio', 'sin socio no hay traspaso');
select throws_ok(format($$select traspaso_fondos('efectivo', 1000, 'Al general', %s)$$, :ana), 'P0001',
  'No alcanza el efectivo de Ana Pérez: tiene $ 900,00 y se necesitan $ 1.000,00', 'el socio no queda en negativo');
select lives_ok(format($$select traspaso_fondos('efectivo', 900, 'Al general', %s)$$, :ana),
  'Ana pasa su efectivo al general');
select is((select row((select saldo_efectivo from socios where id = :ana), saldo)::text from caja_efectivo),
  row(0.00, 50900.00)::text, 'sale del socio y entra a la caja de cambio');
select lives_ok(format($$select traspaso_fondos('transferencia', 10000, 'Para gastos', null, %s)$$, :ana),
  'el general pasa transferencia a Ana');
select is((select array_agg(row(origen, socio_id, monto, descripcion)::text order by socio_id nulls first)
           from v_movimientos_fondos where cuenta = 'transferencia' and traspaso_id is not null),
  array[row('traspaso', null, -10000.00, 'Pasado a Ana Pérez')::text,
        row('traspaso', :ana, 10000.00, 'Recibido del fondo general')::text],
  'el traspaso deja una fila en cada fondo');
select throws_ok(format($$select traspaso_fondos('transferencia', 1000000, 'x', %s)$$, :ana), 'P0001', null,
  'un traspaso de transferencia no deja el origen en negativo');

-- Retiro manual del socio y gastos por socio -------------------------------------------------------------
select throws_ok(format('select movimiento_fondos(%L, %L, 1000000, %L, %s)', 'transferencia', 'retiro', 'x', :ana),
  'P0001', null, 'un retiro no deja la transferencia del socio en negativo');
select lives_ok(format('select movimiento_fondos(%L, %L, 5000, %L, %s)', 'transferencia', 'retiro',
  'Retiro de Ana', :ana), 'retiro de la transferencia del socio');
select is((select row(socio_nombre, cantidad, total, total_efectivo, total_transferencia)::text
           from resumen_gastos_socios() where socio_id = :ana),
  row('Ana Pérez', 1, 300.00, 0.00, 300.00)::text, 'resumen_gastos_socios: los gastos sin anular del socio');
select is((select array_agg(socio_nombre order by socio_nombre) from resumen_gastos_socios()
           where socio_id is null or socio_id = :inactivo),
  array['Fondo general'], 'el general siempre; un socio desactivado sin gastos no aparece');
reset role;

select * from finish();
rollback;
