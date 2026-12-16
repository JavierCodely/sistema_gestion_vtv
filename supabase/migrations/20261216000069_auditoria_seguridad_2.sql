-- =====================================================================
-- 69 · Segunda auditoría de seguridad de las migraciones 64 a 68 (2026-12-16)
--
-- 1. `anular_venta`: el cajero no anula una venta que está en una factura A (depositada o no), no solo
--    la cobrada por el depósito (42501). Una venta de empresa cobrada al vender y puesta en una factura
--    depositada generaba el reverso en Fondos y cambiaba la factura; una sin depositar se podía vaciar.
-- 2. `v_facturas_a.estado`: 'sin_ventas' cuando la factura no está depositada y no le queda ninguna venta
--    sin anular (antes decía 'pagada'). 'pagada' = depositada, o con ventas sin anular todas cobradas.
-- 3. service_role: sin TRUNCATE, REFERENCES, TRIGGER ni MAINTAIN sobre ninguna tabla o vista de public
--    y sin privilegios sobre las secuencias (no inserta en ninguna tabla: admin-usuarios solo lee y
--    actualiza columnas de `perfiles`, que tiene uuid). También en los privilegios por defecto.
-- 4. `empresas`: además de los caracteres de control (68), se rechazan los Unicode invisibles y de
--    dirección del texto (U+00AD, U+200B–U+200F, U+202A–U+202E, U+2060–U+2064, U+2066–U+2069, U+FEFF).
-- 5. `facturas_a.numero`, `nota` y `deposito_nota`: mismo criterio (número: sin control ni invisibles;
--    notas: solo saltos de línea, \r\n y \r pasan a \n). Interna `_texto_libre` (reemplaza a
--    `_texto_opcional`) + CHECK `facturas_a_*_sin_control`. Limpieza previa de los datos.
-- 6. `crear_factura_a`, `actualizar_factura_a`, `marcar_factura_a_depositada`: los textos se validan
--    después de `_exigir_admin()` (un no admin ve el error de permisos, no el de largo).
-- =====================================================================

-- 4. empresas sin caracteres invisibles --------------------------------------------------------------
-- Limpieza previa: se quitan los invisibles (antes de cambiar la normalización, que los rechazaría).
-- Si al quitarlos dos razones sociales quedan iguales, la segunda lleva "(empresa #id)".
do $$
declare
  r      record;
  v_rs   text;
begin
  for r in
    select id, razon_social from public.empresas
    where razon_social ~ '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]'
       or telefono ~ '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]'
       or email ~ '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]'
       or nota ~ '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]'
    order by id
  loop
    v_rs := coalesce(nullif(btrim(regexp_replace(r.razon_social,
              '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]', '', 'g')), ''),
              'Empresa #' || r.id);
    begin
      update public.empresas
      set razon_social = v_rs,
          telefono = regexp_replace(telefono, '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]', '', 'g'),
          email    = regexp_replace(email, '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]', '', 'g'),
          nota     = regexp_replace(nota, '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]', '', 'g')
      where id = r.id;
    exception when unique_violation then
      update public.empresas
      set razon_social = left(v_rs, 180) || ' (empresa #' || r.id || ')',
          telefono = regexp_replace(telefono, '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]', '', 'g'),
          email    = regexp_replace(email, '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]', '', 'g'),
          nota     = regexp_replace(nota, '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]', '', 'g')
      where id = r.id;
    end;
  end loop;
end;
$$;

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

  -- Control (68) e invisibles / de dirección del texto (69): no se ven en pantalla y cambian lo que
  -- se lee o lo que se busca.
  if new.razon_social ~ '[[:cntrl:]­​-‏‪-‮⁠-⁤⁦-⁩﻿]' then
    raise exception 'La razón social tiene caracteres que no se pueden guardar: escribila de nuevo sin pegarla'
      using errcode = '22023';
  end if;
  if new.telefono ~ '[[:cntrl:]­​-‏‪-‮⁠-⁤⁦-⁩﻿]' then
    raise exception 'El teléfono tiene caracteres que no se pueden guardar: escribilo de nuevo sin pegarlo'
      using errcode = '22023';
  end if;
  if new.email ~ '[[:cntrl:]­​-‏‪-‮⁠-⁤⁦-⁩﻿]' then
    raise exception 'El email tiene caracteres que no se pueden guardar: escribilo de nuevo sin pegarlo'
      using errcode = '22023';
  end if;
  if replace(new.nota, E'\n', '') ~ '[[:cntrl:]­​-‏‪-‮⁠-⁤⁦-⁩﻿]' then
    raise exception 'La nota tiene caracteres que no se pueden guardar (solo se admiten saltos de línea)'
      using errcode = '22023';
  end if;
  return new;
