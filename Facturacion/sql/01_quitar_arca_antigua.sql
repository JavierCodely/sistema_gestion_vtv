-- Quitar la integración ARCA anterior (decisión del negocio, 2026-12-09; Facturacion/PROMPT.md §0 y §2).
--
-- La facturación pasa a la app `Facturacion/` (migración 60: columnas `factura_*` / `nc_*` en `ventas`
-- y tablas `facturacion_*`). No hay ninguna factura emitida (ni de homologación ni de producción): se
-- borran las tablas sin pasar datos.
--
-- Se borra todo lo que crearon o tocaron las migraciones 23, 24, 25, 28 (grants a service_role), 29
-- (trigger que impedía facturar ventas con fecha pasada), 32 (columnas de `ventas` para service_role),
-- 33 (`comprobantes.actualizado_por`, política del cajero, `v_comprobantes`), 35 (Realtime de
-- `comprobantes`) y 47 (`anular_venta` con la nota de crédito automática):
--   * vista `v_comprobantes`;
--   * tablas `comprobantes`, `arca_intentos`, `arca_tokens`, `arca_configuracion`, `arca_condiciones_iva`
--     (con sus políticas, índices, triggers y su lugar en la publicación de Realtime);
--   * funciones `preparar_factura`, `puede_emitir_comprobante`, `_neto_iva`, todas las `_arca_*`,
--     `_tg_arca_configuracion_normalizar` y `tg_comprobante_sin_venta_pasada`;
--   * enums `ambiente_arca`, `tipo_comprobante`, `estado_comprobante`;
--   * los secretos de Vault `arca_certificado` y `arca_clave`;
--   * el `select` por columna de `ventas` que tenía service_role (migración 32): ya nadie lo usa.
--
-- Se conserva `cuit_valido()` (la usa la migración 60).
-- `anular_venta` queda igual que en la migración 47, sin el bloque de comprobantes: la nota de
-- crédito pendiente pasa a ser un estado derivado de las columnas nuevas (anulada + `factura_cae` +
-- sin `nc_cae`).
-- Se aplica con o sin datos; no exige nada.

-- Realtime: `comprobantes` sale de la publicación (borrar la tabla también lo haría; explícito).
do $$
begin
  if exists (select 1 from pg_publication_tables
             where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'comprobantes') then
    alter publication supabase_realtime drop table public.comprobantes;
  end if;
end;
$$;

drop view public.v_comprobantes;

-- Trigger de la migración 29 (ventas con fecha pasada no se facturan): la regla pasa a la 60.
drop trigger comprobantes_sin_venta_pasada on public.comprobantes;
drop function public.tg_comprobante_sin_venta_pasada();

-- Funciones (antes que las tablas: varias devuelven sus tipos de fila).
drop function public.preparar_factura(bigint, integer, smallint, bigint, text);
drop function public.puede_emitir_comprobante(bigint);
drop function public._neto_iva(numeric);
drop function public._arca_config_lista();
drop function public._arca_tomar(bigint);
drop function public._arca_en_emision(bigint, uuid);
drop function public._arca_registrar_numero(bigint, uuid, bigint, date);
drop function public._arca_autorizar(bigint, uuid, bigint, date, text, date, text);
drop function public._arca_rechazar(bigint, uuid, text);
drop function public._arca_liberar(bigint, uuid, text);
drop function public._arca_descartar_numero(bigint, uuid);
drop function public._arca_registrar_intento(bigint, text, public.ambiente_arca, boolean, text, jsonb,
  jsonb, text, text, integer, uuid);
drop function public._arca_actualizar_condiciones(jsonb);
drop function public._arca_token(public.ambiente_arca, text);
drop function public._arca_guardar_token(public.ambiente_arca, text, text, text, timestamptz);
drop function public._arca_guardar_credenciales(text, text, text, text, timestamptz, uuid);
drop function public._arca_credenciales();

-- Secretos de Vault (certificado y clave de la integración anterior).
delete from vault.secrets where name in ('arca_certificado', 'arca_clave');

