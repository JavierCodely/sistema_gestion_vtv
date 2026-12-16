-- =====================================================================
-- Migración 64: QR/Móvil, transferencia bancaria, empresas y facturas A (esquema) — decisiones del
-- negocio, 2026-12-15.
--
-- Medios de pago (`medio_pago` = efectivo | qr | transferencia):
--   * El medio `transferencia` de siempre pasa a llamarse **`qr`** ("QR/Móvil" en la UI) con toda su
--     historia: ventas, `venta_pagos`, `venta_impuestos`, `impuestos.medios` y la foto de los cierres
--     (`turnos.total_transferencia` → `turnos.total_qr`).
--   * `transferencia` es ahora la **transferencia bancaria**: se cobra entera (nunca en un pago mixto,
--     que es solo efectivo + QR) y lleva el **cliente** (`ventas.cliente_transferencia`): consumidor
--     final (cobrada en el momento) o una **empresa** (`ventas.empresa_id`), que pagó en el momento o
--     queda **pendiente** de cobro (`ventas.cobrada_en` NULL) hasta el depósito de su factura A.
--   * Las ventas con fecha pasada: solo efectivo o QR.
--   * Impuestos: los que alcanzaban a todos los medios (efectivo y la transferencia de antes) pasan a
--     alcanzar a los tres; en los demás, la transferencia de antes pasa a QR.
--
-- Fondos (decisión del usuario 2026-12-15: `cuenta_fondos` sigue siendo efectivo | transferencia, sin
-- cuenta QR): QR/Móvil y transferencia bancaria entran los dos en la cuenta **transferencia**, cuyo libro
-- (calculado en `v_movimientos_fondos`) pasa a ser:
--   * QR/Móvil como el efectivo: una fila por cada turno **cerrado** por el total en QR de la foto del
--     cierre (`turnos.total_qr`); los turnos abiertos todavía no suman. Las ventas QR anuladas después
--     del cierre, un reverso por venta en la fecha de la anulación; las ventas QR con fecha pasada, una
--     fila por venta en su fecha.
--   * Transferencia bancaria: las ventas cobradas al vender (una por venta), un **depósito** por factura
--     A (por el total de las ventas que ese depósito cobró) y el reverso de una venta cobrada que se anula.
--   * Gastos y compras con fuente transferencia (egresos) y manuales: igual que antes.
--
-- Esquema nuevo: enum `cliente_transferencia`, tablas `empresas` y `facturas_a`, columnas de cobro en
-- `ventas` y `turnos.cerrado_por`. Las RPC de empresas y facturas A, el Storage y el detalle de Fondos
-- están en la migración 65.
--
-- Como en la 54: un valor nuevo de un enum no se puede usar en la misma transacción
-- (`sql:produccion` corre todo en una), así que se crean tipos nuevos (los viejos se renombran, las
-- columnas se pasan con `alter column … using` y se borran) y se recrea todo lo que depende de ellos.
-- =====================================================================

-- ALTER TABLE no corre con eventos de trigger diferidos pendientes.
set constraints all immediate;

-- 1. Se borra lo que depende de los tipos o se reescribe ---------------------------------------------
drop function public.registrar_venta(bigint, bigint, public.medio_pago, text, jsonb, bigint, numeric,
                                     boolean, boolean, bigint);
drop function public.registrar_venta_pasada(date, time without time zone, bigint, bigint,
                                            public.medio_pago, numeric, text);
drop function public.movimiento_fondos(public.cuenta_fondos, public.tipo_mov_fondos, numeric, text);
drop function public.resumen_turnos(date, date);
drop function public.resumen_ventas_mixtas(date, date);
drop function public.resumen_diario(date, date);
drop function public.resumen_impuestos(date, date, bigint);
drop function public.certificados_servicios_de_turno(bigint);
drop function public.ventas_por_patente(text);
drop view public.v_movimientos_fondos;
drop view public.v_ventas_mixtas;
drop view public.v_turnos;
drop view public.v_movimientos_caja;

drop trigger ventas_pagos_coherentes on public.ventas;
alter table public.impuestos drop constraint impuestos_medios_validos;
alter table public.impuestos alter column medios drop default;

-- 2. Tipos nuevos: la transferencia de antes es QR -----------------------------------------------------
alter type public.medio_pago rename to medio_pago_sin_qr;
create type public.medio_pago as enum ('efectivo', 'qr', 'transferencia');

alter table public.ventas
  alter column medio_pago type public.medio_pago
  using (case medio_pago::text when 'transferencia' then 'qr' else medio_pago::text end)::public.medio_pago;
alter table public.venta_pagos
  alter column medio type public.medio_pago
  using (case medio::text when 'transferencia' then 'qr' else medio::text end)::public.medio_pago;
alter table public.venta_impuestos
  alter column medio type public.medio_pago
  using (case medio::text when 'transferencia' then 'qr' else medio::text end)::public.medio_pago;
alter table public.impuestos
  alter column medios type public.medio_pago[]
  using replace(medios::text, 'transferencia', 'qr')::public.medio_pago[];

drop type public.medio_pago_sin_qr;

-- Un impuesto que alcanzaba a todos los medios ("Todos" en la UI) sigue alcanzando a todos.
update public.impuestos
set medios = array['efectivo', 'qr', 'transferencia']::public.medio_pago[]
where medios @> array['efectivo', 'qr']::public.medio_pago[];

alter table public.impuestos
  alter column medios set default array['efectivo', 'qr', 'transferencia']::public.medio_pago[],
  add constraint impuestos_medios_validos check (
    cardinality(medios) >= 1
    and array_position(medios, null) is null
    and cardinality(array_positions(medios, 'efectivo'::public.medio_pago)) <= 1
    and cardinality(array_positions(medios, 'qr'::public.medio_pago)) <= 1
    and cardinality(array_positions(medios, 'transferencia'::public.medio_pago)) <= 1
  );

-- 3. Foto del cierre: QR, transferencia y quién cerró --------------------------------------------------
alter table public.turnos rename column total_transferencia to total_qr;
alter table public.turnos rename constraint turnos_total_transferencia_no_nan to turnos_total_qr_no_nan;
alter table public.turnos
  add column total_transferencia numeric(12,2)
    constraint turnos_total_transferencia_no_nan check (total_transferencia <> 'NaN'::numeric),
  add column cerrado_por uuid references public.perfiles (id);

-- Antes de hoy no había transferencias bancarias.
update public.turnos set total_transferencia = 0 where cerrado_en is not null;

-- Quién cerró: el admin del movimiento de cierre de la caja de cambio (si devolvió efectivo).
update public.turnos t
set cerrado_por = e.usuario_id
from (select distinct on (m.turno_id) m.turno_id, m.usuario_id
      from public.movimientos_efectivo m
      where m.turno_id is not null and m.tipo = 'cierre_turno'
      order by m.turno_id, m.id) e
where e.turno_id = t.id and t.cerrado_en is not null;

-- 4. Empresas ----------------------------------------------------------------------------------------
create type public.cliente_transferencia as enum ('consumidor_final', 'empresa');