end;
$$;

alter table public.empresas
  add constraint empresas_razon_social_sin_invisibles
    check (razon_social !~ '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]'),
  add constraint empresas_telefono_sin_invisibles
    check (telefono is null or telefono !~ '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]'),
  add constraint empresas_email_sin_invisibles
    check (email is null or email !~ '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]'),
  add constraint empresas_nota_sin_invisibles
    check (nota is null or nota !~ '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]');

-- 5. facturas_a: número y notas sin control ni invisibles ---------------------------------------------
-- Limpieza previa: número → control a espacio, sin invisibles; notas → \r\n y \r a \n, el resto de los
-- controles a espacio, sin invisibles. Lo que queda vacío pasa a NULL.
update public.facturas_a
set numero = nullif(btrim(regexp_replace(regexp_replace(numero, '[[:cntrl:]]', ' ', 'g'),
               '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]', '', 'g')), ''),
    nota = nullif(btrim(regexp_replace(regexp_replace(
             replace(replace(nota, E'\r\n', E'\n'), E'\r', E'\n'),
             '[\u0001-\u0009\u000b-\u001f\u007f-\u009f]', ' ', 'g'),
             '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]', '', 'g')), ''),
    deposito_nota = nullif(btrim(regexp_replace(regexp_replace(
             replace(replace(deposito_nota, E'\r\n', E'\n'), E'\r', E'\n'),
             '[\u0001-\u0009\u000b-\u001f\u007f-\u009f]', ' ', 'g'),
             '[­​-‏‪-‮⁠-⁤⁦-⁩﻿]', '', 'g')), '')
where numero ~ '[[:cntrl:]­​-‏‪-‮⁠-⁤⁦-⁩﻿]'
   or replace(nota, E'\n', '') ~ '[[:cntrl:]­​-‏‪-‮⁠-⁤⁦-⁩﻿]'
   or replace(deposito_nota, E'\n', '') ~ '[[:cntrl:]­​-‏‪-‮⁠-⁤⁦-⁩﻿]';

alter table public.facturas_a
  add constraint facturas_a_numero_sin_control
    check (numero is null
           or numero !~ '[[:cntrl:]­​-‏‪-‮⁠-⁤⁦-⁩﻿]'),
  add constraint facturas_a_nota_sin_control
    check (nota is null
           or replace(nota, E'\n', '') !~ '[[:cntrl:]­​-‏‪-‮⁠-⁤⁦-⁩﻿]'),
  add constraint facturas_a_deposito_nota_sin_control
    check (deposito_nota is null
           or replace(deposito_nota, E'\n', '') !~ '[[:cntrl:]­​-‏‪-‮⁠-⁤⁦-⁩﻿]');

-- Texto opcional de una factura A: vacío = NULL, largo máximo y sin caracteres que no se ven.
-- `p_saltos_de_linea`: admite \n (\r\n y \r se pasan a \n), como las notas. Uso interno.
create function public._texto_libre(p_texto text, p_maximo int, p_nombre text, p_saltos_de_linea boolean)
returns text
language plpgsql
immutable
set search_path = ''
as $$
declare
  v text := p_texto;
begin
  if p_saltos_de_linea then
    v := replace(replace(v, E'\r\n', E'\n'), E'\r', E'\n');
  end if;
  v := nullif(btrim(v), '');
  if char_length(v) > p_maximo then
    raise exception '% no puede superar los % caracteres', p_nombre, p_maximo using errcode = '22023';
  end if;
  if p_saltos_de_linea then
    if replace(v, E'\n', '') ~ '[[:cntrl:]­​-‏‪-‮⁠-⁤⁦-⁩﻿]' then
      raise exception '% tiene caracteres que no se pueden guardar (solo se admiten saltos de línea)', p_nombre
        using errcode = '22023';
    end if;
  elsif v ~ '[[:cntrl:]­​-‏‪-‮⁠-⁤⁦-⁩﻿]' then
    raise exception '% tiene caracteres que no se pueden guardar: escribilo de nuevo sin pegarlo', p_nombre
      using errcode = '22023';
  end if;
  return v;