-- Tablas (el log y las notas de crédito apuntan a los comprobantes; los comprobantes, a las condiciones).
drop table public.arca_intentos;
drop table public.comprobantes;
drop table public.arca_tokens;
drop table public.arca_condiciones_iva;
drop table public.arca_configuracion;
drop function public._tg_arca_configuracion_normalizar();

drop type public.ambiente_arca;
drop type public.tipo_comprobante;
drop type public.estado_comprobante;

-- service_role ya no lee `ventas` (lo hacía solo para `v_comprobantes`, migración 32).
revoke select (id, turno_id, servicio_nombre, patente) on public.ventas from service_role;

-- Que no quede nada colgado (por si la nube tuviera algún objeto de más).
do $$
declare
  v_restos text;
begin
  select string_agg(p.oid::regprocedure::text, ', ') into v_restos
  from pg_proc p
  where p.pronamespace = 'public'::regnamespace
    and (p.proname like '\_arca\_%' or p.proname like '\_tg\_arca\_%'
         or p.proname in ('preparar_factura', 'puede_emitir_comprobante', '_neto_iva',
                          'tg_comprobante_sin_venta_pasada'));
  if v_restos is not null then
    raise exception 'Quedaron funciones de la facturación anterior: %', v_restos;
  end if;
end;
$$;

-- Anular venta: igual que la migración 47, sin el bloque de comprobantes ------------------------------

create or replace function public.anular_venta(p_venta_id bigint, p_motivo text)
returns public.ventas
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_venta    public.ventas;
  v_turno    public.turnos;
  v_motivo   text;
  v_efectivo numeric(12,2);
  v_admin    boolean;
begin
  perform public._exigir_usuario();
  v_admin := public.es_admin();
  v_motivo := public._texto_obligatorio(p_motivo, 'El motivo es obligatorio');

  select * into v_venta from public.ventas where id = p_venta_id;
  if v_venta.id is null then
    raise exception 'La venta no existe' using errcode = '22023';
  end if;
  -- El turno primero (mismo orden que cerrar_turno y los gastos): serializa el cálculo del cajón.
  if v_venta.turno_id is not null then
    select * into v_turno from public.turnos where id = v_venta.turno_id for update;
  end if;
  select * into v_venta from public.ventas where id = p_venta_id for update;

  if not v_admin then
    -- Se mira después del bloqueo: si el turno se cerró mientras se esperaba, ya se ve cerrado.
    if v_turno.id is null or v_turno.cerrado_en is not null then
      raise exception 'Solo el administrador anula ventas de un turno cerrado'
        using errcode = '42501';
    end if;
    if v_venta.usuario_id is distinct from auth.uid() then
      raise exception 'Solo podés anular las ventas que registraste vos: pedile al administrador que la anule'
        using errcode = '42501';
    end if;
  end if;

  if v_venta.anulada then
    raise exception 'La venta ya estaba anulada' using errcode = 'P0001';
  end if;

  update public.ventas
  set anulada = true, anulada_motivo = v_motivo, anulada_por = auth.uid(), anulada_en = now()
  where id = p_venta_id
  returning * into v_venta;

  select coalesce(sum(p.monto), 0) into v_efectivo
  from public.venta_pagos p
  where p.venta_id = p_venta_id and p.medio = 'efectivo';

  if v_efectivo > 0 then
    if v_turno.id is not null and v_turno.cerrado_en is null then
      if public._efectivo_en_caja(v_turno.id) < 0 then
        raise exception 'La caja del turno no tiene efectivo suficiente para devolver esta venta (en el cajón hay $ %)',
          public._pesos(public._efectivo_en_caja(v_turno.id) + v_efectivo)
          using errcode = 'P0001';
      end if;
    else
      -- Turno cerrado o venta cargada con fecha pasada (solo admin): el dinero está en la caja de cambio.
      perform public._mover_efectivo('anulacion_venta', -v_efectivo,
        'Anulación de venta #' || v_venta.id || ': ' || v_motivo, null, v_venta.id, null);
    end if;
  end if;

  return v_venta;
end;
$$;