create table public.empresas (
  id             bigint generated always as identity primary key,
  razon_social   text not null
    constraint empresas_razon_social_valida
      check (btrim(razon_social) <> '' and char_length(razon_social) <= 200),
  -- 11 dígitos con dígito verificador válido (el trigger saca guiones y espacios).
  cuit           text not null
    constraint empresas_cuit_valido check (public.cuit_valido(cuit)),
  telefono       text
    constraint empresas_telefono_valido check (telefono is null or char_length(telefono) <= 50),
  email          text
    constraint empresas_email_valido
      check (email is null or (char_length(email) <= 200
                               and email ~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$')),
  nota           text
    constraint empresas_nota_valida check (nota is null or char_length(nota) <= 500),
  activa         boolean not null default true,
  creado_en      timestamptz not null default now(),
  actualizado_en timestamptz not null default now()
);

comment on table public.empresas is
  'Empresas que pagan por transferencia (migración 64). CRUD del admin; el cajero las busca con buscar_empresas().';

create unique index empresas_razon_social_unica on public.empresas (lower(razon_social));
create unique index empresas_cuit_unico on public.empresas (cuit);

-- Razón social con espacios simples, CUIT solo dígitos y opcionales vacíos = NULL.
create function public._empresas_normalizar()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.razon_social := regexp_replace(btrim(new.razon_social), '\s+', ' ', 'g');
  new.cuit := regexp_replace(new.cuit, '[^0-9]', '', 'g');
  new.telefono := nullif(btrim(new.telefono), '');
  new.email := nullif(btrim(new.email), '');
  new.nota := nullif(btrim(new.nota), '');
  return new;
end;
$$;

revoke execute on function public._empresas_normalizar() from public, anon, authenticated;

create trigger empresas_normalizar
  before insert or update on public.empresas
  for each row execute function public._empresas_normalizar();
create trigger empresas_actualizado_en
  before update on public.empresas
  for each row execute function public.tg_actualizado_en();

alter table public.empresas enable row level security;

-- Solo el admin lee la tabla (teléfono, email y nota no son para la caja): el cajero busca y recibe la
-- propuesta por patente con RPC (buscar_empresas, empresa_de_patente; migración 65).
create policy "admin lee empresas" on public.empresas
  for select to authenticated using ((select public.es_admin()));
create policy "admin crea empresas" on public.empresas
  for insert to authenticated with check ((select public.es_admin()));
create policy "admin edita empresas" on public.empresas
  for update to authenticated using ((select public.es_admin())) with check ((select public.es_admin()));
create policy "admin borra empresas" on public.empresas
  for delete to authenticated using ((select public.es_admin()));

grant select (id, razon_social, cuit, telefono, email, nota, activa, creado_en, actualizado_en)
  on public.empresas to authenticated;
grant insert (razon_social, cuit, telefono, email, nota, activa),
      update (razon_social, cuit, telefono, email, nota, activa),
      delete
  on public.empresas to authenticated;

-- 5. Facturas A (documento que sube el admin; no es ARCA) ------------------------------------------
create table public.facturas_a (
  id               bigint generated always as identity primary key,
  empresa_id       bigint not null references public.empresas (id),
  numero           text
    constraint facturas_a_numero_valido
      check (numero is null or (btrim(numero) <> '' and char_length(numero) <= 50)),
  fecha            date not null,
  nota             text
    constraint facturas_a_nota_valida check (nota is null or char_length(nota) <= 500),
  -- Archivos en el bucket privado `facturas-a` (Storage, migración 65).
  archivo_path     text
    constraint facturas_a_archivo_valido
      check (archivo_path is null or char_length(archivo_path) between 1 and 500),
  creada_por       uuid not null references public.perfiles (id),
  creada_en        timestamptz not null default now(),
  depositada_en    timestamptz,
  depositada_por   uuid references public.perfiles (id),
  comprobante_path text
    constraint facturas_a_comprobante_valido
      check (comprobante_path is null or char_length(comprobante_path) between 1 and 500),
  deposito_nota    text
    constraint facturas_a_deposito_nota_valida check (deposito_nota is null or char_length(deposito_nota) <= 500),
  constraint facturas_a_deposito_coherente check (
    (depositada_en is null) = (depositada_por is null)
    and (depositada_en is not null or (comprobante_path is null and deposito_nota is null))
  ),
  -- Para la FK compuesta de ventas: una venta solo va en una factura de su misma empresa.
  constraint facturas_a_id_empresa unique (id, empresa_id)
);

comment on table public.facturas_a is
  'Facturas A que el admin sube para las ventas por transferencia de una empresa (migración 64). Se escriben solo por RPC (migración 65).';

create index facturas_a_empresa on public.facturas_a (empresa_id, fecha desc);

alter table public.facturas_a enable row level security;
create policy "admin lee facturas A" on public.facturas_a
  for select to authenticated using ((select public.es_admin()));
grant select on public.facturas_a to authenticated;

-- 6. Cobro de las ventas por transferencia -----------------------------------------------------------
alter table public.ventas
  add column cliente_transferencia public.cliente_transferencia,
  add column empresa_id            bigint references public.empresas (id),
  -- NULL = pendiente (solo una empresa que no pagó todavía); = creado_en si se cobró al vender.
  add column cobrada_en            timestamptz,
  add column cobrada_por           uuid references public.perfiles (id),
  add column factura_a_id          bigint,
  -- La factura A cuyo depósito cobró la venta (NULL si se cobró al vender o sigue pendiente).
  add column cobro_factura_a_id    bigint references public.facturas_a (id),
  add constraint ventas_factura_a foreign key (factura_a_id, empresa_id)
    references public.facturas_a (id, empresa_id),
  add constraint ventas_cliente_transferencia check (
    (cliente_transferencia is not null) = (medio_pago is not distinct from 'transferencia')),
  add constraint ventas_empresa_coherente check (
    (empresa_id is not null) = (cliente_transferencia is not distinct from 'empresa')),
  add constraint ventas_cobro_coherente check (
    (cobrada_en is null) = (cobrada_por is null)
    and (cobrada_en is null or cliente_transferencia is not null)
    and (cliente_transferencia is distinct from 'consumidor_final' or cobrada_en is not null)),
  add constraint ventas_factura_a_coherente check (
    (factura_a_id is null or cliente_transferencia = 'empresa')
    and (cobro_factura_a_id is null or (cobro_factura_a_id = factura_a_id and cobrada_en is not null))),
  -- Las ventas con fecha pasada se cargan en efectivo o QR; la transferencia, siempre con turno y > 0.
  add constraint ventas_transferencia_con_turno check (
    medio_pago is distinct from 'transferencia' or (turno_id is not null and precio > 0));

create index ventas_empresa on public.ventas (empresa_id, creado_en desc) where empresa_id is not null;
create index ventas_factura_a on public.ventas (factura_a_id) where factura_a_id is not null;
create index ventas_cobro_factura_a on public.ventas (cobro_factura_a_id) where cobro_factura_a_id is not null;
create index ventas_empresa_pendientes on public.ventas (creado_en)
  where cliente_transferencia = 'empresa' and cobrada_en is null and not anulada;

grant select (cliente_transferencia, empresa_id, cobrada_en, cobrada_por, factura_a_id, cobro_factura_a_id)
  on public.ventas to authenticated;

create constraint trigger ventas_pagos_coherentes
  after insert or update of precio, medio_pago on public.ventas
  deferrable initially deferred
  for each row execute function public.tg_verificar_pagos_venta();

-- 7. Pagos: el mixto es efectivo + QR --------------------------------------------------------------
create or replace function public._validar_pagos_mixtos(p_pagos jsonb)
returns jsonb
language plpgsql
immutable
set search_path = ''
as $$
declare
  v_parte  jsonb;
  v_medio  public.medio_pago;
  v_monto  numeric;
  v_vistos public.medio_pago[] := '{}';
  v_salida jsonb := '[]';
begin
  if jsonb_typeof(p_pagos) is distinct from 'array' then
    raise exception 'El pago mixto no es válido' using errcode = '22023';
  end if;
  if jsonb_array_length(p_pagos) < 2 then
    raise exception 'Un pago mixto necesita al menos dos medios de pago distintos (si pagó con uno solo, elegí ese medio)'
      using errcode = '22023';
  end if;

  for v_parte in select value from jsonb_array_elements(p_pagos) loop
    if jsonb_typeof(v_parte) is distinct from 'object' then
      raise exception 'El pago mixto no es válido' using errcode = '22023';
    end if;

    if nullif(btrim(v_parte ->> 'medio'), '') is null then
      raise exception 'Elegí el medio de pago de cada parte' using errcode = '22023';
    end if;
    begin
      v_medio := (v_parte ->> 'medio')::public.medio_pago;
    exception when invalid_text_representation then
      raise exception 'El medio de pago "%" no es válido', v_parte ->> 'medio' using errcode = '22023';
    end;
    if v_medio = 'transferencia' then
      raise exception 'La transferencia bancaria se cobra entera, sin mezclar con otro medio: el pago mixto es efectivo + QR/Móvil'
        using errcode = '22023';
    end if;
    if v_medio = any (v_vistos) then
      raise exception 'No repitas un medio de pago en el pago mixto (% aparece dos veces)', v_medio
        using errcode = '22023';
    end if;
    v_vistos := v_vistos || v_medio;

    if jsonb_typeof(v_parte -> 'monto') not in ('number', 'string') then
      raise exception 'El monto en % no es válido', v_medio using errcode = '22023';
    end if;
    begin
      v_monto := (v_parte ->> 'monto')::numeric;
    exception when invalid_text_representation or numeric_value_out_of_range then
      raise exception 'El monto en % no es válido', v_medio using errcode = '22023';
    end;
    perform public._validar_monto(v_monto, 'El monto en ' || v_medio::text);

    v_salida := v_salida || jsonb_build_object('medio', v_medio, 'monto', v_monto);
  end loop;

  return v_salida;
end;
$$;

-- Coherencia ventas ↔ pagos (trigger diferido): además, un mixto nunca lleva transferencia.
create or replace function public._verificar_pagos_venta(p_venta_id bigint)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_venta    public.ventas;
  v_cantidad int;
  v_suma     numeric;
  v_medio    public.medio_pago;
  v_minimo   numeric;
  v_transf   boolean;
begin
  select * into v_venta from public.ventas where id = p_venta_id;
  if v_venta.id is null then
    return;
  end if;

  select count(*), sum(p.monto), min(p.medio), min(p.monto), bool_or(p.medio = 'transferencia')
    into v_cantidad, v_suma, v_medio, v_minimo, v_transf
  from public.venta_pagos p
  where p.venta_id = p_venta_id;

  if v_cantidad = 0
     or v_suma <> v_venta.precio
     or (v_venta.medio_pago is not null and (v_cantidad <> 1 or v_medio <> v_venta.medio_pago))
     or (v_venta.medio_pago is null and (v_cantidad < 2 or v_minimo <= 0 or v_transf)) then
    raise exception 'El cobro de la venta #% no coincide con su precio y medio de pago', p_venta_id
      using errcode = 'P0001';
  end if;
end;
$$;

-- 8. Vender ------------------------------------------------------------------------------------------
create function public.registrar_venta(
  p_turno_id               bigint,
  p_servicio_id            bigint,
  p_medio_pago             public.medio_pago default null,
  p_patente                text default null,
  p_pagos                  jsonb default null,
  p_descuento_id           bigint default null,
  p_precio_esperado        numeric default null,
  p_condicional_mitad      boolean default false,
  p_condicional            boolean default false,
  p_vuelta_vencida         bigint default null,
  p_cliente_transferencia  public.cliente_transferencia default null,
  p_empresa_id             bigint default null,
  p_transferencia_pagada   boolean default null
)
returns public.ventas
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno       public.turnos;
  v_servicio    public.servicios;
  v_descuento   public.descuentos;
  v_monto_desc  numeric(12,2) := 0;
  v_precio      numeric(12,2);
  v_lista       numeric(12,2);
  v_saldo       numeric(12,2);
  v_cert        public.certificados;
  v_cert_id     bigint;
  v_venta       public.ventas;
  v_pagos       jsonb;
  v_suma        numeric;
  v_condicional public.ventas;
  v_es_cond     boolean := coalesce(p_condicional, false);
  v_mitad       boolean := coalesce(p_condicional_mitad, false);
  v_cert_cond   public.certificados;
  v_patente     text := public._normalizar_patente(p_patente);
  v_transf      boolean := p_medio_pago is not distinct from 'transferencia';
  v_empresa     public.empresas;
  v_cobrada     boolean := false;
begin
  perform public._exigir_usuario();

  if p_medio_pago is not null and p_pagos is not null then
    raise exception 'Elegí un medio de pago o un pago mixto, no los dos' using errcode = '22023';
  end if;
  if p_medio_pago is null and p_pagos is null then
    raise exception 'Elegí un medio de pago' using errcode = '22023';
  end if;
  if p_pagos is not null then
    v_pagos := public._validar_pagos_mixtos(p_pagos);
  end if;

  -- Transferencia bancaria: quién paga y si ya está cobrada. Con otro medio, nada de eso.
  if not v_transf then
    if p_cliente_transferencia is not null or p_empresa_id is not null or p_transferencia_pagada is not null then
      raise exception 'El cliente, la empresa y si ya pagó solo se indican cuando se cobra por transferencia'
        using errcode = '22023';
    end if;
  elsif p_cliente_transferencia is null then
    raise exception 'Indicá si la transferencia es de un consumidor final o de una empresa' using errcode = '22023';
  elsif p_cliente_transferencia = 'consumidor_final' then
    if p_empresa_id is not null then
      raise exception 'Una transferencia de consumidor final no lleva empresa' using errcode = '22023';
    end if;
    if p_transferencia_pagada is false then
      raise exception 'La transferencia de un consumidor final se cobra en el momento' using errcode = '22023';
    end if;
    v_cobrada := true;
  else
    if p_empresa_id is null then
      raise exception 'Elegí la empresa que paga la transferencia' using errcode = '22023';
    end if;
    if p_transferencia_pagada is null then
      raise exception 'Indicá si la empresa ya hizo la transferencia o si queda pendiente de cobro'
        using errcode = '22023';
    end if;
    v_cobrada := p_transferencia_pagada;
  end if;

  -- $ 0 exacto se acepta (servicio sin cargo o vuelta sin saldo); cualquier otro, un monto válido.
  if p_precio_esperado is not null and p_precio_esperado <> 0 then
    perform public._validar_monto(p_precio_esperado, 'El precio esperado');
  end if;

  -- for share: varias ventas a la vez en la misma caja; serializa con cerrar_turno.
  v_turno := public._turno_para_trabajar(p_turno_id, false);

  select * into v_servicio from public.servicios where id = p_servicio_id;
  if v_servicio.id is null or not v_servicio.activo then
    raise exception 'El servicio no existe o está desactivado' using errcode = '22023';
  end if;
  if not exists (select 1 from public.categorias_servicio
                 where id = v_servicio.categoria_id and activa) then
    raise exception 'La categoría de este servicio está desactivada' using errcode = '22023';
  end if;

  if p_empresa_id is not null then
    -- for share: no se desactiva mientras se vende.
    select * into v_empresa from public.empresas where id = p_empresa_id for share;
    if v_empresa.id is null or not v_empresa.activa then
      raise exception 'La empresa no existe o está desactivada' using errcode = '22023';
    end if;
  end if;

  if v_mitad and not v_es_cond then
    raise exception 'Solo una condicional se puede pagar al 50%%' using errcode = '22023';
  end if;
  if p_vuelta_vencida is not null and v_es_cond then
    raise exception 'Una vuelta de condicional no es otra condicional: elegí una de las dos' using errcode = '22023';
  end if;
  if v_es_cond then
    v_cert_id := public._certificado_para(v_servicio.id, true);
    if v_cert_id is null then
      raise exception 'El servicio "%" no tiene un certificado condicional: elegí el certificado de siempre',
        v_servicio.nombre using errcode = '22023';
    end if;
    select * into v_cert_cond from public.certificados where id = v_cert_id;
  end if;

  -- ¿Tiene una condicional vigente y sin usar de este servicio? La más vieja (for update: dos ventas a
  -- la vez de la misma condicional se serializan; el índice único es la garantía final).
  if v_patente is not null then
    select v.* into v_condicional
    from public.ventas v
    where v.patente = v_patente
      and v.condicional_servicio_id = v_servicio.id
      and not v.anulada
      and v.condicional_vence >= public.fecha_local(now())
      and not exists (select 1 from public.ventas r where r.vuelta_de = v.id and not r.anulada)
    order by v.creado_en, v.id
    limit 1
    for update of v;
  end if;

  if p_vuelta_vencida is not null then
    -- Con una vigente del servicio, la vuelta es esa (la caja no la vio): se revisa la patente.
    if v_condicional.id is not null then
      raise exception 'La patente % tiene una condicional vigente de "%" (del %): registrá la vuelta',
        v_patente, v_servicio.nombre, to_char(public.fecha_local(v_condicional.creado_en), 'DD/MM/YYYY')
        using errcode = 'P0001';
    end if;
    -- Vuelta fuera de plazo: la condicional vencida, sin anular y sin usar, de esta patente y servicio.
    select v.* into v_condicional
    from public.ventas v
    where v.id = p_vuelta_vencida
    for update of v;
    if v_condicional.id is null
       or v_condicional.patente is distinct from v_patente
       or v_condicional.condicional_servicio_id is distinct from v_servicio.id then
      raise exception 'La condicional elegida no es de la patente % y el servicio "%"', coalesce(v_patente, ''), v_servicio.nombre
        using errcode = '22023';
    end if;
    if v_condicional.anulada then
      raise exception 'La condicional elegida está anulada: revisá la patente' using errcode = 'P0001';
    end if;
    if exists (select 1 from public.ventas r where r.vuelta_de = v_condicional.id and not r.anulada) then
      raise exception 'La condicional de la patente % ya se usó en otra venta: revisá el historial', v_patente
        using errcode = 'P0001';
    end if;
  end if;

  if v_condicional.id is not null and v_es_cond then
    raise exception 'La patente % ya tiene una condicional vigente de "%" (del %): registrá la vuelta',
      v_patente, v_servicio.nombre, to_char(public.fecha_local(v_condicional.creado_en), 'DD/MM/YYYY')
      using errcode = 'P0001';
  end if;

  v_lista := v_servicio.precio;
  v_precio := v_servicio.precio;

  if v_mitad then
    if p_descuento_id is not null then
      raise exception 'Con un descuento la condicional se paga completa: no se puede pagar al 50%%'
        using errcode = 'P0001';
    end if;
    if v_servicio.precio = 0 then
      raise exception 'Un servicio sin cargo no se paga al 50%%' using errcode = '22023';
    end if;
  end if;

  if v_condicional.id is not null then
    -- Lo que faltaba de la condicional ($ 0 si la pagó completa).
    v_lista := v_condicional.condicional_saldo;
    v_precio := v_condicional.condicional_saldo;
    if p_descuento_id is not null then
      raise exception 'La patente % vuelve de la condicional del %: no lleva descuento',
        v_patente, to_char(public.fecha_local(v_condicional.creado_en), 'DD/MM/YYYY')
        using errcode = 'P0001';
    end if;
    if p_precio_esperado is not null and p_precio_esperado <> v_precio then
      raise exception 'La patente % vuelve de la condicional del %: corresponde cobrar $ %. Revisá la venta.',
        v_patente, to_char(public.fecha_local(v_condicional.creado_en), 'DD/MM/YYYY'), public._pesos(v_precio)
        using errcode = 'P0001';
    end if;
  elsif v_mitad then
    -- La mitad (redondeada a centavos) ahora; el resto queda como saldo para la vuelta.
    v_precio := round(v_servicio.precio / 2, 2);
    v_saldo := v_servicio.precio - v_precio;
  elsif p_descuento_id is not null then
    -- for share: la foto no se mezcla con una edición simultánea del descuento.
    select * into v_descuento from public.descuentos where id = p_descuento_id for share;
    if v_descuento.id is null or not v_descuento.activo then
      raise exception 'El descuento no existe o está desactivado' using errcode = '22023';
    end if;
    if not exists (select 1 from public.descuento_servicios
                   where descuento_id = v_descuento.id and servicio_id = v_servicio.id) then
      raise exception 'El descuento "%" no está habilitado para "%"', v_descuento.nombre, v_servicio.nombre
        using errcode = '22023';
    end if;
    v_monto_desc := public._monto_descuento(v_descuento.tipo, v_descuento.valor, v_servicio.precio);
    v_precio := v_servicio.precio - v_monto_desc;
    if v_monto_desc <= 0 then
      raise exception 'El descuento "%" no descuenta nada sobre el precio de "%"', v_descuento.nombre, v_servicio.nombre
        using errcode = 'P0001';
    end if;
    if v_precio <= 0 then
      raise exception 'Con el descuento "%" el precio de "%" queda en $ %: tiene que ser mayor a cero',
        v_descuento.nombre, v_servicio.nombre, public._pesos(greatest(v_precio, 0))
        using errcode = 'P0001';
    end if;
  end if;

  if p_precio_esperado is not null and p_precio_esperado <> v_precio then
    raise exception 'El precio cambió: ahora es $ %. Revisá la venta.', public._pesos(v_precio)
      using errcode = 'P0001';
  end if;

  -- Una transferencia de $ 0 no es un cobro (ni una deuda de la empresa).
  if v_transf and v_precio = 0 then
    raise exception 'Una venta sin cargo no se cobra por transferencia: elegí efectivo' using errcode = '22023';
  end if;

  if v_pagos is not null then
    select sum((x ->> 'monto')::numeric) into v_suma from jsonb_array_elements(v_pagos) x;
    if v_suma <> v_precio then
      raise exception 'Las partes del pago suman $ % y el precio es $ %: tienen que coincidir',
        public._pesos(v_suma), public._pesos(v_precio)
        using errcode = '22023';
    end if;
  end if;

  -- usuario_id = quien vende (no el turno: el turno es de la caja).
  begin
    insert into public.ventas
      (turno_id, caja_id, usuario_id, servicio_id, servicio_nombre, categoria_id,
       precio, medio_pago, patente,
       precio_lista, monto_descuento, descuento_id, descuento_nombre, descuento_tipo, descuento_valor,
       condicional_servicio_id, condicional_vence, condicional_saldo, vuelta_de,
       cliente_transferencia, empresa_id, cobrada_en, cobrada_por)
    values
      (v_turno.id, v_turno.caja_id, auth.uid(), v_servicio.id, v_servicio.nombre, v_servicio.categoria_id,
       v_precio, p_medio_pago, v_patente,
       v_lista, v_monto_desc, v_descuento.id, v_descuento.nombre, v_descuento.tipo, v_descuento.valor,
       case when v_es_cond then v_servicio.id end,
       case when v_es_cond then public.fecha_local(now()) + v_cert_cond.dias_vuelta end,
       case when v_es_cond then coalesce(v_saldo, 0) end,
       v_condicional.id,
       case when v_transf then p_cliente_transferencia end,
       v_empresa.id,
       case when v_transf and v_cobrada then now() end,
       case when v_transf and v_cobrada then auth.uid() end)
    returning * into v_venta;
  exception when unique_violation then
    raise exception 'La condicional de la patente % ya se usó en otra venta: revisá el historial', v_patente
      using errcode = 'P0001';
  end;

  if v_pagos is null then
    insert into public.venta_pagos (venta_id, medio, monto)
    values (v_venta.id, p_medio_pago, v_venta.precio);
  else
    insert into public.venta_pagos (venta_id, medio, monto)
    select v_venta.id, (x ->> 'medio')::public.medio_pago, (x ->> 'monto')::numeric
    from jsonb_array_elements(v_pagos) x;
  end if;

  if v_servicio.requiere_certificado then
    -- La condicional entrega su certificado; el resto (la vuelta incluida), el de siempre.
    if not v_es_cond then
      v_cert_id := public._certificado_para(v_servicio.id, false);
    end if;

    if v_cert_id is not null then
      select * into v_cert from public.certificados where id = v_cert_id for update;
    end if;

    if v_cert.id is not null and v_cert.stock_hojas > 0 then
      update public.certificados set stock_hojas = stock_hojas - 1 where id = v_cert.id;

      insert into public.movimientos_certificado
        (certificado_id, tipo, hojas, costo_unitario, costo_total,
         stock_resultante, costo_promedio_resultante, venta_id, usuario_id)
      values
        (v_cert.id, 'venta', -1, v_cert.costo_promedio, -round(v_cert.costo_promedio, 2),
         v_cert.stock_hojas - 1, v_cert.costo_promedio, v_venta.id, auth.uid());

      update public.ventas
      set certificado_id = v_cert.id, costo_certificado = v_cert.costo_promedio
      where id = v_venta.id
      returning * into v_venta;

      -- Aviso al cruzar el stock mínimo.
      if v_cert.stock_hojas > v_cert.stock_minimo and v_cert.stock_hojas - 1 <= v_cert.stock_minimo then
        insert into public.alertas (tipo, mensaje, certificado_id, venta_id)
        values ('stock_bajo',
                format('Stock bajo de "%s": quedan %s hojas (mínimo %s)',
                       v_cert.nombre, v_cert.stock_hojas - 1, v_cert.stock_minimo),
                v_cert.id, v_venta.id);
      end if;
    else
      update public.ventas
      set certificado_id = v_cert.id, sin_stock = true
      where id = v_venta.id
      returning * into v_venta;

      insert into public.alertas (tipo, mensaje, certificado_id, venta_id)
      values ('venta_sin_stock',
              case when v_cert.id is null
                then format('Venta #%s (%s) sin certificado: no hay un certificado configurado para este servicio',
                            v_venta.id, v_servicio.nombre)
                else format('Venta #%s (%s) sin certificado: no hay stock de "%s"',
                            v_venta.id, v_servicio.nombre, v_cert.nombre)
              end,
              v_cert.id, v_venta.id);
    end if;
  end if;

  -- La parte en efectivo queda en el cajón y la de QR entra a Fondos (transferencia) con el cierre.
  return v_venta;
end;
$$;

revoke execute on function public.registrar_venta(bigint, bigint, public.medio_pago, text, jsonb, bigint,
  numeric, boolean, boolean, bigint, public.cliente_transferencia, bigint, boolean) from public, anon;
grant execute on function public.registrar_venta(bigint, bigint, public.medio_pago, text, jsonb, bigint,
  numeric, boolean, boolean, bigint, public.cliente_transferencia, bigint, boolean) to authenticated;

-- Ventas con fecha pasada: efectivo o QR (una transferencia necesita el cliente y el cobro).
create function public.registrar_venta_pasada(
  p_fecha       date,
  p_hora        time,
  p_caja_id     bigint,
  p_servicio_id bigint,
  p_medio_pago  public.medio_pago,
  p_precio      numeric,
  p_patente     text default null
)
returns public.ventas
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_caja     public.cajas;
  v_servicio public.servicios;
  v_momento  timestamptz;
  v_venta    public.ventas;
  v_patente  text := nullif(upper(regexp_replace(coalesce(p_patente, ''), '\s', '', 'g')), '');
begin
  perform public._exigir_admin();

  if p_fecha is null then
    raise exception 'Elegí la fecha de la venta' using errcode = '22023';
  end if;
  if p_hora is null then
    raise exception 'Elegí la hora de la venta' using errcode = '22023';
  end if;
  v_momento := (p_fecha + p_hora) at time zone 'America/Argentina/Buenos_Aires';
  if v_momento >= now() then
    raise exception 'La fecha y hora de la venta tienen que ser anteriores a este momento'
      using errcode = '22023';
  end if;
  if p_fecha < date '2000-01-01' then
    raise exception 'La fecha de la venta no puede ser anterior al 01/01/2000' using errcode = '22023';
  end if;

  if p_medio_pago is null then
    raise exception 'Elegí un medio de pago' using errcode = '22023';
  end if;
  if p_medio_pago = 'transferencia' then
    raise exception 'Las ventas con fecha pasada se cargan en efectivo o QR/Móvil' using errcode = '22023';
  end if;

  select * into v_caja from public.cajas where id = p_caja_id;
  if v_caja.id is null then
    raise exception 'La caja no existe' using errcode = '22023';
  end if;

  select * into v_servicio from public.servicios where id = p_servicio_id;
  if v_servicio.id is null then
    raise exception 'El servicio no existe' using errcode = '22023';
  end if;

  -- Precio de esa fecha: puede ser $ 0 (como un servicio sin cargo), nunca negativo ni inválido.
  if p_precio is distinct from 0 then
    perform public._validar_monto(p_precio, 'El precio');
  end if;

  insert into public.ventas
    (turno_id, caja_id, usuario_id, servicio_id, servicio_nombre, categoria_id,
     precio, precio_lista, medio_pago, patente, creado_en, cargada_en)
  values
    (null, v_caja.id, auth.uid(), v_servicio.id, v_servicio.nombre, v_servicio.categoria_id,
     p_precio, p_precio, p_medio_pago, v_patente, v_momento, now())
  returning * into v_venta;

  insert into public.venta_pagos (venta_id, medio, monto)
  values (v_venta.id, p_medio_pago, v_venta.precio);

  if v_venta.medio_pago = 'efectivo' and v_venta.precio > 0 then
    perform public._mover_efectivo('venta', v_venta.precio,
      format('Venta #%s con fecha %s (%s)', v_venta.id, to_char(p_fecha, 'DD/MM/YYYY'), v_caja.nombre),
      null, v_venta.id, null);
  end if;

  return v_venta;
end;
$$;

revoke execute on function public.registrar_venta_pasada(date, time without time zone, bigint, bigint,
  public.medio_pago, numeric, text) from public, anon;
grant execute on function public.registrar_venta_pasada(date, time without time zone, bigint, bigint,
  public.medio_pago, numeric, text) to authenticated;

-- 9. Cierre del turno: foto por medio y quién cerró ------------------------------------------------
create or replace function public.cerrar_turno(p_turno_id bigint, p_efectivo_contado numeric,
                                               p_observaciones text default null)
returns public.turnos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno      public.turnos;
  v_esperado   numeric(12,2);
  v_cierre     numeric(12,2);
  v_diferencia numeric(12,2);
  v_detalle    text;
begin
  perform public._exigir_admin();

  if p_turno_id is null then
    raise exception 'Elegí el turno que vas a cerrar' using errcode = '22023';
  end if;
  if p_efectivo_contado is null then
    raise exception 'Contá el efectivo de la caja e ingresá cuánto hay' using errcode = '22023';
  end if;
  -- 0 es válido (cajón vacío); cualquier otro monto pasa por las reglas de siempre (NaN incluido:
  -- Postgres lo ordena por encima de todo, así que llega a _validar_monto).
  if p_efectivo_contado < 0 then
    raise exception 'El efectivo contado no puede ser negativo' using errcode = '22023';
  end if;
  if p_efectivo_contado <> 0 then
    perform public._validar_monto(p_efectivo_contado, 'El efectivo contado');
  end if;

  -- for update: espera a las ventas y gastos en curso (toman el turno con for share / for update).
  select * into v_turno from public.turnos where id = p_turno_id for update;
  if v_turno.id is null then
    raise exception 'El turno no existe' using errcode = '22023';
  end if;
  if v_turno.cerrado_en is not null then
    raise exception 'El turno ya estaba cerrado' using errcode = 'P0001';
  end if;

  v_esperado := public._efectivo_en_caja(v_turno.id);

  update public.turnos t
  -- clock_timestamp(): la hora real del cierre, posterior a toda venta o gasto que se esperó con el
  -- for update (now() es el inicio de la transacción y podría quedar antes de la última venta).
  set cerrado_en          = clock_timestamp(),
      cerrado_por         = auth.uid(),
      observaciones       = nullif(btrim(p_observaciones), ''),
      cantidad_ventas     = r.cantidad,
      total_efectivo      = r.efectivo,
      total_qr            = r.qr,
      total_transferencia = r.transferencia,
      total_gastos        = r.gastos,
      efectivo_esperado   = v_esperado,
      efectivo_contado    = p_efectivo_contado,
      efectivo_cierre     = p_efectivo_contado
  from (
    select
      (select count(*) from public.ventas v
        where v.turno_id = v_turno.id and not v.anulada)                         as cantidad,
      coalesce(sum(p.monto) filter (where p.medio = 'efectivo'), 0)               as efectivo,
      coalesce(sum(p.monto) filter (where p.medio = 'qr'), 0)                     as qr,
      coalesce(sum(p.monto) filter (where p.medio = 'transferencia'), 0)          as transferencia,
      (select coalesce(sum(g.monto), 0) from public.gastos g
        where g.turno_id = v_turno.id and not g.anulado)                         as gastos
    from public.ventas v
    join public.venta_pagos p on p.venta_id = v.id
    where v.turno_id = v_turno.id and not v.anulada
  ) r
  where t.id = v_turno.id
  returning t.* into v_turno;

  -- 1. Vuelve lo que esperaba el sistema (nunca negativo: un cajón no devuelve menos que nada).
  v_cierre := greatest(v_esperado, 0);
  if v_cierre > 0 then
    perform public._mover_efectivo('cierre_turno', v_cierre,
      format('Cierre del turno #%s', v_turno.id), v_turno.id);
  end if;

  -- 2. Lo que no cuadró al contar, como movimiento propio. Juntos suman lo contado.
  v_diferencia := p_efectivo_contado - v_cierre;
  v_detalle := format('Turno #%s: se esperaban $ %s y se contaron $ %s', v_turno.id,
    public._pesos(v_esperado), public._pesos(p_efectivo_contado));
  if v_diferencia < 0 then
    perform public._mover_efectivo('faltante_cierre', v_diferencia, v_detalle, v_turno.id);
  elsif v_diferencia > 0 then
    perform public._mover_efectivo('sobrante_cierre', v_diferencia, v_detalle, v_turno.id);
  end if;

  -- 3. El total en QR entra a la cuenta transferencia de Fondos con este cierre: lo calcula v_movimientos_fondos
  --    desde la foto (total_qr), no hay nada que copiar.
  return v_turno;
end;
$$;

-- 10. Vistas -----------------------------------------------------------------------------------------
create view public.v_turnos
with (security_invoker = true) as
select
  t.id,
  t.caja_id,
  t.abierto_en,
  t.cerrado_en,
  t.observaciones,
  t.cantidad_ventas,
  t.total_efectivo,
  t.total_qr,
  t.total_transferencia,
  t.total_gastos,
  c.nombre                                                   as caja_nombre,
  (t.cerrado_en is null)                                     as abierto,
  coalesce(v.cantidad, 0)                                    as ventas_cantidad,
  coalesce(vp.efectivo, 0)::numeric(14,2)                    as ventas_efectivo,
  coalesce(vp.qr, 0)::numeric(14,2)                          as ventas_qr,
  coalesce(vp.transferencia, 0)::numeric(14,2)               as ventas_transferencia,
  coalesce(v.transferencia_pendiente, 0)::numeric(14,2)      as ventas_transferencia_pendiente,
  coalesce(v.total, 0)::numeric(14,2)                        as ventas_total,
  coalesce(g.total, 0)::numeric(14,2)                        as gastos_total,
  (coalesce(v.total, 0) - coalesce(g.total, 0))::numeric(14,2) as neto,
  t.efectivo_inicial,
  coalesce(g.efectivo, 0)::numeric(14,2)                     as gastos_efectivo,
  (case when t.cerrado_en is null
        then coalesce(t.efectivo_inicial, 0) + coalesce(vp.efectivo, 0) - coalesce(g.efectivo, 0)
        else t.efectivo_cierre end)::numeric(14,2)           as efectivo_en_caja,
  t.efectivo_cierre,
  t.abierto_por,
  ap.nombre_completo                                         as abierto_por_nombre,
  coalesce(a.nombres, '{}'::text[])                          as atendido_por,
  public.fecha_local(t.abierto_en)                           as fecha_apertura,
  t.efectivo_esperado,
  t.efectivo_contado,
  t.diferencia_cierre,
  t.cerrado_por,
  cp.nombre_completo                                         as cerrado_por_nombre
from public.turnos t
join public.cajas c on c.id = t.caja_id
left join public.perfiles ap on ap.id = t.abierto_por
left join public.perfiles cp on cp.id = t.cerrado_por
left join lateral (
  select count(*) as cantidad, sum(ventas.precio) as total,
         sum(ventas.precio) filter (where ventas.medio_pago = 'transferencia' and ventas.cobrada_en is null)
           as transferencia_pendiente
  from public.ventas
  where ventas.turno_id = t.id and not ventas.anulada
) v on true
left join lateral (
  select sum(pg.monto) filter (where pg.medio = 'efectivo') as efectivo,
         sum(pg.monto) filter (where pg.medio = 'qr') as qr,
         sum(pg.monto) filter (where pg.medio = 'transferencia') as transferencia
  from public.ventas
  join public.venta_pagos pg on pg.venta_id = ventas.id
  where ventas.turno_id = t.id and not ventas.anulada
) vp on true
left join lateral (
  select sum(gastos.monto) as total,
         sum(gastos.monto) filter (where gastos.fuente = 'efectivo') as efectivo
  from public.gastos
  where gastos.turno_id = t.id and not gastos.anulado
) g on true
left join lateral (
  select array_agg(pp.nombre_completo order by pp.nombre_completo) as nombres
  from public.perfiles pp
  where pp.id = t.usuario_id
     or exists (select 1 from public.ventas vv where vv.turno_id = t.id and vv.usuario_id = pp.id)
     or exists (select 1 from public.gastos gg where gg.turno_id = t.id and gg.usuario_id = pp.id)
) a on true;

grant select on public.v_turnos to authenticated;

create view public.v_movimientos_caja
with (security_invoker = true) as
select
  'venta'::text                                         as tipo,
  v.id,
  v.creado_en                                           as fecha,
  public.fecha_local(v.creado_en)                       as fecha_local,
  v.turno_id,
  v.caja_id,
  c.nombre                                              as caja_nombre,
  v.usuario_id,
  coalesce(p.nombre_completo, public.nombre_usuario(v.usuario_id)) as usuario_nombre,
  v.servicio_nombre                                     as concepto,
  cs.nombre                                             as detalle,
  coalesce(v.medio_pago::text, 'mixto')                 as medio,
  v.precio                                              as monto,
  v.patente,
  v.sin_stock,
  v.anulada,
  v.anulada_motivo                                      as motivo_anulacion,
  null::text                                            as nota,
  v.servicio_id,
  null::bigint                                          as categoria_gasto_id,
  (select jsonb_agg(jsonb_build_object('medio', vp.medio, 'monto', vp.monto) order by vp.medio)
   from public.venta_pagos vp where vp.venta_id = v.id) as pagos,
  v.descuento_nombre,
  v.monto_descuento,
  v.precio_lista,
  null::bigint                                          as reemplazado_por,
  null::bigint                                          as corrige_a,
  v.cliente_transferencia::text                         as cliente_transferencia,
  v.empresa_id,
  v.cobrada_en
from public.ventas v
join public.cajas c on c.id = v.caja_id
left join public.perfiles p on p.id = v.usuario_id
left join public.categorias_servicio cs on cs.id = v.categoria_id
union all
select
  'gasto'::text,
  g.id,
  g.creado_en,
  public.fecha_local(g.creado_en),
  g.turno_id,
  g.caja_id,
  c.nombre,
  g.usuario_id,
  coalesce(p.nombre_completo, public.nombre_usuario(g.usuario_id)),
  sub.nombre,
  rubro.nombre,
  g.fuente::text,
  -g.monto,
  null::text,
  false,
  g.anulado,
  g.anulado_motivo,
  g.nota,
  null::bigint,
  g.categoria_id,
  null::jsonb,
  null::text,
  null::numeric(12,2),
  null::numeric(12,2),
  g.reemplazado_por,
  g.corrige_a,
  null::text,
  null::bigint,
  null::timestamptz
from public.gastos g
left join public.cajas c on c.id = g.caja_id
left join public.perfiles p on p.id = g.usuario_id
join public.categorias_gasto sub on sub.id = g.categoria_id
left join public.categorias_gasto rubro on rubro.id = sub.padre_id;

grant select on public.v_movimientos_caja to authenticated;

create view public.v_ventas_mixtas
with (security_invoker = true) as
select
  v.id,
  v.creado_en,
  public.fecha_local(v.creado_en)                    as fecha_local,
  v.turno_id,
  v.caja_id,
  cj.nombre                                          as caja_nombre,
  v.servicio_nombre,
  v.patente,
  v.usuario_id,
  u.nombre_completo                                  as usuario_nombre,
  v.precio,
  coalesce(pg.efectivo, 0)::numeric(12,2)            as pago_efectivo,
  coalesce(pg.qr, 0)::numeric(12,2)                  as pago_qr,
  pg.pagos,
  v.anulada,
  v.anulada_en,
  v.anulada_motivo
from public.ventas v
left join public.cajas cj on cj.id = v.caja_id
left join public.perfiles u on u.id = v.usuario_id
left join lateral (
  select sum(p.monto) filter (where p.medio = 'efectivo') as efectivo,
         sum(p.monto) filter (where p.medio = 'qr') as qr,
         jsonb_agg(jsonb_build_object('medio', p.medio, 'monto', p.monto) order by p.medio) as pagos
  from public.venta_pagos p
  where p.venta_id = v.id
) pg on true
where v.medio_pago is null and v.turno_id is not null and (select public.es_admin());

grant select on public.v_ventas_mixtas to authenticated;

-- Libro de Fondos (solo admin): efectivo y transferencia (QR/Móvil + banco), todo calculado.
create view public.v_movimientos_fondos
with (security_invoker = true) as
with libro as (
  -- QR: el cierre de cada turno, por el total en QR de la foto (como el efectivo, que entra al cerrar).
  select
    'transferencia'::public.cuenta_fondos                         as cuenta,
    format('cierre_qr:%s', lpad(t.id::text, 19, '0'))  as clave,
    t.cerrado_en                                       as fecha,
    'cierre_turno'::text                               as origen,
    'cierre_turno'::text                               as tipo,
    'ingreso'::text                                    as sentido,
    format('Cierre de caja %s (turno #%s) · QR/Móvil', c.nombre, t.id) as descripcion,
    null::text                                         as nota,
    t.total_qr                                         as monto,
    t.cerrado_por                                      as usuario_id,
    null::bigint                                       as venta_id,
    null::bigint                                       as gasto_id,
    null::bigint                                       as compra_id,
    null::bigint                                       as movimiento_id,
    t.id                                               as turno_id,
    t.caja_id                                          as caja_id,
    false                                              as pago_mixto,
    false                                              as venta_pasada,
    null::bigint                                       as factura_a_id,
    null::bigint                                       as empresa_id
  from public.turnos t
  join public.cajas c on c.id = t.caja_id
  where t.cerrado_en is not null and t.total_qr > 0

  union all
  -- QR: ventas con fecha pasada (sin turno), una por venta en su fecha.
  select
    'transferencia'::public.cuenta_fondos,
    format('venta:%s:qr', lpad(v.id::text, 19, '0')),
    v.creado_en,
    'venta', 'venta', 'ingreso',
    'QR/Móvil · ' || v.servicio_nombre || coalesce(' — ' || v.patente, ''),
    null::text,
    p.monto,
    v.usuario_id,
    v.id, null, null, null,
    null, v.caja_id,
    false, true,
    null, null
  from public.venta_pagos p
  join public.ventas v on v.id = p.venta_id
  where p.medio = 'qr' and p.monto > 0 and v.turno_id is null

  union all
  -- QR: reverso de una venta que ya estaba en el libro (fecha pasada, o anulada después del cierre).
  select
    'transferencia'::public.cuenta_fondos,
    format('venta_anulada:%s:qr', lpad(v.id::text, 19, '0')),
    v.anulada_en,
    'venta_anulada', 'venta_anulada', 'ingreso',
    'Anulación de venta #' || v.id || ' · QR/Móvil: ' || v.servicio_nombre || coalesce(' — ' || v.patente, ''),
    v.anulada_motivo,
    -p.monto,
    v.anulada_por,
    v.id, null, null, null,
    v.turno_id, v.caja_id,
    (v.medio_pago is null), (v.turno_id is null),
    null, null
  from public.venta_pagos p
  join public.ventas v on v.id = p.venta_id
  left join public.turnos t on t.id = v.turno_id
  where p.medio = 'qr' and p.monto > 0 and v.anulada
    and (v.turno_id is null or (t.cerrado_en is not null and v.anulada_en > t.cerrado_en))

  union all
  -- Transferencia: ventas cobradas al vender (consumidor final o empresa que pagó en el momento).
  select
    'transferencia'::public.cuenta_fondos,
    format('venta:%s:transferencia', lpad(v.id::text, 19, '0')),
    v.creado_en,
    'venta', 'venta', 'ingreso',
    format('Venta #%s · %s · %s', v.id,
           case when v.cliente_transferencia = 'empresa' then 'Empresa ' || e.razon_social
                else 'Consumidor final' end,
           v.servicio_nombre) || coalesce(' — ' || v.patente, ''),
    null::text,
    v.precio,
    v.usuario_id,
    v.id, null, null, null,
    v.turno_id, v.caja_id,
    false, false,
    v.factura_a_id, v.empresa_id
  from public.ventas v
  left join public.empresas e on e.id = v.empresa_id
  where v.medio_pago = 'transferencia' and v.cobrada_en is not null and v.cobro_factura_a_id is null

  union all
  -- Transferencia: el depósito de una factura A, por el total de las ventas que cobró.
  select
    'transferencia'::public.cuenta_fondos,
    format('deposito:%s', lpad(f.id::text, 19, '0')),
    f.depositada_en,
    'deposito', 'deposito', 'ingreso',
    format('Depósito %s · Factura %s · %s', e.razon_social, coalesce(f.numero, '#' || f.id),
           case when d.cantidad = 1 then '1 venta' else d.cantidad || ' ventas' end),
    f.deposito_nota,
    d.total,
    f.depositada_por,
    null, null, null, null,
    null, null,
    false, false,
    f.id, f.empresa_id
  from public.facturas_a f
  join public.empresas e on e.id = f.empresa_id
  join lateral (
    select count(*) as cantidad, sum(v.precio) as total
    from public.ventas v
    where v.cobro_factura_a_id = f.id
  ) d on true
  where f.depositada_en is not null and d.total > 0

  union all
  -- Transferencia: reverso de una venta cobrada que se anuló, en la fecha de la anulación.
  select
    'transferencia'::public.cuenta_fondos,
    format('venta_anulada:%s:transferencia', lpad(v.id::text, 19, '0')),
    v.anulada_en,
    'venta_anulada', 'venta_anulada', 'ingreso',
    format('Anulación de venta #%s · %s · %s', v.id,
           case when v.cliente_transferencia = 'empresa' then 'Empresa ' || e.razon_social
                else 'Consumidor final' end,
           v.servicio_nombre) || coalesce(' — ' || v.patente, ''),
    v.anulada_motivo,
    -v.precio,
    v.anulada_por,
    v.id, null, null, null,
    v.turno_id, v.caja_id,
    false, false,
    v.factura_a_id, v.empresa_id
  from public.ventas v
  left join public.empresas e on e.id = v.empresa_id
  where v.medio_pago = 'transferencia' and v.anulada and v.cobrada_en is not null

  union all
  -- Gastos por transferencia (las compras de certificados, por su gasto automático).
  select
    'transferencia'::public.cuenta_fondos,
    format('gasto:%s', lpad(g.id::text, 19, '0')),
    g.creado_en,
    case when c.id is null then 'gasto' else 'compra' end,
    case when c.id is null then 'gasto' else 'compra' end,
    'egreso',
    case when c.id is null then coalesce(rubro.nombre || ' › ', '') || sub.nombre
         else 'Compra de certificados: ' || cert.nombre end,
    g.nota,
    -g.monto,
    g.usuario_id,
    null, g.id, c.id, null,
    g.turno_id, g.caja_id,
    false, false,
    null, null
  from public.gastos g
  join public.categorias_gasto sub on sub.id = g.categoria_id
  left join public.categorias_gasto rubro on rubro.id = sub.padre_id
  left join public.compras_certificado c on c.gasto_id = g.id
  left join public.certificados cert on cert.id = c.certificado_id
  where g.fuente = 'transferencia'

  union all
  -- Reverso de un gasto anulado (o de la compra corregida), en la fecha de la anulación.
  select
    'transferencia'::public.cuenta_fondos,
    format('gasto_anulado:%s', lpad(g.id::text, 19, '0')),
    g.anulado_en,
    case when c.id is null then 'gasto_anulado' else 'compra_anulada' end,
    case when c.id is null then 'gasto_anulado' else 'compra_anulada' end,
    'egreso',
    case when c.id is null then 'Anulación de gasto: ' || coalesce(rubro.nombre || ' › ', '') || sub.nombre
         else 'Corrección de compra de certificados: ' || cert.nombre end,
    g.anulado_motivo,
    g.monto,
    g.anulado_por,
    null, g.id, c.id, null,
    g.turno_id, g.caja_id,
    false, false,
    null, null
  from public.gastos g
  join public.categorias_gasto sub on sub.id = g.categoria_id
  left join public.categorias_gasto rubro on rubro.id = sub.padre_id
  left join public.compras_certificado c on c.gasto_id = g.id
  left join public.certificados cert on cert.id = c.certificado_id
  where g.fuente = 'transferencia' and g.anulado

  union all
  -- Movimientos manuales de transferencia.
  select
    m.cuenta,
    format('manual:%s', lpad(m.id::text, 19, '0')),
    m.creado_en,
    'manual', m.tipo::text,
    case when m.tipo = 'retiro' then 'egreso' else 'ingreso' end,
    case m.tipo when 'fondo_inicial' then 'Saldo inicial' when 'ingreso' then 'Ingreso' else 'Retiro' end,
    m.nota,
    m.monto,
    m.usuario_id,
    null, null, null, m.id,
    null, null,
    false, false,
    null, null
  from public.movimientos_fondos m

  union all
  -- Efectivo: el libro de la caja de cambio, tal cual.
  select
    'efectivo'::public.cuenta_fondos,
    format('efectivo:%s', lpad(e.id::text, 19, '0')),
    e.creado_en,
    case e.tipo
      when 'fondo_inicial' then 'manual'
      when 'ingreso' then 'manual'
      when 'retiro' then 'manual'
      when 'venta' then 'venta'
      when 'anulacion_venta' then 'venta_anulada'
      when 'gasto' then case when c.id is null then 'gasto' else 'compra' end
      when 'anulacion_gasto' then case when c.id is null then 'gasto_anulado' else 'compra_anulada' end
      else e.tipo::text
    end,
    e.tipo::text,
    case when e.tipo::text in ('fondo_inicial', 'ingreso', 'venta', 'anulacion_venta', 'cierre_turno',
                               'sobrante_cierre')
         then 'ingreso' else 'egreso' end,
    case
      when e.tipo = 'fondo_inicial' then 'Fondo inicial'
      when e.tipo = 'ingreso' then 'Ingreso'
      when e.tipo = 'retiro' then 'Retiro'
      when e.tipo = 'venta' then v.servicio_nombre || coalesce(' — ' || v.patente, '')
      when e.tipo = 'anulacion_venta'
        then 'Anulación de venta #' || v.id || ': ' || v.servicio_nombre || coalesce(' — ' || v.patente, '')
      when e.tipo = 'gasto' then
        case when c.id is null then coalesce(rubro.nombre || ' › ', '') || sub.nombre
             else 'Compra de certificados: ' || cert.nombre end
      when e.tipo = 'anulacion_gasto' then
        case when c.id is null then 'Anulación de gasto: ' || coalesce(rubro.nombre || ' › ', '') || sub.nombre
             else 'Corrección de compra de certificados: ' || cert.nombre end
      when e.tipo = 'apertura_turno' then 'Apertura de turno'
      when e.tipo = 'cierre_turno' then 'Cierre de turno'
      when e.tipo = 'faltante_cierre' then 'Faltante de caja'
      when e.tipo = 'sobrante_cierre' then 'Sobrante de caja'
      else e.tipo::text
    end,
    e.nota,
    e.monto,
    e.usuario_id,
    e.venta_id, e.gasto_id, c.id, e.id,
    coalesce(e.turno_id, v.turno_id, g.turno_id),
    coalesce(t.caja_id, v.caja_id, g.caja_id),
    coalesce(v.id is not null and v.medio_pago is null, false),
    coalesce(v.id is not null and v.turno_id is null, false),
    null, null
  from public.movimientos_efectivo e
  left join public.ventas v on v.id = e.venta_id
  left join public.gastos g on g.id = e.gasto_id
  left join public.categorias_gasto sub on sub.id = g.categoria_id
  left join public.categorias_gasto rubro on rubro.id = sub.padre_id
  left join public.compras_certificado c on c.gasto_id = g.id
  left join public.certificados cert on cert.id = c.certificado_id
  left join public.turnos t on t.id = e.turno_id
)
select
  l.cuenta,
  l.clave,
  l.fecha,
  public.fecha_local(l.fecha)                        as fecha_local,
  l.origen,
  l.tipo,
  l.sentido,
  l.descripcion,
  l.nota,
  l.monto::numeric(12,2)                             as monto,
  l.usuario_id,
  u.nombre_completo                                  as usuario_nombre,
  l.venta_id,
  l.gasto_id,
  l.compra_id,
  l.movimiento_id,
  l.turno_id,
  l.caja_id,
  cj.nombre                                          as caja_nombre,
  l.pago_mixto,
  l.venta_pasada,
  l.factura_a_id,
  l.empresa_id
from libro l
left join public.perfiles u on u.id = l.usuario_id
left join public.cajas cj on cj.id = l.caja_id
where (select public.es_admin());

comment on view public.v_movimientos_fondos is
  'Libro de Fondos (solo admin, migración 64): efectivo = caja de cambio; transferencia = QR/Móvil por cierre de turno (foto total_qr) + ventas QR con fecha pasada, transferencias cobradas al vender, depósitos de facturas A, reversos, gastos/compras con fuente transferencia y manuales. Paginar por (fecha desc, clave desc).';

grant select on public.v_movimientos_fondos to authenticated;

-- 11. Fondos: manuales y ventas mixtas ---------------------------------------------------------------------
create function public.movimiento_fondos(p_cuenta public.cuenta_fondos, p_tipo public.tipo_mov_fondos,
                                         p_monto numeric, p_nota text)
returns public.v_movimientos_fondos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nota  text;
  v_saldo numeric;
  v_id    bigint;
  v_clave text;
  v_fila  public.v_movimientos_fondos;
begin
  perform public._exigir_admin();

  if p_cuenta is null then
    raise exception 'Elegí la cuenta (efectivo o transferencia)' using errcode = '22023';
  end if;
  if p_tipo is null then
    raise exception 'Elegí el tipo de movimiento' using errcode = '22023';
  end if;
  perform public._validar_monto(p_monto, 'El monto');
  v_nota := public._texto_obligatorio(p_nota, 'La nota es obligatoria');
  if char_length(v_nota) > 500 then
    raise exception 'La nota no puede superar los 500 caracteres' using errcode = '22023';
  end if;

  if p_cuenta = 'efectivo' then
    -- La caja de cambio de siempre: misma regla (sin saldo negativo) y mismo libro.
    v_id := (public.movimiento_efectivo(p_tipo::text::public.tipo_mov_efectivo, p_monto, v_nota)).id;
    v_clave := format('efectivo:%s', lpad(v_id::text, 19, '0'));
  else
    -- Serializa los movimientos manuales de la cuenta: el segundo retiro ve el primero.
    perform 1 from public.cuentas_fondos where cuenta = p_cuenta for update;

    if p_tipo = 'retiro' then
      select coalesce(sum(f.monto), 0) into v_saldo
      from public.v_movimientos_fondos f
      where f.cuenta = p_cuenta;

      if v_saldo - p_monto < 0 then
        raise exception 'No alcanza el saldo de transferencias: hay $ % y el retiro es de $ %',
          public._pesos(v_saldo), public._pesos(p_monto)
          using errcode = 'P0001';
      end if;
    end if;

    insert into public.movimientos_fondos (cuenta, tipo, monto, nota, usuario_id)
    values (p_cuenta, p_tipo, case when p_tipo = 'retiro' then -p_monto else p_monto end, v_nota, auth.uid())
    returning id into v_id;
    v_clave := format('manual:%s', lpad(v_id::text, 19, '0'));
  end if;

  select * into v_fila from public.v_movimientos_fondos f where f.clave = v_clave;
  return v_fila;
end;
$$;

grant execute on function public.movimiento_fondos(public.cuenta_fondos, public.tipo_mov_fondos, numeric, text)
  to authenticated;

create function public.resumen_ventas_mixtas(p_desde date default null, p_hasta date default null)
returns table (cantidad_ventas bigint, total numeric, total_efectivo numeric, total_qr numeric,
               incluido_en_cuentas boolean)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  if p_desde is not null and p_hasta is not null and p_desde > p_hasta then
    raise exception 'La fecha "desde" no puede ser posterior a "hasta"' using errcode = '22023';
  end if;

  return query
  select
    count(distinct v.id),
    coalesce(sum(p.monto), 0)::numeric(14,2),
    coalesce(sum(p.monto) filter (where p.medio = 'efectivo'), 0)::numeric(14,2),
    coalesce(sum(p.monto) filter (where p.medio = 'qr'), 0)::numeric(14,2),
    true
  from public.ventas v
  join public.venta_pagos p on p.venta_id = v.id
  where v.medio_pago is null
    and v.turno_id is not null
    and not v.anulada
    and (p_desde is null or public.fecha_local(v.creado_en) >= p_desde)
    and (p_hasta is null or public.fecha_local(v.creado_en) <= p_hasta);
end;
$$;

grant execute on function public.resumen_ventas_mixtas(date, date) to authenticated;

-- 12. Reportes por medio -----------------------------------------------------------------------------
create function public.resumen_turnos(p_desde date default null, p_hasta date default null)
returns table (cantidad_turnos bigint, turnos_abiertos bigint, ventas_cantidad bigint, ventas_efectivo numeric,
               ventas_qr numeric, ventas_transferencia numeric, ventas_transferencia_pendiente numeric,
               ventas_total numeric, gastos_total numeric, neto numeric)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  if p_desde is not null and p_hasta is not null and p_desde > p_hasta then
    raise exception 'La fecha "desde" no puede ser posterior a "hasta"' using errcode = '22023';
  end if;

  return query
  select
    count(*),
    count(*) filter (where t.abierto),
    coalesce(sum(t.ventas_cantidad), 0)::bigint,
    coalesce(sum(t.ventas_efectivo), 0)::numeric(14,2),
    coalesce(sum(t.ventas_qr), 0)::numeric(14,2),
    coalesce(sum(t.ventas_transferencia), 0)::numeric(14,2),
    coalesce(sum(t.ventas_transferencia_pendiente), 0)::numeric(14,2),
    coalesce(sum(t.ventas_total), 0)::numeric(14,2),
    coalesce(sum(t.gastos_total), 0)::numeric(14,2),
    coalesce(sum(t.neto), 0)::numeric(14,2)
  from public.v_turnos t
  where (p_desde is null or t.fecha_apertura >= p_desde)
    and (p_hasta is null or t.fecha_apertura <= p_hasta);
end;
$$;

grant execute on function public.resumen_turnos(date, date) to authenticated;

create function public.resumen_diario(p_desde date default null, p_hasta date default null)
returns table (fecha date, cantidad_ventas bigint, total_ventas numeric, total_efectivo numeric, total_qr numeric,
               total_transferencia numeric, total_transferencia_pendiente numeric, total_gastos numeric,
               flujo_neto numeric, costo_certificados numeric, margen_bruto numeric, ventas_sin_stock bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  if p_desde is not null and p_hasta is not null and p_desde > p_hasta then
    raise exception 'La fecha "desde" no puede ser posterior a "hasta"' using errcode = '22023';
  end if;

  return query
  with vd as (
    select public.fecha_local(v.creado_en) as dia,
           count(*) as cantidad,
           sum(v.precio) as monto,
           -- Cada venta redondeada a 2 decimales, como la registra el kardex (migración 52).
           sum(round(v.costo_certificado, 2)) as costo,
           count(*) filter (where v.sin_stock) as sin_stock,
           sum(v.precio) filter (where v.medio_pago = 'transferencia' and v.cobrada_en is null) as pendiente
    from public.ventas v
    where not v.anulada
    group by 1
  ),
  pd as (
    select public.fecha_local(v.creado_en) as dia,
           sum(p.monto) filter (where p.medio = 'efectivo') as efectivo,
           sum(p.monto) filter (where p.medio = 'qr') as qr,
           sum(p.monto) filter (where p.medio = 'transferencia') as transferencia
    from public.ventas v
    join public.venta_pagos p on p.venta_id = v.id
    where not v.anulada
    group by 1
  ),
  gd as (
    select public.fecha_local(g.creado_en) as dia, sum(g.monto) as monto
    from public.gastos g
    where not g.anulado
    group by 1
  ),
  dias as (
    select vd.dia from vd union select gd.dia from gd
  )
  select
    d.dia,
    coalesce(vd.cantidad, 0)::bigint,
    coalesce(vd.monto, 0)::numeric(14,2),
    coalesce(pd.efectivo, 0)::numeric(14,2),
    coalesce(pd.qr, 0)::numeric(14,2),
    coalesce(pd.transferencia, 0)::numeric(14,2),
    coalesce(vd.pendiente, 0)::numeric(14,2),
    coalesce(gd.monto, 0)::numeric(14,2),
    (coalesce(vd.monto, 0) - coalesce(gd.monto, 0))::numeric(14,2),
    coalesce(vd.costo, 0)::numeric(14,2),
    (coalesce(vd.monto, 0) - coalesce(vd.costo, 0))::numeric(14,2),
    coalesce(vd.sin_stock, 0)::bigint
  from dias d
  left join vd on vd.dia = d.dia
  left join pd on pd.dia = d.dia
  left join gd on gd.dia = d.dia
  where (p_desde is null or d.dia >= p_desde)
    and (p_hasta is null or d.dia <= p_hasta)
  order by d.dia;
end;
$$;

grant execute on function public.resumen_diario(date, date) to authenticated;

create function public.resumen_impuestos(p_desde date default null, p_hasta date default null,
                                         p_turno_id bigint default null)
returns table (agrupacion text, id bigint, nombre text, cantidad_ventas bigint, total numeric,
               total_efectivo numeric, total_qr numeric, total_transferencia numeric)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  if p_desde is not null and p_hasta is not null and p_desde > p_hasta then
    raise exception 'La fecha "desde" no puede ser posterior a "hasta"' using errcode = '22023';
  end if;

  return query
  with filas as (
    select vi.venta_id, vi.impuesto_id, vi.medio, vi.monto
    from public.venta_impuestos vi
    join public.ventas v on v.id = vi.venta_id
    where not v.anulada
      and (p_desde is null or public.fecha_local(v.creado_en) >= p_desde)
      and (p_hasta is null or public.fecha_local(v.creado_en) <= p_hasta)
      and (p_turno_id is null or v.turno_id = p_turno_id)
  ),
  agrupado as (
    select 'total'::text as grupo, 0 as orden, null::bigint as clave, 'Total'::text as etiqueta,
           count(distinct f.venta_id) as cantidad,
           coalesce(sum(f.monto), 0) as t,
           coalesce(sum(f.monto) filter (where f.medio = 'efectivo'), 0) as t_ef,
           coalesce(sum(f.monto) filter (where f.medio = 'qr'), 0) as t_qr,
           coalesce(sum(f.monto) filter (where f.medio = 'transferencia'), 0) as t_tr
    from filas f
    union all
    select 'impuesto', 1, i.id, i.nombre,
           count(distinct f.venta_id),
           sum(f.monto),
           coalesce(sum(f.monto) filter (where f.medio = 'efectivo'), 0),
           coalesce(sum(f.monto) filter (where f.medio = 'qr'), 0),
           coalesce(sum(f.monto) filter (where f.medio = 'transferencia'), 0)
    from filas f
    join public.impuestos i on i.id = f.impuesto_id
    group by i.id, i.nombre
  )
  select a.grupo, a.clave, a.etiqueta, a.cantidad,
         a.t::numeric(14,2), a.t_ef::numeric(14,2), a.t_qr::numeric(14,2), a.t_tr::numeric(14,2)
  from agrupado a
  order by a.orden, a.t desc, a.etiqueta;
end;
$$;

grant execute on function public.resumen_impuestos(date, date, bigint) to authenticated;

-- Ventana "Certificados y servicios" del turno: cantidades por medio (las mixtas no cuentan); los $
-- solo para el admin. volatile: _turno_para_trabajar bloquea el turno (migración 55).
create function public.certificados_servicios_de_turno(p_turno_id bigint)
returns table (agrupacion text, id bigint, nombre text, categoria_nombre text, condicional boolean,
               precio numeric, cantidad integer, anuladas integer, efectivo_cantidad integer,
               qr_cantidad integer, transferencia_cantidad integer, efectivo_total numeric,
               qr_total numeric, transferencia_total numeric)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno public.turnos;
  v_admin boolean;
begin
  perform public._exigir_usuario();
  v_admin := public.es_admin();
  if v_admin then
    if p_turno_id is null then
      raise exception 'Elegí el turno' using errcode = '22023';
    end if;
    select * into v_turno from public.turnos t where t.id = p_turno_id;
    if v_turno.id is null then
      raise exception 'El turno elegido no existe' using errcode = '22023';
    end if;
  else
    v_turno := public._turno_para_trabajar(p_turno_id, false);
  end if;

  return query
  with del_turno as (
    select v.id, v.servicio_id, v.certificado_id, v.sin_stock, v.anulada, v.medio_pago, v.precio
    from public.ventas v
    where v.turno_id = v_turno.id
  ),
  certificados as (
    select 'certificado'::text as agrupacion, c.id, c.nombre, null::text as categoria_nombre,
           c.condicional, null::numeric(12,2) as precio,
           (count(*) filter (where not d.anulada))::integer as cantidad,
           (count(*) filter (where d.anulada))::integer as anuladas,
           0 as efectivo_cantidad, 0 as qr_cantidad, 0 as transferencia_cantidad,
           null::numeric(14,2) as efectivo_total, null::numeric(14,2) as qr_total,
           null::numeric(14,2) as transferencia_total,
           1 as grupo, null::text as orden_categoria
    from del_turno d
    join public.certificados c on c.id = d.certificado_id
    where not d.sin_stock
    group by c.id, c.nombre, c.condicional
  ),
  servicios as (
    select 'servicio'::text, s.id, s.nombre, cs.nombre, false, s.precio,
           (count(d.id) filter (where not d.anulada))::integer,
           (count(d.id) filter (where d.anulada))::integer,
           (count(d.id) filter (where not d.anulada and d.medio_pago = 'efectivo'))::integer,
           (count(d.id) filter (where not d.anulada and d.medio_pago = 'qr'))::integer,
           (count(d.id) filter (where not d.anulada and d.medio_pago = 'transferencia'))::integer,
           case when v_admin then coalesce(sum(d.precio) filter (
             where not d.anulada and d.medio_pago = 'efectivo'), 0) end::numeric(14,2),
           case when v_admin then coalesce(sum(d.precio) filter (
             where not d.anulada and d.medio_pago = 'qr'), 0) end::numeric(14,2),
           case when v_admin then coalesce(sum(d.precio) filter (
             where not d.anulada and d.medio_pago = 'transferencia'), 0) end::numeric(14,2),
           2, cs.nombre
    from public.servicios s
    join public.categorias_servicio cs on cs.id = s.categoria_id
    left join del_turno d on d.servicio_id = s.id
    group by s.id, s.nombre, s.precio, s.activo, cs.nombre, cs.activa
    having (s.activo and cs.activa) or count(d.id) > 0
  )
  select x.agrupacion, x.id, x.nombre, x.categoria_nombre, x.condicional, x.precio, x.cantidad,
         x.anuladas, x.efectivo_cantidad, x.qr_cantidad, x.transferencia_cantidad, x.efectivo_total,
         x.qr_total, x.transferencia_total
  from (select * from certificados union all select * from servicios) x
  order by x.grupo, x.orden_categoria nulls first, x.nombre, x.id;
end;
$$;

grant execute on function public.certificados_servicios_de_turno(bigint) to authenticated;

-- Patentes (admin): con el cliente de la transferencia al final.
create function public.ventas_por_patente(p_patente text)
returns table (id bigint, creado_en timestamptz, patente text, caja_nombre text, usuario_nombre text,
               servicio_nombre text, categoria_nombre text, precio numeric, medio text, anulada boolean,
               venta_pasada boolean, certificado_nombre text, sin_stock boolean, condicional_vence date,
               condicional_saldo numeric, condicional_servicio text, vuelta_de bigint, vuelta_venta_id bigint,
               cliente_transferencia text, empresa_razon_social text, cobrada_en timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_patente text := public._normalizar_patente(p_patente);
begin
  perform public._exigir_admin();
  if v_patente is null or char_length(v_patente) < 3 then
    raise exception 'Escribí al menos 3 caracteres de la patente' using errcode = '22023';
  end if;
  return query
    select v.id, v.creado_en, v.patente, c.nombre, p.nombre_completo, v.servicio_nombre, cat.nombre,
           v.precio, coalesce(v.medio_pago::text, 'mixto'), v.anulada, v.turno_id is null,
           cert.nombre, v.sin_stock, v.condicional_vence, v.condicional_saldo::numeric, sc.nombre, v.vuelta_de,
           (select r.id from public.ventas r where r.vuelta_de = v.id and not r.anulada
            order by r.id limit 1),
           v.cliente_transferencia::text, e.razon_social, v.cobrada_en
    from public.ventas v
    join public.cajas c on c.id = v.caja_id
    join public.perfiles p on p.id = v.usuario_id
    join public.categorias_servicio cat on cat.id = v.categoria_id
    left join public.certificados cert on cert.id = v.certificado_id
    left join public.servicios sc on sc.id = v.condicional_servicio_id
    left join public.empresas e on e.id = v.empresa_id
    where v.patente like replace(replace(replace(v_patente, '\', '\\'), '%', '\%'), '_', '\_') || '%'
    order by v.creado_en desc, v.id desc
    limit 500;
end;
$$;

grant execute on function public.ventas_por_patente(text) to authenticated;
