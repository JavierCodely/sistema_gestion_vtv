-- =====================================================================
-- Migración 70: la caja crea empresas (decisión del usuario, 2026-12-21).
--
-- Al cobrar por transferencia con Factura A, si la empresa no está cargada, el cajero (o el admin
-- atendiendo la caja) la crea ahí mismo con razón social y CUIT, sin pedírsela al administrador.
--
-- * `empresas.creada_por` (uuid, NULL en las existentes): quién la cargó. Por defecto `auth.uid()`,
--   así también queda en las que el admin crea directo desde /admin/facturas-a. Solo admin la lee
--   (RLS de `empresas`, grant select por columna).
-- * `crear_empresa(p_razon_social, p_cuit) → (id, razon_social, cuit)` (todos, `security definer`):
--   devuelve lo mismo que `buscar_empresas` (la caja la elige con eso). Teléfono, email y nota los
--   completa el admin después. Errores, en este orden:
--     - razón social vacía → 22023 "Ingresá la razón social de la empresa";
--     - de más de 200 caracteres → 22023 "La razón social no puede superar los 200 caracteres";
--     - CUIT vacío → 22023 "Ingresá el CUIT de la empresa";
--     - CUIT inválido (`cuit_valido`, se toman solo los dígitos) → 22023 "El CUIT no es válido:
--       revisá los 11 números";
--     - CUIT ya cargado: activa → P0001 "Ya existe la empresa X con ese CUIT: buscala por el CUIT";
--       desactivada → P0001 "La empresa X con ese CUIT está desactivada: pedile al administrador que
--       la active";
--     - razón social ya cargada (sin mayúsculas) con otro CUIT → P0001 "Ya existe una empresa con la
--       razón social X (CUIT …): revisá el CUIT o buscala" (desactivada: "… está desactivada: pedile
--       al administrador que la active");
--     - caracteres de control o invisibles → 22023 del trigger `_empresas_normalizar` (migración 69);
--     - otra persona la cargó en el mismo momento (índice único) → P0001 "Otra persona acaba de
--       cargar esa empresa: buscala por el CUIT".
--   La razón social y el CUIT de una empresa existente no son datos reservados: el cajero ya los ve con
--   `buscar_empresas` (decisión 2026-12-16).
-- =====================================================================

alter table public.empresas
  add column creada_por uuid references public.perfiles (id) default auth.uid();

comment on column public.empresas.creada_por is
  'Quién cargó la empresa (migración 70): el admin desde Facturas A o cualquiera desde la caja. NULL en las anteriores.';

grant select (creada_por) on public.empresas to authenticated;

create function public.crear_empresa(p_razon_social text, p_cuit text)
returns table (id bigint, razon_social text, cuit text)
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_razon text := regexp_replace(btrim(coalesce(p_razon_social, '')), '\s+', ' ', 'g');
  v_cuit  text := regexp_replace(coalesce(p_cuit, ''), '[^0-9]', '', 'g');
  v_otra  record;
  v_id    bigint;
begin
  perform public._exigir_usuario();

  if v_razon = '' then
    raise exception 'Ingresá la razón social de la empresa' using errcode = '22023';
  end if;
  if char_length(v_razon) > 200 then
    raise exception 'La razón social no puede superar los 200 caracteres' using errcode = '22023';
  end if;
  if v_cuit = '' then
    raise exception 'Ingresá el CUIT de la empresa' using errcode = '22023';
  end if;
  if not coalesce(public.cuit_valido(v_cuit), false) then
    raise exception 'El CUIT no es válido: revisá los 11 números' using errcode = '22023';
  end if;

  select e.razon_social, e.activa into v_otra from public.empresas e where e.cuit = v_cuit;
  if found then
    if v_otra.activa then
      raise exception 'Ya existe la empresa % con ese CUIT: buscala por el CUIT', v_otra.razon_social
        using errcode = 'P0001';
    end if;
    raise exception 'La empresa % con ese CUIT está desactivada: pedile al administrador que la active',
      v_otra.razon_social using errcode = 'P0001';
  end if;

  select e.razon_social, e.cuit, e.activa into v_otra
  from public.empresas e
  where lower(e.razon_social) = lower(v_razon);
  if found then
    if v_otra.activa then
      raise exception 'Ya existe una empresa con la razón social % (CUIT %): revisá el CUIT o buscala',
        v_otra.razon_social, v_otra.cuit using errcode = 'P0001';
    end if;
    raise exception 'La empresa % (CUIT %) está desactivada: pedile al administrador que la active',
      v_otra.razon_social, v_otra.cuit using errcode = 'P0001';
  end if;

  begin
    insert into public.empresas (razon_social, cuit, creada_por)
    values (v_razon, v_cuit, auth.uid())
    returning empresas.id into v_id;
  exception when unique_violation then
    raise exception 'Otra persona acaba de cargar esa empresa: buscala por el CUIT' using errcode = 'P0001';
  end;

  return query select e.id, e.razon_social, e.cuit from public.empresas e where e.id = v_id;
end;
$$;

revoke execute on function public.crear_empresa(text, text) from public, anon;
grant execute on function public.crear_empresa(text, text) to authenticated;