end;
$$;

revoke all on function public._texto_libre(text, int, text, boolean) from public, anon, authenticated;

-- 5 y 6. RPC de facturas A: textos con `_texto_libre`, validados después de `_exigir_admin()`.
create or replace function public.crear_factura_a(p_empresa_id bigint, p_venta_ids bigint[], p_fecha date, p_numero text DEFAULT NULL::text, p_nota text DEFAULT NULL::text, p_archivo_path text DEFAULT NULL::text)
 RETURNS facturas_a
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_empresa public.empresas;
  v_factura public.facturas_a;
  v_ids     bigint[];
  v_numero  text;
  v_nota    text;
  v_fecha   date;
  v_archivo text;
begin
  perform public._exigir_admin();
  v_numero := public._texto_libre(p_numero, 50, 'El número de la factura', false);
  v_nota := public._texto_libre(p_nota, 500, 'La nota', true);
  v_fecha := public._fecha_factura_a(p_fecha);

  select * into v_empresa from public.empresas where id = p_empresa_id for share;
  if v_empresa.id is null then
    raise exception 'Elegí la empresa de la factura' using errcode = '22023';
  end if;
  v_archivo := public._archivo_factura_a(p_archivo_path, v_empresa.id, null, false);

  v_ids := public._ventas_para_factura_a(v_empresa.id, p_venta_ids, null);

  insert into public.facturas_a (empresa_id, numero, fecha, nota, archivo_path, creada_por)
  values (v_empresa.id, v_numero, v_fecha, v_nota, v_archivo, auth.uid())
  returning * into v_factura;

  update public.ventas set factura_a_id = v_factura.id where id = any (v_ids);

  return v_factura;
end;
$function$;

create or replace function public.actualizar_factura_a(p_factura_id bigint, p_fecha date, p_numero text DEFAULT NULL::text, p_nota text DEFAULT NULL::text)
 RETURNS facturas_a
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_factura public.facturas_a;
  v_numero  text;
  v_nota    text;
  v_fecha   date;
begin
  perform public._exigir_admin();
  v_numero := public._texto_libre(p_numero, 50, 'El número de la factura', false);
  v_nota := public._texto_libre(p_nota, 500, 'La nota', true);
  v_fecha := public._fecha_factura_a(p_fecha);
  v_factura := public._factura_a_para_cambiar(p_factura_id, false);

  update public.facturas_a set numero = v_numero, fecha = v_fecha, nota = v_nota
  where id = v_factura.id
  returning * into v_factura;
  return v_factura;
end;
$function$;

create or replace function public.marcar_factura_a_depositada(p_factura_id bigint, p_comprobante_path text DEFAULT NULL::text, p_nota text DEFAULT NULL::text)
 RETURNS facturas_a
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_factura     public.facturas_a;
  v_comprobante text;
  v_nota        text;
begin
  perform public._exigir_admin();
  v_nota := public._texto_libre(p_nota, 500, 'La nota del depósito', true);

  select * into v_factura from public.facturas_a where id = p_factura_id for update;
  if v_factura.id is null then
    raise exception 'La factura no existe' using errcode = '22023';
  end if;
  if v_factura.depositada_en is not null then
    raise exception 'La factura ya estaba marcada como depositada' using errcode = 'P0001';
  end if;
  v_comprobante := public._archivo_factura_a(p_comprobante_path, v_factura.empresa_id, v_factura.id, true);

  -- Bloquea sus ventas (mismo orden que el resto: factura → ventas) y mira las anuladas después.
  perform 1 from public.ventas v where v.factura_a_id = v_factura.id order by v.id for update;
  if not exists (select 1 from public.ventas v where v.factura_a_id = v_factura.id and not v.anulada) then
    raise exception 'La factura no tiene ventas sin anular: no hay nada que depositar' using errcode = 'P0001';
  end if;

  update public.ventas
  set cobrada_en = now(), cobrada_por = auth.uid(), cobro_factura_a_id = v_factura.id
  where factura_a_id = v_factura.id and not anulada and cobrada_en is null;

  update public.facturas_a
  set depositada_en = now(), depositada_por = auth.uid(), comprobante_path = v_comprobante,
      deposito_nota = v_nota
  where id = v_factura.id
  returning * into v_factura;

  return v_factura;
