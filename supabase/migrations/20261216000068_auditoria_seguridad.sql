-- =====================================================================
-- 68 · Correcciones de la auditoría de seguridad de las migraciones 64 a 67 (2026-12-16)
--
-- 1. `ventas_transferencia_de_turno(p_turno_id)` (solo admin): cada venta por transferencia del turno con
--    quién la registró, para controlar en el cierre y en el detalle del turno que nadie cobre en efectivo
--    y la cargue como transferencia (de empresa, pendiente o pagada). El flujo de la caja no cambia.
-- 2. Storage `facturas-a`: sin política UPDATE (nadie reemplaza ni mueve objetos: la UI sube uno nuevo,
--    la RPC deja de usar el viejo y recién ahí lo borra) y DELETE solo de archivos que no usa ninguna
--    factura.
-- 4. `empresas` sin caracteres de control: razón social, teléfono y email los rechazan; la nota admite
--    solo saltos de línea (\n; \r\n y \r se pasan a \n). Mensaje claro en la normalización y CHECK
--    `*_sin_control` como garantía. Se limpian antes los datos existentes.
-- 6. `anular_venta`: el cajero no anula una venta cobrada por el depósito de una factura A (42501).
-- 7. service_role sin TRUNCATE, REFERENCES ni TRIGGER sobre `empresas` y `facturas_a` (como la 61).
-- (3, 5 y 8 son decisiones documentadas en CLAUDE.md: `empresa_de_patente`, el CUIT en
--  `buscar_empresas` y las URL firmadas / tipo de archivo de Storage.)
-- =====================================================================

-- 1. Transferencias del turno, venta por venta ---------------------------------------------------------
create function public.ventas_transferencia_de_turno(p_turno_id bigint)
returns table (id bigint, creado_en timestamptz, patente text, servicio_nombre text, precio numeric,
               cliente public.cliente_transferencia, empresa_id bigint, empresa_razon_social text,
               cobrada_en timestamptz, cobrada_por uuid, cobrada_por_nombre text, pendiente boolean,
               usuario_id uuid, usuario_nombre text, anulada boolean, anulada_en timestamptz,
               factura_a_id bigint, factura_numero text, factura_depositada boolean)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  if p_turno_id is null then
    raise exception 'Elegí el turno' using errcode = '22023';
  end if;
  if not exists (select 1 from public.turnos t where t.id = p_turno_id) then
    raise exception 'El turno elegido no existe' using errcode = '22023';
  end if;

  return query
  select v.id, v.creado_en, v.patente, v.servicio_nombre, v.precio,
         v.cliente_transferencia, v.empresa_id, e.razon_social,
         v.cobrada_en, v.cobrada_por, cp.nombre_completo,
         (v.cobrada_en is null),
         v.usuario_id, u.nombre_completo,
         v.anulada, v.anulada_en,
         v.factura_a_id, f.numero, (f.depositada_en is not null)
  from public.ventas v
  left join public.empresas e on e.id = v.empresa_id
  left join public.perfiles u on u.id = v.usuario_id
  left join public.perfiles cp on cp.id = v.cobrada_por
  left join public.facturas_a f on f.id = v.factura_a_id
  where v.turno_id = p_turno_id and v.medio_pago = 'transferencia'
  order by v.creado_en, v.id;
end;
$$;

revoke all on function public.ventas_transferencia_de_turno(bigint) from public, anon;
grant execute on function public.ventas_transferencia_de_turno(bigint) to authenticated;

-- 2. Storage ----------------------------------------------------------------------------------------------
drop policy "facturas-a: el admin reemplaza" on storage.objects;
drop policy "facturas-a: el admin borra" on storage.objects;
create policy "facturas-a: el admin borra lo que no se usa" on storage.objects
  for delete to authenticated
  using (bucket_id = 'facturas-a'
         and (select public.es_admin())
         and not exists (select 1 from public.facturas_a f
                         where f.archivo_path = objects.name or f.comprobante_path = objects.name));

-- 4. empresas sin caracteres de control ------------------------------------------------------------------
-- Limpieza previa (con la normalización de antes): control → espacio; en la nota, \r\n y \r → \n.
update public.empresas
set razon_social = regexp_replace(razon_social, '[[:cntrl:]]', ' ', 'g'),
    telefono     = regexp_replace(telefono, '[[:cntrl:]]', ' ', 'g'),
    email        = regexp_replace(email, '[[:cntrl:]]', '', 'g'),
    -- Todo control salvo \n (U+000A): C0, DEL y C1 (U+0080 a U+009F), los mismos que [[:cntrl:]].
    nota         = regexp_replace(replace(replace(nota, E'\r\n', E'\n'), E'\r', E'\n'),
                                  '[\u0001-\u0009\u000b-\u001f\u007f-\u009f]', ' ', 'g')
where razon_social ~ '[[:cntrl:]]' or telefono ~ '[[:cntrl:]]' or email ~ '[[:cntrl:]]'
   or replace(nota, E'\n', '') ~ '[[:cntrl:]]';

create or replace function public._empresas_normalizar()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  -- Tabulaciones y saltos de línea de la razón social son espacios (\s) y se juntan como siempre.
  new.razon_social := regexp_replace(btrim(new.razon_social), '\s+', ' ', 'g');
  new.cuit := regexp_replace(new.cuit, '[^0-9]', '', 'g');
  new.telefono := nullif(btrim(new.telefono), '');
  new.email := nullif(btrim(new.email), '');
  new.nota := nullif(btrim(replace(replace(new.nota, E'\r\n', E'\n'), E'\r', E'\n')), '');

  if new.razon_social ~ '[[:cntrl:]]' then
    raise exception 'La razón social tiene caracteres que no se pueden guardar: escribila de nuevo sin pegarla'
      using errcode = '22023';
  end if;
  if new.telefono ~ '[[:cntrl:]]' then
    raise exception 'El teléfono tiene caracteres que no se pueden guardar: escribilo de nuevo sin pegarlo'
      using errcode = '22023';
  end if;
  if new.email ~ '[[:cntrl:]]' then
    raise exception 'El email tiene caracteres que no se pueden guardar: escribilo de nuevo sin pegarlo'
      using errcode = '22023';
  end if;
  if replace(new.nota, E'\n', '') ~ '[[:cntrl:]]' then
    raise exception 'La nota tiene caracteres que no se pueden guardar (solo se admiten saltos de línea)'
      using errcode = '22023';
  end if;
  return new;
end;
$$;

alter table public.empresas
  add constraint empresas_razon_social_sin_control check (razon_social !~ '[[:cntrl:]]'),
  add constraint empresas_telefono_sin_control check (telefono is null or telefono !~ '[[:cntrl:]]'),
  add constraint empresas_email_sin_control check (email is null or email !~ '[[:cntrl:]]'),
  add constraint empresas_nota_sin_control check (nota is null or replace(nota, E'\n', '') !~ '[[:cntrl:]]');

-- 6. anular_venta (misma firma): el cajero no anula una venta cobrada por un depósito.
create or replace function public.anular_venta(p_venta_id bigint, p_motivo text)
 RETURNS ventas
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
    -- Cobrada con el depósito de una factura A (migración 68): el dinero ya está en Fondos y la factura
    -- depositada; deshacerlo es cosa del administrador.
    if v_venta.cobro_factura_a_id is not null then
      raise exception 'Esta venta ya se cobró con el depósito de una factura A: la anula el administrador'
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
$function$;

-- 7. service_role: solo lo necesario (nunca usa estas tablas).
revoke truncate, references, trigger on table public.empresas, public.facturas_a from service_role;