end;
$function$;

-- Ya no la usa nadie (las tres RPC pasaron a `_texto_libre`).
drop function public._texto_opcional(text, int, text);

-- 2. v_facturas_a: estado 'sin_ventas' ---------------------------------------------------------------
create or replace view public.v_facturas_a
with (security_invoker = true) as
select
  f.id,
  f.empresa_id,
  e.razon_social                                       as empresa_razon_social,
  e.cuit                                               as empresa_cuit,
  f.numero,
  f.fecha,
  f.nota,
  f.archivo_path,
  f.creada_por,
  cp.nombre_completo                                   as creada_por_nombre,
  f.creada_en,
  f.depositada_en,
  f.depositada_por,
  dp.nombre_completo                                   as depositada_por_nombre,
  f.comprobante_path,
  f.deposito_nota,
  (f.depositada_en is not null)                        as depositada,
  coalesce(t.cantidad, 0)::integer                     as cantidad_ventas,
  coalesce(t.anuladas, 0)::integer                     as cantidad_anuladas,
  coalesce(t.total, 0)::numeric(14,2)                  as total,
  coalesce(t.cobrado, 0)::numeric(14,2)                as cobrado,
  coalesce(t.pendiente, 0)::numeric(14,2)              as pendiente,
  coalesce(t.pendientes, 0)::integer                   as cantidad_pendientes,
  case
    when coalesce(t.pendientes, 0) > 0 then 'pendiente'
    when f.depositada_en is not null or coalesce(t.cantidad, 0) > 0 then 'pagada'
    else 'sin_ventas'
  end                                                  as estado
from public.facturas_a f
join public.empresas e on e.id = f.empresa_id
left join public.perfiles cp on cp.id = f.creada_por
left join public.perfiles dp on dp.id = f.depositada_por
left join lateral (
  select count(*) filter (where not v.anulada)                              as cantidad,
         count(*) filter (where v.anulada)                                  as anuladas,
         sum(v.precio) filter (where not v.anulada)                         as total,
         sum(v.precio) filter (where not v.anulada and v.cobrada_en is not null) as cobrado,
         sum(v.precio) filter (where not v.anulada and v.cobrada_en is null)     as pendiente,
         count(*) filter (where not v.anulada and v.cobrada_en is null)          as pendientes
  from public.ventas v
  where v.factura_a_id = f.id
) t on true
where (select public.es_admin());

comment on view public.v_facturas_a is
  'Facturas A con total (ventas sin anular), cobrado, pendiente y estado: pendiente (alguna venta sin anular sin cobrar), pagada (depositada, o con ventas sin anular todas cobradas) o sin_ventas (sin depositar y sin ventas sin anular). Solo admin.';

grant select on public.v_facturas_a to authenticated;

-- 1. anular_venta (misma firma): el cajero no anula una venta que está en una factura A.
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
    -- En una factura A, depositada o no (migración 69): anularla cambia la factura (y, si ya se
    -- depositó, Fondos); también es cosa del administrador.
    if v_venta.factura_a_id is not null then
      raise exception 'Esta venta está en una factura A: la anula el administrador'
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

-- 3. service_role: solo lo necesario -------------------------------------------------------------------
-- No usa TRUNCATE, REFERENCES, TRIGGER ni MAINTAIN (VACUUM/ANALYZE/REINDEX/CLUSTER/REFRESH/LOCK) sobre
-- ninguna tabla o vista, ni las secuencias (no inserta en ninguna tabla).
revoke truncate, references, trigger, maintain on all tables in schema public from service_role;
revoke all on all sequences in schema public from service_role;
alter default privileges for role postgres in schema public
  revoke truncate, references, trigger, maintain on tables from service_role;
alter default privileges for role postgres in schema public
  revoke all on sequences from service_role;
