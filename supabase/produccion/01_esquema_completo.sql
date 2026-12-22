-- =====================================================================
-- Sistema VTV — esquema completo para producción
-- ARCHIVO GENERADO por scripts/generar-sql-produccion.mjs. No editar a mano:
-- cambiá supabase/migrations/ y corré `npm run sql:produccion`.
--
-- Ejecutar UNA sola vez, en un proyecto vacío, en el SQL Editor del Dashboard.
-- Corre en una transacción: si algo falla, no queda nada a medias.
-- NO incluye supabase/seed.sql (usuarios de prueba): no va a producción.
--
-- Incluye, en este orden:
--   01. 20261119000001_tipos.sql
--   02. 20261119000002_usuarios.sql
--   03. 20261119000003_cajas_turnos.sql
--   04. 20261119000004_catalogo.sql
--   05. 20261119000005_certificados.sql
--   06. 20261119000006_efectivo.sql
--   07. 20261119000007_gastos.sql
--   08. 20261119000008_compras_certificados.sql
--   09. 20261119000009_alertas.sql
--   10. 20261119000010_ventas.sql
--   11. 20261119000011_turnos.sql
--   12. 20261119000012_vistas.sql
--   13. 20261119000013_rls.sql
--   14. 20261120000014_endurecimiento_seguridad.sql
--   15. 20261120000015_catalogo_nombres.sql
--   16. 20261120000016_privilegios_funciones.sql
--   17. 20261120000017_costos_solo_admin.sql
--   18. 20261120000018_certificados_admin.sql
--   19. 20261120000019_ajuste_stock_tope.sql
--   20. 20261120000020_stock_tope.sql
--   21. 20261120000021_corregir_compra.sql
--   22. 20261120000022_cajas_para_turno.sql
--   23. 20261120000023_facturacion_arca.sql
--   24. 20261120000024_arca_safeupdate.sql
--   25. 20261120000025_arca_emision_segura.sql
--   26. 20261121000026_nombre_apellido_efectivo_admin.sql
--   27. 20261121000027_turno_efectivo_inicial.sql
--   28. 20261121000028_turno_efectivo_cierre.sql
--   29. 20261121000029_ventas_pasadas.sql
--   30. 20261122000030_pago_mixto.sql
--   31. 20261122000031_descuentos.sql
--   32. 20261122000032_service_role_ventas_columnas.sql
--   33. 20261122000033_turnos_caja_compartida.sql
--   34. 20261122000034_fondos.sql
--   35. 20261123000035_ventas_tiempo_real.sql
--   36. 20261123000036_impuestos.sql
--   37. 20261123000037_dashboard.sql
--   38. 20261123000038_patente_obligatoria.sql
--   39. 20261123000039_certificados_destinos.sql
--   40. 20261123000040_condicionales.sql
--   41. 20261123000041_condicional_mitad.sql
--   42. 20261123000042_certificados_condicionales.sql
--   43. 20261124000043_gastos_eliminar_corregir.sql
--   44. 20261124000044_certificados_costo_unidad.sql
--   45. 20261124000045_ventas_anteriores_patente.sql
--   46. 20261124000046_condicional_vencida_vuelta.sql
--   47. 20261124000047_caja_efectivo_anular.sql
--   48. 20261124000048_condicional_vencida_estado.sql
--   49. 20261125000049_patente_repetida_del_dia.sql
--   50. 20261125000050_resumen_ventas_de_turno.sql
--   51. 20261125000051_estadisticas.sql
--   52. 20261127000052_arreglos_auditoria_contable.sql
--   53. 20261127000053_certificados_servicios_de_turno.sql
--   54. 20261127000054_quitar_tarjeta.sql
--   55. 20261127000055_certificados_servicios_volatile.sql
--   56. 20261130000056_efectivo_inicial_de_turno.sql
--   57. 20261202000057_conteo_cierre_turno.sql
--   58. 20261203000058_faltante_sobrante_caja.sql
--   59. 20261209000059_quitar_arca_antigua.sql
--   60. 20261209000060_facturacion_ventas.sql
--   61. 20261210000061_facturacion_correcciones.sql
--   62. 20261213000062_facturacion_rol_propio.sql
--   63. 20261214000063_facturacion_rol_tiempo_maximo.sql
--   64. 20261215000064_qr_transferencia_empresas.sql
--   65. 20261215000065_facturas_a_fondos.sql
--   66. 20261216000066_nombre_empresa.sql
--   67. 20261216000067_correcciones_revision.sql
--   68. 20261216000068_auditoria_seguridad.sql
--   69. 20261216000069_auditoria_seguridad_2.sql
--
-- Después de ejecutarlo, registrá las migraciones como aplicadas para que
-- `supabase db push` no intente aplicarlas de nuevo:
--   npx supabase migration repair --status applied 20261119000001 20261119000002 20261119000003 20261119000004 20261119000005 20261119000006 20261119000007 20261119000008 20261119000009 20261119000010 20261119000011 20261119000012 20261119000013 20261120000014 20261120000015 20261120000016 20261120000017 20261120000018 20261120000019 20261120000020 20261120000021 20261120000022 20261120000023 20261120000024 20261120000025 20261121000026 20261121000027 20261121000028 20261121000029 20261122000030 20261122000031 20261122000032 20261122000033 20261122000034 20261123000035 20261123000036 20261123000037 20261123000038 20261123000039 20261123000040 20261123000041 20261123000042 20261124000043 20261124000044 20261124000045 20261124000046 20261124000047 20261124000048 20261125000049 20261125000050 20261125000051 20261127000052 20261127000053 20261127000054 20261127000055 20261130000056 20261202000057 20261203000058 20261209000059 20261209000060 20261210000061 20261213000062 20261214000063 20261215000064 20261215000065 20261216000066 20261216000067 20261216000068 20261216000069
-- =====================================================================

begin;

-- ---------------------------------------------------------------------
-- 20261119000001_tipos.sql
-- ---------------------------------------------------------------------
-- Tipos enumerados y utilidades comunes.

create type public.rol_usuario as enum ('admin', 'cajero');
create type public.medio_pago as enum ('efectivo', 'transferencia', 'tarjeta');
create type public.fuente_fondos as enum ('efectivo', 'transferencia');
create type public.unidad_compra as enum ('caja', 'libreta', 'unidad');
create type public.alcance_certificado as enum ('global', 'categoria', 'servicio');
create type public.tipo_mov_certificado as enum ('compra', 'venta', 'ajuste');
create type public.tipo_mov_efectivo as enum (
  'fondo_inicial', 'ingreso', 'retiro',
  'venta', 'anulacion_venta',
  'gasto', 'anulacion_gasto'
);
create type public.tipo_alerta as enum ('venta_sin_stock', 'stock_bajo');

-- Fecha "de negocio": el día se cuenta en hora argentina.
create function public.fecha_local(ts timestamptz)
returns date
language sql
immutable
parallel safe
set search_path = ''
as $$
  select (ts at time zone 'America/Argentina/Buenos_Aires')::date
$$;

create function public.tg_actualizado_en()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.actualizado_en := now();
  return new;
end;
$$;

-- Valida que un texto obligatorio no venga vacío (si no, lanza p_mensaje). Devuelve el texto recortado.
create function public._texto_obligatorio(p_valor text, p_mensaje text)
returns text
language plpgsql
immutable
set search_path = ''
as $$
begin
  if p_valor is null or btrim(p_valor) = '' then
    raise exception '%', p_mensaje using errcode = '22023';
  end if;
  return btrim(p_valor);
end;
$$;

-- ---------------------------------------------------------------------
-- 20261119000002_usuarios.sql
-- ---------------------------------------------------------------------
-- Perfiles de usuario y roles.
-- El perfil se crea solo cuando se da de alta un usuario en auth.users.
-- El rol se toma de raw_app_meta_data->>'rol' (solo el service role puede escribirlo).

create table public.perfiles (
  id             uuid primary key references auth.users (id) on delete cascade,
  nombre         text not null check (btrim(nombre) <> ''),
  email          text,
  rol            public.rol_usuario not null default 'cajero',
  activo         boolean not null default true,
  creado_en      timestamptz not null default now(),
  actualizado_en timestamptz not null default now()
);

create trigger perfiles_actualizado_en
  before update on public.perfiles
  for each row execute function public.tg_actualizado_en();

create function public.tg_crear_perfil()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.perfiles (id, nombre, email, rol)
  values (
    new.id,
    coalesce(nullif(btrim(new.raw_user_meta_data ->> 'nombre'), ''), new.email, 'Sin nombre'),
    new.email,
    coalesce((new.raw_app_meta_data ->> 'rol')::public.rol_usuario, 'cajero')
  );
  return new;
end;
$$;

create trigger auth_users_crear_perfil
  after insert on auth.users
  for each row execute function public.tg_crear_perfil();

-- Siempre debe quedar al menos un administrador activo.
create function public.tg_proteger_ultimo_admin()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if old.rol = 'admin' and old.activo
     and (tg_op = 'DELETE' or new.rol <> 'admin' or not new.activo)
     and not exists (
       select 1 from public.perfiles p
       where p.rol = 'admin' and p.activo and p.id <> old.id
     )
  then
    raise exception 'Debe quedar al menos un administrador activo' using errcode = 'P0001';
  end if;
  return coalesce(new, old);
end;
$$;

create trigger perfiles_proteger_ultimo_admin
  before update or delete on public.perfiles
  for each row execute function public.tg_proteger_ultimo_admin();

-- Rol del usuario actual; null si no hay sesión o el usuario está desactivado.
create function public.rol_actual()
returns public.rol_usuario
language sql
stable
security definer
set search_path = ''
as $$
  select p.rol from public.perfiles p where p.id = auth.uid() and p.activo
$$;

create function public.es_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(public.rol_actual() = 'admin', false)
$$;

-- Para usar al inicio de cada RPC: corta si no hay usuario activo.
create function public._exigir_usuario()
returns public.rol_usuario
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_rol public.rol_usuario := public.rol_actual();
begin
  if v_rol is null then
    raise exception 'Usuario no autenticado o desactivado' using errcode = '42501';
  end if;
  return v_rol;
end;
$$;

create function public._exigir_admin()
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if public._exigir_usuario() <> 'admin' then
    raise exception 'Solo un administrador puede hacer esta operación' using errcode = '42501';
  end if;
end;
$$;

-- ---------------------------------------------------------------------
-- 20261119000003_cajas_turnos.sql
-- ---------------------------------------------------------------------
-- Cajas (puestos de cobro) y turnos.
-- Regla: una caja tiene a lo sumo un turno abierto; un usuario también.
-- Las RPC abrir_turno / cerrar_turno están en la migración de turnos.

create table public.cajas (
  id        bigint generated always as identity primary key,
  nombre    text not null unique check (btrim(nombre) <> ''),
  activa    boolean not null default true,
  creado_en timestamptz not null default now()
);

create table public.turnos (
  id                  bigint generated always as identity primary key,
  caja_id             bigint not null references public.cajas (id),
  usuario_id          uuid not null references public.perfiles (id),
  abierto_en          timestamptz not null default now(),
  cerrado_en          timestamptz,
  observaciones       text,
  -- Foto de totales al cerrar (las vistas calculan los valores en vivo).
  cantidad_ventas     integer,
  total_efectivo      numeric(12,2),
  total_transferencia numeric(12,2),
  total_tarjeta       numeric(12,2),
  total_gastos        numeric(12,2),
  check (cerrado_en is null or cerrado_en >= abierto_en)
);

create unique index turnos_un_abierto_por_caja
  on public.turnos (caja_id) where cerrado_en is null;
create unique index turnos_un_abierto_por_usuario
  on public.turnos (usuario_id) where cerrado_en is null;
create index turnos_abierto_en on public.turnos (abierto_en desc);

-- ---------------------------------------------------------------------
-- 20261119000004_catalogo.sql
-- ---------------------------------------------------------------------
-- Catálogo de servicios que se cobran (ej. "Vehículo particular" en "Vehicular").

create table public.categorias_servicio (
  id        bigint generated always as identity primary key,
  nombre    text not null unique check (btrim(nombre) <> ''),
  activa    boolean not null default true,
  creado_en timestamptz not null default now()
);

create table public.servicios (
  id                   bigint generated always as identity primary key,
  nombre               text not null unique check (btrim(nombre) <> ''),
  categoria_id         bigint not null references public.categorias_servicio (id),
  precio               numeric(12,2) not null check (precio >= 0),
  requiere_certificado boolean not null default true,
  activo               boolean not null default true,
  creado_en            timestamptz not null default now(),
  actualizado_en       timestamptz not null default now()
);

create index servicios_categoria on public.servicios (categoria_id);

create trigger servicios_actualizado_en
  before update on public.servicios
  for each row execute function public.tg_actualizado_en();

-- ---------------------------------------------------------------------
-- 20261119000005_certificados.sql
-- ---------------------------------------------------------------------
-- Certificados (hojas impresas que se entregan con cada servicio).
-- stock_hojas y costo_promedio SOLO los modifican las RPC (compra, venta, ajuste);
-- el cliente no tiene permiso de UPDATE sobre esas columnas (ver migración de RLS).

create table public.certificados (
  id               bigint generated always as identity primary key,
  nombre           text not null unique check (btrim(nombre) <> ''),
  unidad_compra    public.unidad_compra not null default 'caja',
  hojas_por_unidad integer not null check (hojas_por_unidad > 0),
  alcance          public.alcance_certificado not null default 'global',
  categoria_id     bigint references public.categorias_servicio (id),
  servicio_id      bigint references public.servicios (id),
  stock_minimo     integer not null default 0 check (stock_minimo >= 0),
  stock_hojas      integer not null default 0 check (stock_hojas >= 0),
  costo_promedio   numeric(14,4) not null default 0 check (costo_promedio >= 0),
  activo           boolean not null default true,
  creado_en        timestamptz not null default now(),
  actualizado_en   timestamptz not null default now(),
  constraint certificados_unidad_suelta
    check (unidad_compra <> 'unidad' or hojas_por_unidad = 1),
  constraint certificados_alcance_coherente check (
       (alcance = 'global'    and categoria_id is null     and servicio_id is null)
    or (alcance = 'categoria' and categoria_id is not null and servicio_id is null)
    or (alcance = 'servicio'  and servicio_id is not null  and categoria_id is null)
  )
);

-- Un solo certificado activo por destino, para que la elección sea inequívoca.
create unique index certificados_un_global_activo
  on public.certificados (alcance) where alcance = 'global' and activo;
create unique index certificados_uno_por_categoria
  on public.certificados (categoria_id) where alcance = 'categoria' and activo;
create unique index certificados_uno_por_servicio
  on public.certificados (servicio_id) where alcance = 'servicio' and activo;

create trigger certificados_actualizado_en
  before update on public.certificados
  for each row execute function public.tg_actualizado_en();

-- Kardex: cada entrada/salida de hojas con su costo.
-- compra_id y venta_id se enlazan en las migraciones de compras y ventas.
create table public.movimientos_certificado (
  id                         bigint generated always as identity primary key,
  certificado_id             bigint not null references public.certificados (id),
  tipo                       public.tipo_mov_certificado not null,
  hojas                      integer not null check (hojas <> 0),
  costo_unitario             numeric(14,4) not null check (costo_unitario >= 0),
  costo_total                numeric(14,2) not null,
  stock_resultante           integer not null check (stock_resultante >= 0),
  costo_promedio_resultante  numeric(14,4) not null,
  compra_id                  bigint,
  venta_id                   bigint,
  nota                       text,
  usuario_id                 uuid references public.perfiles (id),
  creado_en                  timestamptz not null default now()
);

create index movimientos_certificado_cert
  on public.movimientos_certificado (certificado_id, creado_en desc);

-- Certificado que corresponde a un servicio: el más específico activo
-- (servicio > categoría > global). Null si el servicio no lleva certificado
-- o no hay ninguno configurado.
create function public.certificado_para_servicio(p_servicio_id bigint)
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select c.id
  from public.servicios s
  join public.certificados c
    on c.activo
   and (   (c.alcance = 'servicio'  and c.servicio_id  = s.id)
        or (c.alcance = 'categoria' and c.categoria_id = s.categoria_id)
        or  c.alcance = 'global')
  where s.id = p_servicio_id
    and s.requiere_certificado
  order by case c.alcance when 'servicio' then 1 when 'categoria' then 2 else 3 end
  limit 1
$$;

-- ---------------------------------------------------------------------
-- 20261119000006_efectivo.sql
-- ---------------------------------------------------------------------
-- Caja de efectivo para cambio: UNA sola, compartida por todos los cajeros.
-- Todo movimiento pasa por public._mover_efectivo, que bloquea la fila y
-- garantiza que el saldo nunca quede negativo.

create table public.caja_efectivo (
  id             smallint primary key default 1 check (id = 1),
  saldo          numeric(12,2) not null default 0 check (saldo >= 0),
  actualizado_en timestamptz not null default now()
);

insert into public.caja_efectivo (id, saldo) values (1, 0);

-- Libro de movimientos. monto con signo: + entra, - sale.
-- venta_id / gasto_id se enlazan en las migraciones correspondientes.
create table public.movimientos_efectivo (
  id               bigint generated always as identity primary key,
  tipo             public.tipo_mov_efectivo not null,
  monto            numeric(12,2) not null check (monto <> 0),
  saldo_resultante numeric(12,2) not null check (saldo_resultante >= 0),
  nota             text,
  usuario_id       uuid references public.perfiles (id),
  turno_id         bigint references public.turnos (id),
  venta_id         bigint,
  gasto_id         bigint,
  creado_en        timestamptz not null default now()
);

create index movimientos_efectivo_creado on public.movimientos_efectivo (creado_en desc);

-- Uso interno (no expuesta al cliente).
create function public._mover_efectivo(
  p_tipo     public.tipo_mov_efectivo,
  p_monto    numeric,
  p_nota     text default null,
  p_turno_id bigint default null,
  p_venta_id bigint default null,
  p_gasto_id bigint default null
)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_saldo numeric(12,2);
  v_id    bigint;
begin
  select saldo into v_saldo from public.caja_efectivo where id = 1 for update;

  if v_saldo + p_monto < 0 then
    raise exception 'No hay suficiente efectivo en la caja de cambio (disponible: $%, necesario: $%)',
      to_char(v_saldo, 'FM999G999G990D00'), to_char(-p_monto, 'FM999G999G990D00')
      using errcode = 'P0001';
  end if;

  v_saldo := v_saldo + p_monto;
  update public.caja_efectivo set saldo = v_saldo, actualizado_en = now() where id = 1;

  insert into public.movimientos_efectivo
    (tipo, monto, saldo_resultante, nota, usuario_id, turno_id, venta_id, gasto_id)
  values
    (p_tipo, p_monto, v_saldo, p_nota, auth.uid(), p_turno_id, p_venta_id, p_gasto_id)
  returning id into v_id;

  return v_id;
end;
$$;

-- Movimientos manuales del administrador: fondo inicial, ingreso, retiro.
-- p_monto siempre positivo; el retiro resta.
create function public.movimiento_efectivo(
  p_tipo  public.tipo_mov_efectivo,
  p_monto numeric,
  p_nota  text
)
returns public.movimientos_efectivo
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id  bigint;
  v_mov public.movimientos_efectivo;
begin
  perform public._exigir_admin();

  if p_tipo not in ('fondo_inicial', 'ingreso', 'retiro') then
    raise exception 'Tipo de movimiento no permitido: %', p_tipo using errcode = '22023';
  end if;
  if p_monto is null or p_monto <= 0 then
    raise exception 'El monto debe ser mayor a cero' using errcode = '22023';
  end if;

  v_id := public._mover_efectivo(
    p_tipo,
    case when p_tipo = 'retiro' then -p_monto else p_monto end,
    public._texto_obligatorio(p_nota, 'La nota es obligatoria')
  );

  select * into v_mov from public.movimientos_efectivo where id = v_id;
  return v_mov;
end;
$$;

-- ---------------------------------------------------------------------
-- 20261119000007_gastos.sql
-- ---------------------------------------------------------------------
-- Gastos con categorías en dos niveles: rubro › subcategoría.
-- Los gastos se imputan siempre a una subcategoría.
-- habilitada_caja solo aplica a subcategorías: decide si el cajero puede usarla.
-- "sistema" identifica categorías que usa la BD internamente (no se borran ni se usan a mano).

create table public.categorias_gasto (
  id              bigint generated always as identity primary key,
  nombre          text not null check (btrim(nombre) <> ''),
  padre_id        bigint references public.categorias_gasto (id),
  habilitada_caja boolean not null default false,
  activa          boolean not null default true,
  sistema         text unique,
  creado_en       timestamptz not null default now(),
  constraint categorias_gasto_nombre_unico unique nulls not distinct (padre_id, nombre),
  constraint categorias_gasto_habilitada_solo_sub
    check (not habilitada_caja or padre_id is not null),
  constraint categorias_gasto_sistema_no_caja
    check (sistema is null or not habilitada_caja)
);

-- Máximo dos niveles.
create function public.tg_categorias_gasto_niveles()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.padre_id is not null then
    if new.padre_id = new.id then
      raise exception 'Una categoría no puede ser su propio rubro' using errcode = '22023';
    end if;
    if exists (select 1 from public.categorias_gasto where id = new.padre_id and padre_id is not null) then
      raise exception 'Solo se permiten dos niveles: el rubro elegido ya es una subcategoría'
        using errcode = '22023';
    end if;
    if tg_op = 'UPDATE' and exists (select 1 from public.categorias_gasto where padre_id = new.id) then
      raise exception 'Un rubro con subcategorías no puede pasar a ser subcategoría'
        using errcode = '22023';
    end if;
  end if;
  if tg_op = 'UPDATE' and old.sistema is not null
     and (new.sistema is distinct from old.sistema or new.padre_id is distinct from old.padre_id
          or not new.activa) then
    raise exception 'La categoría "%" la usa el sistema: solo se puede renombrar', old.nombre
      using errcode = '42501';
  end if;
  return new;
end;
$$;

create trigger categorias_gasto_niveles
  before insert or update on public.categorias_gasto
  for each row execute function public.tg_categorias_gasto_niveles();

create function public.tg_categorias_gasto_no_borrar_sistema()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if old.sistema is not null then
    raise exception 'La categoría "%" la usa el sistema y no se puede borrar', old.nombre
      using errcode = '42501';
  end if;
  return old;
end;
$$;

create trigger categorias_gasto_no_borrar_sistema
  before delete on public.categorias_gasto
  for each row execute function public.tg_categorias_gasto_no_borrar_sistema();

-- Precarga de rubros y subcategorías.
do $$
declare
  v_rubro record;
  v_padre bigint;
  v_sub   text;
begin
  for v_rubro in
    select * from (values
      (1, 'Insumos',              array['Compra de certificados', 'Papelería', 'Tóner y tinta']),
      (2, 'Limpieza',             array['Productos de limpieza', 'Servicio de limpieza']),
      (3, 'Personal',             array['Sueldos', 'Adelantos', 'Horas extra']),
      (4, 'Comida y refrigerio',  array['Comida', 'Café y bebidas']),
      (5, 'Servicios',            array['Luz', 'Agua', 'Gas', 'Internet y telefonía', 'Alquiler']),
      (6, 'Mantenimiento',        array['Edificio', 'Equipos de inspección', 'Informática']),
      (7, 'Impuestos y tasas',    array['Impuestos', 'Tasas municipales']),
      (8, 'Administración',       array['Honorarios', 'Bancos y comisiones', 'Seguros']),
      (9, 'Varios',               array['Otros'])
    ) as t(orden, nombre, subs)
    order by orden
  loop
    insert into public.categorias_gasto (nombre) values (v_rubro.nombre) returning id into v_padre;
    foreach v_sub in array v_rubro.subs loop
      insert into public.categorias_gasto (nombre, padre_id, habilitada_caja, sistema)
      values (
        v_sub,
        v_padre,
        v_sub in ('Papelería', 'Productos de limpieza', 'Comida', 'Café y bebidas', 'Otros'),
        case when v_sub = 'Compra de certificados' then 'compra_certificados' end
      );
    end loop;
  end loop;
end;
$$;

create table public.gastos (
  id             bigint generated always as identity primary key,
  categoria_id   bigint not null references public.categorias_gasto (id),
  monto          numeric(12,2) not null check (monto > 0),
  fuente         public.fuente_fondos not null,
  nota           text not null check (btrim(nota) <> ''),
  usuario_id     uuid not null references public.perfiles (id),
  turno_id       bigint references public.turnos (id),
  caja_id        bigint references public.cajas (id),
  anulado        boolean not null default false,
  anulado_motivo text,
  anulado_por    uuid references public.perfiles (id),
  anulado_en     timestamptz,
  creado_en      timestamptz not null default now(),
  check (not anulado or (anulado_motivo is not null and anulado_en is not null))
);

create index gastos_creado on public.gastos (creado_en desc);
create index gastos_turno on public.gastos (turno_id);

alter table public.movimientos_efectivo
  add constraint movimientos_efectivo_gasto_fk foreign key (gasto_id) references public.gastos (id);

-- Inserta el gasto y mueve el efectivo si corresponde. Sin validar permisos (uso interno).
create function public._insertar_gasto(
  p_categoria_id bigint,
  p_monto        numeric,
  p_fuente       public.fuente_fondos,
  p_nota         text
)
returns public.gastos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno public.turnos;
  v_gasto public.gastos;
begin
  if p_monto is null or p_monto <= 0 then
    raise exception 'El monto debe ser mayor a cero' using errcode = '22023';
  end if;
  if p_fuente is null then
    raise exception 'Indicá la fuente del gasto (efectivo o transferencia)' using errcode = '22023';
  end if;

  select * into v_turno
  from public.turnos
  where usuario_id = auth.uid() and cerrado_en is null;

  insert into public.gastos (categoria_id, monto, fuente, nota, usuario_id, turno_id, caja_id)
  values (p_categoria_id, p_monto, p_fuente, public._texto_obligatorio(p_nota, 'La nota es obligatoria'),
          auth.uid(), v_turno.id, v_turno.caja_id)
  returning * into v_gasto;

  if p_fuente = 'efectivo' then
    perform public._mover_efectivo('gasto', -p_monto, v_gasto.nota, v_turno.id, null, v_gasto.id);
  end if;

  return v_gasto;
end;
$$;

-- Registrar un gasto. El cajero necesita turno abierto y una categoría habilitada para caja.
create function public.registrar_gasto(
  p_categoria_id bigint,
  p_monto        numeric,
  p_fuente       public.fuente_fondos,
  p_nota         text
)
returns public.gastos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rol public.rol_usuario := public._exigir_usuario();
  v_cat public.categorias_gasto;
begin
  select * into v_cat from public.categorias_gasto where id = p_categoria_id;

  if v_cat.id is null or not v_cat.activa then
    raise exception 'La categoría de gasto no existe o está inactiva' using errcode = '22023';
  end if;
  if v_cat.padre_id is null then
    raise exception 'Elegí una subcategoría, no un rubro' using errcode = '22023';
  end if;
  if v_cat.sistema is not null then
    raise exception 'La categoría "%" se registra automáticamente; no se carga a mano', v_cat.nombre
      using errcode = '22023';
  end if;

  if v_rol = 'cajero' then
    if not v_cat.habilitada_caja then
      raise exception 'La categoría "%" no está habilitada para la caja', v_cat.nombre
        using errcode = '42501';
    end if;
    if not exists (select 1 from public.turnos where usuario_id = auth.uid() and cerrado_en is null) then
      raise exception 'Necesitás un turno abierto para registrar gastos' using errcode = 'P0001';
    end if;
  end if;

  return public._insertar_gasto(p_categoria_id, p_monto, p_fuente, p_nota);
end;
$$;

create function public.anular_gasto(p_gasto_id bigint, p_motivo text)
returns public.gastos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_gasto  public.gastos;
  v_motivo text;
begin
  perform public._exigir_admin();
  v_motivo := public._texto_obligatorio(p_motivo, 'El motivo es obligatorio');

  select * into v_gasto from public.gastos where id = p_gasto_id for update;
  if v_gasto.id is null then
    raise exception 'El gasto no existe' using errcode = '22023';
  end if;
  if v_gasto.anulado then
    raise exception 'El gasto ya estaba anulado' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.categorias_gasto where id = v_gasto.categoria_id and sistema is not null) then
    raise exception 'Este gasto lo generó el sistema (compra de certificados) y no se puede anular'
      using errcode = 'P0001';
  end if;

  update public.gastos
  set anulado = true, anulado_motivo = v_motivo, anulado_por = auth.uid(), anulado_en = now()
  where id = p_gasto_id
  returning * into v_gasto;

  if v_gasto.fuente = 'efectivo' then
    perform public._mover_efectivo('anulacion_gasto', v_gasto.monto,
      'Anulación de gasto #' || v_gasto.id || ': ' || v_motivo, null, null, v_gasto.id);
  end if;

  return v_gasto;
end;
$$;

-- ---------------------------------------------------------------------
-- 20261119000008_compras_certificados.sql
-- ---------------------------------------------------------------------
-- Compras y ajustes de stock de certificados.
-- Costo promedio ponderado: (stock * promedio + total_compra) / (stock + hojas_compradas).
-- Ejemplo: 4 cajas × 25 hojas a $50.000 la caja = 100 hojas a $2.000 c/u.

create table public.compras_certificado (
  id             bigint generated always as identity primary key,
  certificado_id bigint not null references public.certificados (id),
  unidades       integer not null check (unidades > 0),
  costo_unidad   numeric(12,2) not null check (costo_unidad > 0),
  hojas          integer not null check (hojas > 0),
  costo_total    numeric(12,2) not null check (costo_total > 0),
  costo_hoja     numeric(14,4) not null check (costo_hoja > 0),
  fuente         public.fuente_fondos not null,
  proveedor      text,
  gasto_id       bigint not null references public.gastos (id),
  usuario_id     uuid not null references public.perfiles (id),
  creado_en      timestamptz not null default now()
);

create index compras_certificado_cert on public.compras_certificado (certificado_id, creado_en desc);

alter table public.movimientos_certificado
  add constraint movimientos_certificado_compra_fk
  foreign key (compra_id) references public.compras_certificado (id);

create function public.registrar_compra_certificado(
  p_certificado_id bigint,
  p_unidades       integer,
  p_costo_unidad   numeric,
  p_fuente         public.fuente_fondos,
  p_proveedor      text default null
)
returns public.compras_certificado
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cert      public.certificados;
  v_hojas     integer;
  v_total     numeric(12,2);
  v_costo_h   numeric(14,4);
  v_promedio  numeric(14,4);
  v_gasto     public.gastos;
  v_compra    public.compras_certificado;
  v_cat_id    bigint;
  v_proveedor text := nullif(btrim(p_proveedor), '');
begin
  perform public._exigir_admin();

  if p_unidades is null or p_unidades <= 0 then
    raise exception 'La cantidad debe ser mayor a cero' using errcode = '22023';
  end if;
  if p_costo_unidad is null or p_costo_unidad <= 0 then
    raise exception 'El costo por unidad debe ser mayor a cero' using errcode = '22023';
  end if;

  select * into v_cert from public.certificados where id = p_certificado_id for update;
  if v_cert.id is null then
    raise exception 'El certificado no existe' using errcode = '22023';
  end if;

  v_hojas    := p_unidades * v_cert.hojas_por_unidad;
  v_total    := p_unidades * p_costo_unidad;
  v_costo_h  := v_total / v_hojas;
  v_promedio := (v_cert.stock_hojas * v_cert.costo_promedio + v_total) / (v_cert.stock_hojas + v_hojas);

  select id into v_cat_id from public.categorias_gasto where sistema = 'compra_certificados';

  v_gasto := public._insertar_gasto(
    v_cat_id, v_total, p_fuente,
    format('Compra de %s %s de %s (%s hojas)%s',
      p_unidades,
      v_cert.unidad_compra::text || case
        when p_unidades = 1 then ''
        when v_cert.unidad_compra = 'unidad' then 'es'
        else 's' end,
      v_cert.nombre, v_hojas,
      coalesce(' — ' || v_proveedor, ''))
  );

  insert into public.compras_certificado
    (certificado_id, unidades, costo_unidad, hojas, costo_total, costo_hoja,
     fuente, proveedor, gasto_id, usuario_id)
  values
    (v_cert.id, p_unidades, p_costo_unidad, v_hojas, v_total, v_costo_h,
     p_fuente, v_proveedor, v_gasto.id, auth.uid())
  returning * into v_compra;

  update public.certificados
  set stock_hojas = stock_hojas + v_hojas, costo_promedio = v_promedio
  where id = v_cert.id;

  insert into public.movimientos_certificado
    (certificado_id, tipo, hojas, costo_unitario, costo_total,
     stock_resultante, costo_promedio_resultante, compra_id, nota, usuario_id)
  values
    (v_cert.id, 'compra', v_hojas, v_costo_h, v_total,
     v_cert.stock_hojas + v_hojas, v_promedio, v_compra.id, v_proveedor, auth.uid());

  return v_compra;
end;
$$;

-- Ajuste manual (rotura, conteo físico, etc.). p_hojas con signo.
-- Se valora al costo promedio vigente y no lo modifica. No genera gasto.
create function public.ajustar_stock_certificado(
  p_certificado_id bigint,
  p_hojas          integer,
  p_nota           text
)
returns public.movimientos_certificado
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cert public.certificados;
  v_mov  public.movimientos_certificado;
  v_nota text;
begin
  perform public._exigir_admin();
  v_nota := public._texto_obligatorio(p_nota, 'La nota es obligatoria');

  if p_hojas is null or p_hojas = 0 then
    raise exception 'El ajuste debe ser distinto de cero' using errcode = '22023';
  end if;

  select * into v_cert from public.certificados where id = p_certificado_id for update;
  if v_cert.id is null then
    raise exception 'El certificado no existe' using errcode = '22023';
  end if;
  if v_cert.stock_hojas + p_hojas < 0 then
    raise exception 'El ajuste deja el stock en negativo (stock actual: % hojas)', v_cert.stock_hojas
      using errcode = 'P0001';
  end if;

  update public.certificados set stock_hojas = stock_hojas + p_hojas where id = v_cert.id;

  insert into public.movimientos_certificado
    (certificado_id, tipo, hojas, costo_unitario, costo_total,
     stock_resultante, costo_promedio_resultante, nota, usuario_id)
  values
    (v_cert.id, 'ajuste', p_hojas, v_cert.costo_promedio, round(p_hojas * v_cert.costo_promedio, 2),
     v_cert.stock_hojas + p_hojas, v_cert.costo_promedio, v_nota, auth.uid())
  returning * into v_mov;

  return v_mov;
end;
$$;

-- ---------------------------------------------------------------------
-- 20261119000009_alertas.sql
-- ---------------------------------------------------------------------
-- Alertas para el administrador (venta sin certificado, stock bajo).
-- Se publican en Realtime para el contador del header.

create table public.alertas (
  id             bigint generated always as identity primary key,
  tipo           public.tipo_alerta not null,
  mensaje        text not null,
  certificado_id bigint references public.certificados (id),
  venta_id       bigint,
  leida          boolean not null default false,
  leida_en       timestamptz,
  leida_por      uuid references public.perfiles (id),
  creado_en      timestamptz not null default now()
);

create index alertas_no_leidas on public.alertas (creado_en desc) where not leida;

-- Marca como leídas las alertas indicadas, o todas si p_ids es null. Devuelve cuántas cambió.
create function public.marcar_alertas_leidas(p_ids bigint[] default null)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cant integer;
begin
  perform public._exigir_admin();

  update public.alertas
  set leida = true, leida_en = now(), leida_por = auth.uid()
  where not leida
    and (p_ids is null or id = any (p_ids));

  get diagnostics v_cant = row_count;
  return v_cant;
end;
$$;

-- ---------------------------------------------------------------------
-- 20261119000010_ventas.sql
-- ---------------------------------------------------------------------
-- Ventas. Cada venta de un servicio que requiere certificado consume 1 hoja
-- del certificado más específico, valuada al costo promedio vigente.
-- Si no hay stock (o no hay certificado configurado) la venta se registra igual,
-- con sin_stock = true, y se genera una alerta para el administrador.

create table public.ventas (
  id                bigint generated always as identity primary key, -- = número de venta
  turno_id          bigint not null references public.turnos (id),
  caja_id           bigint not null references public.cajas (id),
  usuario_id        uuid not null references public.perfiles (id),
  servicio_id       bigint not null references public.servicios (id),
  servicio_nombre   text not null,
  categoria_id      bigint not null references public.categorias_servicio (id),
  precio            numeric(12,2) not null check (precio >= 0),
  medio_pago        public.medio_pago not null,
  patente           text,
  certificado_id    bigint references public.certificados (id),
  costo_certificado numeric(14,4) not null default 0 check (costo_certificado >= 0),
  sin_stock         boolean not null default false,
  anulada           boolean not null default false,
  anulada_motivo    text,
  anulada_por       uuid references public.perfiles (id),
  anulada_en        timestamptz,
  creado_en         timestamptz not null default now(),
  check (not anulada or (anulada_motivo is not null and anulada_en is not null))
);

create index ventas_creado on public.ventas (creado_en desc);
create index ventas_turno on public.ventas (turno_id);
create index ventas_sin_stock on public.ventas (creado_en desc) where sin_stock;

alter table public.movimientos_certificado
  add constraint movimientos_certificado_venta_fk foreign key (venta_id) references public.ventas (id);
alter table public.movimientos_efectivo
  add constraint movimientos_efectivo_venta_fk foreign key (venta_id) references public.ventas (id);
alter table public.alertas
  add constraint alertas_venta_fk foreign key (venta_id) references public.ventas (id);

create function public.registrar_venta(
  p_servicio_id bigint,
  p_medio_pago  public.medio_pago,
  p_patente     text default null
)
returns public.ventas
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno    public.turnos;
  v_servicio public.servicios;
  v_cert     public.certificados;
  v_cert_id  bigint;
  v_venta    public.ventas;
  v_patente  text := nullif(upper(regexp_replace(coalesce(p_patente, ''), '\s', '', 'g')), '');
begin
  perform public._exigir_usuario();

  if p_medio_pago is null then
    raise exception 'Elegí un medio de pago' using errcode = '22023';
  end if;

  select * into v_turno from public.turnos where usuario_id = auth.uid() and cerrado_en is null;
  if v_turno.id is null then
    raise exception 'Necesitás un turno abierto para vender' using errcode = 'P0001';
  end if;

  select * into v_servicio from public.servicios where id = p_servicio_id;
  if v_servicio.id is null or not v_servicio.activo then
    raise exception 'El servicio no existe o está desactivado' using errcode = '22023';
  end if;

  insert into public.ventas
    (turno_id, caja_id, usuario_id, servicio_id, servicio_nombre, categoria_id,
     precio, medio_pago, patente)
  values
    (v_turno.id, v_turno.caja_id, auth.uid(), v_servicio.id, v_servicio.nombre, v_servicio.categoria_id,
     v_servicio.precio, p_medio_pago, v_patente)
  returning * into v_venta;

  if v_servicio.requiere_certificado then
    v_cert_id := public.certificado_para_servicio(v_servicio.id);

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

  if p_medio_pago = 'efectivo' and v_venta.precio > 0 then
    perform public._mover_efectivo('venta', v_venta.precio, 'Venta #' || v_venta.id,
                                   v_turno.id, v_venta.id, null);
  end if;

  return v_venta;
end;
$$;

-- Anulación (solo admin). La hoja de certificado NO vuelve al stock (ya se entregó).
-- Si la venta fue en efectivo, el monto sale de la caja de cambio; si no alcanza, se rechaza.
create function public.anular_venta(p_venta_id bigint, p_motivo text)
returns public.ventas
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_venta  public.ventas;
  v_motivo text;
begin
  perform public._exigir_admin();
  v_motivo := public._texto_obligatorio(p_motivo, 'El motivo es obligatorio');

  select * into v_venta from public.ventas where id = p_venta_id for update;
  if v_venta.id is null then
    raise exception 'La venta no existe' using errcode = '22023';
  end if;
  if v_venta.anulada then
    raise exception 'La venta ya estaba anulada' using errcode = 'P0001';
  end if;

  update public.ventas
  set anulada = true, anulada_motivo = v_motivo, anulada_por = auth.uid(), anulada_en = now()
  where id = p_venta_id
  returning * into v_venta;

  if v_venta.medio_pago = 'efectivo' and v_venta.precio > 0 then
    perform public._mover_efectivo('anulacion_venta', -v_venta.precio,
      'Anulación de venta #' || v_venta.id || ': ' || v_motivo, null, v_venta.id, null);
  end if;

  return v_venta;
end;
$$;

-- ---------------------------------------------------------------------
-- 20261119000011_turnos.sql
-- ---------------------------------------------------------------------
-- Apertura y cierre de turnos.

create function public.abrir_turno(p_caja_id bigint)
returns public.turnos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_caja  public.cajas;
  v_turno public.turnos;
begin
  perform public._exigir_usuario();

  select * into v_caja from public.cajas where id = p_caja_id;
  if v_caja.id is null or not v_caja.activa then
    raise exception 'La caja no existe o está desactivada' using errcode = '22023';
  end if;
  if exists (select 1 from public.turnos where usuario_id = auth.uid() and cerrado_en is null) then
    raise exception 'Ya tenés un turno abierto; cerralo antes de abrir otro' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.turnos where caja_id = p_caja_id and cerrado_en is null) then
    raise exception 'La caja "%" ya tiene un turno abierto', v_caja.nombre using errcode = 'P0001';
  end if;

  begin
    insert into public.turnos (caja_id, usuario_id)
    values (p_caja_id, auth.uid())
    returning * into v_turno;
  exception when unique_violation then
    raise exception 'La caja "%" acaba de ser ocupada por otro usuario', v_caja.nombre
      using errcode = 'P0001';
  end;

  return v_turno;
end;
$$;

-- Cierra el turno propio, o cualquiera si lo pide un admin indicando p_turno_id.
create function public.cerrar_turno(p_observaciones text default null, p_turno_id bigint default null)
returns public.turnos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rol   public.rol_usuario := public._exigir_usuario();
  v_turno public.turnos;
begin
  if p_turno_id is null then
    select * into v_turno from public.turnos
    where usuario_id = auth.uid() and cerrado_en is null
    for update;
    if v_turno.id is null then
      raise exception 'No tenés un turno abierto' using errcode = 'P0001';
    end if;
  else
    select * into v_turno from public.turnos where id = p_turno_id for update;
    if v_turno.id is null then
      raise exception 'El turno no existe' using errcode = '22023';
    end if;
    if v_turno.usuario_id <> auth.uid() and v_rol <> 'admin' then
      raise exception 'Solo un administrador puede cerrar el turno de otro usuario' using errcode = '42501';
    end if;
    if v_turno.cerrado_en is not null then
      raise exception 'El turno ya estaba cerrado' using errcode = 'P0001';
    end if;
  end if;

  update public.turnos t
  set cerrado_en          = now(),
      observaciones       = nullif(btrim(p_observaciones), ''),
      cantidad_ventas     = r.cantidad,
      total_efectivo      = r.efectivo,
      total_transferencia = r.transferencia,
      total_tarjeta       = r.tarjeta,
      total_gastos        = r.gastos
  from (
    select
      count(*) filter (where not v.anulada)                                         as cantidad,
      coalesce(sum(v.precio) filter (where not v.anulada and v.medio_pago = 'efectivo'), 0)      as efectivo,
      coalesce(sum(v.precio) filter (where not v.anulada and v.medio_pago = 'transferencia'), 0) as transferencia,
      coalesce(sum(v.precio) filter (where not v.anulada and v.medio_pago = 'tarjeta'), 0)       as tarjeta,
      (select coalesce(sum(g.monto), 0) from public.gastos g
        where g.turno_id = v_turno.id and not g.anulado)                            as gastos
    from public.ventas v
    where v.turno_id = v_turno.id
  ) r
  where t.id = v_turno.id
  returning t.* into v_turno;

  return v_turno;
end;
$$;

-- ---------------------------------------------------------------------
-- 20261119000012_vistas.sql
-- ---------------------------------------------------------------------
-- Vistas para pantallas y reportes. Todas con security_invoker: respetan la RLS
-- del usuario que consulta (el cajero ve lo suyo, el admin ve todo).

-- Ventas y gastos juntos. Los gastos con monto NEGATIVO (fila roja en la UI).
-- Las filas anuladas se incluyen (anulada = true) para mostrarlas tachadas;
-- los totales deben excluirlas.
create view public.v_movimientos_caja
with (security_invoker = true) as
select
  'venta'::text                  as tipo,
  v.id                           as id,
  v.creado_en                    as fecha,
  public.fecha_local(v.creado_en) as fecha_local,
  v.turno_id,
  v.caja_id,
  c.nombre                       as caja_nombre,
  v.usuario_id,
  p.nombre                       as usuario_nombre,
  v.servicio_nombre              as concepto,
  cs.nombre                      as detalle,
  v.medio_pago::text             as medio,
  v.precio                       as monto,
  v.patente,
  v.sin_stock,
  v.anulada,
  v.anulada_motivo               as motivo_anulacion,
  null::text                     as nota,
  v.servicio_id,
  null::bigint                   as categoria_gasto_id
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
  p.nombre,
  sub.nombre,
  rubro.nombre,
  g.fuente::text,
  -g.monto,
  null,
  false,
  g.anulado,
  g.anulado_motivo,
  g.nota,
  null,
  g.categoria_id
from public.gastos g
left join public.cajas c on c.id = g.caja_id
left join public.perfiles p on p.id = g.usuario_id
join public.categorias_gasto sub on sub.id = g.categoria_id
left join public.categorias_gasto rubro on rubro.id = sub.padre_id;

-- Turnos con totales calculados en vivo (excluyen anulados).
create view public.v_turnos
with (security_invoker = true) as
select
  t.*,
  c.nombre  as caja_nombre,
  p.nombre  as usuario_nombre,
  t.cerrado_en is null as abierto,
  coalesce(v.cantidad, 0)                     as ventas_cantidad,
  coalesce(v.efectivo, 0)::numeric(14,2)      as ventas_efectivo,
  coalesce(v.transferencia, 0)::numeric(14,2) as ventas_transferencia,
  coalesce(v.tarjeta, 0)::numeric(14,2)       as ventas_tarjeta,
  coalesce(v.total, 0)::numeric(14,2)         as ventas_total,
  coalesce(g.total, 0)::numeric(14,2)         as gastos_total,
  (coalesce(v.total, 0) - coalesce(g.total, 0))::numeric(14,2) as neto
from public.turnos t
join public.cajas c on c.id = t.caja_id
left join public.perfiles p on p.id = t.usuario_id
left join lateral (
  select
    count(*)                                                          as cantidad,
    sum(precio)                                                       as total,
    sum(precio) filter (where medio_pago = 'efectivo')                as efectivo,
    sum(precio) filter (where medio_pago = 'transferencia')           as transferencia,
    sum(precio) filter (where medio_pago = 'tarjeta')                 as tarjeta
  from public.ventas where turno_id = t.id and not anulada
) v on true
left join lateral (
  select sum(monto) as total from public.gastos where turno_id = t.id and not anulado
) g on true;

-- Resumen por día (hora argentina), sin anulados.
create view public.v_resumen_diario
with (security_invoker = true) as
with mov as (
  select public.fecha_local(creado_en) as fecha, precio as venta, medio_pago,
         costo_certificado as costo, sin_stock, 0::numeric as gasto
  from public.ventas where not anulada
  union all
  select public.fecha_local(creado_en), 0, null, 0, false, monto
  from public.gastos where not anulado
)
select
  fecha,
  count(*) filter (where medio_pago is not null)                         as cantidad_ventas,
  coalesce(sum(venta), 0)::numeric(14,2)                                 as total_ventas,
  coalesce(sum(venta) filter (where medio_pago = 'efectivo'), 0)::numeric(14,2)      as total_efectivo,
  coalesce(sum(venta) filter (where medio_pago = 'transferencia'), 0)::numeric(14,2) as total_transferencia,
  coalesce(sum(venta) filter (where medio_pago = 'tarjeta'), 0)::numeric(14,2)       as total_tarjeta,
  coalesce(sum(gasto), 0)::numeric(14,2)                                 as total_gastos,
  (coalesce(sum(venta), 0) - coalesce(sum(gasto), 0))::numeric(14,2)    as flujo_neto,
  round(coalesce(sum(costo), 0), 2)::numeric(14,2)                       as costo_certificados,
  round(coalesce(sum(venta), 0) - coalesce(sum(costo), 0), 2)::numeric(14,2) as margen_bruto,
  count(*) filter (where sin_stock)                                      as ventas_sin_stock
from mov
group by fecha;

-- Stock de certificados con valuación y semáforo.
create view public.v_stock_certificados
with (security_invoker = true) as
select
  c.id,
  c.nombre,
  c.unidad_compra,
  c.hojas_por_unidad,
  c.alcance,
  c.categoria_id,
  c.servicio_id,
  case c.alcance
    when 'global'    then 'Todos los servicios'
    when 'categoria' then cs.nombre
    else s.nombre
  end                                               as aplica_a,
  c.stock_minimo,
  c.stock_hojas,
  round(c.costo_promedio, 2)::numeric(14,2)         as costo_promedio,
  round(c.stock_hojas * c.costo_promedio, 2)::numeric(14,2) as valor_stock,
  case
    when c.stock_hojas = 0              then 'sin_stock'
    when c.stock_hojas <= c.stock_minimo then 'bajo'
    else 'ok'
  end                                               as semaforo,
  c.activo
from public.certificados c
left join public.categorias_servicio cs on cs.id = c.categoria_id
left join public.servicios s on s.id = c.servicio_id;

-- Gastos agregados por día, rubro, subcategoría y fuente (sin anulados).
create view public.v_gastos_por_categoria
with (security_invoker = true) as
select
  public.fecha_local(g.creado_en) as fecha,
  rubro.id     as rubro_id,
  rubro.nombre as rubro,
  sub.id       as categoria_id,
  sub.nombre   as categoria,
  g.fuente,
  count(*)     as cantidad,
  sum(g.monto)::numeric(14,2) as total
from public.gastos g
join public.categorias_gasto sub on sub.id = g.categoria_id
join public.categorias_gasto rubro on rubro.id = sub.padre_id
where not g.anulado
group by 1, 2, 3, 4, 5, 6;

-- ---------------------------------------------------------------------
-- 20261119000013_rls.sql
-- ---------------------------------------------------------------------
-- Seguridad: RLS, permisos y Realtime.
-- Principio: el cliente LEE con RLS; toda escritura con reglas de negocio
-- (ventas, turnos, gastos, stock, efectivo, alertas) pasa por RPC security definer.
-- El CRUD simple de catálogo lo hace el admin directo sobre la tabla, con columnas acotadas.

-- 1) Partir de cero: nada para anon/authenticated, ni ahora ni en objetos futuros.
revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
revoke execute on all functions in schema public from public, anon, authenticated;

alter default privileges in schema public revoke all on tables from anon, authenticated;
alter default privileges in schema public revoke all on sequences from anon, authenticated;
alter default privileges in schema public revoke execute on functions from public, anon, authenticated;

-- 2) RLS en todas las tablas.
alter table public.perfiles                enable row level security;
alter table public.cajas                   enable row level security;
alter table public.turnos                  enable row level security;
alter table public.categorias_servicio     enable row level security;
alter table public.servicios               enable row level security;
alter table public.certificados            enable row level security;
alter table public.movimientos_certificado enable row level security;
alter table public.compras_certificado     enable row level security;
alter table public.caja_efectivo           enable row level security;
alter table public.movimientos_efectivo    enable row level security;
alter table public.categorias_gasto        enable row level security;
alter table public.gastos                  enable row level security;
alter table public.alertas                 enable row level security;
alter table public.ventas                  enable row level security;

-- 3) Funciones expuestas a usuarios autenticados.
grant execute on function
  public.rol_actual(),
  public.es_admin(),
  public.fecha_local(timestamptz),
  public.certificado_para_servicio(bigint),
  public.abrir_turno(bigint),
  public.cerrar_turno(text, bigint),
  public.registrar_venta(bigint, public.medio_pago, text),
  public.anular_venta(bigint, text),
  public.registrar_gasto(bigint, numeric, public.fuente_fondos, text),
  public.anular_gasto(bigint, text),
  public.registrar_compra_certificado(bigint, integer, numeric, public.fuente_fondos, text),
  public.ajustar_stock_certificado(bigint, integer, text),
  public.movimiento_efectivo(public.tipo_mov_efectivo, numeric, text),
  public.marcar_alertas_leidas(bigint[])
to authenticated;

-- 4) Lectura.
grant select on
  public.perfiles, public.cajas, public.turnos, public.categorias_servicio, public.servicios,
  public.certificados, public.movimientos_certificado, public.compras_certificado,
  public.caja_efectivo, public.movimientos_efectivo, public.categorias_gasto, public.gastos,
  public.alertas, public.ventas,
  public.v_movimientos_caja, public.v_turnos, public.v_resumen_diario,
  public.v_stock_certificados, public.v_gastos_por_categoria
to authenticated;

-- Catálogos: cualquier usuario activo.
create policy "usuarios activos leen cajas" on public.cajas
  for select to authenticated using ((select public.rol_actual()) is not null);
create policy "usuarios activos leen categorias de servicio" on public.categorias_servicio
  for select to authenticated using ((select public.rol_actual()) is not null);
create policy "usuarios activos leen servicios" on public.servicios
  for select to authenticated using ((select public.rol_actual()) is not null);
create policy "usuarios activos leen certificados" on public.certificados
  for select to authenticated using ((select public.rol_actual()) is not null);
create policy "usuarios activos leen categorias de gasto" on public.categorias_gasto
  for select to authenticated using ((select public.rol_actual()) is not null);
create policy "usuarios activos leen saldo de efectivo" on public.caja_efectivo
  for select to authenticated using ((select public.rol_actual()) is not null);

-- Datos propios (o todo, si es admin).
create policy "propio perfil o admin" on public.perfiles
  for select to authenticated using (id = (select auth.uid()) or (select public.es_admin()));
create policy "turnos propios o admin" on public.turnos
  for select to authenticated
  using ((usuario_id = (select auth.uid()) and (select public.rol_actual()) is not null)
         or (select public.es_admin()));
create policy "ventas propias o admin" on public.ventas
  for select to authenticated
  using ((usuario_id = (select auth.uid()) and (select public.rol_actual()) is not null)
         or (select public.es_admin()));
create policy "gastos propios o admin" on public.gastos
  for select to authenticated
  using ((usuario_id = (select auth.uid()) and (select public.rol_actual()) is not null)
         or (select public.es_admin()));

-- Solo admin.
create policy "admin lee kardex" on public.movimientos_certificado
  for select to authenticated using ((select public.es_admin()));
create policy "admin lee compras" on public.compras_certificado
  for select to authenticated using ((select public.es_admin()));
create policy "admin lee libro de efectivo" on public.movimientos_efectivo
  for select to authenticated using ((select public.es_admin()));
create policy "admin lee alertas" on public.alertas
  for select to authenticated using ((select public.es_admin()));

-- 5) Escritura directa del admin (CRUD de catálogo), con columnas acotadas.
grant insert (nombre, activa), update (nombre, activa), delete on public.cajas to authenticated;
grant insert (nombre, activa), update (nombre, activa), delete on public.categorias_servicio to authenticated;
grant insert (nombre, categoria_id, precio, requiere_certificado, activo),
      update (nombre, categoria_id, precio, requiere_certificado, activo),
      delete on public.servicios to authenticated;
-- stock_hojas y costo_promedio quedan fuera: solo los mueven las RPC.
grant insert (nombre, unidad_compra, hojas_por_unidad, alcance, categoria_id, servicio_id, stock_minimo, activo),
      update (nombre, unidad_compra, hojas_por_unidad, alcance, categoria_id, servicio_id, stock_minimo, activo),
      delete on public.certificados to authenticated;
grant insert (nombre, padre_id, habilitada_caja, activa),
      update (nombre, padre_id, habilitada_caja, activa),
      delete on public.categorias_gasto to authenticated;

create policy "admin crea cajas" on public.cajas for insert to authenticated with check ((select public.es_admin()));
create policy "admin edita cajas" on public.cajas for update to authenticated using ((select public.es_admin())) with check ((select public.es_admin()));
create policy "admin borra cajas" on public.cajas for delete to authenticated using ((select public.es_admin()));

create policy "admin crea categorias de servicio" on public.categorias_servicio for insert to authenticated with check ((select public.es_admin()));
create policy "admin edita categorias de servicio" on public.categorias_servicio for update to authenticated using ((select public.es_admin())) with check ((select public.es_admin()));
create policy "admin borra categorias de servicio" on public.categorias_servicio for delete to authenticated using ((select public.es_admin()));

create policy "admin crea servicios" on public.servicios for insert to authenticated with check ((select public.es_admin()));
create policy "admin edita servicios" on public.servicios for update to authenticated using ((select public.es_admin())) with check ((select public.es_admin()));
create policy "admin borra servicios" on public.servicios for delete to authenticated using ((select public.es_admin()));

create policy "admin crea certificados" on public.certificados for insert to authenticated with check ((select public.es_admin()));
create policy "admin edita certificados" on public.certificados for update to authenticated using ((select public.es_admin())) with check ((select public.es_admin()));
create policy "admin borra certificados" on public.certificados for delete to authenticated using ((select public.es_admin()));

create policy "admin crea categorias de gasto" on public.categorias_gasto for insert to authenticated with check ((select public.es_admin()));
create policy "admin edita categorias de gasto" on public.categorias_gasto for update to authenticated using ((select public.es_admin())) with check ((select public.es_admin()));
create policy "admin borra categorias de gasto" on public.categorias_gasto for delete to authenticated using ((select public.es_admin()));

-- 6) Realtime para el contador de alertas (respeta la RLS de select).
alter publication supabase_realtime add table public.alertas;

-- ---------------------------------------------------------------------
-- 20261120000014_endurecimiento_seguridad.sql
-- ---------------------------------------------------------------------
-- Endurecimiento de seguridad (auditoría 2026-11-20).
-- 1. Montos: rechazar NaN, ceros/negativos, más de 2 decimales y valores fuera de rango
--    en todas las RPC con dinero, y CHECK <> 'NaN' en todas las columnas de dinero.
--    (Postgres acepta 'NaN' en numeric y lo considera mayor que cualquier número.)
-- 2. Último admin: serializar el chequeo con un advisory lock (carrera entre transacciones).
-- 3. Ventas/gastos: bloquear el turno (for share) para no registrar en un turno que se está cerrando.
-- 4. certificado_para_servicio exige usuario activo.
-- 5. Largo máximo de textos libres.

-- Valida un monto positivo en pesos. Uso interno.
create function public._validar_monto(p_monto numeric, p_campo text)
returns void
language plpgsql
immutable
set search_path = ''
as $$
begin
  if p_monto is null or p_monto = 'NaN'::numeric then
    raise exception '% no es válido', p_campo using errcode = '22023';
  end if;
  if p_monto <= 0 then
    raise exception '% debe ser mayor a cero', p_campo using errcode = '22023';
  end if;
  if p_monto <> round(p_monto, 2) then
    raise exception '% no puede tener más de 2 decimales', p_campo using errcode = '22023';
  end if;
  if p_monto > 9999999999.99 then
    raise exception '% es demasiado grande', p_campo using errcode = '22023';
  end if;
end;
$$;

create or replace function public._mover_efectivo(
  p_tipo     public.tipo_mov_efectivo,
  p_monto    numeric,
  p_nota     text default null,
  p_turno_id bigint default null,
  p_venta_id bigint default null,
  p_gasto_id bigint default null
)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_saldo numeric(12,2);
  v_id    bigint;
begin
  perform public._validar_monto(abs(p_monto), 'El monto');

  select saldo into v_saldo from public.caja_efectivo where id = 1 for update;

  if v_saldo + p_monto < 0 then
    raise exception 'No hay suficiente efectivo en la caja de cambio (disponible: $%, necesario: $%)',
      to_char(v_saldo, 'FM999G999G990D00'), to_char(-p_monto, 'FM999G999G990D00')
      using errcode = 'P0001';
  end if;

  v_saldo := v_saldo + p_monto;
  update public.caja_efectivo set saldo = v_saldo, actualizado_en = now() where id = 1;

  insert into public.movimientos_efectivo
    (tipo, monto, saldo_resultante, nota, usuario_id, turno_id, venta_id, gasto_id)
  values
    (p_tipo, p_monto, v_saldo, p_nota, auth.uid(), p_turno_id, p_venta_id, p_gasto_id)
  returning id into v_id;

  return v_id;
end;
$$;

create or replace function public.movimiento_efectivo(
  p_tipo  public.tipo_mov_efectivo,
  p_monto numeric,
  p_nota  text
)
returns public.movimientos_efectivo
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id  bigint;
  v_mov public.movimientos_efectivo;
begin
  perform public._exigir_admin();

  if p_tipo not in ('fondo_inicial', 'ingreso', 'retiro') then
    raise exception 'Tipo de movimiento no permitido: %', p_tipo using errcode = '22023';
  end if;
  perform public._validar_monto(p_monto, 'El monto');

  v_id := public._mover_efectivo(
    p_tipo,
    case when p_tipo = 'retiro' then -p_monto else p_monto end,
    public._texto_obligatorio(p_nota, 'La nota es obligatoria')
  );

  select * into v_mov from public.movimientos_efectivo where id = v_id;
  return v_mov;
end;
$$;

create or replace function public._insertar_gasto(
  p_categoria_id bigint,
  p_monto        numeric,
  p_fuente       public.fuente_fondos,
  p_nota         text
)
returns public.gastos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno public.turnos;
  v_gasto public.gastos;
begin
  perform public._validar_monto(p_monto, 'El monto');
  if p_fuente is null then
    raise exception 'Indicá la fuente del gasto (efectivo o transferencia)' using errcode = '22023';
  end if;

  select * into v_turno
  from public.turnos
  where usuario_id = auth.uid() and cerrado_en is null
  for share;  -- serializa con cerrar_turno

  insert into public.gastos (categoria_id, monto, fuente, nota, usuario_id, turno_id, caja_id)
  values (p_categoria_id, p_monto, p_fuente, public._texto_obligatorio(p_nota, 'La nota es obligatoria'),
          auth.uid(), v_turno.id, v_turno.caja_id)
  returning * into v_gasto;

  if p_fuente = 'efectivo' then
    perform public._mover_efectivo('gasto', -p_monto, v_gasto.nota, v_turno.id, null, v_gasto.id);
  end if;

  return v_gasto;
end;
$$;

create or replace function public.registrar_compra_certificado(
  p_certificado_id bigint,
  p_unidades       integer,
  p_costo_unidad   numeric,
  p_fuente         public.fuente_fondos,
  p_proveedor      text default null
)
returns public.compras_certificado
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cert      public.certificados;
  v_hojas     integer;
  v_total     numeric(12,2);
  v_costo_h   numeric(14,4);
  v_promedio  numeric(14,4);
  v_gasto     public.gastos;
  v_compra    public.compras_certificado;
  v_cat_id    bigint;
  v_proveedor text := nullif(btrim(p_proveedor), '');
begin
  perform public._exigir_admin();

  if p_unidades is null or p_unidades <= 0 or p_unidades > 100000 then
    raise exception 'La cantidad debe ser entre 1 y 100.000' using errcode = '22023';
  end if;
  perform public._validar_monto(p_costo_unidad, 'El costo por unidad');

  select * into v_cert from public.certificados where id = p_certificado_id for update;
  if v_cert.id is null then
    raise exception 'El certificado no existe' using errcode = '22023';
  end if;

  v_hojas    := p_unidades * v_cert.hojas_por_unidad;
  v_total    := p_unidades * p_costo_unidad;
  v_costo_h  := v_total / v_hojas;
  v_promedio := (v_cert.stock_hojas * v_cert.costo_promedio + v_total) / (v_cert.stock_hojas + v_hojas);

  select id into v_cat_id from public.categorias_gasto where sistema = 'compra_certificados';

  v_gasto := public._insertar_gasto(
    v_cat_id, v_total, p_fuente,
    format('Compra de %s %s de %s (%s hojas)%s',
      p_unidades,
      v_cert.unidad_compra::text || case
        when p_unidades = 1 then ''
        when v_cert.unidad_compra = 'unidad' then 'es'
        else 's' end,
      v_cert.nombre, v_hojas,
      coalesce(' — ' || v_proveedor, ''))
  );

  insert into public.compras_certificado
    (certificado_id, unidades, costo_unidad, hojas, costo_total, costo_hoja,
     fuente, proveedor, gasto_id, usuario_id)
  values
    (v_cert.id, p_unidades, p_costo_unidad, v_hojas, v_total, v_costo_h,
     p_fuente, v_proveedor, v_gasto.id, auth.uid())
  returning * into v_compra;

  update public.certificados
  set stock_hojas = stock_hojas + v_hojas, costo_promedio = v_promedio
  where id = v_cert.id;

  insert into public.movimientos_certificado
    (certificado_id, tipo, hojas, costo_unitario, costo_total,
     stock_resultante, costo_promedio_resultante, compra_id, nota, usuario_id)
  values
    (v_cert.id, 'compra', v_hojas, v_costo_h, v_total,
     v_cert.stock_hojas + v_hojas, v_promedio, v_compra.id, v_proveedor, auth.uid());

  return v_compra;
end;
$$;

create or replace function public.registrar_venta(
  p_servicio_id bigint,
  p_medio_pago  public.medio_pago,
  p_patente     text default null
)
returns public.ventas
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno    public.turnos;
  v_servicio public.servicios;
  v_cert     public.certificados;
  v_cert_id  bigint;
  v_venta    public.ventas;
  v_patente  text := nullif(upper(regexp_replace(coalesce(p_patente, ''), '\s', '', 'g')), '');
begin
  perform public._exigir_usuario();

  if p_medio_pago is null then
    raise exception 'Elegí un medio de pago' using errcode = '22023';
  end if;

  select * into v_turno from public.turnos
  where usuario_id = auth.uid() and cerrado_en is null
  for share;  -- serializa con cerrar_turno
  if v_turno.id is null then
    raise exception 'Necesitás un turno abierto para vender' using errcode = 'P0001';
  end if;

  select * into v_servicio from public.servicios where id = p_servicio_id;
  if v_servicio.id is null or not v_servicio.activo then
    raise exception 'El servicio no existe o está desactivado' using errcode = '22023';
  end if;

  insert into public.ventas
    (turno_id, caja_id, usuario_id, servicio_id, servicio_nombre, categoria_id,
     precio, medio_pago, patente)
  values
    (v_turno.id, v_turno.caja_id, auth.uid(), v_servicio.id, v_servicio.nombre, v_servicio.categoria_id,
     v_servicio.precio, p_medio_pago, v_patente)
  returning * into v_venta;

  if v_servicio.requiere_certificado then
    v_cert_id := public.certificado_para_servicio(v_servicio.id);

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

  if p_medio_pago = 'efectivo' and v_venta.precio > 0 then
    perform public._mover_efectivo('venta', v_venta.precio, 'Venta #' || v_venta.id,
                                   v_turno.id, v_venta.id, null);
  end if;

  return v_venta;
end;
$$;

create or replace function public.tg_proteger_ultimo_admin()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  -- Serializa los cambios sobre admins: sin esto, dos transacciones concurrentes
  -- podrían desactivar a los dos últimos admins a la vez.
  if old.rol = 'admin' and old.activo then
    perform pg_advisory_xact_lock(hashtext('public.perfiles:admins'));
  end if;

  if old.rol = 'admin' and old.activo
     and (tg_op = 'DELETE' or new.rol <> 'admin' or not new.activo)
     and not exists (
       select 1 from public.perfiles p
       where p.rol = 'admin' and p.activo and p.id <> old.id
     )
  then
    raise exception 'Debe quedar al menos un administrador activo' using errcode = 'P0001';
  end if;
  return coalesce(new, old);
end;
$$;

create or replace function public.certificado_para_servicio(p_servicio_id bigint)
returns bigint
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_id bigint;
begin
  perform public._exigir_usuario();

  select c.id into v_id
  from public.servicios s
  join public.certificados c
    on c.activo
   and (   (c.alcance = 'servicio'  and c.servicio_id  = s.id)
        or (c.alcance = 'categoria' and c.categoria_id = s.categoria_id)
        or  c.alcance = 'global')
  where s.id = p_servicio_id
    and s.requiere_certificado
  order by case c.alcance when 'servicio' then 1 when 'categoria' then 2 else 3 end
  limit 1;

  return v_id;
end;
$$;

-- Ninguna columna de dinero puede valer NaN.
alter table public.caja_efectivo add constraint caja_efectivo_saldo_no_nan check (saldo <> 'NaN'::numeric);
alter table public.movimientos_efectivo add constraint movimientos_efectivo_monto_no_nan check (monto <> 'NaN'::numeric);
alter table public.movimientos_efectivo add constraint movimientos_efectivo_saldo_resultante_no_nan check (saldo_resultante <> 'NaN'::numeric);
alter table public.gastos add constraint gastos_monto_no_nan check (monto <> 'NaN'::numeric);
alter table public.servicios add constraint servicios_precio_no_nan check (precio <> 'NaN'::numeric);
alter table public.ventas add constraint ventas_precio_no_nan check (precio <> 'NaN'::numeric);
alter table public.ventas add constraint ventas_costo_certificado_no_nan check (costo_certificado <> 'NaN'::numeric);
alter table public.compras_certificado add constraint compras_certificado_costo_unidad_no_nan check (costo_unidad <> 'NaN'::numeric);
alter table public.compras_certificado add constraint compras_certificado_costo_total_no_nan check (costo_total <> 'NaN'::numeric);
alter table public.compras_certificado add constraint compras_certificado_costo_hoja_no_nan check (costo_hoja <> 'NaN'::numeric);
alter table public.certificados add constraint certificados_costo_promedio_no_nan check (costo_promedio <> 'NaN'::numeric);
alter table public.movimientos_certificado add constraint movimientos_certificado_costo_unitario_no_nan check (costo_unitario <> 'NaN'::numeric);
alter table public.movimientos_certificado add constraint movimientos_certificado_costo_total_no_nan check (costo_total <> 'NaN'::numeric);
alter table public.movimientos_certificado add constraint movimientos_certificado_costo_promedio_resultante_no_nan check (costo_promedio_resultante <> 'NaN'::numeric);
alter table public.turnos add constraint turnos_total_efectivo_no_nan check (total_efectivo <> 'NaN'::numeric);
alter table public.turnos add constraint turnos_total_transferencia_no_nan check (total_transferencia <> 'NaN'::numeric);
alter table public.turnos add constraint turnos_total_tarjeta_no_nan check (total_tarjeta <> 'NaN'::numeric);
alter table public.turnos add constraint turnos_total_gastos_no_nan check (total_gastos <> 'NaN'::numeric);

-- Largo máximo de textos libres (la UI usa los mismos límites en maxLength).
alter table public.perfiles add constraint perfiles_nombre_largo check (char_length(nombre) <= 100);
alter table public.perfiles add constraint perfiles_email_largo check (char_length(email) <= 254);
alter table public.cajas add constraint cajas_nombre_largo check (char_length(nombre) <= 100);
alter table public.categorias_servicio add constraint categorias_servicio_nombre_largo check (char_length(nombre) <= 100);
alter table public.servicios add constraint servicios_nombre_largo check (char_length(nombre) <= 100);
alter table public.certificados add constraint certificados_nombre_largo check (char_length(nombre) <= 100);
alter table public.categorias_gasto add constraint categorias_gasto_nombre_largo check (char_length(nombre) <= 100);
alter table public.turnos add constraint turnos_observaciones_largo check (char_length(observaciones) <= 1000);
alter table public.ventas add constraint ventas_patente_largo check (char_length(patente) <= 10);
alter table public.ventas add constraint ventas_servicio_nombre_largo check (char_length(servicio_nombre) <= 100);
alter table public.ventas add constraint ventas_anulada_motivo_largo check (char_length(anulada_motivo) <= 500);
alter table public.gastos add constraint gastos_nota_largo check (char_length(nota) <= 500);
alter table public.gastos add constraint gastos_anulado_motivo_largo check (char_length(anulado_motivo) <= 500);
alter table public.compras_certificado add constraint compras_certificado_proveedor_largo check (char_length(proveedor) <= 200);
alter table public.movimientos_certificado add constraint movimientos_certificado_nota_largo check (char_length(nota) <= 500);
alter table public.movimientos_efectivo add constraint movimientos_efectivo_nota_largo check (char_length(nota) <= 600);

-- ---------------------------------------------------------------------
-- 20261120000015_catalogo_nombres.sql
-- ---------------------------------------------------------------------
-- Fase 2 (catálogo del admin):
--   1. Nombres prolijos y únicos sin distinguir mayúsculas.
--   2. Una categoría desactivada saca de la venta a todos sus servicios.
-- El admin escribe directo en estas tablas (grants por columna), así que la regla vive en la BD:
--   "  Caja   1 " se guarda como "Caja 1", y "caja 1" choca con "Caja 1".

create function public.tg_normalizar_nombre()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.nombre := regexp_replace(btrim(new.nombre), '\s+', ' ', 'g');
  return new;
end;
$$;

create trigger cajas_normalizar_nombre
  before insert or update of nombre on public.cajas
  for each row execute function public.tg_normalizar_nombre();
create trigger categorias_servicio_normalizar_nombre
  before insert or update of nombre on public.categorias_servicio
  for each row execute function public.tg_normalizar_nombre();
create trigger servicios_normalizar_nombre
  before insert or update of nombre on public.servicios
  for each row execute function public.tg_normalizar_nombre();

-- Normaliza solo los nombres que lo necesitan (no toca actualizado_en del resto).
update public.cajas set nombre = nombre
  where nombre is distinct from regexp_replace(btrim(nombre), '\s+', ' ', 'g');
update public.categorias_servicio set nombre = nombre
  where nombre is distinct from regexp_replace(btrim(nombre), '\s+', ' ', 'g');
update public.servicios set nombre = nombre
  where nombre is distinct from regexp_replace(btrim(nombre), '\s+', ' ', 'g');

-- La unicidad sin mayúsculas reemplaza a la única exacta original (que queda redundante).
alter table public.cajas drop constraint cajas_nombre_key;
alter table public.categorias_servicio drop constraint categorias_servicio_nombre_key;
alter table public.servicios drop constraint servicios_nombre_key;

create unique index cajas_nombre_unico on public.cajas (lower(nombre));
create unique index categorias_servicio_nombre_unico on public.categorias_servicio (lower(nombre));
create unique index servicios_nombre_unico on public.servicios (lower(nombre));

-- 2. registrar_venta: igual que en la migración 014, más el control de la categoría activa.
create or replace function public.registrar_venta(
  p_servicio_id bigint,
  p_medio_pago  public.medio_pago,
  p_patente     text default null
)
returns public.ventas
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno    public.turnos;
  v_servicio public.servicios;
  v_cert     public.certificados;
  v_cert_id  bigint;
  v_venta    public.ventas;
  v_patente  text := nullif(upper(regexp_replace(coalesce(p_patente, ''), '\s', '', 'g')), '');
begin
  perform public._exigir_usuario();

  if p_medio_pago is null then
    raise exception 'Elegí un medio de pago' using errcode = '22023';
  end if;

  select * into v_turno from public.turnos
  where usuario_id = auth.uid() and cerrado_en is null
  for share;  -- serializa con cerrar_turno
  if v_turno.id is null then
    raise exception 'Necesitás un turno abierto para vender' using errcode = 'P0001';
  end if;

  select * into v_servicio from public.servicios where id = p_servicio_id;
  if v_servicio.id is null or not v_servicio.activo then
    raise exception 'El servicio no existe o está desactivado' using errcode = '22023';
  end if;
  if not exists (select 1 from public.categorias_servicio
                 where id = v_servicio.categoria_id and activa) then
    raise exception 'La categoría de este servicio está desactivada' using errcode = '22023';
  end if;

  insert into public.ventas
    (turno_id, caja_id, usuario_id, servicio_id, servicio_nombre, categoria_id,
     precio, medio_pago, patente)
  values
    (v_turno.id, v_turno.caja_id, auth.uid(), v_servicio.id, v_servicio.nombre, v_servicio.categoria_id,
     v_servicio.precio, p_medio_pago, v_patente)
  returning * into v_venta;

  if v_servicio.requiere_certificado then
    v_cert_id := public.certificado_para_servicio(v_servicio.id);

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

  if p_medio_pago = 'efectivo' and v_venta.precio > 0 then
    perform public._mover_efectivo('venta', v_venta.precio, 'Venta #' || v_venta.id,
                                   v_turno.id, v_venta.id, null);
  end if;

  return v_venta;
end;
$$;

-- ---------------------------------------------------------------------
-- 20261120000016_privilegios_funciones.sql
-- ---------------------------------------------------------------------
-- Corrige la base de privilegios de funciones.
-- La migración 013 usó `alter default privileges in schema public revoke execute ... from public`,
-- pero los privilegios por defecto A NIVEL DE ESQUEMA no pueden quitar el EXECUTE que PUBLIC recibe
-- de fábrica: toda función creada después quedaba ejecutable por anon (ej. _validar_monto de la 014).
-- Se corrige a nivel global para el rol que crea los objetos (postgres) y se limpia lo existente.

alter default privileges for role postgres revoke execute on functions from public;

-- La 013 ya lo había hecho con las funciones de ese momento; esto cubre las creadas después.
-- Las RPC para usuarios conservan sus grants explícitos a `authenticated`.
revoke execute on all functions in schema public from public;

-- ---------------------------------------------------------------------
-- 20261120000017_costos_solo_admin.sql
-- ---------------------------------------------------------------------
-- Costos de certificados: SOLO el administrador (decisión del negocio, 2026-11-20).
-- El cajero nunca ve costo por hoja, costo promedio, valor del stock, costo de una venta ni margen.
--
-- Los privilegios por columna son por ROL y admin y cajero son ambos `authenticated`, así que:
--   - lo que lee cualquier usuario (tablas y vistas) queda SIN columnas de costo;
--   - el admin lee los costos solo por RPC `security definer` que exigen admin.
-- Columnas nuevas en certificados/ventas no quedan legibles hasta que se las agregue al grant.

-- 1) Tablas: lectura por columna, sin costos.
revoke select on public.certificados, public.ventas from authenticated;

grant select (id, nombre, unidad_compra, hojas_por_unidad, alcance, categoria_id, servicio_id,
              stock_minimo, stock_hojas, activo, creado_en, actualizado_en)
  on public.certificados to authenticated;

grant select (id, turno_id, caja_id, usuario_id, servicio_id, servicio_nombre, categoria_id, precio,
              medio_pago, patente, certificado_id, sin_stock, anulada, anulada_motivo, anulada_por,
              anulada_en, creado_en)
  on public.ventas to authenticated;
-- movimientos_certificado, compras_certificado y movimientos_efectivo ya son solo admin (RLS).

-- 2) Stock para todos: sin costo ni valuación.
drop view public.v_stock_certificados;
create view public.v_stock_certificados
with (security_invoker = true) as
select
  c.id,
  c.nombre,
  c.unidad_compra,
  c.hojas_por_unidad,
  c.alcance,
  c.categoria_id,
  c.servicio_id,
  case c.alcance
    when 'global'    then 'Todos los servicios'
    when 'categoria' then cs.nombre
    else s.nombre
  end                                                as aplica_a,
  c.stock_minimo,
  c.stock_hojas,
  case
    when c.stock_hojas = 0               then 'sin_stock'
    when c.stock_hojas <= c.stock_minimo then 'bajo'
    else 'ok'
  end                                                as semaforo,
  c.activo
from public.certificados c
left join public.categorias_servicio cs on cs.id = c.categoria_id
left join public.servicios s on s.id = c.servicio_id;

grant select on public.v_stock_certificados to authenticated;

-- 3) Stock valorizado: solo admin.
create function public.stock_certificados_valorizado()
returns table (
  id               bigint,
  nombre           text,
  unidad_compra    public.unidad_compra,
  hojas_por_unidad integer,
  alcance          public.alcance_certificado,
  categoria_id     bigint,
  servicio_id      bigint,
  aplica_a         text,
  stock_minimo     integer,
  stock_hojas      integer,
  costo_promedio   numeric(14,2),
  valor_stock      numeric(14,2),
  semaforo         text,
  activo           boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();

  return query
  select
    v.id, v.nombre, v.unidad_compra, v.hojas_por_unidad, v.alcance, v.categoria_id,
    v.servicio_id, v.aplica_a, v.stock_minimo, v.stock_hojas,
    round(c.costo_promedio, 2)::numeric(14,2),
    round(c.stock_hojas * c.costo_promedio, 2)::numeric(14,2),
    v.semaforo, v.activo
  from public.v_stock_certificados v
  join public.certificados c on c.id = v.id
  order by v.activo desc, v.nombre;
end;
$$;

-- 4) Resumen diario con costo y margen: solo admin (reemplaza a la vista v_resumen_diario).
drop view public.v_resumen_diario;

create function public.resumen_diario(p_desde date default null, p_hasta date default null)
returns table (
  fecha               date,
  cantidad_ventas     bigint,
  total_ventas        numeric(14,2),
  total_efectivo      numeric(14,2),
  total_transferencia numeric(14,2),
  total_tarjeta       numeric(14,2),
  total_gastos        numeric(14,2),
  flujo_neto          numeric(14,2),
  costo_certificados  numeric(14,2),
  margen_bruto        numeric(14,2),
  ventas_sin_stock    bigint
)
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
  with mov as (
    select public.fecha_local(v.creado_en) as dia, v.precio as venta, v.medio_pago,
           v.costo_certificado as costo, v.sin_stock, 0::numeric as gasto
    from public.ventas v where not v.anulada
    union all
    select public.fecha_local(g.creado_en), 0, null, 0, false, g.monto
    from public.gastos g where not g.anulado
  )
  select
    m.dia,
    count(*) filter (where m.medio_pago is not null),
    coalesce(sum(m.venta), 0)::numeric(14,2),
    coalesce(sum(m.venta) filter (where m.medio_pago = 'efectivo'), 0)::numeric(14,2),
    coalesce(sum(m.venta) filter (where m.medio_pago = 'transferencia'), 0)::numeric(14,2),
    coalesce(sum(m.venta) filter (where m.medio_pago = 'tarjeta'), 0)::numeric(14,2),
    coalesce(sum(m.gasto), 0)::numeric(14,2),
    (coalesce(sum(m.venta), 0) - coalesce(sum(m.gasto), 0))::numeric(14,2),
    round(coalesce(sum(m.costo), 0), 2)::numeric(14,2),
    round(coalesce(sum(m.venta), 0) - coalesce(sum(m.costo), 0), 2)::numeric(14,2),
    count(*) filter (where m.sin_stock)
  from mov m
  where (p_desde is null or m.dia >= p_desde)
    and (p_hasta is null or m.dia <= p_hasta)
  group by m.dia
  order by m.dia;
end;
$$;

-- PUBLIC ya no recibe EXECUTE por defecto (migración 016): solo `authenticated`.
grant execute on function public.stock_certificados_valorizado() to authenticated;
grant execute on function public.resumen_diario(date, date) to authenticated;

-- ---------------------------------------------------------------------
-- 20261120000018_certificados_admin.sql
-- ---------------------------------------------------------------------
-- Fase 3 (certificados del admin).
--   1. Nombres de certificado normalizados y únicos sin distinguir mayúsculas (como el catálogo, 015).
--   2. Límites que evitan desbordes: hojas por unidad ≤ 10.000 y stock mínimo ≤ 1.000.000
--      (100.000 unidades × 10.000 hojas entra en integer).
--   3. registrar_compra_certificado: rechaza certificados desactivados y valida el total de la compra
--      antes de asignarlo (antes un total enorme cortaba con "numeric field overflow").

-- 1) Nombres
create trigger certificados_normalizar_nombre
  before insert or update of nombre on public.certificados
  for each row execute function public.tg_normalizar_nombre();

update public.certificados set nombre = nombre
  where nombre is distinct from regexp_replace(btrim(nombre), '\s+', ' ', 'g');

alter table public.certificados drop constraint certificados_nombre_key;
create unique index certificados_nombre_unico on public.certificados (lower(nombre));

-- 2) Límites
alter table public.certificados
  add constraint certificados_hojas_por_unidad_max check (hojas_por_unidad <= 10000),
  add constraint certificados_stock_minimo_max check (stock_minimo <= 1000000);

-- 3) Compra: igual que en la migración 014, más los dos controles nuevos.
create or replace function public.registrar_compra_certificado(
  p_certificado_id bigint,
  p_unidades       integer,
  p_costo_unidad   numeric,
  p_fuente         public.fuente_fondos,
  p_proveedor      text default null
)
returns public.compras_certificado
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cert      public.certificados;
  v_hojas     integer;
  v_total     numeric(12,2);
  v_costo_h   numeric(14,4);
  v_promedio  numeric(14,4);
  v_gasto     public.gastos;
  v_compra    public.compras_certificado;
  v_cat_id    bigint;
  v_proveedor text := nullif(btrim(p_proveedor), '');
begin
  perform public._exigir_admin();

  if p_unidades is null or p_unidades <= 0 or p_unidades > 100000 then
    raise exception 'La cantidad debe ser entre 1 y 100.000' using errcode = '22023';
  end if;
  perform public._validar_monto(p_costo_unidad, 'El costo por unidad');
  -- El total también tiene que entrar en numeric(12,2): se valida antes de asignarlo.
  perform public._validar_monto(p_unidades * p_costo_unidad, 'El total de la compra');

  select * into v_cert from public.certificados where id = p_certificado_id for update;
  if v_cert.id is null then
    raise exception 'El certificado no existe' using errcode = '22023';
  end if;
  if not v_cert.activo then
    raise exception 'El certificado está desactivado: activalo para registrar compras' using errcode = 'P0001';
  end if;

  v_hojas    := p_unidades * v_cert.hojas_por_unidad;
  v_total    := p_unidades * p_costo_unidad;
  v_costo_h  := v_total / v_hojas;
  v_promedio := (v_cert.stock_hojas * v_cert.costo_promedio + v_total) / (v_cert.stock_hojas + v_hojas);

  select id into v_cat_id from public.categorias_gasto where sistema = 'compra_certificados';

  v_gasto := public._insertar_gasto(
    v_cat_id, v_total, p_fuente,
    format('Compra de %s %s de %s (%s hojas)%s',
      p_unidades,
      v_cert.unidad_compra::text || case
        when p_unidades = 1 then ''
        when v_cert.unidad_compra = 'unidad' then 'es'
        else 's' end,
      v_cert.nombre, v_hojas,
      coalesce(' — ' || v_proveedor, ''))
  );

  insert into public.compras_certificado
    (certificado_id, unidades, costo_unidad, hojas, costo_total, costo_hoja,
     fuente, proveedor, gasto_id, usuario_id)
  values
    (v_cert.id, p_unidades, p_costo_unidad, v_hojas, v_total, v_costo_h,
     p_fuente, v_proveedor, v_gasto.id, auth.uid())
  returning * into v_compra;

  update public.certificados
  set stock_hojas = stock_hojas + v_hojas, costo_promedio = v_promedio
  where id = v_cert.id;

  insert into public.movimientos_certificado
    (certificado_id, tipo, hojas, costo_unitario, costo_total,
     stock_resultante, costo_promedio_resultante, compra_id, nota, usuario_id)
  values
    (v_cert.id, 'compra', v_hojas, v_costo_h, v_total,
     v_cert.stock_hojas + v_hojas, v_promedio, v_compra.id, v_proveedor, auth.uid());

  return v_compra;
end;
$$;

-- ---------------------------------------------------------------------
-- 20261120000019_ajuste_stock_tope.sql
-- ---------------------------------------------------------------------
-- Ajuste de stock: tope de 100.000 hojas por movimiento (igual que la cantidad de una compra),
-- para que un número enorme no termine en un desborde de integer.
-- Igual que en la migración 008, más el tope.
create or replace function public.ajustar_stock_certificado(
  p_certificado_id bigint,
  p_hojas          integer,
  p_nota           text
)
returns public.movimientos_certificado
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cert public.certificados;
  v_mov  public.movimientos_certificado;
  v_nota text;
begin
  perform public._exigir_admin();
  v_nota := public._texto_obligatorio(p_nota, 'La nota es obligatoria');

  if p_hojas is null or p_hojas = 0 then
    raise exception 'El ajuste debe ser distinto de cero' using errcode = '22023';
  end if;
  if abs(p_hojas) > 100000 then
    raise exception 'El ajuste no puede superar las 100.000 hojas' using errcode = '22023';
  end if;

  select * into v_cert from public.certificados where id = p_certificado_id for update;
  if v_cert.id is null then
    raise exception 'El certificado no existe' using errcode = '22023';
  end if;
  if v_cert.stock_hojas + p_hojas < 0 then
    raise exception 'El ajuste deja el stock en negativo (stock actual: % hojas)', v_cert.stock_hojas
      using errcode = 'P0001';
  end if;

  update public.certificados set stock_hojas = stock_hojas + p_hojas where id = v_cert.id;

  insert into public.movimientos_certificado
    (certificado_id, tipo, hojas, costo_unitario, costo_total,
     stock_resultante, costo_promedio_resultante, nota, usuario_id)
  values
    (v_cert.id, 'ajuste', p_hojas, v_cert.costo_promedio, round(p_hojas * v_cert.costo_promedio, 2),
     v_cert.stock_hojas + p_hojas, v_cert.costo_promedio, v_nota, auth.uid())
  returning * into v_mov;

  return v_mov;
end;
$$;

-- ---------------------------------------------------------------------
-- 20261120000020_stock_tope.sql
-- ---------------------------------------------------------------------
-- Tope del stock ACUMULADO de un certificado: 1.000.000.000 hojas.
-- Los topes por movimiento (018/019) no alcanzan: varias compras grandes desbordaban el integer
-- de stock_hojas con un error genérico. Ahora la BD lo impide con un mensaje claro.

alter table public.certificados
  add constraint certificados_stock_maximo check (stock_hojas <= 1000000000);

-- Compra: igual que en la migración 018, más el tope del stock resultante.
create or replace function public.registrar_compra_certificado(
  p_certificado_id bigint,
  p_unidades       integer,
  p_costo_unidad   numeric,
  p_fuente         public.fuente_fondos,
  p_proveedor      text default null
)
returns public.compras_certificado
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cert      public.certificados;
  v_hojas     integer;
  v_total     numeric(12,2);
  v_costo_h   numeric(14,4);
  v_promedio  numeric(14,4);
  v_gasto     public.gastos;
  v_compra    public.compras_certificado;
  v_cat_id    bigint;
  v_proveedor text := nullif(btrim(p_proveedor), '');
begin
  perform public._exigir_admin();

  if p_unidades is null or p_unidades <= 0 or p_unidades > 100000 then
    raise exception 'La cantidad debe ser entre 1 y 100.000' using errcode = '22023';
  end if;
  perform public._validar_monto(p_costo_unidad, 'El costo por unidad');
  -- El total también tiene que entrar en numeric(12,2): se valida antes de asignarlo.
  perform public._validar_monto(p_unidades * p_costo_unidad, 'El total de la compra');

  select * into v_cert from public.certificados where id = p_certificado_id for update;
  if v_cert.id is null then
    raise exception 'El certificado no existe' using errcode = '22023';
  end if;
  if not v_cert.activo then
    raise exception 'El certificado está desactivado: activalo para registrar compras' using errcode = 'P0001';
  end if;

  v_hojas    := p_unidades * v_cert.hojas_por_unidad;
  if v_cert.stock_hojas::bigint + v_hojas > 1000000000 then
    raise exception 'El stock no puede superar las 1.000.000.000 hojas (stock actual: % hojas)', v_cert.stock_hojas
      using errcode = 'P0001';
  end if;
  v_total    := p_unidades * p_costo_unidad;
  v_costo_h  := v_total / v_hojas;
  v_promedio := (v_cert.stock_hojas * v_cert.costo_promedio + v_total) / (v_cert.stock_hojas + v_hojas);

  select id into v_cat_id from public.categorias_gasto where sistema = 'compra_certificados';

  v_gasto := public._insertar_gasto(
    v_cat_id, v_total, p_fuente,
    format('Compra de %s %s de %s (%s hojas)%s',
      p_unidades,
      v_cert.unidad_compra::text || case
        when p_unidades = 1 then ''
        when v_cert.unidad_compra = 'unidad' then 'es'
        else 's' end,
      v_cert.nombre, v_hojas,
      coalesce(' — ' || v_proveedor, ''))
  );

  insert into public.compras_certificado
    (certificado_id, unidades, costo_unidad, hojas, costo_total, costo_hoja,
     fuente, proveedor, gasto_id, usuario_id)
  values
    (v_cert.id, p_unidades, p_costo_unidad, v_hojas, v_total, v_costo_h,
     p_fuente, v_proveedor, v_gasto.id, auth.uid())
  returning * into v_compra;

  update public.certificados
  set stock_hojas = stock_hojas + v_hojas, costo_promedio = v_promedio
  where id = v_cert.id;

  insert into public.movimientos_certificado
    (certificado_id, tipo, hojas, costo_unitario, costo_total,
     stock_resultante, costo_promedio_resultante, compra_id, nota, usuario_id)
  values
    (v_cert.id, 'compra', v_hojas, v_costo_h, v_total,
     v_cert.stock_hojas + v_hojas, v_promedio, v_compra.id, v_proveedor, auth.uid());

  return v_compra;
end;
$$;

-- Ajuste: igual que en la migración 019, más el tope del stock resultante.
create or replace function public.ajustar_stock_certificado(
  p_certificado_id bigint,
  p_hojas          integer,
  p_nota           text
)
returns public.movimientos_certificado
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cert public.certificados;
  v_mov  public.movimientos_certificado;
  v_nota text;
begin
  perform public._exigir_admin();
  v_nota := public._texto_obligatorio(p_nota, 'La nota es obligatoria');

  if p_hojas is null or p_hojas = 0 then
    raise exception 'El ajuste debe ser distinto de cero' using errcode = '22023';
  end if;
  if abs(p_hojas) > 100000 then
    raise exception 'El ajuste no puede superar las 100.000 hojas' using errcode = '22023';
  end if;

  select * into v_cert from public.certificados where id = p_certificado_id for update;
  if v_cert.id is null then
    raise exception 'El certificado no existe' using errcode = '22023';
  end if;
  if v_cert.stock_hojas::bigint + p_hojas > 1000000000 then
    raise exception 'El stock no puede superar las 1.000.000.000 hojas (stock actual: % hojas)', v_cert.stock_hojas
      using errcode = 'P0001';
  end if;
  if v_cert.stock_hojas + p_hojas < 0 then
    raise exception 'El ajuste deja el stock en negativo (stock actual: % hojas)', v_cert.stock_hojas
      using errcode = 'P0001';
  end if;

  update public.certificados set stock_hojas = stock_hojas + p_hojas where id = v_cert.id;

  insert into public.movimientos_certificado
    (certificado_id, tipo, hojas, costo_unitario, costo_total,
     stock_resultante, costo_promedio_resultante, nota, usuario_id)
  values
    (v_cert.id, 'ajuste', p_hojas, v_cert.costo_promedio, round(p_hojas * v_cert.costo_promedio, 2),
     v_cert.stock_hojas + p_hojas, v_cert.costo_promedio, v_nota, auth.uid())
  returning * into v_mov;

  return v_mov;
end;
$$;

-- ---------------------------------------------------------------------
-- 20261120000021_corregir_compra.sql
-- ---------------------------------------------------------------------
-- Corrección de compras de certificados (decisión del negocio, 2026-11-20).
--
-- "Editar" una compra = anularla y registrar la corregida en UNA operación:
--   · se revierte todo lo que hizo la original (hojas, costo promedio, gasto y efectivo);
--   · la original queda anulada (motivo, quién, cuándo) y enlazada a la que la reemplaza;
--   · solo se puede si la compra es el ÚLTIMO movimiento de su certificado (sin ventas, ajustes
--     ni compras posteriores), así el costo de ventas ya hechas nunca cambia.
-- Si ya hubo movimientos posteriores, la diferencia se corrige con un ajuste de stock.

-- Tipo de movimiento para la reversión en el kardex. La función que lo usa es plpgsql
-- (se resuelve al ejecutar), así que el valor nuevo puede agregarse en la misma transacción.
alter type public.tipo_mov_certificado add value 'anulacion_compra';

alter table public.compras_certificado
  add column anulada         boolean not null default false,
  add column anulada_motivo  text check (char_length(anulada_motivo) <= 500),
  add column anulada_por     uuid references public.perfiles (id),
  add column anulada_en      timestamptz,
  add column reemplazada_por bigint references public.compras_certificado (id),
  add constraint compras_certificado_anulada_completa
    check (not anulada or (anulada_motivo is not null and anulada_en is not null));

-- ---------------------------------------------------------------------------------------------
-- Interna: registra una compra sobre un certificado YA bloqueado y validado.
-- La usan registrar_compra_certificado y corregir_compra_certificado (una sola lógica).
create function public._registrar_compra(
  p_cert            public.certificados,
  p_unidades        integer,
  p_hojas_por_unidad integer,
  p_costo_unidad    numeric,
  p_fuente          public.fuente_fondos,
  p_proveedor       text
)
returns public.compras_certificado
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_hojas     integer;
  v_total     numeric(12,2);
  v_costo_h   numeric(14,4);
  v_promedio  numeric(14,4);
  v_gasto     public.gastos;
  v_compra    public.compras_certificado;
  v_cat_id    bigint;
  v_proveedor text := nullif(btrim(p_proveedor), '');
begin
  if p_unidades is null or p_unidades <= 0 or p_unidades > 100000 then
    raise exception 'La cantidad debe ser entre 1 y 100.000' using errcode = '22023';
  end if;
  perform public._validar_monto(p_costo_unidad, 'El costo por unidad');
  -- El total también tiene que entrar en numeric(12,2): se valida antes de asignarlo.
  perform public._validar_monto(p_unidades * p_costo_unidad, 'El total de la compra');
  if p_fuente is null then
    raise exception 'Indicá con qué se pagó (efectivo o transferencia)' using errcode = '22023';
  end if;

  v_hojas := p_unidades * p_hojas_por_unidad;
  if p_cert.stock_hojas::bigint + v_hojas > 1000000000 then
    raise exception 'El stock no puede superar las 1.000.000.000 hojas (stock actual: % hojas)', p_cert.stock_hojas
      using errcode = 'P0001';
  end if;
  v_total    := p_unidades * p_costo_unidad;
  v_costo_h  := v_total / v_hojas;
  v_promedio := (p_cert.stock_hojas * p_cert.costo_promedio + v_total) / (p_cert.stock_hojas + v_hojas);

  select id into v_cat_id from public.categorias_gasto where sistema = 'compra_certificados';

  v_gasto := public._insertar_gasto(
    v_cat_id, v_total, p_fuente,
    format('Compra de %s %s de %s (%s hojas)%s',
      p_unidades,
      p_cert.unidad_compra::text || case
        when p_unidades = 1 then ''
        when p_cert.unidad_compra = 'unidad' then 'es'
        else 's' end,
      p_cert.nombre, v_hojas,
      coalesce(' — ' || v_proveedor, ''))
  );

  insert into public.compras_certificado
    (certificado_id, unidades, costo_unidad, hojas, costo_total, costo_hoja,
     fuente, proveedor, gasto_id, usuario_id)
  values
    (p_cert.id, p_unidades, p_costo_unidad, v_hojas, v_total, v_costo_h,
     p_fuente, v_proveedor, v_gasto.id, auth.uid())
  returning * into v_compra;

  update public.certificados
  set stock_hojas = stock_hojas + v_hojas, costo_promedio = v_promedio
  where id = p_cert.id;

  insert into public.movimientos_certificado
    (certificado_id, tipo, hojas, costo_unitario, costo_total,
     stock_resultante, costo_promedio_resultante, compra_id, nota, usuario_id)
  values
    (p_cert.id, 'compra', v_hojas, v_costo_h, v_total,
     p_cert.stock_hojas + v_hojas, v_promedio, v_compra.id, v_proveedor, auth.uid());

  return v_compra;
end;
$$;

revoke all on function public._registrar_compra(public.certificados, integer, integer, numeric, public.fuente_fondos, text)
  from public, anon, authenticated;

-- ---------------------------------------------------------------------------------------------
-- Compra: mismas reglas que en la 020, ahora a través de _registrar_compra.
create or replace function public.registrar_compra_certificado(
  p_certificado_id bigint,
  p_unidades       integer,
  p_costo_unidad   numeric,
  p_fuente         public.fuente_fondos,
  p_proveedor      text default null
)
returns public.compras_certificado
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cert public.certificados;
begin
  perform public._exigir_admin();

  select * into v_cert from public.certificados where id = p_certificado_id for update;
  if v_cert.id is null then
    raise exception 'El certificado no existe' using errcode = '22023';
  end if;
  if not v_cert.activo then
    raise exception 'El certificado está desactivado: activalo para registrar compras' using errcode = 'P0001';
  end if;

  return public._registrar_compra(v_cert, p_unidades, v_cert.hojas_por_unidad,
                                  p_costo_unidad, p_fuente, p_proveedor);
end;
$$;

-- ---------------------------------------------------------------------------------------------
-- Corrige una compra: la anula (revirtiendo todo) y registra la corregida. Devuelve la nueva.
-- La corregida usa la misma presentación que la original (hojas por unidad de esa compra).
create function public.corregir_compra_certificado(
  p_compra_id    bigint,
  p_unidades     integer,
  p_costo_unidad numeric,
  p_fuente       public.fuente_fondos,
  p_proveedor    text,
  p_motivo       text
)
returns public.compras_certificado
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_original public.compras_certificado;
  v_cert     public.certificados;
  v_mov_id   bigint;
  v_ultimo   bigint;
  v_promedio numeric(14,4);
  v_gasto    public.gastos;
  v_nueva    public.compras_certificado;
  v_motivo   text;
begin
  perform public._exigir_admin();
  v_motivo := public._texto_obligatorio(p_motivo, 'Escribí el motivo de la corrección');
  if char_length(v_motivo) > 500 then
    raise exception 'El motivo no puede superar los 500 caracteres' using errcode = '22023';
  end if;

  select * into v_original from public.compras_certificado where id = p_compra_id;
  if v_original.id is null then
    raise exception 'La compra no existe' using errcode = '22023';
  end if;

  -- Mismo orden de bloqueo que las ventas, compras y ajustes: primero el certificado.
  select * into v_cert from public.certificados where id = v_original.certificado_id for update;
  select * into v_original from public.compras_certificado where id = p_compra_id for update;

  if v_original.anulada then
    raise exception 'Esta compra ya fue corregida o anulada' using errcode = 'P0001';
  end if;
  if not v_cert.activo then
    raise exception 'El certificado está desactivado: activalo para corregir sus compras' using errcode = 'P0001';
  end if;

  select id into v_mov_id from public.movimientos_certificado
  where compra_id = v_original.id and tipo = 'compra';
  select max(id) into v_ultimo from public.movimientos_certificado
  where certificado_id = v_cert.id;
  if v_mov_id is distinct from v_ultimo then
    raise exception 'Solo se puede editar la última compra de un certificado, sin ventas ni ajustes posteriores. Corregí la diferencia con un ajuste de stock.'
      using errcode = 'P0001';
  end if;

  -- Estado exacto antes de la compra: el promedio que dejó el movimiento anterior (0 si no hubo).
  select costo_promedio_resultante into v_promedio from public.movimientos_certificado
  where certificado_id = v_cert.id and id < v_mov_id
  order by id desc limit 1;
  v_promedio := coalesce(v_promedio, 0);

  -- 1) Revertir la original: gasto (y efectivo), stock, costo promedio y kardex.
  update public.gastos
  set anulado = true,
      anulado_motivo = format('Corrección de compra #%s: %s', v_original.id, v_motivo),
      anulado_por = auth.uid(),
      anulado_en = now()
  where id = v_original.gasto_id
  returning * into v_gasto;
  if v_gasto.fuente = 'efectivo' then
    perform public._mover_efectivo('anulacion_gasto', v_gasto.monto,
      format('Corrección de compra #%s: %s', v_original.id, v_motivo), null, null, v_gasto.id);
  end if;

  update public.certificados
  set stock_hojas = stock_hojas - v_original.hojas, costo_promedio = v_promedio
  where id = v_cert.id
  returning * into v_cert;

  insert into public.movimientos_certificado
    (certificado_id, tipo, hojas, costo_unitario, costo_total,
     stock_resultante, costo_promedio_resultante, compra_id, nota, usuario_id)
  values
    (v_cert.id, 'anulacion_compra', -v_original.hojas, v_original.costo_hoja, -v_original.costo_total,
     v_cert.stock_hojas, v_promedio, v_original.id, v_motivo, auth.uid());

  -- 2) Registrar la corregida con la presentación de la original.
  v_nueva := public._registrar_compra(v_cert, p_unidades, v_original.hojas / v_original.unidades,
                                      p_costo_unidad, p_fuente, p_proveedor);

  update public.compras_certificado
  set anulada = true, anulada_motivo = v_motivo, anulada_por = auth.uid(), anulada_en = now(),
      reemplazada_por = v_nueva.id
  where id = v_original.id;

  return v_nueva;
end;
$$;

revoke all on function public.corregir_compra_certificado(bigint, integer, numeric, public.fuente_fondos, text, text)
  from public, anon;
grant execute on function public.corregir_compra_certificado(bigint, integer, numeric, public.fuente_fondos, text, text)
  to authenticated;

-- ---------------------------------------------------------------------------------------------
-- Lectura de compras para el admin (RLS de compras_certificado: solo admin). `editable` aplica la
-- misma regla que corregir_compra_certificado, así la UI no la reimplementa.
create index movimientos_certificado_cert_id on public.movimientos_certificado (certificado_id, id desc);
create index movimientos_certificado_compra on public.movimientos_certificado (compra_id);

create view public.v_compras_certificado
with (security_invoker = true) as
select
  c.id,
  c.creado_en,
  c.certificado_id,
  cert.nombre                 as certificado,
  cert.unidad_compra,
  c.hojas / c.unidades        as hojas_por_unidad,
  c.unidades,
  c.costo_unidad,
  c.hojas,
  c.costo_total,
  c.fuente,
  c.proveedor,
  u.nombre                    as usuario,
  c.anulada,
  c.anulada_motivo,
  c.anulada_en,
  a.nombre                    as anulada_por,
  c.reemplazada_por,
  coalesce(
    not c.anulada
    and cert.activo
    and m.id = (select max(m2.id) from public.movimientos_certificado m2
                where m2.certificado_id = c.certificado_id),
    false)                    as editable
from public.compras_certificado c
join public.certificados cert on cert.id = c.certificado_id
join public.perfiles u on u.id = c.usuario_id
left join public.perfiles a on a.id = c.anulada_por
left join public.movimientos_certificado m on m.compra_id = c.id and m.tipo = 'compra';

grant select on public.v_compras_certificado to authenticated;

-- ---------------------------------------------------------------------
-- 20261120000022_cajas_para_turno.sql
-- ---------------------------------------------------------------------
-- Fase 4: para abrir un turno el cajero necesita saber qué cajas están libres. La RLS de `turnos`
-- solo le muestra los propios, así que no puede verlo leyendo la tabla: esta función expone lo
-- mínimo (si la caja está ocupada y por quién), sin totales ni datos del turno ajeno.

create function public.cajas_para_turno()
returns table (id bigint, nombre text, ocupada boolean, ocupada_por text)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_usuario();

  return query
  select c.id, c.nombre, t.id is not null, p.nombre
  from public.cajas c
  left join public.turnos t on t.caja_id = c.id and t.cerrado_en is null
  left join public.perfiles p on p.id = t.usuario_id
  where c.activa
  order by c.nombre;
end;
$$;

revoke all on function public.cajas_para_turno() from public, anon;
grant execute on function public.cajas_para_turno() to authenticated;

-- ---------------------------------------------------------------------
-- 20261120000023_facturacion_arca.sql
-- ---------------------------------------------------------------------
-- Facturación electrónica ARCA (fase 4b, decisiones en CLAUDE.md §9).
--
-- Fuentes (ver docs/arca/LEEME.md): Manual del desarrollador WSFEv1 v4.7 (revisión 1/9/2026) y
-- "Especificaciones del QR incluido en las facturas electrónicas" (ARCA, 2025).
--
-- Reparto de responsabilidades:
--   * La BD decide qué se factura y cómo: clase A/B según la tabla de ARCA (FEParamGetCondicionIvaReceptor),
--     tipo de comprobante, neto/IVA (precio con IVA 21 % incluido), documento del receptor, permisos,
--     numeración serializada por punto de venta y tipo, estados y nota de crédito al anular.
--   * La Edge Function `arca` (service role) solo habla con ARCA: pide el turno de emisión con
--     `_arca_tomar`, registra el número antes de enviarlo y guarda el resultado.
--   * El certificado y la clave privada viven en Supabase Vault. Solo el service role los lee.

-- ---------------------------------------------------------------------------------------------
-- Tipos
-- ---------------------------------------------------------------------------------------------
create type public.ambiente_arca as enum ('homologacion', 'produccion');
create type public.tipo_comprobante as enum ('factura', 'nota_credito');
-- pendiente: lista para emitir (o a reconciliar, si tiene numero_intentado).
-- procesando: la Edge Function la está emitiendo. autorizado: tiene CAE.
-- rechazado: ARCA la rechazó (se puede corregir y reintentar). cancelado: venta anulada sin CAE.
create type public.estado_comprobante as enum
  ('pendiente', 'procesando', 'autorizado', 'rechazado', 'cancelado');

-- CUIT/CUIL con dígito verificador (módulo 11). Pública: la usan CHECK de tablas que edita el admin.
create function public.cuit_valido(p_cuit text)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
declare
  v_pesos int[] := array[5, 4, 3, 2, 7, 6, 5, 4, 3, 2];
  v_suma  int := 0;
  v_dv    int;
begin
  if p_cuit is null or p_cuit !~ '^\d{11}$' then
    return false;
  end if;
  for i in 1..10 loop
    v_suma := v_suma + substr(p_cuit, i, 1)::int * v_pesos[i];
  end loop;
  v_dv := 11 - (v_suma % 11);
  if v_dv = 11 then
    v_dv := 0;
  elsif v_dv = 10 then
    return false;
  end if;
  return v_dv = substr(p_cuit, 11, 1)::int;
end;
$$;

-- ---------------------------------------------------------------------------------------------
-- Configuración (fila única)
-- ---------------------------------------------------------------------------------------------
create table public.arca_configuracion (
  id                       boolean primary key default true check (id),
  cuit                     text check (cuit is null or public.cuit_valido(cuit)),
  razon_social             text check (char_length(razon_social) <= 200),
  domicilio                text check (char_length(domicilio) <= 300),
  inicio_actividades       date,
  iibb                     text check (char_length(iibb) <= 50),
  punto_venta              integer check (punto_venta between 1 and 99998),
  ambiente                 public.ambiente_arca not null default 'homologacion',
  -- Monto desde el cual el consumidor final debe identificarse (RG 5700/2025: $10.000.000).
  tope_identificacion      numeric(14,2) not null default 10000000
    check (tope_identificacion > 0 and tope_identificacion <> 'NaN'::numeric),
  -- Metadatos del certificado (los escribe la Edge Function al subirlo).
  certificado_cuit         text,
  certificado_sujeto       text,
  certificado_vence        timestamptz,
  certificado_cargado_en   timestamptz,
  -- Ids de los secretos en Vault: nadie los lee salvo el service role.
  certificado_secreto_id   uuid,
  clave_secreto_id         uuid,
  condiciones_actualizadas_en timestamptz,
  actualizado_en           timestamptz not null default now(),
  actualizado_por          uuid references public.perfiles (id)
);
insert into public.arca_configuracion (id) values (true);

create function public._tg_arca_configuracion_normalizar()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.razon_social := nullif(regexp_replace(btrim(new.razon_social), '\s+', ' ', 'g'), '');
  new.domicilio := nullif(regexp_replace(btrim(new.domicilio), '\s+', ' ', 'g'), '');
  new.iibb := nullif(btrim(new.iibb), '');
  new.cuit := nullif(regexp_replace(new.cuit, '\D', '', 'g'), '');
  new.actualizado_en := now();
  new.actualizado_por := coalesce(auth.uid(), new.actualizado_por);
  return new;
end;
$$;
create trigger arca_configuracion_normalizar
  before update on public.arca_configuracion
  for each row execute function public._tg_arca_configuracion_normalizar();

-- Condiciones frente al IVA del receptor y clases de comprobante que admite cada una, tal como las
-- devuelve ARCA (FEParamGetCondicionIvaReceptor). Las actualiza la Edge Function.
create table public.arca_condiciones_iva (
  id             integer primary key,
  descripcion    text not null check (char_length(descripcion) <= 250),
  clases         text[] not null,
  actualizado_en timestamptz not null default now()
);

-- Ticket de acceso de WSAA (válido ~12 h; WSAA rechaza pedir otro mientras haya uno vigente).
create table public.arca_tokens (
  ambiente public.ambiente_arca not null,
  cuit     text not null,
  token    text not null,
  firma    text not null,
  expira   timestamptz not null,
  primary key (ambiente, cuit)
);

-- ---------------------------------------------------------------------------------------------
-- Comprobantes
-- ---------------------------------------------------------------------------------------------
create table public.comprobantes (
  id                        bigint generated always as identity primary key,
  venta_id                  bigint not null references public.ventas (id),
  tipo                      public.tipo_comprobante not null,
  asociado_id               bigint references public.comprobantes (id),
  clase                     text not null check (clase in ('A', 'B')),
  cbte_tipo                 smallint not null check (cbte_tipo in (1, 3, 6, 8)),
  ambiente                  public.ambiente_arca not null,
  cuit_emisor               text not null check (public.cuit_valido(cuit_emisor)),
  punto_venta               integer not null check (punto_venta between 1 and 99998),
  numero                    bigint check (numero between 1 and 99999999),
  numero_intentado          bigint check (numero_intentado between 1 and 99999999),
  estado                    public.estado_comprobante not null default 'pendiente',
  fecha                     date,
  fecha_servicio            date not null,
  doc_tipo                  smallint not null check (doc_tipo in (80, 96, 99)),
  doc_nro                   bigint not null check (doc_nro >= 0),
  receptor_nombre           text check (char_length(receptor_nombre) <= 200),
  condicion_iva_receptor_id integer not null references public.arca_condiciones_iva (id),
  neto                      numeric(12,2) not null check (neto > 0 and neto <> 'NaN'::numeric),
  iva                       numeric(12,2) not null check (iva >= 0 and iva <> 'NaN'::numeric),
  total                     numeric(12,2) not null check (total > 0 and total <> 'NaN'::numeric),
  cae                       text check (cae ~ '^\d{14}$'),
  cae_vencimiento           date,
  mensaje                   text check (char_length(mensaje) <= 2000),
  intentos                  integer not null default 0,
  procesando_desde          timestamptz,
  creado_por                uuid not null references public.perfiles (id),
  creado_en                 timestamptz not null default now(),
  actualizado_en            timestamptz not null default now(),
  autorizado_en             timestamptz,
  check (neto + iva = total),
  check ((tipo = 'nota_credito') = (asociado_id is not null)),
  check ((tipo = 'factura') = (cbte_tipo in (1, 6))),
  check ((clase = 'A') = (cbte_tipo in (1, 3))),
  check (clase <> 'A' or doc_tipo = 80),
  check (doc_tipo <> 99 or doc_nro = 0),
  check ((estado = 'autorizado') = (cae is not null and numero is not null and fecha is not null)),
  check ((estado = 'procesando') = (procesando_desde is not null))
);
-- Una factura y una nota de crédito por venta, como máximo.
create unique index comprobantes_venta_tipo on public.comprobantes (venta_id, tipo);
-- Numeración única por emisor, ambiente, punto de venta y tipo.
create unique index comprobantes_numero on public.comprobantes
  (ambiente, cuit_emisor, punto_venta, cbte_tipo, numero) where numero is not null;
-- Un solo comprobante emitiéndose a la vez por punto de venta y tipo (la numeración es correlativa).
create unique index comprobantes_un_procesando on public.comprobantes
  (ambiente, cuit_emisor, punto_venta, cbte_tipo) where estado = 'procesando';
create index comprobantes_estado on public.comprobantes (estado) where estado <> 'autorizado';

-- Log avanzado: cada llamada a ARCA, saneada (sin token, firma ni clave). Solo admin.
create table public.arca_intentos (
  id             bigint generated always as identity primary key,
  comprobante_id bigint references public.comprobantes (id),
  operacion      text not null check (operacion in
    ('wsaa', 'ultimo_autorizado', 'solicitar', 'consultar', 'condiciones', 'probar_conexion')),
  ambiente       public.ambiente_arca not null,
  exito          boolean not null,
  mensaje        text check (char_length(mensaje) <= 2000),
  errores        jsonb not null default '[]',
  observaciones  jsonb not null default '[]',
  solicitud      text check (char_length(solicitud) <= 100000),
  respuesta      text check (char_length(respuesta) <= 100000),
  duracion_ms    integer not null check (duracion_ms >= 0),
  usuario_id     uuid references public.perfiles (id),
  creado_en      timestamptz not null default now()
);
create index arca_intentos_comprobante on public.arca_intentos (comprobante_id, id desc);
create index arca_intentos_recientes on public.arca_intentos (id desc);

-- ---------------------------------------------------------------------------------------------
-- Reglas
-- ---------------------------------------------------------------------------------------------

-- Config lista para facturar; devuelve la fila o rechaza con un mensaje claro.
create function public._arca_config_lista()
returns public.arca_configuracion
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v public.arca_configuracion;
begin
  select * into v from public.arca_configuracion;
  if v.cuit is null or v.razon_social is null or v.domicilio is null
     or v.inicio_actividades is null or v.punto_venta is null then
    raise exception 'La facturación electrónica no está configurada: completá los datos del emisor en Configuración ARCA'
      using errcode = 'P0001';
  end if;
  if v.certificado_secreto_id is null or v.clave_secreto_id is null then
    raise exception 'Falta subir el certificado y la clave de ARCA en Configuración ARCA'
      using errcode = 'P0001';
  end if;
  if v.certificado_cuit is distinct from v.cuit then
    raise exception 'El certificado cargado es de otro CUIT (%): subí el certificado del CUIT %',
      v.certificado_cuit, v.cuit using errcode = 'P0001';
  end if;
  if v.certificado_vence <= now() then
    raise exception 'El certificado de ARCA venció el %: generá uno nuevo y subilo en Configuración ARCA',
      to_char(v.certificado_vence at time zone 'America/Argentina/Buenos_Aires', 'DD/MM/YYYY')
      using errcode = 'P0001';
  end if;
  return v;
end;
$$;

-- Precio con IVA 21 % incluido → neto e IVA (redondeo a 2 decimales; ARCA tolera 0,01).
create function public._neto_iva(p_total numeric, out neto numeric, out iva numeric)
language sql
immutable
set search_path = ''
as $$
  select round(p_total / 1.21, 2), p_total - round(p_total / 1.21, 2)
$$;

-- Prepara (o corrige, si todavía no se envió) la factura de una venta. Devuelve el comprobante en
-- estado pendiente: después la UI pide a la Edge Function que lo emita.
--   p_doc_tipo: 99 (consumidor final sin identificar, p_doc_nro = 0), 96 (DNI) u 80 (CUIT).
create function public.preparar_factura(
  p_venta_id bigint,
  p_condicion_iva_id integer,
  p_doc_tipo smallint,
  p_doc_nro bigint,
  p_receptor_nombre text default null
)
returns public.comprobantes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rol       public.rol_usuario := public._exigir_usuario();
  v_config    public.arca_configuracion := public._arca_config_lista();
  v_venta     public.ventas;
  v_condicion public.arca_condiciones_iva;
  v_actual    public.comprobantes;
  v_clase     text;
  v_nombre    text := nullif(regexp_replace(btrim(p_receptor_nombre), '\s+', ' ', 'g'), '');
  v_importes  record;
  v_resultado public.comprobantes;
begin
  select * into v_venta from public.ventas where id = p_venta_id for update;
  if v_venta.id is null then
    raise exception 'La venta no existe' using errcode = '22023';
  end if;
  if v_rol <> 'admin' and not exists (
    select 1 from public.turnos t
    where t.id = v_venta.turno_id and t.usuario_id = auth.uid() and t.cerrado_en is null
  ) then
    raise exception 'Solo podés facturar las ventas de tu turno abierto' using errcode = '42501';
  end if;
  if v_venta.anulada then
    raise exception 'La venta está anulada: no se puede facturar' using errcode = 'P0001';
  end if;
  if v_venta.precio <= 0 then
    raise exception 'Una venta de $ 0 no se factura' using errcode = 'P0001';
  end if;

  select * into v_condicion from public.arca_condiciones_iva where id = p_condicion_iva_id;
  if v_condicion.id is null then
    raise exception 'Elegí una condición frente al IVA válida' using errcode = '22023';
  end if;
  -- Clase según ARCA: B si la condición la admite (consumidor final, exento…); si no, A.
  v_clase := case
    when 'B' = any (v_condicion.clases) then 'B'
    when 'A' = any (v_condicion.clases) then 'A'
  end;
  if v_clase is null then
    raise exception 'A un receptor "%" no se le puede emitir Factura A ni B', v_condicion.descripcion
      using errcode = 'P0001';
  end if;

  -- Documento del receptor.
  if p_doc_tipo is null or p_doc_tipo not in (80, 96, 99) then
    raise exception 'Elegí el tipo de documento del cliente' using errcode = '22023';
  end if;
  if v_clase = 'A' and p_doc_tipo <> 80 then
    raise exception 'La Factura A requiere el CUIT del cliente' using errcode = 'P0001';
  end if;
  if p_doc_tipo = 99 then
    -- Sin identificar (DocTipo 99) solo el consumidor final: condición 5 según la tabla de
    -- "Condición frente al IVA del receptor" del manual WSFEv1.
    if v_condicion.id <> 5 then
      raise exception 'Para un cliente "%" ingresá su CUIT o DNI', v_condicion.descripcion
        using errcode = 'P0001';
    end if;
    if v_venta.precio >= v_config.tope_identificacion then
      raise exception 'Desde $ % hay que identificar al consumidor final con CUIT o DNI',
        translate(to_char(v_config.tope_identificacion, 'FM999,999,999,990.00'), ',.', '.,') using errcode = 'P0001';
    end if;
    p_doc_nro := 0;
    v_nombre := null;
  else
    if p_doc_tipo = 80 and (p_doc_nro is null or not public.cuit_valido(lpad(p_doc_nro::text, 11, '0'))) then
      raise exception 'El CUIT del cliente no es válido' using errcode = '22023';
    end if;
    if p_doc_tipo = 96 and (p_doc_nro is null or p_doc_nro not between 1000000 and 99999999) then
      raise exception 'El DNI del cliente no es válido' using errcode = '22023';
    end if;
    if v_nombre is null then
      raise exception 'Ingresá el nombre o la razón social del cliente' using errcode = '22023';
    end if;
    if char_length(v_nombre) > 200 then
      raise exception 'El nombre del cliente no puede superar los 200 caracteres' using errcode = '22023';
    end if;
  end if;

  select * into v_actual from public.comprobantes
  where venta_id = p_venta_id and tipo = 'factura' for update;
  if v_actual.estado = 'autorizado' then
    raise exception 'La venta ya está facturada (Factura % %-%)', v_actual.clase,
      lpad(v_actual.punto_venta::text, 5, '0'), lpad(v_actual.numero::text, 8, '0')
      using errcode = 'P0001';
  end if;
  if v_actual.estado = 'procesando' or v_actual.numero_intentado is not null then
    raise exception 'La factura de esta venta ya se envió a ARCA y falta confirmar el resultado: reintentá la emisión'
      using errcode = 'P0001';
  end if;

  select * into v_importes from public._neto_iva(v_venta.precio);

  if v_actual.id is null then
    insert into public.comprobantes (
      venta_id, tipo, clase, cbte_tipo, ambiente, cuit_emisor, punto_venta, fecha_servicio,
      doc_tipo, doc_nro, receptor_nombre, condicion_iva_receptor_id, neto, iva, total, creado_por)
    values (
      v_venta.id, 'factura', v_clase, case v_clase when 'A' then 1 else 6 end,
      v_config.ambiente, v_config.cuit, v_config.punto_venta, public.fecha_local(v_venta.creado_en),
      p_doc_tipo, p_doc_nro, v_nombre, v_condicion.id, v_importes.neto, v_importes.iva,
      v_venta.precio, auth.uid())
    returning * into v_resultado;
  else
    -- Pendiente o rechazada y nunca enviada: se corrigen los datos del cliente.
    update public.comprobantes set
      clase = v_clase, cbte_tipo = case v_clase when 'A' then 1 else 6 end,
      ambiente = v_config.ambiente, cuit_emisor = v_config.cuit, punto_venta = v_config.punto_venta,
      doc_tipo = p_doc_tipo, doc_nro = p_doc_nro, receptor_nombre = v_nombre,
      condicion_iva_receptor_id = v_condicion.id, estado = 'pendiente', mensaje = null,
      actualizado_en = now()
    where id = v_actual.id
    returning * into v_resultado;
  end if;
  return v_resultado;
end;
$$;

-- Verifica que quien llama puede pedir la emisión de un comprobante (lo usa la Edge Function con el
-- JWT del usuario antes de tomarlo con el service role). Facturas: admin, o el cajero si la venta es
-- de su turno abierto. Notas de crédito: solo admin.
create function public.puede_emitir_comprobante(p_comprobante_id bigint)
returns public.comprobantes
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_rol  public.rol_usuario := public._exigir_usuario();
  v_comp public.comprobantes;
begin
  select * into v_comp from public.comprobantes where id = p_comprobante_id;
  if v_comp.id is null then
    raise exception 'El comprobante no existe' using errcode = '22023';
  end if;
  if v_rol <> 'admin' then
    if v_comp.tipo = 'nota_credito' then
      raise exception 'Solo un administrador puede emitir notas de crédito' using errcode = '42501';
    end if;
    if not exists (
      select 1 from public.ventas v join public.turnos t on t.id = v.turno_id
      where v.id = v_comp.venta_id and t.usuario_id = auth.uid() and t.cerrado_en is null
    ) then
      raise exception 'Solo podés facturar las ventas de tu turno abierto' using errcode = '42501';
    end if;
  end if;
  if v_comp.estado = 'autorizado' then
    raise exception 'El comprobante ya está autorizado' using errcode = 'P0001';
  end if;
  if v_comp.estado = 'cancelado' then
    raise exception 'El comprobante está cancelado (la venta se anuló)' using errcode = 'P0001';
  end if;
  return v_comp;
end;
$$;

-- Toma el turno de emisión de un comprobante (service role). Un comprobante "procesando" hace más de
-- 2 minutos se considera abandonado (la función se cortó) y se puede retomar: su numero_intentado
-- obliga a reconciliar con FECompConsultar antes de pedir un número nuevo.
create function public._arca_tomar(p_comprobante_id bigint)
returns public.comprobantes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_config public.arca_configuracion := public._arca_config_lista();
  v_comp   public.comprobantes;
begin
  select * into v_comp from public.comprobantes where id = p_comprobante_id for update;
  if v_comp.id is null then
    raise exception 'El comprobante no existe' using errcode = '22023';
  end if;
  if v_comp.estado in ('autorizado', 'cancelado') then
    raise exception 'El comprobante ya está %', v_comp.estado using errcode = 'P0001';
  end if;
  if v_comp.estado = 'procesando' and v_comp.procesando_desde > now() - interval '2 minutes' then
    raise exception 'El comprobante se está emitiendo en este momento: esperá unos segundos'
      using errcode = 'P0001';
  end if;

  if v_comp.numero_intentado is null then
    if v_comp.tipo = 'factura' then
      -- Todavía no se envió nada: se emite con la configuración vigente.
      v_comp.ambiente := v_config.ambiente;
      v_comp.cuit_emisor := v_config.cuit;
      v_comp.punto_venta := v_config.punto_venta;
    elsif (v_comp.ambiente, v_comp.cuit_emisor) is distinct from (v_config.ambiente, v_config.cuit) then
      raise exception 'La factura original se emitió en % con el CUIT %: la nota de crédito tiene que emitirse con esa misma configuración',
        v_comp.ambiente, v_comp.cuit_emisor using errcode = 'P0001';
    end if;
  elsif (v_comp.ambiente, v_comp.cuit_emisor) is distinct from (v_config.ambiente, v_config.cuit) then
    raise exception 'Este comprobante quedó a confirmar en % con el CUIT %: volvé a esa configuración para reconciliarlo',
      v_comp.ambiente, v_comp.cuit_emisor using errcode = 'P0001';
  end if;

  begin
    update public.comprobantes set
      ambiente = v_comp.ambiente, cuit_emisor = v_comp.cuit_emisor, punto_venta = v_comp.punto_venta,
      estado = 'procesando', procesando_desde = now(), intentos = intentos + 1, actualizado_en = now()
    where id = v_comp.id
    returning * into v_comp;
  exception when unique_violation then
    raise exception 'Hay otro comprobante del mismo tipo emitiéndose: probá de nuevo en unos segundos'
      using errcode = 'P0001';
  end;
  return v_comp;
end;
$$;

-- Antes de llamar a FECAESolicitar se guarda el número y la fecha que se van a pedir: si la
-- respuesta no llega, el próximo intento reconcilia ese número con FECompConsultar.
create function public._arca_registrar_numero(p_comprobante_id bigint, p_numero bigint, p_fecha date)
returns public.comprobantes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_comp public.comprobantes;
begin
  update public.comprobantes
  set numero_intentado = p_numero, fecha = p_fecha, actualizado_en = now()
  where id = p_comprobante_id and estado = 'procesando'
  returning * into v_comp;
  if v_comp.id is null then
    raise exception 'El comprobante no está en emisión' using errcode = 'P0001';
  end if;
  return v_comp;
end;
$$;

create function public._arca_autorizar(
  p_comprobante_id bigint, p_numero bigint, p_fecha date, p_cae text, p_cae_vencimiento date,
  p_mensaje text default null
)
returns public.comprobantes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_comp public.comprobantes;
begin
  update public.comprobantes set
    estado = 'autorizado', numero = p_numero, numero_intentado = null, fecha = p_fecha,
    cae = p_cae, cae_vencimiento = p_cae_vencimiento, mensaje = left(p_mensaje, 2000),
    procesando_desde = null, autorizado_en = now(), actualizado_en = now()
  where id = p_comprobante_id and estado = 'procesando'
  returning * into v_comp;
  if v_comp.id is null then
    raise exception 'El comprobante no está en emisión' using errcode = 'P0001';
  end if;
  return v_comp;
end;
$$;

-- ARCA rechazó el comprobante (Resultado R): el número no se consumió.
create function public._arca_rechazar(p_comprobante_id bigint, p_mensaje text)
returns public.comprobantes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_comp public.comprobantes;
begin
  update public.comprobantes set
    estado = 'rechazado', numero_intentado = null, fecha = null, mensaje = left(p_mensaje, 2000),
    procesando_desde = null, actualizado_en = now()
  where id = p_comprobante_id and estado = 'procesando'
  returning * into v_comp;
  if v_comp.id is null then
    raise exception 'El comprobante no está en emisión' using errcode = 'P0001';
  end if;
  return v_comp;
end;
$$;

-- Error de comunicación (o de autenticación) sin resultado de ARCA: vuelve a pendiente. Si se
-- llegó a registrar un número, queda para reconciliar.
create function public._arca_liberar(p_comprobante_id bigint, p_mensaje text)
returns public.comprobantes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_comp public.comprobantes;
begin
  update public.comprobantes set
    estado = 'pendiente', mensaje = left(p_mensaje, 2000), procesando_desde = null,
    fecha = case when numero_intentado is null then null else fecha end, actualizado_en = now()
  where id = p_comprobante_id and estado = 'procesando'
  returning * into v_comp;
  if v_comp.id is null then
    raise exception 'El comprobante no está en emisión' using errcode = 'P0001';
  end if;
  return v_comp;
end;
$$;

-- Reconciliación: el número intentado no figura en ARCA, así que nunca se emitió. Se descarta y el
-- comprobante sigue en emisión para pedir un número nuevo.
create function public._arca_descartar_numero(p_comprobante_id bigint)
returns public.comprobantes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_comp public.comprobantes;
begin
  update public.comprobantes set numero_intentado = null, fecha = null, actualizado_en = now()
  where id = p_comprobante_id and estado = 'procesando'
  returning * into v_comp;
  if v_comp.id is null then
    raise exception 'El comprobante no está en emisión' using errcode = 'P0001';
  end if;
  return v_comp;
end;
$$;

create function public._arca_registrar_intento(
  p_comprobante_id bigint, p_operacion text, p_ambiente public.ambiente_arca, p_exito boolean,
  p_mensaje text, p_errores jsonb, p_observaciones jsonb, p_solicitud text, p_respuesta text,
  p_duracion_ms integer, p_usuario_id uuid
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.arca_intentos (comprobante_id, operacion, ambiente, exito, mensaje, errores,
    observaciones, solicitud, respuesta, duracion_ms, usuario_id)
  values (p_comprobante_id, p_operacion, p_ambiente, p_exito, left(p_mensaje, 2000),
    coalesce(p_errores, '[]'), coalesce(p_observaciones, '[]'), left(p_solicitud, 100000),
    left(p_respuesta, 100000), greatest(p_duracion_ms, 0), p_usuario_id)
$$;

-- Reemplaza la tabla de condiciones con lo que devolvió ARCA: [{id, descripcion, clases: [..]}].
create function public._arca_actualizar_condiciones(p_condiciones jsonb)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cantidad integer;
begin
  if jsonb_typeof(p_condiciones) <> 'array' or jsonb_array_length(p_condiciones) = 0 then
    raise exception 'ARCA no devolvió condiciones frente al IVA' using errcode = '22023';
  end if;
  insert into public.arca_condiciones_iva (id, descripcion, clases, actualizado_en)
  select (c ->> 'id')::int, c ->> 'descripcion',
         array(select jsonb_array_elements_text(c -> 'clases')), now()
  from jsonb_array_elements(p_condiciones) c
  on conflict (id) do update
    set descripcion = excluded.descripcion, clases = excluded.clases, actualizado_en = now();
  get diagnostics v_cantidad = row_count;
  update public.arca_configuracion set condiciones_actualizadas_en = now();
  return v_cantidad;
end;
$$;

create function public._arca_token(p_ambiente public.ambiente_arca, p_cuit text)
returns public.arca_tokens
language sql
stable
security definer
set search_path = ''
as $$
  -- Margen de 10 minutos para no usar un ticket a punto de vencer.
  select * from public.arca_tokens
  where ambiente = p_ambiente and cuit = p_cuit and expira > now() + interval '10 minutes'
$$;

create function public._arca_guardar_token(
  p_ambiente public.ambiente_arca, p_cuit text, p_token text, p_firma text, p_expira timestamptz
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.arca_tokens (ambiente, cuit, token, firma, expira)
  values (p_ambiente, p_cuit, p_token, p_firma, p_expira)
  on conflict (ambiente, cuit) do update
    set token = excluded.token, firma = excluded.firma, expira = excluded.expira
$$;

-- Certificado y clave en Vault (los sube el admin por la Edge Function, que valida que se
-- correspondan y extrae el CUIT y el vencimiento).
create function public._arca_guardar_credenciales(
  p_certificado text, p_clave text, p_cuit text, p_sujeto text, p_vence timestamptz,
  p_usuario_id uuid
)
returns public.arca_configuracion
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_config public.arca_configuracion;
begin
  select * into v_config from public.arca_configuracion for update;
  if v_config.certificado_secreto_id is null then
    v_config.certificado_secreto_id := vault.create_secret(p_certificado, 'arca_certificado',
      'Certificado X.509 de ARCA (WSAA)');
    v_config.clave_secreto_id := vault.create_secret(p_clave, 'arca_clave',
      'Clave privada del certificado de ARCA');
  else
    perform vault.update_secret(v_config.certificado_secreto_id, p_certificado);
    perform vault.update_secret(v_config.clave_secreto_id, p_clave);
  end if;
  update public.arca_configuracion set
    certificado_secreto_id = v_config.certificado_secreto_id,
    clave_secreto_id = v_config.clave_secreto_id,
    certificado_cuit = p_cuit, certificado_sujeto = left(p_sujeto, 500),
    certificado_vence = p_vence, certificado_cargado_en = now(), actualizado_por = p_usuario_id
  returning * into v_config;
  -- Un certificado nuevo invalida los tickets de acceso anteriores.
  delete from public.arca_tokens where true;
  return v_config;
end;
$$;

create function public._arca_credenciales(out certificado text, out clave text)
language sql
stable
security definer
set search_path = ''
as $$
  select
    (select decrypted_secret from vault.decrypted_secrets where id = c.certificado_secreto_id),
    (select decrypted_secret from vault.decrypted_secrets where id = c.clave_secreto_id)
  from public.arca_configuracion c
$$;

-- ---------------------------------------------------------------------------------------------
-- Anular una venta facturada: nota de crédito automática (pendiente de emitir)
-- ---------------------------------------------------------------------------------------------
create or replace function public.anular_venta(p_venta_id bigint, p_motivo text)
returns public.ventas
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_venta   public.ventas;
  v_motivo  text;
  v_factura public.comprobantes;
begin
  perform public._exigir_admin();
  v_motivo := public._texto_obligatorio(p_motivo, 'El motivo es obligatorio');

  select * into v_venta from public.ventas where id = p_venta_id for update;
  if v_venta.id is null then
    raise exception 'La venta no existe' using errcode = '22023';
  end if;
  if v_venta.anulada then
    raise exception 'La venta ya estaba anulada' using errcode = 'P0001';
  end if;

  select * into v_factura from public.comprobantes
  where venta_id = p_venta_id and tipo = 'factura' for update;
  if v_factura.estado = 'procesando' or v_factura.numero_intentado is not null then
    raise exception 'La factura de esta venta se envió a ARCA y falta confirmar el resultado: reintentá la emisión y después anulá la venta'
      using errcode = 'P0001';
  end if;

  update public.ventas
  set anulada = true, anulada_motivo = v_motivo, anulada_por = auth.uid(), anulada_en = now()
  where id = p_venta_id
  returning * into v_venta;

  if v_venta.medio_pago = 'efectivo' and v_venta.precio > 0 then
    perform public._mover_efectivo('anulacion_venta', -v_venta.precio,
      'Anulación de venta #' || v_venta.id || ': ' || v_motivo, null, v_venta.id, null);
  end if;

  if v_factura.estado = 'autorizado' then
    insert into public.comprobantes (
      venta_id, tipo, asociado_id, clase, cbte_tipo, ambiente, cuit_emisor, punto_venta,
      fecha_servicio, doc_tipo, doc_nro, receptor_nombre, condicion_iva_receptor_id,
      neto, iva, total, creado_por)
    values (
      v_venta.id, 'nota_credito', v_factura.id, v_factura.clase,
      case v_factura.clase when 'A' then 3 else 8 end, v_factura.ambiente, v_factura.cuit_emisor,
      v_factura.punto_venta, v_factura.fecha_servicio, v_factura.doc_tipo, v_factura.doc_nro,
      v_factura.receptor_nombre, v_factura.condicion_iva_receptor_id,
      v_factura.neto, v_factura.iva, v_factura.total, auth.uid());
  elsif v_factura.id is not null then
    -- Nunca llegó a ARCA: no hay nada que compensar.
    update public.comprobantes
    set estado = 'cancelado', mensaje = 'Venta anulada antes de facturarse', actualizado_en = now()
    where id = v_factura.id;
  end if;

  return v_venta;
end;
$$;

-- ---------------------------------------------------------------------------------------------
-- Vista para la UI: comprobante con su venta, el asociado y el QR (RG 4291, especificación ARCA)
-- ---------------------------------------------------------------------------------------------
create view public.v_comprobantes
with (security_invoker = true)
as
select
  c.id, c.venta_id, v.turno_id, c.tipo, c.asociado_id, c.clase, c.cbte_tipo, c.ambiente,
  c.cuit_emisor, c.punto_venta, c.numero, c.estado, c.fecha, c.fecha_servicio, c.doc_tipo,
  c.doc_nro, c.receptor_nombre, c.condicion_iva_receptor_id, ci.descripcion as condicion_iva_receptor,
  c.neto, c.iva, c.total, c.cae, c.cae_vencimiento, c.mensaje, c.intentos,
  (c.numero_intentado is not null) as a_reconciliar, c.creado_en, c.autorizado_en,
  v.servicio_nombre, v.patente,
  a.cbte_tipo as asociado_cbte_tipo, a.punto_venta as asociado_punto_venta,
  a.numero as asociado_numero, a.fecha as asociado_fecha,
  case when c.estado = 'autorizado' then
    'https://www.arca.gob.ar/fe/qr/?p=' || replace(encode(convert_to(jsonb_build_object(
      'ver', 1,
      'fecha', to_char(c.fecha, 'YYYY-MM-DD'),
      'cuit', c.cuit_emisor::bigint,
      'ptoVta', c.punto_venta,
      'tipoCmp', c.cbte_tipo,
      'nroCmp', c.numero,
      'importe', c.total,
      'moneda', 'PES',
      'ctz', 1,
      'tipoDocRec', c.doc_tipo,
      'nroDocRec', c.doc_nro,
      'tipoCodAut', 'E',
      'codAut', c.cae::bigint
    )::text, 'UTF8'), 'base64'), E'\n', '')
  end as qr_url
from public.comprobantes c
join public.ventas v on v.id = c.venta_id
join public.arca_condiciones_iva ci on ci.id = c.condicion_iva_receptor_id
left join public.comprobantes a on a.id = c.asociado_id;

-- ---------------------------------------------------------------------------------------------
-- Seguridad
-- ---------------------------------------------------------------------------------------------
alter table public.arca_configuracion   enable row level security;
alter table public.arca_condiciones_iva enable row level security;
alter table public.arca_tokens          enable row level security;
alter table public.comprobantes         enable row level security;
alter table public.arca_intentos        enable row level security;

-- Datos del emisor: los imprime cualquiera que factura. Los ids de Vault, nunca.
grant select (id, cuit, razon_social, domicilio, inicio_actividades, iibb, punto_venta, ambiente,
  tope_identificacion, certificado_cuit, certificado_sujeto, certificado_vence,
  certificado_cargado_en, condiciones_actualizadas_en, actualizado_en)
  on public.arca_configuracion to authenticated;
grant update (cuit, razon_social, domicilio, inicio_actividades, iibb, punto_venta, ambiente,
  tope_identificacion)
  on public.arca_configuracion to authenticated;
create policy "usuarios activos leen la configuracion de arca" on public.arca_configuracion
  for select to authenticated using ((select public.rol_actual()) is not null);
create policy "admin edita la configuracion de arca" on public.arca_configuracion
  for update to authenticated using ((select public.es_admin())) with check ((select public.es_admin()));

grant select on public.arca_condiciones_iva to authenticated;
create policy "usuarios activos leen condiciones de iva" on public.arca_condiciones_iva
  for select to authenticated using ((select public.rol_actual()) is not null);

-- arca_tokens: sin grants ni políticas para authenticated (solo service role).

grant select on public.comprobantes, public.v_comprobantes to authenticated;
create policy "comprobantes de ventas propias o admin" on public.comprobantes
  for select to authenticated
  using ((select public.es_admin())
         or ((select public.rol_actual()) is not null and exists (
           select 1 from public.ventas v
           where v.id = comprobantes.venta_id and v.usuario_id = (select auth.uid()))));

grant select on public.arca_intentos to authenticated;
create policy "admin lee el log de arca" on public.arca_intentos
  for select to authenticated using ((select public.es_admin()));

-- cuit_valido la usan los CHECK de tablas que el admin edita: necesita EXECUTE.
grant execute on function
  public.cuit_valido(text),
  public.preparar_factura(bigint, integer, smallint, bigint, text),
  public.puede_emitir_comprobante(bigint)
to authenticated;

-- Service role (Edge Function `arca`): funciones internas y lectura de lo necesario para emitir.
grant execute on function
  public._arca_config_lista(),
  public._arca_tomar(bigint),
  public._arca_registrar_numero(bigint, bigint, date),
  public._arca_autorizar(bigint, bigint, date, text, date, text),
  public._arca_rechazar(bigint, text),
  public._arca_liberar(bigint, text),
  public._arca_descartar_numero(bigint),
  public._arca_registrar_intento(bigint, text, public.ambiente_arca, boolean, text, jsonb, jsonb,
    text, text, integer, uuid),
  public._arca_actualizar_condiciones(jsonb),
  public._arca_token(public.ambiente_arca, text),
  public._arca_guardar_token(public.ambiente_arca, text, text, text, timestamptz),
  public._arca_guardar_credenciales(text, text, text, text, timestamptz, uuid),
  public._arca_credenciales()
to service_role;
grant select on public.arca_configuracion, public.arca_condiciones_iva, public.comprobantes,
  public.v_comprobantes, public.ventas
to service_role;

-- ---------------------------------------------------------------------
-- 20261120000024_arca_safeupdate.sql
-- ---------------------------------------------------------------------
-- Corrige dos funciones de la migración 023 que actualizaban la fila única de
-- arca_configuracion con un UPDATE sin WHERE. En Supabase, las sesiones de la API cargan
-- pg-safeupdate, que rechaza todo UPDATE/DELETE sin WHERE ("UPDATE requires a WHERE clause"):
-- subir el certificado y actualizar las condiciones de IVA fallaban desde la Edge Function.

create or replace function public._arca_actualizar_condiciones(p_condiciones jsonb)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cantidad integer;
begin
  if jsonb_typeof(p_condiciones) <> 'array' or jsonb_array_length(p_condiciones) = 0 then
    raise exception 'ARCA no devolvió condiciones frente al IVA' using errcode = '22023';
  end if;
  insert into public.arca_condiciones_iva (id, descripcion, clases, actualizado_en)
  select (c ->> 'id')::int, c ->> 'descripcion',
         array(select jsonb_array_elements_text(c -> 'clases')), now()
  from jsonb_array_elements(p_condiciones) c
  on conflict (id) do update
    set descripcion = excluded.descripcion, clases = excluded.clases, actualizado_en = now();
  get diagnostics v_cantidad = row_count;
  update public.arca_configuracion set condiciones_actualizadas_en = now() where id;
  return v_cantidad;
end;
$$;

create or replace function public._arca_guardar_credenciales(
  p_certificado text, p_clave text, p_cuit text, p_sujeto text, p_vence timestamptz,
  p_usuario_id uuid
)
returns public.arca_configuracion
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_config public.arca_configuracion;
begin
  select * into v_config from public.arca_configuracion where id for update;
  if v_config.certificado_secreto_id is null then
    v_config.certificado_secreto_id := vault.create_secret(p_certificado, 'arca_certificado',
      'Certificado X.509 de ARCA (WSAA)');
    v_config.clave_secreto_id := vault.create_secret(p_clave, 'arca_clave',
      'Clave privada del certificado de ARCA');
  else
    perform vault.update_secret(v_config.certificado_secreto_id, p_certificado);
    perform vault.update_secret(v_config.clave_secreto_id, p_clave);
  end if;
  update public.arca_configuracion set
    certificado_secreto_id = v_config.certificado_secreto_id,
    clave_secreto_id = v_config.clave_secreto_id,
    certificado_cuit = p_cuit, certificado_sujeto = left(p_sujeto, 500),
    certificado_vence = p_vence, certificado_cargado_en = now(), actualizado_por = p_usuario_id
  where id
  returning * into v_config;
  -- Un certificado nuevo invalida los tickets de acceso anteriores.
  delete from public.arca_tokens where true;
  return v_config;
end;
$$;

-- ---------------------------------------------------------------------
-- 20261120000025_arca_emision_segura.sql
-- ---------------------------------------------------------------------
-- Emisión ARCA más segura (auditoría de seguridad y revisión de la fase 4b, 2026-11-20).
--
-- 1. Numeración reservada mientras haya un número sin confirmar: antes solo se impedía emitir dos
--    comprobantes a la vez ("procesando"). Si una emisión quedaba "a confirmar" (número N enviado
--    sin respuesta), otro comprobante del mismo punto de venta y tipo podía recibir N; al
--    reconciliar, el primero tomaba como propio el N del otro y quedaba trabado para siempre.
--    Ahora nadie más emite en ese punto de venta y tipo hasta reconciliar el pendiente.
-- 2. Toma con identificador: cada `_arca_tomar` genera `toma` y todas las funciones que cierran la
--    emisión lo exigen. Una ejecución vieja (que siguió viva después de que otra retomó el
--    comprobante) ya no puede pisar el estado. El plazo para retomar una emisión "abandonada" pasa
--    de 2 a 10 minutos: por encima del tiempo máximo de una Edge Function.
-- 3. Foto del emisor: razón social, domicilio, IIBB e inicio de actividades quedan guardados en el
--    comprobante al enviarlo, así la reimpresión muestra lo que se autorizó aunque cambie la
--    configuración.
-- 4. El cajero no puede reintentar en ráfaga: 5 segundos entre intentos del mismo comprobante.

-- ---------------------------------------------------------------------------------- columnas
alter table public.comprobantes
  add column toma uuid,
  add column tomado_en timestamptz,
  add column emisor_razon_social text check (char_length(emisor_razon_social) <= 200),
  add column emisor_domicilio text check (char_length(emisor_domicilio) <= 300),
  add column emisor_iibb text check (char_length(emisor_iibb) <= 50),
  add column emisor_inicio_actividades date;

-- Una emisión en curso al aplicar la migración es una emisión cortada: vuelve a pendiente (si tenía
-- número, lo conserva para reconciliar).
update public.comprobantes set estado = 'pendiente', procesando_desde = null
where estado = 'procesando';

alter table public.comprobantes
  add constraint comprobantes_toma_en_emision check ((estado = 'procesando') = (toma is not null));

-- Los comprobantes ya enviados toman la configuración actual (lo más cercano que hay).
update public.comprobantes c set
  emisor_razon_social = a.razon_social, emisor_domicilio = a.domicilio, emisor_iibb = a.iibb,
  emisor_inicio_actividades = a.inicio_actividades
from public.arca_configuracion a
where a.id and (c.estado = 'autorizado' or c.numero_intentado is not null);

-- Numeración reservada (punto 1): reemplaza al índice de "un solo procesando".
drop index public.comprobantes_un_procesando;
create unique index comprobantes_numeracion_reservada on public.comprobantes
  (ambiente, cuit_emisor, punto_venta, cbte_tipo)
  where estado = 'procesando' or numero_intentado is not null;

-- ---------------------------------------------------------------------- permisos de emisión
create or replace function public.puede_emitir_comprobante(p_comprobante_id bigint)
returns public.comprobantes
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_rol  public.rol_usuario := public._exigir_usuario();
  v_comp public.comprobantes;
begin
  select * into v_comp from public.comprobantes where id = p_comprobante_id;
  if v_comp.id is null then
    raise exception 'El comprobante no existe' using errcode = '22023';
  end if;
  if v_rol <> 'admin' then
    if v_comp.tipo = 'nota_credito' then
      raise exception 'Solo un administrador puede emitir notas de crédito' using errcode = '42501';
    end if;
    if not exists (
      select 1 from public.ventas v join public.turnos t on t.id = v.turno_id
      where v.id = v_comp.venta_id and t.usuario_id = auth.uid() and t.cerrado_en is null
    ) then
      raise exception 'Solo podés facturar las ventas de tu turno abierto' using errcode = '42501';
    end if;
  end if;
  if v_comp.estado = 'autorizado' then
    raise exception 'El comprobante ya está autorizado' using errcode = 'P0001';
  end if;
  if v_comp.estado = 'cancelado' then
    raise exception 'El comprobante está cancelado (la venta se anuló)' using errcode = 'P0001';
  end if;
  -- El cajero no reintenta en ráfaga (punto 4).
  if v_rol <> 'admin' and v_comp.tomado_en > now() - interval '5 seconds' then
    raise exception 'Esperá unos segundos antes de volver a intentar' using errcode = 'P0001';
  end if;
  return v_comp;
end;
$$;

-- ------------------------------------------------------------------------------------- tomar
create or replace function public._arca_tomar(p_comprobante_id bigint)
returns public.comprobantes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_config public.arca_configuracion := public._arca_config_lista();
  v_comp   public.comprobantes;
  v_otro   public.comprobantes;
begin
  select * into v_comp from public.comprobantes where id = p_comprobante_id for update;
  if v_comp.id is null then
    raise exception 'El comprobante no existe' using errcode = '22023';
  end if;
  if v_comp.estado in ('autorizado', 'cancelado') then
    raise exception 'El comprobante ya está %', v_comp.estado using errcode = 'P0001';
  end if;
  if v_comp.estado = 'procesando' and v_comp.procesando_desde > now() - interval '10 minutes' then
    raise exception 'El comprobante se está emitiendo en este momento: esperá unos segundos'
      using errcode = 'P0001';
  end if;

  if v_comp.numero_intentado is null then
    if v_comp.tipo = 'factura' then
      -- Todavía no se envió nada: se emite con la configuración vigente.
      v_comp.ambiente := v_config.ambiente;
      v_comp.cuit_emisor := v_config.cuit;
      v_comp.punto_venta := v_config.punto_venta;
    elsif (v_comp.ambiente, v_comp.cuit_emisor) is distinct from (v_config.ambiente, v_config.cuit) then
      raise exception 'La factura original se emitió en % con el CUIT %: la nota de crédito tiene que emitirse con esa misma configuración',
        v_comp.ambiente, v_comp.cuit_emisor using errcode = 'P0001';
    end if;
    -- Foto del emisor con la que se envía (punto 3).
    v_comp.emisor_razon_social := v_config.razon_social;
    v_comp.emisor_domicilio := v_config.domicilio;
    v_comp.emisor_iibb := v_config.iibb;
    v_comp.emisor_inicio_actividades := v_config.inicio_actividades;
  elsif (v_comp.ambiente, v_comp.cuit_emisor) is distinct from (v_config.ambiente, v_config.cuit) then
    raise exception 'Este comprobante quedó a confirmar en % con el CUIT %: volvé a esa configuración para reconciliarlo',
      v_comp.ambiente, v_comp.cuit_emisor using errcode = 'P0001';
  end if;

  -- Otro comprobante del mismo punto de venta y tipo emitiéndose o a confirmar (punto 1).
  select * into v_otro from public.comprobantes
  where id <> v_comp.id and ambiente = v_comp.ambiente and cuit_emisor = v_comp.cuit_emisor
    and punto_venta = v_comp.punto_venta and cbte_tipo = v_comp.cbte_tipo
    and (estado = 'procesando' or numero_intentado is not null)
  limit 1;
  if v_otro.id is not null then
    if v_otro.numero_intentado is not null and v_otro.estado <> 'procesando' then
      raise exception 'La % de la venta N° % quedó a confirmar con ARCA: reintentala primero (hasta confirmarla no se puede emitir otra del mismo tipo)',
        case v_otro.tipo when 'factura' then 'factura' else 'nota de crédito' end, v_otro.venta_id
        using errcode = 'P0001';
    end if;
    raise exception 'Hay otro comprobante del mismo tipo emitiéndose: probá de nuevo en unos segundos'
      using errcode = 'P0001';
  end if;

  begin
    update public.comprobantes set
      ambiente = v_comp.ambiente, cuit_emisor = v_comp.cuit_emisor, punto_venta = v_comp.punto_venta,
      emisor_razon_social = v_comp.emisor_razon_social, emisor_domicilio = v_comp.emisor_domicilio,
      emisor_iibb = v_comp.emisor_iibb, emisor_inicio_actividades = v_comp.emisor_inicio_actividades,
      estado = 'procesando', procesando_desde = now(), toma = gen_random_uuid(), tomado_en = now(),
      intentos = intentos + 1, actualizado_en = now()
    where id = v_comp.id
    returning * into v_comp;
  exception when unique_violation then
    -- Carrera con otra toma simultánea del mismo punto de venta y tipo.
    raise exception 'Hay otro comprobante del mismo tipo emitiéndose: probá de nuevo en unos segundos'
      using errcode = 'P0001';
  end;
  return v_comp;
end;
$$;

-- -------------------------------------------- funciones de cierre: exigen la toma vigente (punto 2)
drop function public._arca_registrar_numero(bigint, bigint, date);
drop function public._arca_autorizar(bigint, bigint, date, text, date, text);
drop function public._arca_rechazar(bigint, text);
drop function public._arca_liberar(bigint, text);
drop function public._arca_descartar_numero(bigint);

-- Fila en emisión con esa toma, bloqueada; si no, la emisión ya no es de quien llama.
create function public._arca_en_emision(p_comprobante_id bigint, p_toma uuid)
returns public.comprobantes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_comp public.comprobantes;
begin
  select * into v_comp from public.comprobantes
  where id = p_comprobante_id and estado = 'procesando' and toma = p_toma
  for update;
  if v_comp.id is null then
    raise exception 'El comprobante ya no está en esta emisión (otra la retomó o terminó)'
      using errcode = 'P0001';
  end if;
  return v_comp;
end;
$$;

-- Antes de llamar a FECAESolicitar se guarda el número y la fecha que se van a pedir: si la
-- respuesta no llega, el próximo intento reconcilia ese número con FECompConsultar.
create function public._arca_registrar_numero(
  p_comprobante_id bigint, p_toma uuid, p_numero bigint, p_fecha date
)
returns public.comprobantes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_comp public.comprobantes;
begin
  perform public._arca_en_emision(p_comprobante_id, p_toma);
  update public.comprobantes
  set numero_intentado = p_numero, fecha = p_fecha, actualizado_en = now()
  where id = p_comprobante_id
  returning * into v_comp;
  return v_comp;
end;
$$;

create function public._arca_autorizar(
  p_comprobante_id bigint, p_toma uuid, p_numero bigint, p_fecha date, p_cae text,
  p_cae_vencimiento date, p_mensaje text default null
)
returns public.comprobantes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_comp public.comprobantes;
begin
  perform public._arca_en_emision(p_comprobante_id, p_toma);
  begin
    update public.comprobantes set
      estado = 'autorizado', numero = p_numero, numero_intentado = null, fecha = p_fecha,
      cae = p_cae, cae_vencimiento = p_cae_vencimiento, mensaje = left(p_mensaje, 2000),
      procesando_desde = null, toma = null, autorizado_en = now(), actualizado_en = now()
    where id = p_comprobante_id
    returning * into v_comp;
  exception when unique_violation then
    -- Ese número ya es de otro comprobante del sistema: nunca se asigna dos veces.
    raise exception 'El número % ya pertenece a otro comprobante: revisá el log de ARCA', p_numero
      using errcode = 'P0001';
  end;
  return v_comp;
end;
$$;

-- ARCA rechazó el comprobante (Resultado R): el número no se consumió.
create function public._arca_rechazar(p_comprobante_id bigint, p_toma uuid, p_mensaje text)
returns public.comprobantes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_comp public.comprobantes;
begin
  perform public._arca_en_emision(p_comprobante_id, p_toma);
  update public.comprobantes set
    estado = 'rechazado', numero_intentado = null, fecha = null, mensaje = left(p_mensaje, 2000),
    procesando_desde = null, toma = null, actualizado_en = now()
  where id = p_comprobante_id
  returning * into v_comp;
  return v_comp;
end;
$$;

-- Error de comunicación (o de autenticación) sin resultado de ARCA: vuelve a pendiente. Si se
-- llegó a registrar un número, queda para reconciliar (y reservado, punto 1).
create function public._arca_liberar(p_comprobante_id bigint, p_toma uuid, p_mensaje text)
returns public.comprobantes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_comp public.comprobantes;
begin
  perform public._arca_en_emision(p_comprobante_id, p_toma);
  update public.comprobantes set
    estado = 'pendiente', mensaje = left(p_mensaje, 2000), procesando_desde = null, toma = null,
    fecha = case when numero_intentado is null then null else fecha end, actualizado_en = now()
  where id = p_comprobante_id
  returning * into v_comp;
  return v_comp;
end;
$$;

-- Reconciliación: el número intentado no figura en ARCA, así que nunca se emitió. Se descarta y el
-- comprobante sigue en emisión para pedir un número nuevo.
create function public._arca_descartar_numero(p_comprobante_id bigint, p_toma uuid)
returns public.comprobantes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_comp public.comprobantes;
begin
  perform public._arca_en_emision(p_comprobante_id, p_toma);
  update public.comprobantes set numero_intentado = null, fecha = null, actualizado_en = now()
  where id = p_comprobante_id
  returning * into v_comp;
  return v_comp;
end;
$$;

revoke all on function
  public._arca_en_emision(bigint, uuid),
  public._arca_registrar_numero(bigint, uuid, bigint, date),
  public._arca_autorizar(bigint, uuid, bigint, date, text, date, text),
  public._arca_rechazar(bigint, uuid, text),
  public._arca_liberar(bigint, uuid, text),
  public._arca_descartar_numero(bigint, uuid)
from public, anon, authenticated;
grant execute on function
  public._arca_en_emision(bigint, uuid),
  public._arca_registrar_numero(bigint, uuid, bigint, date),
  public._arca_autorizar(bigint, uuid, bigint, date, text, date, text),
  public._arca_rechazar(bigint, uuid, text),
  public._arca_liberar(bigint, uuid, text),
  public._arca_descartar_numero(bigint, uuid)
to service_role;

-- ---------------------------------------------------------------------------------- vista
-- Mismas columnas y al final la foto del emisor (create or replace solo permite agregar al final).
create or replace view public.v_comprobantes
with (security_invoker = true)
as
select
  c.id, c.venta_id, v.turno_id, c.tipo, c.asociado_id, c.clase, c.cbte_tipo, c.ambiente,
  c.cuit_emisor, c.punto_venta, c.numero, c.estado, c.fecha, c.fecha_servicio, c.doc_tipo,
  c.doc_nro, c.receptor_nombre, c.condicion_iva_receptor_id, ci.descripcion as condicion_iva_receptor,
  c.neto, c.iva, c.total, c.cae, c.cae_vencimiento, c.mensaje, c.intentos,
  (c.numero_intentado is not null) as a_reconciliar, c.creado_en, c.autorizado_en,
  v.servicio_nombre, v.patente,
  a.cbte_tipo as asociado_cbte_tipo, a.punto_venta as asociado_punto_venta,
  a.numero as asociado_numero, a.fecha as asociado_fecha,
  case when c.estado = 'autorizado' then
    'https://www.arca.gob.ar/fe/qr/?p=' || replace(encode(convert_to(jsonb_build_object(
      'ver', 1,
      'fecha', to_char(c.fecha, 'YYYY-MM-DD'),
      'cuit', c.cuit_emisor::bigint,
      'ptoVta', c.punto_venta,
      'tipoCmp', c.cbte_tipo,
      'nroCmp', c.numero,
      'importe', c.total,
      'moneda', 'PES',
      'ctz', 1,
      'tipoDocRec', c.doc_tipo,
      'nroDocRec', c.doc_nro,
      'tipoCodAut', 'E',
      'codAut', c.cae::bigint
    )::text, 'UTF8'), 'base64'), E'\n', '')
  end as qr_url,
  c.emisor_razon_social, c.emisor_domicilio, c.emisor_iibb, c.emisor_inicio_actividades
from public.comprobantes c
join public.ventas v on v.id = c.venta_id
join public.arca_condiciones_iva ci on ci.id = c.condicion_iva_receptor_id
left join public.comprobantes a on a.id = c.asociado_id;

-- ---------------------------------------------------------------------
-- 20261121000026_nombre_apellido_efectivo_admin.sql
-- ---------------------------------------------------------------------
-- Fase 5 (decisiones del negocio, 2026-11-21):
-- 1) Los usuarios tienen nombre y apellido por separado. `nombre_completo` (generada) es lo que
--    muestran las vistas. Los usuarios ya existentes se separan solos (la última palabra pasa a
--    apellido); los de una sola palabra (ej. el primer admin creado desde el Dashboard) quedan con
--    apellido NULL = "falta completar": la app lo marca y la Edge Function admin-usuarios exige
--    apellido al crear y al editar.
-- 2) El saldo de la caja de efectivo (cambio) es solo del admin: el cajero no lo lee ni lo deduce
--    del mensaje de error cuando un gasto en efectivo no alcanza. Al admin el mensaje le muestra
--    los montos en formato argentino.

-- 1) Nombre y apellido -----------------------------------------------------------------------

alter table public.perfiles
  add column apellido text
    constraint perfiles_apellido_check check (apellido is null or btrim(apellido) <> '')
    constraint perfiles_apellido_largo check (char_length(apellido) <= 100);

-- Separación de los existentes: "Juan Carlos Pérez" → nombre "Juan Carlos", apellido "Pérez".
update public.perfiles
set nombre   = btrim(regexp_replace(btrim(nombre), '\s+\S+$', '')),
    apellido = substring(btrim(nombre) from '\S+$')
where btrim(nombre) ~ '\s';

-- Espacios normalizados (como los nombres de catálogo).
update public.perfiles
set nombre = regexp_replace(btrim(nombre), '\s+', ' ', 'g')
where nombre <> regexp_replace(btrim(nombre), '\s+', ' ', 'g');

alter table public.perfiles
  add column nombre_completo text
    not null generated always as (btrim(nombre || ' ' || coalesce(apellido, ''))) stored;

grant select (apellido, nombre_completo) on public.perfiles to authenticated;

create or replace function public.tg_normalizar_perfil()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.nombre := regexp_replace(btrim(new.nombre), '\s+', ' ', 'g');
  new.apellido := nullif(regexp_replace(btrim(new.apellido), '\s+', ' ', 'g'), '');
  return new;
end;
$$;

create trigger perfiles_normalizar
  before insert or update of nombre, apellido on public.perfiles
  for each row execute function public.tg_normalizar_perfil();

revoke execute on function public.tg_normalizar_perfil() from public, anon, authenticated;

create or replace function public.tg_crear_perfil()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.perfiles (id, nombre, apellido, email, rol)
  values (
    new.id,
    coalesce(nullif(btrim(new.raw_user_meta_data ->> 'nombre'), ''), new.email, 'Sin nombre'),
    nullif(btrim(new.raw_user_meta_data ->> 'apellido'), ''),
    new.email,
    coalesce((new.raw_app_meta_data ->> 'rol')::public.rol_usuario, 'cajero')
  );
  return new;
end;
$$;

-- Vistas y funciones que muestran quién hizo algo: nombre y apellido.

create or replace view public.v_movimientos_caja
with (security_invoker = true) as
select
  'venta'::text as tipo,
  v.id,
  v.creado_en as fecha,
  public.fecha_local(v.creado_en) as fecha_local,
  v.turno_id,
  v.caja_id,
  c.nombre as caja_nombre,
  v.usuario_id,
  p.nombre_completo as usuario_nombre,
  v.servicio_nombre as concepto,
  cs.nombre as detalle,
  v.medio_pago::text as medio,
  v.precio as monto,
  v.patente,
  v.sin_stock,
  v.anulada,
  v.anulada_motivo as motivo_anulacion,
  null::text as nota,
  v.servicio_id,
  null::bigint as categoria_gasto_id
from public.ventas v
join public.cajas c on c.id = v.caja_id
left join public.perfiles p on p.id = v.usuario_id
left join public.categorias_servicio cs on cs.id = v.categoria_id
union all
select
  'gasto'::text as tipo,
  g.id,
  g.creado_en as fecha,
  public.fecha_local(g.creado_en) as fecha_local,
  g.turno_id,
  g.caja_id,
  c.nombre as caja_nombre,
  g.usuario_id,
  p.nombre_completo as usuario_nombre,
  sub.nombre as concepto,
  rubro.nombre as detalle,
  g.fuente::text as medio,
  - g.monto as monto,
  null::text as patente,
  false as sin_stock,
  g.anulado as anulada,
  g.anulado_motivo as motivo_anulacion,
  g.nota,
  null::bigint as servicio_id,
  g.categoria_id as categoria_gasto_id
from public.gastos g
left join public.cajas c on c.id = g.caja_id
left join public.perfiles p on p.id = g.usuario_id
join public.categorias_gasto sub on sub.id = g.categoria_id
left join public.categorias_gasto rubro on rubro.id = sub.padre_id;

create or replace view public.v_turnos
with (security_invoker = true) as
select
  t.id,
  t.caja_id,
  t.usuario_id,
  t.abierto_en,
  t.cerrado_en,
  t.observaciones,
  t.cantidad_ventas,
  t.total_efectivo,
  t.total_transferencia,
  t.total_tarjeta,
  t.total_gastos,
  c.nombre as caja_nombre,
  p.nombre_completo as usuario_nombre,
  t.cerrado_en is null as abierto,
  coalesce(v.cantidad, 0::bigint) as ventas_cantidad,
  coalesce(v.efectivo, 0::numeric)::numeric(14,2) as ventas_efectivo,
  coalesce(v.transferencia, 0::numeric)::numeric(14,2) as ventas_transferencia,
  coalesce(v.tarjeta, 0::numeric)::numeric(14,2) as ventas_tarjeta,
  coalesce(v.total, 0::numeric)::numeric(14,2) as ventas_total,
  coalesce(g.total, 0::numeric)::numeric(14,2) as gastos_total,
  (coalesce(v.total, 0::numeric) - coalesce(g.total, 0::numeric))::numeric(14,2) as neto
from public.turnos t
join public.cajas c on c.id = t.caja_id
left join public.perfiles p on p.id = t.usuario_id
left join lateral (
  select count(*) as cantidad,
         sum(ventas.precio) as total,
         sum(ventas.precio) filter (where ventas.medio_pago = 'efectivo') as efectivo,
         sum(ventas.precio) filter (where ventas.medio_pago = 'transferencia') as transferencia,
         sum(ventas.precio) filter (where ventas.medio_pago = 'tarjeta') as tarjeta
  from public.ventas
  where ventas.turno_id = t.id and not ventas.anulada
) v on true
left join lateral (
  select sum(gastos.monto) as total
  from public.gastos
  where gastos.turno_id = t.id and not gastos.anulado
) g on true;

create or replace view public.v_compras_certificado
with (security_invoker = true) as
select
  c.id,
  c.creado_en,
  c.certificado_id,
  cert.nombre as certificado,
  cert.unidad_compra,
  c.hojas / c.unidades as hojas_por_unidad,
  c.unidades,
  c.costo_unidad,
  c.hojas,
  c.costo_total,
  c.fuente,
  c.proveedor,
  u.nombre_completo as usuario,
  c.anulada,
  c.anulada_motivo,
  c.anulada_en,
  a.nombre_completo as anulada_por,
  c.reemplazada_por,
  coalesce(
    not c.anulada and cert.activo
    and m.id = (select max(m2.id) from public.movimientos_certificado m2
                where m2.certificado_id = c.certificado_id),
    false
  ) as editable
from public.compras_certificado c
join public.certificados cert on cert.id = c.certificado_id
join public.perfiles u on u.id = c.usuario_id
left join public.perfiles a on a.id = c.anulada_por
left join public.movimientos_certificado m
  on m.compra_id = c.id and m.tipo = 'compra'::public.tipo_mov_certificado;

create or replace function public.cajas_para_turno()
returns table (id bigint, nombre text, ocupada boolean, ocupada_por text)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_usuario();

  return query
  select c.id, c.nombre, t.id is not null, p.nombre_completo
  from public.cajas c
  left join public.turnos t on t.caja_id = c.id and t.cerrado_en is null
  left join public.perfiles p on p.id = t.usuario_id
  where c.activa
  order by c.nombre;
end;
$$;

-- 2) Caja de efectivo: saldo solo para el admin -------------------------------------------------

drop policy "usuarios activos leen saldo de efectivo" on public.caja_efectivo;
create policy "admin lee saldo de efectivo" on public.caja_efectivo
  for select to authenticated using ((select public.es_admin()));

-- El cajero no ve el saldo: si un gasto en efectivo no alcanza, el mensaje no dice cuánto hay.
create or replace function public._mover_efectivo(
  p_tipo     public.tipo_mov_efectivo,
  p_monto    numeric,
  p_nota     text default null,
  p_turno_id bigint default null,
  p_venta_id bigint default null,
  p_gasto_id bigint default null
)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_saldo numeric(12,2);
  v_id    bigint;
begin
  perform public._validar_monto(abs(p_monto), 'El monto');

  select saldo into v_saldo from public.caja_efectivo where id = 1 for update;

  if v_saldo + p_monto < 0 then
    if public.es_admin() then
      -- Formato argentino fijo (1.234,56): G/D de to_char dependen del lc_numeric del servidor.
      raise exception 'No hay suficiente efectivo en la caja de cambio (disponible: $%, necesario: $%)',
        translate(to_char(v_saldo, 'FM9,999,999,990.00'), ',.', '.,'),
        translate(to_char(-p_monto, 'FM9,999,999,990.00'), ',.', '.,')
        using errcode = 'P0001';
    end if;
    raise exception 'No hay suficiente efectivo en la caja de cambio para este gasto. Avisale al administrador'
      using errcode = 'P0001';
  end if;

  v_saldo := v_saldo + p_monto;
  update public.caja_efectivo set saldo = v_saldo, actualizado_en = now() where id = 1;

  insert into public.movimientos_efectivo
    (tipo, monto, saldo_resultante, nota, usuario_id, turno_id, venta_id, gasto_id)
  values
    (p_tipo, p_monto, v_saldo, p_nota, auth.uid(), p_turno_id, p_venta_id, p_gasto_id)
  returning id into v_id;

  return v_id;
end;
$$;

-- Libro de efectivo para la pantalla del admin: con quién hizo cada movimiento.
create view public.v_movimientos_efectivo
with (security_invoker = true) as
select
  m.id,
  m.creado_en,
  m.tipo,
  m.monto,
  m.saldo_resultante,
  m.nota,
  m.usuario_id,
  p.nombre_completo as usuario_nombre,
  m.turno_id,
  m.venta_id,
  m.gasto_id
from public.movimientos_efectivo m
left join public.perfiles p on p.id = m.usuario_id;

grant select on public.v_movimientos_efectivo to authenticated;

-- ---------------------------------------------------------------------
-- 20261121000027_turno_efectivo_inicial.sql
-- ---------------------------------------------------------------------
-- Efectivo por turno (decisiones del negocio, 2026-11-21):
-- * Solo el admin abre turnos: elige caja, cajero y el efectivo inicial para cambio (> 0), que sale de
--   la caja de efectivo general (`caja_efectivo`).
-- * Durante el turno, las ventas en efectivo y los gastos pagados en efectivo quedan en el cajón de
--   esa caja: no mueven la caja general. Un gasto en efectivo del turno solo se acepta si el cajón
--   alcanza.
-- * Al cerrar, efectivo inicial + ventas en efectivo − gastos en efectivo (sin anulados) vuelve a la
--   caja general y queda como foto en `turnos.efectivo_cierre`. Ese total lo ve solo el admin
--   (pantalla de Ventas); el cajero no ve totales.
-- * Los gastos del admin desde Gastos y las compras de certificados salen de la caja general y no se
--   cuelgan de ningún turno (antes tomaban el turno abierto de quien los cargaba).
-- * Además (revisión de la fase 5): un gasto no se carga en un rubro desactivado, y los nombres de
--   categorías de gasto se normalizan y son únicos sin distinguir mayúsculas dentro de su rubro.

do $$
begin
  if exists (select 1 from public.turnos where cerrado_en is null) then
    raise exception 'Hay turnos abiertos: cerralos antes de aplicar esta migración (cambia cómo se maneja el efectivo de los turnos)';
  end if;
end;
$$;

alter type public.tipo_mov_efectivo add value if not exists 'apertura_turno';
alter type public.tipo_mov_efectivo add value if not exists 'cierre_turno';

alter table public.turnos
  add column efectivo_inicial numeric(12,2)
    constraint turnos_efectivo_inicial_valido
      check (efectivo_inicial <> 'NaN'::numeric and efectivo_inicial > 0),
  add column efectivo_cierre numeric(12,2)
    constraint turnos_efectivo_cierre_valido
      check (efectivo_cierre <> 'NaN'::numeric and efectivo_cierre >= 0),
  add column abierto_por uuid references public.perfiles (id),
  -- Los turnos anteriores a esta migración (todos cerrados) no tienen efectivo inicial.
  add constraint turnos_abierto_con_efectivo
    check (cerrado_en is not null or efectivo_inicial is not null);

-- Efectivo que debería haber en el cajón del turno. Uso interno.
create function public._efectivo_en_caja(p_turno_id bigint)
returns numeric
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(t.efectivo_inicial, 0)
       + coalesce((select sum(v.precio) from public.ventas v
                   where v.turno_id = t.id and v.medio_pago = 'efectivo' and not v.anulada), 0)
       - coalesce((select sum(g.monto) from public.gastos g
                   where g.turno_id = t.id and g.fuente = 'efectivo' and not g.anulado), 0)
  from public.turnos t
  where t.id = p_turno_id
$$;

revoke execute on function public._efectivo_en_caja(bigint) from public, anon, authenticated;

-- Abrir turno: solo admin, para cualquier usuario activo (incluido él mismo). ---------------------

drop function public.abrir_turno(bigint);

create function public.abrir_turno(
  p_caja_id          bigint,
  p_usuario_id       uuid,
  p_efectivo_inicial numeric
)
returns public.turnos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_caja    public.cajas;
  v_usuario public.perfiles;
  v_turno   public.turnos;
begin
  perform public._exigir_admin();
  perform public._validar_monto(p_efectivo_inicial, 'El efectivo inicial');

  select * into v_caja from public.cajas where id = p_caja_id;
  if v_caja.id is null or not v_caja.activa then
    raise exception 'La caja no existe o está desactivada' using errcode = '22023';
  end if;
  select * into v_usuario from public.perfiles where id = p_usuario_id;
  if v_usuario.id is null or not v_usuario.activo then
    raise exception 'El usuario no existe o está desactivado' using errcode = '22023';
  end if;
  if exists (select 1 from public.turnos where usuario_id = p_usuario_id and cerrado_en is null) then
    raise exception '% ya tiene un turno abierto; cerralo antes de abrir otro', v_usuario.nombre_completo
      using errcode = 'P0001';
  end if;
  if exists (select 1 from public.turnos where caja_id = p_caja_id and cerrado_en is null) then
    raise exception 'La caja "%" ya tiene un turno abierto', v_caja.nombre using errcode = 'P0001';
  end if;

  begin
    insert into public.turnos (caja_id, usuario_id, efectivo_inicial, abierto_por)
    values (p_caja_id, p_usuario_id, p_efectivo_inicial, auth.uid())
    returning * into v_turno;
  exception when unique_violation then
    raise exception 'La caja "%" o el usuario acaban de recibir otro turno', v_caja.nombre
      using errcode = 'P0001';
  end;

  -- Sale de la caja general (si no alcanza, se rechaza y no se abre nada).
  perform public._mover_efectivo('apertura_turno', -p_efectivo_inicial,
    format('Efectivo inicial del turno #%s (%s, %s)', v_turno.id, v_caja.nombre, v_usuario.nombre_completo),
    v_turno.id);

  return v_turno;
end;
$$;

grant execute on function public.abrir_turno(bigint, uuid, numeric) to authenticated;

-- Cerrar turno: el efectivo del cajón vuelve a la caja general. -----------------------------------

create or replace function public.cerrar_turno(
  p_observaciones text default null,
  p_turno_id      bigint default null
)
returns public.turnos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rol      public.rol_usuario := public._exigir_usuario();
  v_turno    public.turnos;
  v_efectivo numeric(12,2);
begin
  if p_turno_id is null then
    select * into v_turno from public.turnos
    where usuario_id = auth.uid() and cerrado_en is null
    for update;
    if v_turno.id is null then
      raise exception 'No tenés un turno abierto' using errcode = 'P0001';
    end if;
  else
    select * into v_turno from public.turnos where id = p_turno_id for update;
    if v_turno.id is null then
      raise exception 'El turno no existe' using errcode = '22023';
    end if;
    if v_turno.usuario_id <> auth.uid() and v_rol <> 'admin' then
      raise exception 'Solo un administrador puede cerrar el turno de otro usuario' using errcode = '42501';
    end if;
    if v_turno.cerrado_en is not null then
      raise exception 'El turno ya estaba cerrado' using errcode = 'P0001';
    end if;
  end if;

  v_efectivo := public._efectivo_en_caja(v_turno.id);

  update public.turnos t
  set cerrado_en          = now(),
      observaciones       = nullif(btrim(p_observaciones), ''),
      cantidad_ventas     = r.cantidad,
      total_efectivo      = r.efectivo,
      total_transferencia = r.transferencia,
      total_tarjeta       = r.tarjeta,
      total_gastos        = r.gastos,
      efectivo_cierre     = v_efectivo
  from (
    select
      count(*) filter (where not v.anulada)                                         as cantidad,
      coalesce(sum(v.precio) filter (where not v.anulada and v.medio_pago = 'efectivo'), 0)      as efectivo,
      coalesce(sum(v.precio) filter (where not v.anulada and v.medio_pago = 'transferencia'), 0) as transferencia,
      coalesce(sum(v.precio) filter (where not v.anulada and v.medio_pago = 'tarjeta'), 0)       as tarjeta,
      (select coalesce(sum(g.monto), 0) from public.gastos g
        where g.turno_id = v_turno.id and not g.anulado)                            as gastos
    from public.ventas v
    where v.turno_id = v_turno.id
  ) r
  where t.id = v_turno.id
  returning t.* into v_turno;

  if v_efectivo > 0 then
    perform public._mover_efectivo('cierre_turno', v_efectivo,
      format('Cierre del turno #%s', v_turno.id), v_turno.id);
  end if;

  return v_turno;
end;
$$;

-- Ventas: el efectivo queda en el cajón del turno. -------------------------------------------------

create or replace function public.registrar_venta(
  p_servicio_id bigint,
  p_medio_pago  public.medio_pago,
  p_patente     text default null
)
returns public.ventas
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno    public.turnos;
  v_servicio public.servicios;
  v_cert     public.certificados;
  v_cert_id  bigint;
  v_venta    public.ventas;
  v_patente  text := nullif(upper(regexp_replace(coalesce(p_patente, ''), '\s', '', 'g')), '');
begin
  perform public._exigir_usuario();

  if p_medio_pago is null then
    raise exception 'Elegí un medio de pago' using errcode = '22023';
  end if;

  select * into v_turno from public.turnos
  where usuario_id = auth.uid() and cerrado_en is null
  for share;  -- serializa con cerrar_turno
  if v_turno.id is null then
    raise exception 'Necesitás un turno abierto para vender' using errcode = 'P0001';
  end if;

  select * into v_servicio from public.servicios where id = p_servicio_id;
  if v_servicio.id is null or not v_servicio.activo then
    raise exception 'El servicio no existe o está desactivado' using errcode = '22023';
  end if;
  if not exists (select 1 from public.categorias_servicio
                 where id = v_servicio.categoria_id and activa) then
    raise exception 'La categoría de este servicio está desactivada' using errcode = '22023';
  end if;

  insert into public.ventas
    (turno_id, caja_id, usuario_id, servicio_id, servicio_nombre, categoria_id,
     precio, medio_pago, patente)
  values
    (v_turno.id, v_turno.caja_id, auth.uid(), v_servicio.id, v_servicio.nombre, v_servicio.categoria_id,
     v_servicio.precio, p_medio_pago, v_patente)
  returning * into v_venta;

  if v_servicio.requiere_certificado then
    v_cert_id := public.certificado_para_servicio(v_servicio.id);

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

  -- El efectivo de la venta queda en el cajón: vuelve a la caja general al cerrar el turno.
  return v_venta;
end;
$$;

-- Anular venta: si el turno sigue abierto, sale del cajón; si ya cerró, de la caja general. -------

create or replace function public.anular_venta(p_venta_id bigint, p_motivo text)
returns public.ventas
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_venta   public.ventas;
  v_turno   public.turnos;
  v_motivo  text;
  v_factura public.comprobantes;
begin
  perform public._exigir_admin();
  v_motivo := public._texto_obligatorio(p_motivo, 'El motivo es obligatorio');

  select * into v_venta from public.ventas where id = p_venta_id;
  if v_venta.id is null then
    raise exception 'La venta no existe' using errcode = '22023';
  end if;
  -- El turno primero (mismo orden que cerrar_turno y los gastos): serializa el cálculo del cajón.
  select * into v_turno from public.turnos where id = v_venta.turno_id for update;
  select * into v_venta from public.ventas where id = p_venta_id for update;
  if v_venta.anulada then
    raise exception 'La venta ya estaba anulada' using errcode = 'P0001';
  end if;

  select * into v_factura from public.comprobantes
  where venta_id = p_venta_id and tipo = 'factura' for update;
  if v_factura.estado = 'procesando' or v_factura.numero_intentado is not null then
    raise exception 'La factura de esta venta se envió a ARCA y falta confirmar el resultado: reintentá la emisión y después anulá la venta'
      using errcode = 'P0001';
  end if;

  update public.ventas
  set anulada = true, anulada_motivo = v_motivo, anulada_por = auth.uid(), anulada_en = now()
  where id = p_venta_id
  returning * into v_venta;

  if v_venta.medio_pago = 'efectivo' and v_venta.precio > 0 then
    if v_turno.cerrado_en is null then
      if public._efectivo_en_caja(v_turno.id) < 0 then
        raise exception 'La caja del turno no tiene efectivo suficiente para devolver esta venta (en el cajón hay $%)',
          translate(to_char(public._efectivo_en_caja(v_turno.id) + v_venta.precio, 'FM9,999,999,990.00'), ',.', '.,')
          using errcode = 'P0001';
      end if;
    else
      perform public._mover_efectivo('anulacion_venta', -v_venta.precio,
        'Anulación de venta #' || v_venta.id || ': ' || v_motivo, null, v_venta.id, null);
    end if;
  end if;

  if v_factura.estado = 'autorizado' then
    insert into public.comprobantes (
      venta_id, tipo, asociado_id, clase, cbte_tipo, ambiente, cuit_emisor, punto_venta,
      fecha_servicio, doc_tipo, doc_nro, receptor_nombre, condicion_iva_receptor_id,
      neto, iva, total, creado_por)
    values (
      v_venta.id, 'nota_credito', v_factura.id, v_factura.clase,
      case v_factura.clase when 'A' then 3 else 8 end, v_factura.ambiente, v_factura.cuit_emisor,
      v_factura.punto_venta, v_factura.fecha_servicio, v_factura.doc_tipo, v_factura.doc_nro,
      v_factura.receptor_nombre, v_factura.condicion_iva_receptor_id,
      v_factura.neto, v_factura.iva, v_factura.total, auth.uid());
  elsif v_factura.id is not null then
    -- Nunca llegó a ARCA: no hay nada que compensar.
    update public.comprobantes
    set estado = 'cancelado', mensaje = 'Venta anulada antes de facturarse', actualizado_en = now()
    where id = v_factura.id;
  end if;

  return v_venta;
end;
$$;

-- Gastos: del turno (cajón) o de la caja general. ----------------------------------------------------

drop function public._insertar_gasto(bigint, numeric, public.fuente_fondos, text);

-- p_turno_id: turno abierto ya bloqueado por quien llama (el gasto sale del cajón), o NULL (caja
-- general, sin turno: gastos del admin y compras de certificados).
create function public._insertar_gasto(
  p_categoria_id bigint,
  p_monto        numeric,
  p_fuente       public.fuente_fondos,
  p_nota         text,
  p_turno_id     bigint default null
)
returns public.gastos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno public.turnos;
  v_gasto public.gastos;
begin
  perform public._validar_monto(p_monto, 'El monto');
  if p_fuente is null then
    raise exception 'Indicá la fuente del gasto (efectivo o transferencia)' using errcode = '22023';
  end if;

  if p_turno_id is not null then
    select * into v_turno from public.turnos where id = p_turno_id;
  end if;

  insert into public.gastos (categoria_id, monto, fuente, nota, usuario_id, turno_id, caja_id)
  values (p_categoria_id, p_monto, p_fuente, public._texto_obligatorio(p_nota, 'La nota es obligatoria'),
          auth.uid(), v_turno.id, v_turno.caja_id)
  returning * into v_gasto;

  if p_fuente = 'efectivo' then
    if v_turno.id is not null then
      if public._efectivo_en_caja(v_turno.id) < 0 then
        if public.es_admin() then
          raise exception 'No hay suficiente efectivo en la caja del turno (disponible: $%, necesario: $%)',
            translate(to_char(public._efectivo_en_caja(v_turno.id) + p_monto, 'FM9,999,999,990.00'), ',.', '.,'),
            translate(to_char(p_monto, 'FM9,999,999,990.00'), ',.', '.,')
            using errcode = 'P0001';
        end if;
        raise exception 'No hay suficiente efectivo en la caja para este gasto. Avisale al administrador'
          using errcode = 'P0001';
      end if;
    else
      perform public._mover_efectivo('gasto', -p_monto, v_gasto.nota, null, null, v_gasto.id);
    end if;
  end if;

  return v_gasto;
end;
$$;

revoke execute on function public._insertar_gasto(bigint, numeric, public.fuente_fondos, text, bigint)
  from public, anon, authenticated;

drop function public.registrar_gasto(bigint, numeric, public.fuente_fondos, text);

-- p_del_turno: el gasto se paga desde la caja del turno abierto de quien lo carga. El cajero siempre
-- carga en su turno; el admin elige (pantalla de caja = turno, pantalla de Gastos = caja general).
create function public.registrar_gasto(
  p_categoria_id bigint,
  p_monto        numeric,
  p_fuente       public.fuente_fondos,
  p_nota         text,
  p_del_turno    boolean default false
)
returns public.gastos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rol   public.rol_usuario := public._exigir_usuario();
  v_cat   public.categorias_gasto;
  v_turno public.turnos;
begin
  select * into v_cat from public.categorias_gasto where id = p_categoria_id;

  if v_cat.id is null or not v_cat.activa then
    raise exception 'La categoría de gasto no existe o está inactiva' using errcode = '22023';
  end if;
  if v_cat.padre_id is null then
    raise exception 'Elegí una subcategoría, no un rubro' using errcode = '22023';
  end if;
  if not exists (select 1 from public.categorias_gasto where id = v_cat.padre_id and activa) then
    raise exception 'El rubro de la categoría "%" está desactivado', v_cat.nombre using errcode = '22023';
  end if;
  if v_cat.sistema is not null then
    raise exception 'La categoría "%" se registra automáticamente; no se carga a mano', v_cat.nombre
      using errcode = '22023';
  end if;
  if v_rol = 'cajero' and not v_cat.habilitada_caja then
    raise exception 'La categoría "%" no está habilitada para la caja', v_cat.nombre
      using errcode = '42501';
  end if;

  if v_rol = 'cajero' or coalesce(p_del_turno, false) then
    -- for update: serializa con cerrar_turno, anulaciones y otros gastos que miran el mismo cajón.
    select * into v_turno from public.turnos
    where usuario_id = auth.uid() and cerrado_en is null
    for update;
    if v_turno.id is null then
      raise exception 'Necesitás un turno abierto para registrar gastos' using errcode = 'P0001';
    end if;
  end if;

  return public._insertar_gasto(p_categoria_id, p_monto, p_fuente, p_nota, v_turno.id);
end;
$$;

grant execute on function public.registrar_gasto(bigint, numeric, public.fuente_fondos, text, boolean)
  to authenticated;

-- Anular gasto: si su turno sigue abierto, vuelve al cajón; si no, a la caja general. -------------

create or replace function public.anular_gasto(p_gasto_id bigint, p_motivo text)
returns public.gastos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_gasto  public.gastos;
  v_turno  public.turnos;
  v_motivo text;
begin
  perform public._exigir_admin();
  v_motivo := public._texto_obligatorio(p_motivo, 'El motivo es obligatorio');

  select * into v_gasto from public.gastos where id = p_gasto_id;
  if v_gasto.id is null then
    raise exception 'El gasto no existe' using errcode = '22023';
  end if;
  if v_gasto.turno_id is not null then
    select * into v_turno from public.turnos where id = v_gasto.turno_id for update;
  end if;
  select * into v_gasto from public.gastos where id = p_gasto_id for update;
  if v_gasto.anulado then
    raise exception 'El gasto ya estaba anulado' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.categorias_gasto where id = v_gasto.categoria_id and sistema is not null) then
    raise exception 'Este gasto lo generó el sistema (compra de certificados) y no se puede anular'
      using errcode = 'P0001';
  end if;

  update public.gastos
  set anulado = true, anulado_motivo = v_motivo, anulado_por = auth.uid(), anulado_en = now()
  where id = p_gasto_id
  returning * into v_gasto;

  -- Con el turno abierto el dinero vuelve al cajón (se recalcula solo); si no, a la caja general.
  if v_gasto.fuente = 'efectivo' and (v_turno.id is null or v_turno.cerrado_en is not null) then
    perform public._mover_efectivo('anulacion_gasto', v_gasto.monto,
      'Anulación de gasto #' || v_gasto.id || ': ' || v_motivo, null, null, v_gasto.id);
  end if;

  return v_gasto;
end;
$$;

-- Vista de turnos: efectivo inicial, gastos en efectivo y efectivo de la caja (solo admin en pantalla).

create or replace view public.v_turnos
with (security_invoker = true) as
select
  t.id,
  t.caja_id,
  t.usuario_id,
  t.abierto_en,
  t.cerrado_en,
  t.observaciones,
  t.cantidad_ventas,
  t.total_efectivo,
  t.total_transferencia,
  t.total_tarjeta,
  t.total_gastos,
  c.nombre as caja_nombre,
  p.nombre_completo as usuario_nombre,
  t.cerrado_en is null as abierto,
  coalesce(v.cantidad, 0::bigint) as ventas_cantidad,
  coalesce(v.efectivo, 0::numeric)::numeric(14,2) as ventas_efectivo,
  coalesce(v.transferencia, 0::numeric)::numeric(14,2) as ventas_transferencia,
  coalesce(v.tarjeta, 0::numeric)::numeric(14,2) as ventas_tarjeta,
  coalesce(v.total, 0::numeric)::numeric(14,2) as ventas_total,
  coalesce(g.total, 0::numeric)::numeric(14,2) as gastos_total,
  (coalesce(v.total, 0::numeric) - coalesce(g.total, 0::numeric))::numeric(14,2) as neto,
  t.efectivo_inicial,
  coalesce(g.efectivo, 0::numeric)::numeric(14,2) as gastos_efectivo,
  (coalesce(t.efectivo_inicial, 0) + coalesce(v.efectivo, 0) - coalesce(g.efectivo, 0))::numeric(14,2)
    as efectivo_en_caja
from public.turnos t
join public.cajas c on c.id = t.caja_id
left join public.perfiles p on p.id = t.usuario_id
left join lateral (
  select count(*) as cantidad,
         sum(ventas.precio) as total,
         sum(ventas.precio) filter (where ventas.medio_pago = 'efectivo') as efectivo,
         sum(ventas.precio) filter (where ventas.medio_pago = 'transferencia') as transferencia,
         sum(ventas.precio) filter (where ventas.medio_pago = 'tarjeta') as tarjeta
  from public.ventas
  where ventas.turno_id = t.id and not ventas.anulada
) v on true
left join lateral (
  select sum(gastos.monto) as total,
         sum(gastos.monto) filter (where gastos.fuente = 'efectivo') as efectivo
  from public.gastos
  where gastos.turno_id = t.id and not gastos.anulado
) g on true;

-- Categorías de gasto: nombres prolijos y únicos sin mayúsculas dentro del rubro. -----------------

create trigger categorias_gasto_normalizar_nombre
  before insert or update of nombre on public.categorias_gasto
  for each row execute function public.tg_normalizar_nombre();

update public.categorias_gasto set nombre = nombre
  where nombre is distinct from regexp_replace(btrim(nombre), '\s+', ' ', 'g');

alter table public.categorias_gasto drop constraint categorias_gasto_nombre_unico;
create unique index categorias_gasto_nombre_unico
  on public.categorias_gasto (padre_id, lower(nombre)) nulls not distinct;

-- ---------------------------------------------------------------------
-- 20261121000028_turno_efectivo_cierre.sql
-- ---------------------------------------------------------------------
-- Revisión de la migración 27 (2026-11-21):
-- 1. En un turno cerrado, `v_turnos.efectivo_en_caja` es la foto del cierre (`turnos.efectivo_cierre`,
--    lo que volvió a la caja de cambio), no el cálculo en vivo: una venta anulada después del cierre
--    sale de la caja de cambio y no cambia lo que se devolvió. Los turnos anteriores a la 27 no
--    tienen efectivo por turno (NULL). Se suma la columna `efectivo_cierre`.
-- 2. `cajas_para_turno()` solo para el admin: el cajero ya no abre turnos y no necesita ver quién
--    ocupa cada caja.

create or replace view public.v_turnos
with (security_invoker = true) as
select
  t.id,
  t.caja_id,
  t.usuario_id,
  t.abierto_en,
  t.cerrado_en,
  t.observaciones,
  t.cantidad_ventas,
  t.total_efectivo,
  t.total_transferencia,
  t.total_tarjeta,
  t.total_gastos,
  c.nombre as caja_nombre,
  p.nombre_completo as usuario_nombre,
  t.cerrado_en is null as abierto,
  coalesce(v.cantidad, 0::bigint) as ventas_cantidad,
  coalesce(v.efectivo, 0::numeric)::numeric(14,2) as ventas_efectivo,
  coalesce(v.transferencia, 0::numeric)::numeric(14,2) as ventas_transferencia,
  coalesce(v.tarjeta, 0::numeric)::numeric(14,2) as ventas_tarjeta,
  coalesce(v.total, 0::numeric)::numeric(14,2) as ventas_total,
  coalesce(g.total, 0::numeric)::numeric(14,2) as gastos_total,
  (coalesce(v.total, 0::numeric) - coalesce(g.total, 0::numeric))::numeric(14,2) as neto,
  t.efectivo_inicial,
  coalesce(g.efectivo, 0::numeric)::numeric(14,2) as gastos_efectivo,
  (case
     when t.cerrado_en is null
       then coalesce(t.efectivo_inicial, 0) + coalesce(v.efectivo, 0) - coalesce(g.efectivo, 0)
     else t.efectivo_cierre
   end)::numeric(14,2) as efectivo_en_caja,
  t.efectivo_cierre
from public.turnos t
join public.cajas c on c.id = t.caja_id
left join public.perfiles p on p.id = t.usuario_id
left join lateral (
  select count(*) as cantidad,
         sum(ventas.precio) as total,
         sum(ventas.precio) filter (where ventas.medio_pago = 'efectivo') as efectivo,
         sum(ventas.precio) filter (where ventas.medio_pago = 'transferencia') as transferencia,
         sum(ventas.precio) filter (where ventas.medio_pago = 'tarjeta') as tarjeta
  from public.ventas
  where ventas.turno_id = t.id and not ventas.anulada
) v on true
left join lateral (
  select sum(gastos.monto) as total,
         sum(gastos.monto) filter (where gastos.fuente = 'efectivo') as efectivo
  from public.gastos
  where gastos.turno_id = t.id and not gastos.anulado
) g on true;

create or replace function public.cajas_para_turno()
returns table (id bigint, nombre text, ocupada boolean, ocupada_por text)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();

  return query
  select c.id, c.nombre, t.id is not null, p.nombre_completo
  from public.cajas c
  left join public.turnos t on t.caja_id = c.id and t.cerrado_en is null
  left join public.perfiles p on p.id = t.usuario_id
  where c.activa
  order by c.nombre;
end;
$$;

-- 3. service_role: solo lo que usan las Edge Functions, igual que en la nube.
--    En los proyectos nuevos de Supabase, service_role no recibe SELECT/INSERT/UPDATE/DELETE por
--    defecto sobre las tablas que crea postgres (privilegios por defecto `service_role=Dxtm`). El
--    Supabase local todavía se los da todos, y por eso `admin-usuarios` funcionaba en local y en la
--    nube fallaba al leer `perfiles` ("No se pudo leer el usuario"). Se igualan los dos entornos:
--    se le quita todo y se otorga explícitamente lo necesario (arca ya lo hacía en las 23 y 25).
revoke select, insert, update, delete on all tables in schema public from service_role;
alter default privileges for role postgres in schema public
  revoke select, insert, update, delete on tables from service_role;

-- arca (migración 23): configuración, condiciones de IVA y comprobantes.
grant select on public.arca_configuracion, public.arca_condiciones_iva, public.comprobantes,
  public.v_comprobantes, public.ventas
to service_role;

-- admin-usuarios: lee el perfil y cambia nombre, apellido, rol y activación (el alta la hace el
-- trigger desde auth.users).
grant select (id, nombre, apellido, nombre_completo, email, rol, activo) on public.perfiles
  to service_role;
grant update (nombre, apellido, rol, activo) on public.perfiles to service_role;

-- ---------------------------------------------------------------------
-- 20261121000029_ventas_pasadas.sql
-- ---------------------------------------------------------------------
-- Ventas con fecha pasada (decisiones del negocio, 2026-11-21):
-- * Solo el admin las carga, eligiendo fecha y hora, caja, servicio, medio de pago, precio y patente.
--   Es carga histórica: el precio se puede cambiar (el servicio pudo costar otra cosa en esa fecha) y
--   se aceptan cajas, servicios y categorías hoy desactivados (pudieron estar activos en esa fecha).
-- * No pertenecen a ningún turno (`turno_id` NULL): no cambian los totales ni las fotos de cierre de
--   los turnos. La fecha elegida va en `creado_en`, así los reportes por día (`fecha_local`) las
--   cuentan en ese día; `cargada_en` guarda cuándo se cargó.
-- * Si fue en efectivo, el monto entra ahora a la caja de cambio (movimiento `venta` en el libro).
-- * No descuentan hojas de certificado ni generan alertas (sin certificado, costo 0, `sin_stock` false).
-- * No se facturan desde el sistema (ARCA no acepta fechas de comprobante viejas).
-- * Anular una venta pasada en efectivo saca el monto de la caja de cambio.

alter table public.ventas
  alter column turno_id drop not null,
  add column cargada_en timestamptz,
  -- Toda venta es de un turno, salvo las cargadas con fecha pasada (y esas no tienen turno).
  add constraint ventas_turno_o_carga_pasada check ((turno_id is null) = (cargada_en is not null));

create index ventas_pasadas on public.ventas (id desc) where turno_id is null;

-- Columna nueva legible (migración 17: el grant de ventas es por columna).
grant select (cargada_en) on public.ventas to authenticated;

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
     precio, medio_pago, patente, creado_en, cargada_en)
  values
    (null, v_caja.id, auth.uid(), v_servicio.id, v_servicio.nombre, v_servicio.categoria_id,
     p_precio, p_medio_pago, v_patente, v_momento, now())
  returning * into v_venta;

  if v_venta.medio_pago = 'efectivo' and v_venta.precio > 0 then
    perform public._mover_efectivo('venta', v_venta.precio,
      format('Venta #%s con fecha %s (%s)', v_venta.id, to_char(p_fecha, 'DD/MM/YYYY'), v_caja.nombre),
      null, v_venta.id, null);
  end if;

  return v_venta;
end;
$$;

revoke execute on function public.registrar_venta_pasada(date, time, bigint, bigint, public.medio_pago, numeric, text)
  from public, anon;
grant execute on function public.registrar_venta_pasada(date, time, bigint, bigint, public.medio_pago, numeric, text)
  to authenticated;

-- Anular: una venta pasada no tiene turno; si fue en efectivo, sale de la caja de cambio. ---------

create or replace function public.anular_venta(p_venta_id bigint, p_motivo text)
returns public.ventas
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_venta   public.ventas;
  v_turno   public.turnos;
  v_motivo  text;
  v_factura public.comprobantes;
begin
  perform public._exigir_admin();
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
  if v_venta.anulada then
    raise exception 'La venta ya estaba anulada' using errcode = 'P0001';
  end if;

  select * into v_factura from public.comprobantes
  where venta_id = p_venta_id and tipo = 'factura' for update;
  if v_factura.estado = 'procesando' or v_factura.numero_intentado is not null then
    raise exception 'La factura de esta venta se envió a ARCA y falta confirmar el resultado: reintentá la emisión y después anulá la venta'
      using errcode = 'P0001';
  end if;

  update public.ventas
  set anulada = true, anulada_motivo = v_motivo, anulada_por = auth.uid(), anulada_en = now()
  where id = p_venta_id
  returning * into v_venta;

  if v_venta.medio_pago = 'efectivo' and v_venta.precio > 0 then
    if v_turno.id is not null and v_turno.cerrado_en is null then
      if public._efectivo_en_caja(v_turno.id) < 0 then
        raise exception 'La caja del turno no tiene efectivo suficiente para devolver esta venta (en el cajón hay $%)',
          translate(to_char(public._efectivo_en_caja(v_turno.id) + v_venta.precio, 'FM9,999,999,990.00'), ',.', '.,')
          using errcode = 'P0001';
      end if;
    else
      -- Turno cerrado o venta cargada con fecha pasada: el dinero está en la caja de cambio.
      perform public._mover_efectivo('anulacion_venta', -v_venta.precio,
        'Anulación de venta #' || v_venta.id || ': ' || v_motivo, null, v_venta.id, null);
    end if;
  end if;

  if v_factura.estado = 'autorizado' then
    insert into public.comprobantes (
      venta_id, tipo, asociado_id, clase, cbte_tipo, ambiente, cuit_emisor, punto_venta,
      fecha_servicio, doc_tipo, doc_nro, receptor_nombre, condicion_iva_receptor_id,
      neto, iva, total, creado_por)
    values (
      v_venta.id, 'nota_credito', v_factura.id, v_factura.clase,
      case v_factura.clase when 'A' then 3 else 8 end, v_factura.ambiente, v_factura.cuit_emisor,
      v_factura.punto_venta, v_factura.fecha_servicio, v_factura.doc_tipo, v_factura.doc_nro,
      v_factura.receptor_nombre, v_factura.condicion_iva_receptor_id,
      v_factura.neto, v_factura.iva, v_factura.total, auth.uid());
  elsif v_factura.id is not null then
    -- Nunca llegó a ARCA: no hay nada que compensar.
    update public.comprobantes
    set estado = 'cancelado', mensaje = 'Venta anulada antes de facturarse', actualizado_en = now()
    where id = v_factura.id;
  end if;

  return v_venta;
end;
$$;

-- Facturación: las ventas cargadas con fecha pasada no se facturan. ---------------------------------
-- Trigger y no un cambio en preparar_factura: cubre cualquier camino que cree un comprobante.

create function public.tg_comprobante_sin_venta_pasada()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.ventas where id = new.venta_id and turno_id is null) then
    raise exception 'Las ventas cargadas con fecha pasada no se facturan desde el sistema'
      using errcode = 'P0001';
  end if;
  return new;
end;
$$;

revoke execute on function public.tg_comprobante_sin_venta_pasada() from public, anon, authenticated;

create trigger comprobantes_sin_venta_pasada
  before insert on public.comprobantes
  for each row execute function public.tg_comprobante_sin_venta_pasada();

-- ---------------------------------------------------------------------
-- 20261122000030_pago_mixto.sql
-- ---------------------------------------------------------------------
-- Pago mixto (decisión del negocio, 2026-11-22): una venta con turno (cajero o admin atendiendo una
-- caja) se puede cobrar con más de un medio de pago.
--
-- * La fuente de verdad del cobro es `venta_pagos`: una fila por medio (efectivo, transferencia,
--   tarjeta) con su monto. Una venta de un solo medio tiene una fila con todo el precio; una mixta,
--   2 o 3 filas con medios distintos, cada una > 0, que suman el precio.
-- * `ventas.medio_pago` queda como resumen: el medio si fue uno solo, NULL si fue mixto. No se agrega
--   'mixto' al enum `medio_pago`: `npm run sql:produccion` aplica todas las migraciones en una sola
--   transacción y un valor nuevo de enum no se puede usar en la transacción que lo agrega. Además,
--   'mixto' no es un medio de pago real: no debe poder aparecer en `venta_pagos.medio`.
--   La coherencia entre `ventas` y `venta_pagos` la garantiza un trigger de restricción diferido
--   (se controla al terminar la transacción, cuando la venta ya tiene todos sus pagos).
-- * Todo lo que repartía por `ventas.medio_pago` pasa a repartir por `venta_pagos`: el efectivo del
--   cajón (`_efectivo_en_caja`), las fotos de `cerrar_turno`, `v_turnos`, `resumen_diario()` y la
--   anulación (solo vuelve la parte en efectivo). `v_movimientos_caja.medio` dice 'mixto' y suma la
--   columna `pagos` con el detalle.
-- * Las ventas con fecha pasada siguen con un solo medio (con su fila en `venta_pagos`).

-- Tabla de pagos -----------------------------------------------------------------------------------

create table public.venta_pagos (
  venta_id bigint not null references public.ventas (id),
  medio    public.medio_pago not null,
  -- 0 solo en ventas de $ 0 (venta pasada sin cargo); en un pago mixto cada parte es > 0.
  monto    numeric(12,2) not null
    constraint venta_pagos_monto_valido check (monto <> 'NaN'::numeric and monto >= 0),
  primary key (venta_id, medio)
);

comment on table public.venta_pagos is
  'Cobro de cada venta: una fila por medio de pago. Fuente de verdad de los totales por medio.';

-- Las ventas existentes: una fila con su medio y su precio (también las pasadas y las anuladas).
insert into public.venta_pagos (venta_id, medio, monto)
select v.id, v.medio_pago, v.precio from public.ventas v;

alter table public.ventas alter column medio_pago drop not null;

comment on column public.ventas.medio_pago is
  'Medio de pago si se cobró con uno solo; NULL si fue un pago mixto (detalle en venta_pagos).';

-- Coherencia ventas ↔ venta_pagos (al cerrar la transacción). --------------------------------------

create function public._verificar_pagos_venta(p_venta_id bigint)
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
begin
  select * into v_venta from public.ventas where id = p_venta_id;
  if v_venta.id is null then
    return;
  end if;

  select count(*), sum(p.monto), min(p.medio), min(p.monto)
    into v_cantidad, v_suma, v_medio, v_minimo
  from public.venta_pagos p
  where p.venta_id = p_venta_id;

  if v_cantidad = 0
     or v_suma <> v_venta.precio
     or (v_venta.medio_pago is not null and (v_cantidad <> 1 or v_medio <> v_venta.medio_pago))
     or (v_venta.medio_pago is null and (v_cantidad < 2 or v_minimo <= 0)) then
    raise exception 'El cobro de la venta #% no coincide con su precio y medio de pago', p_venta_id
      using errcode = 'P0001';
  end if;
end;
$$;

revoke execute on function public._verificar_pagos_venta(bigint) from public, anon, authenticated;

create function public.tg_verificar_pagos_venta()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_table_name = 'ventas' then
    perform public._verificar_pagos_venta(new.id);
  else
    if tg_op in ('INSERT', 'UPDATE') then
      perform public._verificar_pagos_venta(new.venta_id);
    end if;
    if tg_op in ('UPDATE', 'DELETE') then
      perform public._verificar_pagos_venta(old.venta_id);
    end if;
  end if;
  return null;
end;
$$;

revoke execute on function public.tg_verificar_pagos_venta() from public, anon, authenticated;

create constraint trigger ventas_pagos_coherentes
  after insert or update of precio, medio_pago on public.ventas
  deferrable initially deferred
  for each row execute function public.tg_verificar_pagos_venta();

create constraint trigger venta_pagos_coherentes
  after insert or update or delete on public.venta_pagos
  deferrable initially deferred
  for each row execute function public.tg_verificar_pagos_venta();

-- RLS y grants: misma visibilidad que la venta; se escribe solo por RPC. ---------------------------

alter table public.venta_pagos enable row level security;

-- La subconsulta a `ventas` aplica la RLS de ventas de quien consulta (el cajero, las suyas).
create policy "pagos de ventas visibles" on public.venta_pagos
  for select to authenticated
  using (exists (select 1 from public.ventas v where v.id = venta_pagos.venta_id));

grant select on public.venta_pagos to authenticated;

-- Pagos de un pago mixto: valida y devuelve las partes normalizadas. Uso interno. -----------------
-- p_pagos: [{"medio": "efectivo", "monto": 5000}, {"medio": "tarjeta", "monto": 15000}]

create function public._validar_pagos_mixtos(p_pagos jsonb)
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

revoke execute on function public._validar_pagos_mixtos(jsonb) from public, anon, authenticated;

-- Pesos en formato argentino para los mensajes ($ 20.000,50). Uso interno.
create function public._pesos(p_monto numeric)
returns text
language sql
immutable
set search_path = ''
as $$
  select translate(to_char(p_monto, 'FM999,999,999,990.00'), ',.', '.,')
$$;

revoke execute on function public._pesos(numeric) from public, anon, authenticated;

-- Efectivo del cajón: solo la parte en efectivo de cada venta. -------------------------------------

create or replace function public._efectivo_en_caja(p_turno_id bigint)
returns numeric
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(t.efectivo_inicial, 0)
       + coalesce((select sum(p.monto)
                   from public.ventas v
                   join public.venta_pagos p on p.venta_id = v.id
                   where v.turno_id = t.id and p.medio = 'efectivo' and not v.anulada), 0)
       - coalesce((select sum(g.monto) from public.gastos g
                   where g.turno_id = t.id and g.fuente = 'efectivo' and not g.anulado), 0)
  from public.turnos t
  where t.id = p_turno_id
$$;

-- Cerrar turno: fotos por medio desde los pagos. ---------------------------------------------------

create or replace function public.cerrar_turno(
  p_observaciones text default null,
  p_turno_id      bigint default null
)
returns public.turnos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rol      public.rol_usuario := public._exigir_usuario();
  v_turno    public.turnos;
  v_efectivo numeric(12,2);
begin
  if p_turno_id is null then
    select * into v_turno from public.turnos
    where usuario_id = auth.uid() and cerrado_en is null
    for update;
    if v_turno.id is null then
      raise exception 'No tenés un turno abierto' using errcode = 'P0001';
    end if;
  else
    select * into v_turno from public.turnos where id = p_turno_id for update;
    if v_turno.id is null then
      raise exception 'El turno no existe' using errcode = '22023';
    end if;
    if v_turno.usuario_id <> auth.uid() and v_rol <> 'admin' then
      raise exception 'Solo un administrador puede cerrar el turno de otro usuario' using errcode = '42501';
    end if;
    if v_turno.cerrado_en is not null then
      raise exception 'El turno ya estaba cerrado' using errcode = 'P0001';
    end if;
  end if;

  v_efectivo := public._efectivo_en_caja(v_turno.id);

  update public.turnos t
  set cerrado_en          = now(),
      observaciones       = nullif(btrim(p_observaciones), ''),
      cantidad_ventas     = r.cantidad,
      total_efectivo      = r.efectivo,
      total_transferencia = r.transferencia,
      total_tarjeta       = r.tarjeta,
      total_gastos        = r.gastos,
      efectivo_cierre     = v_efectivo
  from (
    select
      (select count(*) from public.ventas v
        where v.turno_id = v_turno.id and not v.anulada)                         as cantidad,
      coalesce(sum(p.monto) filter (where p.medio = 'efectivo'), 0)               as efectivo,
      coalesce(sum(p.monto) filter (where p.medio = 'transferencia'), 0)          as transferencia,
      coalesce(sum(p.monto) filter (where p.medio = 'tarjeta'), 0)                as tarjeta,
      (select coalesce(sum(g.monto), 0) from public.gastos g
        where g.turno_id = v_turno.id and not g.anulado)                         as gastos
    from public.ventas v
    join public.venta_pagos p on p.venta_id = v.id
    where v.turno_id = v_turno.id and not v.anulada
  ) r
  where t.id = v_turno.id
  returning t.* into v_turno;

  if v_efectivo > 0 then
    perform public._mover_efectivo('cierre_turno', v_efectivo,
      format('Cierre del turno #%s', v_turno.id), v_turno.id);
  end if;

  return v_turno;
end;
$$;

-- Registrar venta: un medio (como hasta ahora) o pago mixto. ---------------------------------------
-- Llamada de siempre: registrar_venta(p_servicio_id, p_medio_pago, p_patente) sigue funcionando.

drop function public.registrar_venta(bigint, public.medio_pago, text);

create function public.registrar_venta(
  p_servicio_id bigint,
  p_medio_pago  public.medio_pago default null,
  p_patente     text default null,
  p_pagos       jsonb default null
)
returns public.ventas
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno    public.turnos;
  v_servicio public.servicios;
  v_cert     public.certificados;
  v_cert_id  bigint;
  v_venta    public.ventas;
  v_pagos    jsonb;
  v_suma     numeric;
  v_patente  text := nullif(upper(regexp_replace(coalesce(p_patente, ''), '\s', '', 'g')), '');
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

  select * into v_turno from public.turnos
  where usuario_id = auth.uid() and cerrado_en is null
  for share;  -- serializa con cerrar_turno
  if v_turno.id is null then
    raise exception 'Necesitás un turno abierto para vender' using errcode = 'P0001';
  end if;

  select * into v_servicio from public.servicios where id = p_servicio_id;
  if v_servicio.id is null or not v_servicio.activo then
    raise exception 'El servicio no existe o está desactivado' using errcode = '22023';
  end if;
  if not exists (select 1 from public.categorias_servicio
                 where id = v_servicio.categoria_id and activa) then
    raise exception 'La categoría de este servicio está desactivada' using errcode = '22023';
  end if;

  if v_pagos is not null then
    select sum((x ->> 'monto')::numeric) into v_suma from jsonb_array_elements(v_pagos) x;
    if v_suma <> v_servicio.precio then
      raise exception 'Las partes del pago suman $ % y el precio es $ %: tienen que coincidir',
        public._pesos(v_suma), public._pesos(v_servicio.precio)
        using errcode = '22023';
    end if;
  end if;

  insert into public.ventas
    (turno_id, caja_id, usuario_id, servicio_id, servicio_nombre, categoria_id,
     precio, medio_pago, patente)
  values
    (v_turno.id, v_turno.caja_id, auth.uid(), v_servicio.id, v_servicio.nombre, v_servicio.categoria_id,
     v_servicio.precio, p_medio_pago, v_patente)
  returning * into v_venta;

  if v_pagos is null then
    insert into public.venta_pagos (venta_id, medio, monto)
    values (v_venta.id, p_medio_pago, v_venta.precio);
  else
    insert into public.venta_pagos (venta_id, medio, monto)
    select v_venta.id, (x ->> 'medio')::public.medio_pago, (x ->> 'monto')::numeric
    from jsonb_array_elements(v_pagos) x;
  end if;

  if v_servicio.requiere_certificado then
    v_cert_id := public.certificado_para_servicio(v_servicio.id);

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

  -- El efectivo de la venta (la parte en efectivo) queda en el cajón hasta el cierre del turno.
  return v_venta;
end;
$$;

grant execute on function public.registrar_venta(bigint, public.medio_pago, text, jsonb) to authenticated;

-- Venta con fecha pasada: un solo medio, con su fila en venta_pagos. -------------------------------

create or replace function public.registrar_venta_pasada(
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
     precio, medio_pago, patente, creado_en, cargada_en)
  values
    (null, v_caja.id, auth.uid(), v_servicio.id, v_servicio.nombre, v_servicio.categoria_id,
     p_precio, p_medio_pago, v_patente, v_momento, now())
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

-- Anular venta: vuelve solo la parte en efectivo. --------------------------------------------------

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
  v_factura  public.comprobantes;
  v_efectivo numeric(12,2);
begin
  perform public._exigir_admin();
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
  if v_venta.anulada then
    raise exception 'La venta ya estaba anulada' using errcode = 'P0001';
  end if;

  select * into v_factura from public.comprobantes
  where venta_id = p_venta_id and tipo = 'factura' for update;
  if v_factura.estado = 'procesando' or v_factura.numero_intentado is not null then
    raise exception 'La factura de esta venta se envió a ARCA y falta confirmar el resultado: reintentá la emisión y después anulá la venta'
      using errcode = 'P0001';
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
      -- Turno cerrado o venta cargada con fecha pasada: el dinero está en la caja de cambio.
      perform public._mover_efectivo('anulacion_venta', -v_efectivo,
        'Anulación de venta #' || v_venta.id || ': ' || v_motivo, null, v_venta.id, null);
    end if;
  end if;

  if v_factura.estado = 'autorizado' then
    insert into public.comprobantes (
      venta_id, tipo, asociado_id, clase, cbte_tipo, ambiente, cuit_emisor, punto_venta,
      fecha_servicio, doc_tipo, doc_nro, receptor_nombre, condicion_iva_receptor_id,
      neto, iva, total, creado_por)
    values (
      v_venta.id, 'nota_credito', v_factura.id, v_factura.clase,
      case v_factura.clase when 'A' then 3 else 8 end, v_factura.ambiente, v_factura.cuit_emisor,
      v_factura.punto_venta, v_factura.fecha_servicio, v_factura.doc_tipo, v_factura.doc_nro,
      v_factura.receptor_nombre, v_factura.condicion_iva_receptor_id,
      v_factura.neto, v_factura.iva, v_factura.total, auth.uid());
  elsif v_factura.id is not null then
    -- Nunca llegó a ARCA: no hay nada que compensar.
    update public.comprobantes
    set estado = 'cancelado', mensaje = 'Venta anulada antes de facturarse', actualizado_en = now()
    where id = v_factura.id;
  end if;

  return v_venta;
end;
$$;

-- Vistas ---------------------------------------------------------------------------------------------

create or replace view public.v_turnos
with (security_invoker = true) as
select
  t.id,
  t.caja_id,
  t.usuario_id,
  t.abierto_en,
  t.cerrado_en,
  t.observaciones,
  t.cantidad_ventas,
  t.total_efectivo,
  t.total_transferencia,
  t.total_tarjeta,
  t.total_gastos,
  c.nombre as caja_nombre,
  p.nombre_completo as usuario_nombre,
  t.cerrado_en is null as abierto,
  coalesce(v.cantidad, 0::bigint) as ventas_cantidad,
  coalesce(vp.efectivo, 0::numeric)::numeric(14,2) as ventas_efectivo,
  coalesce(vp.transferencia, 0::numeric)::numeric(14,2) as ventas_transferencia,
  coalesce(vp.tarjeta, 0::numeric)::numeric(14,2) as ventas_tarjeta,
  coalesce(v.total, 0::numeric)::numeric(14,2) as ventas_total,
  coalesce(g.total, 0::numeric)::numeric(14,2) as gastos_total,
  (coalesce(v.total, 0::numeric) - coalesce(g.total, 0::numeric))::numeric(14,2) as neto,
  t.efectivo_inicial,
  coalesce(g.efectivo, 0::numeric)::numeric(14,2) as gastos_efectivo,
  (case
     when t.cerrado_en is null
       then coalesce(t.efectivo_inicial, 0) + coalesce(vp.efectivo, 0) - coalesce(g.efectivo, 0)
     else t.efectivo_cierre
   end)::numeric(14,2) as efectivo_en_caja,
  t.efectivo_cierre
from public.turnos t
join public.cajas c on c.id = t.caja_id
left join public.perfiles p on p.id = t.usuario_id
left join lateral (
  select count(*) as cantidad,
         sum(ventas.precio) as total
  from public.ventas
  where ventas.turno_id = t.id and not ventas.anulada
) v on true
left join lateral (
  select sum(pg.monto) filter (where pg.medio = 'efectivo') as efectivo,
         sum(pg.monto) filter (where pg.medio = 'transferencia') as transferencia,
         sum(pg.monto) filter (where pg.medio = 'tarjeta') as tarjeta
  from public.ventas
  join public.venta_pagos pg on pg.venta_id = ventas.id
  where ventas.turno_id = t.id and not ventas.anulada
) vp on true
left join lateral (
  select sum(gastos.monto) as total,
         sum(gastos.monto) filter (where gastos.fuente = 'efectivo') as efectivo
  from public.gastos
  where gastos.turno_id = t.id and not gastos.anulado
) g on true;

-- medio = 'mixto' en un pago mixto; `pagos` = detalle [{medio, monto}] (NULL en los gastos).
create or replace view public.v_movimientos_caja
with (security_invoker = true) as
select
  'venta'::text as tipo,
  v.id,
  v.creado_en as fecha,
  public.fecha_local(v.creado_en) as fecha_local,
  v.turno_id,
  v.caja_id,
  c.nombre as caja_nombre,
  v.usuario_id,
  p.nombre_completo as usuario_nombre,
  v.servicio_nombre as concepto,
  cs.nombre as detalle,
  coalesce(v.medio_pago::text, 'mixto') as medio,
  v.precio as monto,
  v.patente,
  v.sin_stock,
  v.anulada,
  v.anulada_motivo as motivo_anulacion,
  null::text as nota,
  v.servicio_id,
  null::bigint as categoria_gasto_id,
  (select jsonb_agg(jsonb_build_object('medio', vp.medio, 'monto', vp.monto) order by vp.medio)
   from public.venta_pagos vp where vp.venta_id = v.id) as pagos
from public.ventas v
join public.cajas c on c.id = v.caja_id
left join public.perfiles p on p.id = v.usuario_id
left join public.categorias_servicio cs on cs.id = v.categoria_id
union all
select
  'gasto'::text as tipo,
  g.id,
  g.creado_en as fecha,
  public.fecha_local(g.creado_en) as fecha_local,
  g.turno_id,
  g.caja_id,
  c.nombre as caja_nombre,
  g.usuario_id,
  p.nombre_completo as usuario_nombre,
  sub.nombre as concepto,
  rubro.nombre as detalle,
  g.fuente::text as medio,
  - g.monto as monto,
  null::text as patente,
  false as sin_stock,
  g.anulado as anulada,
  g.anulado_motivo as motivo_anulacion,
  g.nota,
  null::bigint as servicio_id,
  g.categoria_id as categoria_gasto_id,
  null::jsonb as pagos
from public.gastos g
left join public.cajas c on c.id = g.caja_id
left join public.perfiles p on p.id = g.usuario_id
join public.categorias_gasto sub on sub.id = g.categoria_id
left join public.categorias_gasto rubro on rubro.id = sub.padre_id;

-- Resumen diario: totales por medio desde los pagos. -----------------------------------------------

create or replace function public.resumen_diario(p_desde date default null, p_hasta date default null)
returns table (
  fecha               date,
  cantidad_ventas     bigint,
  total_ventas        numeric(14,2),
  total_efectivo      numeric(14,2),
  total_transferencia numeric(14,2),
  total_tarjeta       numeric(14,2),
  total_gastos        numeric(14,2),
  flujo_neto          numeric(14,2),
  costo_certificados  numeric(14,2),
  margen_bruto        numeric(14,2),
  ventas_sin_stock    bigint
)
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
           sum(v.costo_certificado) as costo,
           count(*) filter (where v.sin_stock) as sin_stock
    from public.ventas v
    where not v.anulada
    group by 1
  ),
  pd as (
    select public.fecha_local(v.creado_en) as dia,
           sum(p.monto) filter (where p.medio = 'efectivo') as efectivo,
           sum(p.monto) filter (where p.medio = 'transferencia') as transferencia,
           sum(p.monto) filter (where p.medio = 'tarjeta') as tarjeta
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
    coalesce(pd.transferencia, 0)::numeric(14,2),
    coalesce(pd.tarjeta, 0)::numeric(14,2),
    coalesce(gd.monto, 0)::numeric(14,2),
    (coalesce(vd.monto, 0) - coalesce(gd.monto, 0))::numeric(14,2),
    round(coalesce(vd.costo, 0), 2)::numeric(14,2),
    round(coalesce(vd.monto, 0) - coalesce(vd.costo, 0), 2)::numeric(14,2),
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

-- ---------------------------------------------------------------------
-- 20261122000031_descuentos.sql
-- ---------------------------------------------------------------------
-- Descuentos (decisión del negocio, 2026-11-22):
-- * Catálogo `descuentos` del admin: nombre (normalizado, único sin mayúsculas), tipo (porcentaje o
--   monto fijo), valor y activo. CRUD directo con grants por columna; se desactiva, no se borra si se
--   usó en una venta (FK). El cajero lee solo los activos.
-- * Disponibilidad por servicio (`descuento_servicios`). La fija el admin de una vez con la RPC
--   `fijar_servicios_descuento(descuento, servicios[])` (atómica: la UI manda el conjunto final de
--   los switches; el switch de categoría es un atajo de la UI). Un servicio nuevo no se suma solo.
-- * El cajero pide los descuentos de un servicio a `descuentos_para_servicio()`, que ya trae el
--   monto a descontar y el precio final calculados por la BD.
-- * Venta: un descuento opcional (`registrar_venta(..., p_descuento_id)`), activo y habilitado para el
--   servicio, solo en ventas con turno. La venta guarda una foto (`descuento_id`, `descuento_nombre`,
--   `descuento_tipo`, `descuento_valor`, `precio_lista`, `monto_descuento`); `precio` sigue siendo lo
--   cobrado (lista − descuento, > 0). El pago mixto suma contra ese precio final, y todos los totales
--   (turnos, cajón, resumen diario, facturación, anulación) ya usan `precio`/`venta_pagos`.
-- * Precio esperado (`registrar_venta(..., p_precio_esperado)`, opcional): el precio final que el
--   cajero vio en pantalla. Si el servicio o el descuento cambiaron mientras tanto, la venta se
--   rechaza ("El precio cambió: ahora es $ X") en vez de cobrar otro importe. Se valida como un monto
--   (`_validar_monto`) salvo el 0 exacto, que se acepta porque un servicio puede valer $ 0 (mismo
--   criterio que `registrar_venta_pasada`); si el precio real no es 0, igual se rechaza por distinto.
--   Sin el parámetro (llamadas anteriores) no se compara.
-- * Ventas viejas y con fecha pasada: sin descuento (precio_lista = precio, monto 0).
-- * Estadísticas (admin): `resumen_descuentos(desde, hasta)`.

create type public.tipo_descuento as enum ('porcentaje', 'monto_fijo');

-- Catálogo ------------------------------------------------------------------------------------------

create table public.descuentos (
  id             bigint generated always as identity primary key,
  nombre         text not null
    constraint descuentos_nombre_valido check (btrim(nombre) <> '' and char_length(nombre) <= 100),
  tipo           public.tipo_descuento not null,
  -- Porcentaje: 0 < valor < 100 (hasta 2 decimales). Monto fijo: pesos, > 0.
  valor          numeric(12,2) not null
    constraint descuentos_valor_valido
      check (valor <> 'NaN'::numeric and valor > 0 and (tipo <> 'porcentaje' or valor < 100)),
  activo         boolean not null default true,
  creado_en      timestamptz not null default now(),
  actualizado_en timestamptz not null default now()
);

create unique index descuentos_nombre_unico on public.descuentos (lower(nombre));

create trigger descuentos_normalizar_nombre
  before insert or update of nombre on public.descuentos
  for each row execute function public.tg_normalizar_nombre();
create trigger descuentos_actualizado_en
  before update on public.descuentos
  for each row execute function public.tg_actualizado_en();

create table public.descuento_servicios (
  descuento_id bigint not null references public.descuentos (id) on delete cascade,
  servicio_id  bigint not null references public.servicios (id) on delete cascade,
  primary key (descuento_id, servicio_id)
);

create index descuento_servicios_servicio on public.descuento_servicios (servicio_id);

alter table public.descuentos enable row level security;
alter table public.descuento_servicios enable row level security;

create policy "admin lee descuentos, cajero los activos" on public.descuentos
  for select to authenticated
  using ((select public.es_admin()) or (activo and (select public.rol_actual()) is not null));
create policy "admin crea descuentos" on public.descuentos
  for insert to authenticated with check ((select public.es_admin()));
create policy "admin edita descuentos" on public.descuentos
  for update to authenticated using ((select public.es_admin())) with check ((select public.es_admin()));
create policy "admin borra descuentos" on public.descuentos
  for delete to authenticated using ((select public.es_admin()));

-- La subconsulta aplica la RLS de descuentos: el cajero ve la disponibilidad de los activos.
create policy "disponibilidad de descuentos visibles" on public.descuento_servicios
  for select to authenticated
  using (exists (select 1 from public.descuentos d where d.id = descuento_servicios.descuento_id));

grant select (id, nombre, tipo, valor, activo, creado_en, actualizado_en) on public.descuentos to authenticated;
grant insert (nombre, tipo, valor, activo), update (nombre, tipo, valor, activo), delete
  on public.descuentos to authenticated;
-- La disponibilidad se escribe solo con fijar_servicios_descuento().
grant select on public.descuento_servicios to authenticated;

-- Monto a descontar de un precio. Uso interno.
create function public._monto_descuento(p_tipo public.tipo_descuento, p_valor numeric, p_precio numeric)
returns numeric
language sql
immutable
set search_path = ''
as $$
  select case p_tipo
    when 'porcentaje' then round(p_precio * p_valor / 100, 2)
    else p_valor
  end
$$;

revoke execute on function public._monto_descuento(public.tipo_descuento, numeric, numeric)
  from public, anon, authenticated;

-- Fijar de una vez los servicios en los que se puede usar un descuento (admin). --------------------

create function public.fijar_servicios_descuento(p_descuento_id bigint, p_servicio_ids bigint[])
returns public.descuentos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_descuento public.descuentos;
  v_ids       bigint[];
begin
  perform public._exigir_admin();

  if p_servicio_ids is null then
    raise exception 'Indicá los servicios del descuento (la lista puede estar vacía)' using errcode = '22023';
  end if;
  select coalesce(array_agg(distinct x), '{}') into v_ids
  from unnest(p_servicio_ids) x;
  if array_position(v_ids, null) is not null then
    raise exception 'Hay un servicio inválido en la lista' using errcode = '22023';
  end if;

  select * into v_descuento from public.descuentos where id = p_descuento_id for update;
  if v_descuento.id is null then
    raise exception 'El descuento no existe' using errcode = '22023';
  end if;

  if exists (select 1 from unnest(v_ids) x where not exists (select 1 from public.servicios s where s.id = x)) then
    raise exception 'Hay un servicio que no existe en la lista' using errcode = '22023';
  end if;

  delete from public.descuento_servicios
  where descuento_id = p_descuento_id and servicio_id <> all (v_ids);

  insert into public.descuento_servicios (descuento_id, servicio_id)
  select p_descuento_id, x from unnest(v_ids) x
  on conflict do nothing;

  return v_descuento;
end;
$$;

grant execute on function public.fijar_servicios_descuento(bigint, bigint[]) to authenticated;

-- Descuentos que se pueden usar al vender un servicio, con el monto ya calculado. ------------------
-- Solo los activos, habilitados para el servicio, que descuentan algo (monto redondeado > 0) y dejan
-- un precio final > 0. Servicio desactivado o de una categoría desactivada: vacío (no se puede vender).

create function public.descuentos_para_servicio(p_servicio_id bigint)
returns table (
  id              bigint,
  nombre          text,
  tipo            public.tipo_descuento,
  valor           numeric(12,2),
  precio_lista    numeric(12,2),
  monto_descuento numeric(12,2),
  precio_final    numeric(12,2)
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_usuario();

  return query
  select d.id, d.nombre, d.tipo, d.valor, s.precio,
         public._monto_descuento(d.tipo, d.valor, s.precio)::numeric(12,2),
         (s.precio - public._monto_descuento(d.tipo, d.valor, s.precio))::numeric(12,2)
  from public.servicios s
  join public.categorias_servicio cs on cs.id = s.categoria_id
  join public.descuento_servicios ds on ds.servicio_id = s.id
  join public.descuentos d on d.id = ds.descuento_id
  where s.id = p_servicio_id
    and s.activo
    and cs.activa
    and d.activo
    and public._monto_descuento(d.tipo, d.valor, s.precio) > 0
    and s.precio - public._monto_descuento(d.tipo, d.valor, s.precio) > 0
  order by d.nombre;
end;
$$;

grant execute on function public.descuentos_para_servicio(bigint) to authenticated;

-- Foto del descuento en la venta ---------------------------------------------------------------------

alter table public.ventas
  add column descuento_id     bigint references public.descuentos (id),
  add column descuento_nombre text,
  add column descuento_tipo   public.tipo_descuento,
  add column descuento_valor  numeric(12,2),
  add column precio_lista     numeric(12,2),
  add column monto_descuento  numeric(12,2) not null default 0;

update public.ventas set precio_lista = precio where precio_lista is null;

alter table public.ventas
  alter column precio_lista set not null,
  add constraint ventas_precio_lista_valido check (precio_lista <> 'NaN'::numeric and precio_lista >= 0),
  add constraint ventas_monto_descuento_valido check (monto_descuento <> 'NaN'::numeric and monto_descuento >= 0),
  add constraint ventas_precio_con_descuento check (precio = precio_lista - monto_descuento),
  add constraint ventas_descuento_completo check (
    (descuento_id is null and descuento_nombre is null and descuento_tipo is null
       and descuento_valor is null and monto_descuento = 0)
    or (descuento_id is not null and descuento_nombre is not null and descuento_tipo is not null
       and descuento_valor is not null and monto_descuento > 0)),
  -- Las ventas con fecha pasada no llevan descuento.
  add constraint ventas_descuento_con_turno check (turno_id is not null or descuento_id is null),
  add constraint ventas_descuento_valor_valido check (descuento_valor <> 'NaN'::numeric),
  add constraint ventas_descuento_nombre_largo check (char_length(descuento_nombre) <= 100),
  -- El monto de la foto es el que sale del tipo, el valor y el precio de lista. Es la misma cuenta
  -- que `_monto_descuento()`, escrita inline: esa función no tiene EXECUTE para los clientes y un
  -- CHECK se evalúa con los permisos de quien escribe la fila. Si cambia una, cambiar la otra
  -- (22_descuentos.sql controla que coincidan).
  add constraint ventas_monto_descuento_coherente check (
    descuento_id is null
    or monto_descuento = case descuento_tipo
                           when 'porcentaje' then round(precio_lista * descuento_valor / 100, 2)
                           else descuento_valor
                         end);

create index ventas_descuento on public.ventas (descuento_id) where descuento_id is not null;

-- Columnas nuevas legibles (migración 17: el grant de ventas es por columna).
grant select (descuento_id, descuento_nombre, descuento_tipo, descuento_valor, precio_lista, monto_descuento)
  on public.ventas to authenticated;

-- Registrar venta: + descuento opcional. ------------------------------------------------------------
-- + precio esperado opcional (ver el encabezado). Las llamadas anteriores (un medio, o pago mixto)
-- siguen funcionando: los parámetros nuevos son opcionales. Una sola sobrecarga.

drop function public.registrar_venta(bigint, public.medio_pago, text, jsonb);

create function public.registrar_venta(
  p_servicio_id  bigint,
  p_medio_pago   public.medio_pago default null,
  p_patente      text default null,
  p_pagos        jsonb default null,
  p_descuento_id bigint default null,
  p_precio_esperado numeric default null
)
returns public.ventas
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno     public.turnos;
  v_servicio  public.servicios;
  v_descuento public.descuentos;
  v_monto_desc numeric(12,2) := 0;
  v_precio    numeric(12,2);
  v_cert      public.certificados;
  v_cert_id   bigint;
  v_venta     public.ventas;
  v_pagos     jsonb;
  v_suma      numeric;
  v_patente   text := nullif(upper(regexp_replace(coalesce(p_patente, ''), '\s', '', 'g')), '');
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
  -- $ 0 exacto se acepta (servicio sin cargo); cualquier otro valor tiene que ser un monto válido.
  if p_precio_esperado is not null and p_precio_esperado <> 0 then
    perform public._validar_monto(p_precio_esperado, 'El precio esperado');
  end if;

  select * into v_turno from public.turnos
  where usuario_id = auth.uid() and cerrado_en is null
  for share;  -- serializa con cerrar_turno
  if v_turno.id is null then
    raise exception 'Necesitás un turno abierto para vender' using errcode = 'P0001';
  end if;

  select * into v_servicio from public.servicios where id = p_servicio_id;
  if v_servicio.id is null or not v_servicio.activo then
    raise exception 'El servicio no existe o está desactivado' using errcode = '22023';
  end if;
  if not exists (select 1 from public.categorias_servicio
                 where id = v_servicio.categoria_id and activa) then
    raise exception 'La categoría de este servicio está desactivada' using errcode = '22023';
  end if;

  v_precio := v_servicio.precio;

  if p_descuento_id is not null then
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

  if v_pagos is not null then
    select sum((x ->> 'monto')::numeric) into v_suma from jsonb_array_elements(v_pagos) x;
    if v_suma <> v_precio then
      raise exception 'Las partes del pago suman $ % y el precio es $ %: tienen que coincidir',
        public._pesos(v_suma), public._pesos(v_precio)
        using errcode = '22023';
    end if;
  end if;

  insert into public.ventas
    (turno_id, caja_id, usuario_id, servicio_id, servicio_nombre, categoria_id,
     precio, medio_pago, patente,
     precio_lista, monto_descuento, descuento_id, descuento_nombre, descuento_tipo, descuento_valor)
  values
    (v_turno.id, v_turno.caja_id, auth.uid(), v_servicio.id, v_servicio.nombre, v_servicio.categoria_id,
     v_precio, p_medio_pago, v_patente,
     v_servicio.precio, v_monto_desc, v_descuento.id, v_descuento.nombre, v_descuento.tipo, v_descuento.valor)
  returning * into v_venta;

  if v_pagos is null then
    insert into public.venta_pagos (venta_id, medio, monto)
    values (v_venta.id, p_medio_pago, v_venta.precio);
  else
    insert into public.venta_pagos (venta_id, medio, monto)
    select v_venta.id, (x ->> 'medio')::public.medio_pago, (x ->> 'monto')::numeric
    from jsonb_array_elements(v_pagos) x;
  end if;

  if v_servicio.requiere_certificado then
    v_cert_id := public.certificado_para_servicio(v_servicio.id);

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

  -- El efectivo de la venta (la parte en efectivo) queda en el cajón hasta el cierre del turno.
  return v_venta;
end;
$$;

grant execute on function public.registrar_venta(bigint, public.medio_pago, text, jsonb, bigint, numeric)
  to authenticated;

-- Venta con fecha pasada: sin descuento (precio de lista = precio cargado). ------------------------

create or replace function public.registrar_venta_pasada(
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

-- v_movimientos_caja: + descuento (nombre de la foto, monto y precio de lista; NULL en gastos). -----

create or replace view public.v_movimientos_caja
with (security_invoker = true) as
select
  'venta'::text as tipo,
  v.id,
  v.creado_en as fecha,
  public.fecha_local(v.creado_en) as fecha_local,
  v.turno_id,
  v.caja_id,
  c.nombre as caja_nombre,
  v.usuario_id,
  p.nombre_completo as usuario_nombre,
  v.servicio_nombre as concepto,
  cs.nombre as detalle,
  coalesce(v.medio_pago::text, 'mixto') as medio,
  v.precio as monto,
  v.patente,
  v.sin_stock,
  v.anulada,
  v.anulada_motivo as motivo_anulacion,
  null::text as nota,
  v.servicio_id,
  null::bigint as categoria_gasto_id,
  (select jsonb_agg(jsonb_build_object('medio', vp.medio, 'monto', vp.monto) order by vp.medio)
   from public.venta_pagos vp where vp.venta_id = v.id) as pagos,
  v.descuento_nombre,
  v.monto_descuento,
  v.precio_lista
from public.ventas v
join public.cajas c on c.id = v.caja_id
left join public.perfiles p on p.id = v.usuario_id
left join public.categorias_servicio cs on cs.id = v.categoria_id
union all
select
  'gasto'::text as tipo,
  g.id,
  g.creado_en as fecha,
  public.fecha_local(g.creado_en) as fecha_local,
  g.turno_id,
  g.caja_id,
  c.nombre as caja_nombre,
  g.usuario_id,
  p.nombre_completo as usuario_nombre,
  sub.nombre as concepto,
  rubro.nombre as detalle,
  g.fuente::text as medio,
  - g.monto as monto,
  null::text as patente,
  false as sin_stock,
  g.anulado as anulada,
  g.anulado_motivo as motivo_anulacion,
  g.nota,
  null::bigint as servicio_id,
  g.categoria_id as categoria_gasto_id,
  null::jsonb as pagos,
  null::text as descuento_nombre,
  null::numeric(12,2) as monto_descuento,
  null::numeric(12,2) as precio_lista
from public.gastos g
left join public.cajas c on c.id = g.caja_id
left join public.perfiles p on p.id = g.usuario_id
join public.categorias_gasto sub on sub.id = g.categoria_id
left join public.categorias_gasto rubro on rubro.id = sub.padre_id;

-- Estadísticas de descuentos (admin). ----------------------------------------------------------------
-- Una sola RPC, fácil de consumir: filas con `agrupacion`
--   'total'     → una fila (id NULL, nombre 'Total') con todas las ventas con descuento;
--   'descuento' → una por descuento (nombre actual del catálogo);
--   'servicio'  → una por servicio (nombre actual del catálogo).
-- Cada fila: cantidad de ventas y total descontado. Sin anuladas; rango por día de negocio (hora AR).
-- Orden: total, descuentos y servicios; dentro de cada grupo de mayor a menor total descontado.

create function public.resumen_descuentos(p_desde date default null, p_hasta date default null)
returns table (
  agrupacion       text,
  id               bigint,
  nombre           text,
  cantidad_ventas  bigint,
  total_descontado numeric(14,2)
)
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
  with con_descuento as (
    select v.descuento_id, v.servicio_id, v.monto_descuento
    from public.ventas v
    where v.descuento_id is not null
      and not v.anulada
      and (p_desde is null or public.fecha_local(v.creado_en) >= p_desde)
      and (p_hasta is null or public.fecha_local(v.creado_en) <= p_hasta)
  ),
  filas as (
    select 'total'::text as grupo, 0 as orden, null::bigint as clave, 'Total'::text as etiqueta,
           count(*) as cantidad, sum(cd.monto_descuento) as descontado
    from con_descuento cd
    having count(*) > 0
    union all
    select 'descuento', 1, d.id, d.nombre, count(*), sum(cd.monto_descuento)
    from con_descuento cd
    join public.descuentos d on d.id = cd.descuento_id
    group by d.id, d.nombre
    union all
    select 'servicio', 2, s.id, s.nombre, count(*), sum(cd.monto_descuento)
    from con_descuento cd
    join public.servicios s on s.id = cd.servicio_id
    group by s.id, s.nombre
  )
  select f.grupo, f.clave, f.etiqueta, f.cantidad, f.descontado::numeric(14,2)
  from filas f
  order by f.orden, f.descontado desc, f.cantidad desc, f.etiqueta;
end;
$$;

grant execute on function public.resumen_descuentos(date, date) to authenticated;

-- ---------------------------------------------------------------------
-- 20261122000032_service_role_ventas_columnas.sql
-- ---------------------------------------------------------------------
-- service_role lee de `ventas` solo las columnas que usa la Edge Function `arca` (auditoría de
-- seguridad, 2026-11-22).
--
-- La migración 28 le dio `select` sobre toda la tabla `ventas`, costos incluidos
-- (`costo_certificado`, `certificado_id`), y cada columna nueva quedaba legible sin decidirlo.
-- `arca` no lee `ventas` directo: lee la vista `v_comprobantes` (security_invoker, así que
-- service_role necesita permiso sobre las columnas de `ventas` que la vista usa) y todo lo demás lo
-- hace con funciones `_arca_*` security definer, que no dependen de estos grants.
-- Columnas que usa `v_comprobantes` (migración 25): id (join), turno_id, servicio_nombre, patente.
-- Si la vista suma una columna de `ventas`, sumarla acá y en 08_seguridad.sql.

revoke select on public.ventas from service_role;
grant select (id, turno_id, servicio_nombre, patente) on public.ventas to service_role;

-- ---------------------------------------------------------------------
-- 20261122000033_turnos_caja_compartida.sql
-- ---------------------------------------------------------------------
-- Turnos de caja compartida (decisión del negocio, 2026-11-22):
-- "al iniciar turno no debería colocar quién atiende, ya que cuando abro una caja todos los cajeros
-- con rol cajero deberían poder atender" / "todos pueden trabajar en una caja abierta".
--
-- * El turno es de la CAJA, no de una persona. `abrir_turno(p_caja_id, p_efectivo_inicial)` (solo
--   admin) abre la caja con el efectivo inicial, que sale de la caja de cambio como hasta ahora.
--   Sigue habiendo un solo turno abierto por caja; desaparece "un turno abierto por usuario".
--   `turnos.abierto_por` registra al admin que la abrió.
-- * `turnos.usuario_id` queda como historia: los turnos anteriores a esta migración guardan al
--   cajero asignado; los nuevos lo dejan en NULL. Nada lo usa para permisos.
-- * Cualquier usuario activo (cajero o admin) trabaja en cualquier caja con turno abierto, y varios a
--   la vez comparten el mismo cajón. Cada venta y cada gasto ya guardaban quién los hizo
--   (`ventas.usuario_id`, `gastos.usuario_id`, NOT NULL desde las migraciones 07 y 10).
-- * Elegir la caja: `registrar_venta(p_turno_id, ...)` y `registrar_gasto(..., p_turno_id)` reciben el
--   turno explícito (nunca se adivina). Se elige el turno y no la caja: si el turno se cerró y la caja
--   se volvió a abrir, la venta se rechaza en vez de caer en otro turno sin que nadie lo note.
-- * Cerrar: solo el admin, `cerrar_turno(p_turno_id, p_observaciones)`. El efectivo del cajón vuelve a
--   la caja de cambio, como hasta ahora.
-- * Qué lee el cajero (RLS): las ventas (con sus pagos), gastos y comprobantes de los turnos ABIERTOS
--   de todas las cajas; de los turnos cerrados no lee nada (ni lo propio): su pantalla solo muestra el
--   turno donde trabaja. `turnos` y `v_turnos` pasan a ser solo del admin (auditoría 2026-11-22): el
--   cajero ya no lee el efectivo inicial, el efectivo del cajón, las observaciones ni los totales de
--   ningún turno. Para elegir la caja usa `v_turnos_abiertos` (id, caja y desde cuándo, sin dinero),
--   que lee de `turnos_abiertos()`; las políticas preguntan por `turno_abierto(id)`. La caja de cambio
--   sigue siendo solo del admin (migración 26).
-- * Facturación: el cajero factura cualquier venta de un turno abierto, sea de quien sea; el admin,
--   cualquier venta. `comprobantes.actualizado_por` registra quién corrigió por última vez los datos
--   del cliente de una factura (`preparar_factura`), para que una corrección ajena deje rastro.
--
-- Producción: funciona con o sin turnos abiertos. Un turno abierto al aplicarla conserva su
-- `usuario_id` (historia) y pasa a ser de la caja: desde ese momento cualquiera vende en él y solo el
-- admin lo cierra. No hay `alter type ... add value` (01_esquema_completo.sql corre todo en una
-- transacción).

-- Turnos ------------------------------------------------------------------------------------------

drop index public.turnos_un_abierto_por_usuario;

alter table public.turnos alter column usuario_id drop not null;

comment on column public.turnos.usuario_id is
  'Cajero asignado en los turnos anteriores a la migración 33 (historia). NULL en los turnos de caja compartida: quién vendió o gastó está en ventas.usuario_id / gastos.usuario_id.';
comment on column public.turnos.abierto_por is 'Administrador que abrió el turno.';

-- Abrir turno: solo admin, sin usuario asignado. ------------------------------------------------------

drop function public.abrir_turno(bigint, uuid, numeric);

create function public.abrir_turno(
  p_caja_id          bigint,
  p_efectivo_inicial numeric
)
returns public.turnos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_caja  public.cajas;
  v_turno public.turnos;
begin
  perform public._exigir_admin();
  perform public._validar_monto(p_efectivo_inicial, 'El efectivo inicial');

  if p_caja_id is null then
    raise exception 'Elegí la caja que vas a abrir' using errcode = '22023';
  end if;
  select * into v_caja from public.cajas where id = p_caja_id;
  if v_caja.id is null or not v_caja.activa then
    raise exception 'La caja no existe o está desactivada' using errcode = '22023';
  end if;
  if exists (select 1 from public.turnos where caja_id = p_caja_id and cerrado_en is null) then
    raise exception 'La caja "%" ya tiene un turno abierto', v_caja.nombre using errcode = 'P0001';
  end if;

  begin
    insert into public.turnos (caja_id, efectivo_inicial, abierto_por)
    values (p_caja_id, p_efectivo_inicial, auth.uid())
    returning * into v_turno;
  exception when unique_violation then
    raise exception 'La caja "%" se acaba de abrir en otro turno', v_caja.nombre using errcode = 'P0001';
  end;

  -- Sale de la caja de cambio (si no alcanza, se rechaza y no se abre nada).
  perform public._mover_efectivo('apertura_turno', -p_efectivo_inicial,
    format('Efectivo inicial del turno #%s (%s)', v_turno.id, v_caja.nombre), v_turno.id);

  return v_turno;
end;
$$;

grant execute on function public.abrir_turno(bigint, numeric) to authenticated;

-- Cerrar turno: solo admin, turno explícito. --------------------------------------------------------

drop function public.cerrar_turno(text, bigint);

create function public.cerrar_turno(
  p_turno_id      bigint,
  p_observaciones text default null
)
returns public.turnos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno    public.turnos;
  v_efectivo numeric(12,2);
begin
  perform public._exigir_admin();

  if p_turno_id is null then
    raise exception 'Elegí el turno que vas a cerrar' using errcode = '22023';
  end if;
  -- for update: espera a las ventas y gastos en curso (toman el turno con for share / for update).
  select * into v_turno from public.turnos where id = p_turno_id for update;
  if v_turno.id is null then
    raise exception 'El turno no existe' using errcode = '22023';
  end if;
  if v_turno.cerrado_en is not null then
    raise exception 'El turno ya estaba cerrado' using errcode = 'P0001';
  end if;

  v_efectivo := public._efectivo_en_caja(v_turno.id);

  update public.turnos t
  -- clock_timestamp(): la hora real del cierre, posterior a toda venta o gasto que se esperó con el
  -- for update (now() es el inicio de la transacción y podría quedar antes de la última venta).
  set cerrado_en          = clock_timestamp(),
      observaciones       = nullif(btrim(p_observaciones), ''),
      cantidad_ventas     = r.cantidad,
      total_efectivo      = r.efectivo,
      total_transferencia = r.transferencia,
      total_tarjeta       = r.tarjeta,
      total_gastos        = r.gastos,
      efectivo_cierre     = v_efectivo
  from (
    select
      (select count(*) from public.ventas v
        where v.turno_id = v_turno.id and not v.anulada)                         as cantidad,
      coalesce(sum(p.monto) filter (where p.medio = 'efectivo'), 0)               as efectivo,
      coalesce(sum(p.monto) filter (where p.medio = 'transferencia'), 0)          as transferencia,
      coalesce(sum(p.monto) filter (where p.medio = 'tarjeta'), 0)                as tarjeta,
      (select coalesce(sum(g.monto), 0) from public.gastos g
        where g.turno_id = v_turno.id and not g.anulado)                         as gastos
    from public.ventas v
    join public.venta_pagos p on p.venta_id = v.id
    where v.turno_id = v_turno.id and not v.anulada
  ) r
  where t.id = v_turno.id
  returning t.* into v_turno;

  if v_efectivo > 0 then
    perform public._mover_efectivo('cierre_turno', v_efectivo,
      format('Cierre del turno #%s', v_turno.id), v_turno.id);
  end if;

  return v_turno;
end;
$$;

grant execute on function public.cerrar_turno(bigint, text) to authenticated;

-- Turno donde se trabaja: abierto, bloqueado para que no se cierre en el medio. Uso interno. ---------
-- p_para_actualizar: for update (gastos: serializa el cálculo del cajón) o for share (ventas).

create function public._turno_para_trabajar(p_turno_id bigint, p_para_actualizar boolean)
returns public.turnos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno public.turnos;
begin
  if p_turno_id is null then
    raise exception 'Elegí la caja en la que estás trabajando' using errcode = '22023';
  end if;
  if p_para_actualizar then
    select * into v_turno from public.turnos where id = p_turno_id for update;
  else
    select * into v_turno from public.turnos where id = p_turno_id for share;
  end if;
  if v_turno.id is null then
    raise exception 'El turno elegido no existe' using errcode = '22023';
  end if;
  -- Se mira después del bloqueo: si un cierre terminó mientras se esperaba, ya se ve cerrado.
  if v_turno.cerrado_en is not null then
    raise exception 'El turno de la caja "%" ya se cerró: elegí una caja abierta',
      (select c.nombre from public.cajas c where c.id = v_turno.caja_id)
      using errcode = 'P0001';
  end if;
  return v_turno;
end;
$$;

revoke execute on function public._turno_para_trabajar(bigint, boolean) from public, anon, authenticated;

-- ¿El turno está abierto? -----------------------------------------------------------------------------
-- La RLS de `turnos` es solo del admin, así que las políticas del cajero (ventas, gastos, comprobantes)
-- no pueden preguntarlo con un `exists` sobre `turnos`: lo preguntan acá. Devuelve solo sí/no (que el
-- turno exista y siga abierto; false si es NULL, como las ventas pasadas o los gastos del admin sin
-- turno), nada de su dinero. No llama a `_exigir_usuario()` porque se evalúa dentro de las políticas:
-- un usuario desactivado tiene que leer 0 filas, no un error; las políticas ya piden `rol_actual()`.

create function public.turno_abierto(p_turno_id bigint)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.turnos t where t.id = p_turno_id and t.cerrado_en is null);
$$;

revoke execute on function public.turno_abierto(bigint) from public, anon;
grant execute on function public.turno_abierto(bigint) to authenticated;

-- Registrar venta: + turno explícito (primer parámetro, obligatorio). Una sola sobrecarga. ---------

drop function public.registrar_venta(bigint, public.medio_pago, text, jsonb, bigint, numeric);

create function public.registrar_venta(
  p_turno_id        bigint,
  p_servicio_id     bigint,
  p_medio_pago      public.medio_pago default null,
  p_patente         text default null,
  p_pagos           jsonb default null,
  p_descuento_id    bigint default null,
  p_precio_esperado numeric default null
)
returns public.ventas
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno      public.turnos;
  v_servicio   public.servicios;
  v_descuento  public.descuentos;
  v_monto_desc numeric(12,2) := 0;
  v_precio     numeric(12,2);
  v_cert       public.certificados;
  v_cert_id    bigint;
  v_venta      public.ventas;
  v_pagos      jsonb;
  v_suma       numeric;
  v_patente    text := nullif(upper(regexp_replace(coalesce(p_patente, ''), '\s', '', 'g')), '');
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
  -- $ 0 exacto se acepta (servicio sin cargo); cualquier otro valor tiene que ser un monto válido.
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

  v_precio := v_servicio.precio;

  if p_descuento_id is not null then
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

  if v_pagos is not null then
    select sum((x ->> 'monto')::numeric) into v_suma from jsonb_array_elements(v_pagos) x;
    if v_suma <> v_precio then
      raise exception 'Las partes del pago suman $ % y el precio es $ %: tienen que coincidir',
        public._pesos(v_suma), public._pesos(v_precio)
        using errcode = '22023';
    end if;
  end if;

  -- usuario_id = quien vende (no el turno: el turno es de la caja).
  insert into public.ventas
    (turno_id, caja_id, usuario_id, servicio_id, servicio_nombre, categoria_id,
     precio, medio_pago, patente,
     precio_lista, monto_descuento, descuento_id, descuento_nombre, descuento_tipo, descuento_valor)
  values
    (v_turno.id, v_turno.caja_id, auth.uid(), v_servicio.id, v_servicio.nombre, v_servicio.categoria_id,
     v_precio, p_medio_pago, v_patente,
     v_servicio.precio, v_monto_desc, v_descuento.id, v_descuento.nombre, v_descuento.tipo, v_descuento.valor)
  returning * into v_venta;

  if v_pagos is null then
    insert into public.venta_pagos (venta_id, medio, monto)
    values (v_venta.id, p_medio_pago, v_venta.precio);
  else
    insert into public.venta_pagos (venta_id, medio, monto)
    select v_venta.id, (x ->> 'medio')::public.medio_pago, (x ->> 'monto')::numeric
    from jsonb_array_elements(v_pagos) x;
  end if;

  if v_servicio.requiere_certificado then
    v_cert_id := public.certificado_para_servicio(v_servicio.id);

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

  -- La parte en efectivo queda en el cajón de la caja hasta el cierre del turno.
  return v_venta;
end;
$$;

grant execute on function public.registrar_venta(bigint, bigint, public.medio_pago, text, jsonb, bigint, numeric)
  to authenticated;

-- Registrar gasto: el turno reemplaza a p_del_turno. ------------------------------------------------
-- p_turno_id: turno abierto de la caja donde se trabaja; el gasto se paga con ese cajón. Obligatorio
-- para el cajero. El admin sin turno paga con la caja de cambio y el gasto no queda en ningún turno.

drop function public.registrar_gasto(bigint, numeric, public.fuente_fondos, text, boolean);

create function public.registrar_gasto(
  p_categoria_id bigint,
  p_monto        numeric,
  p_fuente       public.fuente_fondos,
  p_nota         text,
  p_turno_id     bigint default null
)
returns public.gastos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rol   public.rol_usuario := public._exigir_usuario();
  v_cat   public.categorias_gasto;
  v_turno public.turnos;
begin
  select * into v_cat from public.categorias_gasto where id = p_categoria_id;

  if v_cat.id is null or not v_cat.activa then
    raise exception 'La categoría de gasto no existe o está inactiva' using errcode = '22023';
  end if;
  if v_cat.padre_id is null then
    raise exception 'Elegí una subcategoría, no un rubro' using errcode = '22023';
  end if;
  if not exists (select 1 from public.categorias_gasto where id = v_cat.padre_id and activa) then
    raise exception 'El rubro de la categoría "%" está desactivado', v_cat.nombre using errcode = '22023';
  end if;
  if v_cat.sistema is not null then
    raise exception 'La categoría "%" se registra automáticamente; no se carga a mano', v_cat.nombre
      using errcode = '22023';
  end if;
  if v_rol = 'cajero' and not v_cat.habilitada_caja then
    raise exception 'La categoría "%" no está habilitada para la caja', v_cat.nombre
      using errcode = '42501';
  end if;

  if v_rol = 'cajero' or p_turno_id is not null then
    -- for update: serializa con cerrar_turno, anulaciones, ventas y otros gastos del mismo cajón.
    v_turno := public._turno_para_trabajar(p_turno_id, true);
  end if;

  return public._insertar_gasto(p_categoria_id, p_monto, p_fuente, p_nota, v_turno.id);
end;
$$;

grant execute on function public.registrar_gasto(bigint, numeric, public.fuente_fondos, text, bigint)
  to authenticated;

-- Facturación: el cajero, cualquier venta de un turno abierto. --------------------------------------
-- Como cualquier cajero puede corregir la factura pendiente de una venta ajena, la corrección deja
-- rastro: `actualizado_por` = quién cambió por última vez los datos del cliente (NULL si nadie los
-- corrigió desde que se creó; `creado_por` es quien la preparó). `actualizado_en` (migración 23) es el
-- último cambio de cualquier tipo, también los de la emisión. `authenticated` y `service_role` leen
-- la tabla entera (migraciones 23 y 28): la columna nueva queda legible sin otro grant.

alter table public.comprobantes
  add column actualizado_por uuid references public.perfiles (id);

comment on column public.comprobantes.actualizado_por is
  'Último usuario que corrigió los datos del cliente con preparar_factura (NULL: nadie desde que se creó).';

create or replace function public.preparar_factura(
  p_venta_id bigint,
  p_condicion_iva_id integer,
  p_doc_tipo smallint,
  p_doc_nro bigint,
  p_receptor_nombre text default null
)
returns public.comprobantes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rol       public.rol_usuario := public._exigir_usuario();
  v_config    public.arca_configuracion := public._arca_config_lista();
  v_venta     public.ventas;
  v_condicion public.arca_condiciones_iva;
  v_actual    public.comprobantes;
  v_clase     text;
  v_nombre    text := nullif(regexp_replace(btrim(p_receptor_nombre), '\s+', ' ', 'g'), '');
  v_importes  record;
  v_resultado public.comprobantes;
begin
  select * into v_venta from public.ventas where id = p_venta_id for update;
  if v_venta.id is null then
    raise exception 'La venta no existe' using errcode = '22023';
  end if;
  if v_rol <> 'admin' and not public.turno_abierto(v_venta.turno_id) then
    raise exception 'Solo podés facturar ventas de una caja con el turno abierto' using errcode = '42501';
  end if;
  if v_venta.anulada then
    raise exception 'La venta está anulada: no se puede facturar' using errcode = 'P0001';
  end if;
  if v_venta.precio <= 0 then
    raise exception 'Una venta de $ 0 no se factura' using errcode = 'P0001';
  end if;

  select * into v_condicion from public.arca_condiciones_iva where id = p_condicion_iva_id;
  if v_condicion.id is null then
    raise exception 'Elegí una condición frente al IVA válida' using errcode = '22023';
  end if;
  -- Clase según ARCA: B si la condición la admite (consumidor final, exento…); si no, A.
  v_clase := case
    when 'B' = any (v_condicion.clases) then 'B'
    when 'A' = any (v_condicion.clases) then 'A'
  end;
  if v_clase is null then
    raise exception 'A un receptor "%" no se le puede emitir Factura A ni B', v_condicion.descripcion
      using errcode = 'P0001';
  end if;

  -- Documento del receptor.
  if p_doc_tipo is null or p_doc_tipo not in (80, 96, 99) then
    raise exception 'Elegí el tipo de documento del cliente' using errcode = '22023';
  end if;
  if v_clase = 'A' and p_doc_tipo <> 80 then
    raise exception 'La Factura A requiere el CUIT del cliente' using errcode = 'P0001';
  end if;
  if p_doc_tipo = 99 then
    -- Sin identificar (DocTipo 99) solo el consumidor final: condición 5 según la tabla de
    -- "Condición frente al IVA del receptor" del manual WSFEv1.
    if v_condicion.id <> 5 then
      raise exception 'Para un cliente "%" ingresá su CUIT o DNI', v_condicion.descripcion
        using errcode = 'P0001';
    end if;
    if v_venta.precio >= v_config.tope_identificacion then
      raise exception 'Desde $ % hay que identificar al consumidor final con CUIT o DNI',
        translate(to_char(v_config.tope_identificacion, 'FM999,999,999,990.00'), ',.', '.,') using errcode = 'P0001';
    end if;
    p_doc_nro := 0;
    v_nombre := null;
  else
    if p_doc_tipo = 80 and (p_doc_nro is null or not public.cuit_valido(lpad(p_doc_nro::text, 11, '0'))) then
      raise exception 'El CUIT del cliente no es válido' using errcode = '22023';
    end if;
    if p_doc_tipo = 96 and (p_doc_nro is null or p_doc_nro not between 1000000 and 99999999) then
      raise exception 'El DNI del cliente no es válido' using errcode = '22023';
    end if;
    if v_nombre is null then
      raise exception 'Ingresá el nombre o la razón social del cliente' using errcode = '22023';
    end if;
    if char_length(v_nombre) > 200 then
      raise exception 'El nombre del cliente no puede superar los 200 caracteres' using errcode = '22023';
    end if;
  end if;

  select * into v_actual from public.comprobantes
  where venta_id = p_venta_id and tipo = 'factura' for update;
  if v_actual.estado = 'autorizado' then
    raise exception 'La venta ya está facturada (Factura % %-%)', v_actual.clase,
      lpad(v_actual.punto_venta::text, 5, '0'), lpad(v_actual.numero::text, 8, '0')
      using errcode = 'P0001';
  end if;
  if v_actual.estado = 'procesando' or v_actual.numero_intentado is not null then
    raise exception 'La factura de esta venta ya se envió a ARCA y falta confirmar el resultado: reintentá la emisión'
      using errcode = 'P0001';
  end if;

  select * into v_importes from public._neto_iva(v_venta.precio);

  if v_actual.id is null then
    insert into public.comprobantes (
      venta_id, tipo, clase, cbte_tipo, ambiente, cuit_emisor, punto_venta, fecha_servicio,
      doc_tipo, doc_nro, receptor_nombre, condicion_iva_receptor_id, neto, iva, total, creado_por)
    values (
      v_venta.id, 'factura', v_clase, case v_clase when 'A' then 1 else 6 end,
      v_config.ambiente, v_config.cuit, v_config.punto_venta, public.fecha_local(v_venta.creado_en),
      p_doc_tipo, p_doc_nro, v_nombre, v_condicion.id, v_importes.neto, v_importes.iva,
      v_venta.precio, auth.uid())
    returning * into v_resultado;
  else
    -- Pendiente o rechazada y nunca enviada: se corrigen los datos del cliente.
    update public.comprobantes set
      clase = v_clase, cbte_tipo = case v_clase when 'A' then 1 else 6 end,
      ambiente = v_config.ambiente, cuit_emisor = v_config.cuit, punto_venta = v_config.punto_venta,
      doc_tipo = p_doc_tipo, doc_nro = p_doc_nro, receptor_nombre = v_nombre,
      condicion_iva_receptor_id = v_condicion.id, estado = 'pendiente', mensaje = null,
      actualizado_en = now(), actualizado_por = auth.uid()
    where id = v_actual.id
    returning * into v_resultado;
  end if;
  return v_resultado;
end;
$$;

create or replace function public.puede_emitir_comprobante(p_comprobante_id bigint)
returns public.comprobantes
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_rol  public.rol_usuario := public._exigir_usuario();
  v_comp public.comprobantes;
begin
  select * into v_comp from public.comprobantes where id = p_comprobante_id;
  if v_comp.id is null then
    raise exception 'El comprobante no existe' using errcode = '22023';
  end if;
  if v_rol <> 'admin' then
    if v_comp.tipo = 'nota_credito' then
      raise exception 'Solo un administrador puede emitir notas de crédito' using errcode = '42501';
    end if;
    if not public.turno_abierto((select v.turno_id from public.ventas v where v.id = v_comp.venta_id)) then
      raise exception 'Solo podés facturar ventas de una caja con el turno abierto' using errcode = '42501';
    end if;
  end if;
  if v_comp.estado = 'autorizado' then
    raise exception 'El comprobante ya está autorizado' using errcode = 'P0001';
  end if;
  if v_comp.estado = 'cancelado' then
    raise exception 'El comprobante está cancelado (la venta se anuló)' using errcode = 'P0001';
  end if;
  -- El cajero no reintenta en ráfaga.
  if v_rol <> 'admin' and v_comp.tomado_en > now() - interval '5 seconds' then
    raise exception 'Esperá unos segundos antes de volver a intentar' using errcode = 'P0001';
  end if;
  return v_comp;
end;
$$;

-- RLS: turnos solo admin; el cajero lee lo que pasó en los turnos abiertos. --------------------------
-- El cajero no lee filas de `turnos` (efectivo inicial, efectivo del cierre, observaciones, totales,
-- quién abrió) ni, por lo tanto, de `v_turnos`. Para elegir la caja usa `v_turnos_abiertos`.

drop policy "turnos propios o admin" on public.turnos;
create policy "admin lee los turnos" on public.turnos
  for select to authenticated
  using ((select public.es_admin()));

drop policy "ventas propias o admin" on public.ventas;
create policy "ventas de turnos abiertos o admin" on public.ventas
  for select to authenticated
  using ((select public.es_admin())
         or ((select public.rol_actual()) is not null and public.turno_abierto(ventas.turno_id)));

-- Reemplaza a la de la migración 30 (que delegaba en la RLS de ventas): misma visibilidad, explícita.
drop policy "pagos de ventas visibles" on public.venta_pagos;
create policy "pagos de ventas de turnos abiertos o admin" on public.venta_pagos
  for select to authenticated
  using ((select public.es_admin())
         or ((select public.rol_actual()) is not null
             and public.turno_abierto((select v.turno_id from public.ventas v
                                       where v.id = venta_pagos.venta_id))));

drop policy "gastos propios o admin" on public.gastos;
create policy "gastos de turnos abiertos o admin" on public.gastos
  for select to authenticated
  using ((select public.es_admin())
         or ((select public.rol_actual()) is not null and public.turno_abierto(gastos.turno_id)));

drop policy "comprobantes de ventas propias o admin" on public.comprobantes;
create policy "comprobantes de turnos abiertos o admin" on public.comprobantes
  for select to authenticated
  using ((select public.es_admin())
         or ((select public.rol_actual()) is not null
             and public.turno_abierto((select v.turno_id from public.ventas v
                                       where v.id = comprobantes.venta_id))));

-- Nombre de quien hizo un movimiento ----------------------------------------------------------------
-- El cajero solo lee su propio perfil (y no debe leer el email ni el rol de los demás), pero en el
-- historial de la caja tiene que ver quién hizo cada venta o gasto. Devuelve solo el nombre completo:
-- el admin, de cualquiera; los demás, el propio y el de quien vendió o gastó en un turno abierto.

create function public.nombre_usuario(p_usuario_id uuid)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_usuario();

  return (
    select p.nombre_completo
    from public.perfiles p
    where p.id = p_usuario_id
      and (public.es_admin()
           or p.id = auth.uid()
           or exists (select 1 from public.turnos t join public.ventas v on v.turno_id = t.id
                      where t.cerrado_en is null and v.usuario_id = p.id)
           or exists (select 1 from public.turnos t join public.gastos g on g.turno_id = t.id
                      where t.cerrado_en is null and g.usuario_id = p.id))
  -- security definer: lee `turnos` sin su RLS (solo admin); devuelve un nombre, nunca datos del turno.
  );
end;
$$;

grant execute on function public.nombre_usuario(uuid) to authenticated;

-- Vistas -------------------------------------------------------------------------------------------

-- v_movimientos_caja: mismas columnas; `usuario_nombre` = quién hizo el movimiento, también para el
-- cajero cuando lo hizo un compañero (el join a perfiles solo le devuelve su propio perfil).
create or replace view public.v_movimientos_caja
with (security_invoker = true) as
select
  'venta'::text as tipo,
  v.id,
  v.creado_en as fecha,
  public.fecha_local(v.creado_en) as fecha_local,
  v.turno_id,
  v.caja_id,
  c.nombre as caja_nombre,
  v.usuario_id,
  coalesce(p.nombre_completo, public.nombre_usuario(v.usuario_id)) as usuario_nombre,
  v.servicio_nombre as concepto,
  cs.nombre as detalle,
  coalesce(v.medio_pago::text, 'mixto') as medio,
  v.precio as monto,
  v.patente,
  v.sin_stock,
  v.anulada,
  v.anulada_motivo as motivo_anulacion,
  null::text as nota,
  v.servicio_id,
  null::bigint as categoria_gasto_id,
  (select jsonb_agg(jsonb_build_object('medio', vp.medio, 'monto', vp.monto) order by vp.medio)
   from public.venta_pagos vp where vp.venta_id = v.id) as pagos,
  v.descuento_nombre,
  v.monto_descuento,
  v.precio_lista
from public.ventas v
join public.cajas c on c.id = v.caja_id
left join public.perfiles p on p.id = v.usuario_id
left join public.categorias_servicio cs on cs.id = v.categoria_id
union all
select
  'gasto'::text as tipo,
  g.id,
  g.creado_en as fecha,
  public.fecha_local(g.creado_en) as fecha_local,
  g.turno_id,
  g.caja_id,
  c.nombre as caja_nombre,
  g.usuario_id,
  coalesce(p.nombre_completo, public.nombre_usuario(g.usuario_id)) as usuario_nombre,
  sub.nombre as concepto,
  rubro.nombre as detalle,
  g.fuente::text as medio,
  - g.monto as monto,
  null::text as patente,
  false as sin_stock,
  g.anulado as anulada,
  g.anulado_motivo as motivo_anulacion,
  g.nota,
  null::bigint as servicio_id,
  g.categoria_id as categoria_gasto_id,
  null::jsonb as pagos,
  null::text as descuento_nombre,
  null::numeric(12,2) as monto_descuento,
  null::numeric(12,2) as precio_lista
from public.gastos g
left join public.cajas c on c.id = g.caja_id
left join public.perfiles p on p.id = g.usuario_id
join public.categorias_gasto sub on sub.id = g.categoria_id
left join public.categorias_gasto rubro on rubro.id = sub.padre_id;

-- v_turnos: sin "cajero del turno": `atendido_por` = quienes
-- vendieron o gastaron en el turno (más el cajero asignado de los turnos anteriores a esta
-- migración), y `abierto_por` / `abierto_por_nombre` = el admin que lo abrió. Solo admin: la RLS de
-- `turnos` le devuelve 0 filas a cualquier otro.
drop view public.v_turnos;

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
  t.total_transferencia,
  t.total_tarjeta,
  t.total_gastos,
  c.nombre as caja_nombre,
  t.cerrado_en is null as abierto,
  coalesce(v.cantidad, 0::bigint) as ventas_cantidad,
  coalesce(vp.efectivo, 0::numeric)::numeric(14,2) as ventas_efectivo,
  coalesce(vp.transferencia, 0::numeric)::numeric(14,2) as ventas_transferencia,
  coalesce(vp.tarjeta, 0::numeric)::numeric(14,2) as ventas_tarjeta,
  coalesce(v.total, 0::numeric)::numeric(14,2) as ventas_total,
  coalesce(g.total, 0::numeric)::numeric(14,2) as gastos_total,
  (coalesce(v.total, 0::numeric) - coalesce(g.total, 0::numeric))::numeric(14,2) as neto,
  t.efectivo_inicial,
  coalesce(g.efectivo, 0::numeric)::numeric(14,2) as gastos_efectivo,
  (case
     when t.cerrado_en is null
       then coalesce(t.efectivo_inicial, 0) + coalesce(vp.efectivo, 0) - coalesce(g.efectivo, 0)
     else t.efectivo_cierre
   end)::numeric(14,2) as efectivo_en_caja,
  t.efectivo_cierre,
  t.abierto_por,
  ap.nombre_completo as abierto_por_nombre,
  coalesce(a.nombres, '{}'::text[]) as atendido_por
from public.turnos t
join public.cajas c on c.id = t.caja_id
left join public.perfiles ap on ap.id = t.abierto_por
left join lateral (
  select count(*) as cantidad,
         sum(ventas.precio) as total
  from public.ventas
  where ventas.turno_id = t.id and not ventas.anulada
) v on true
left join lateral (
  select sum(pg.monto) filter (where pg.medio = 'efectivo') as efectivo,
         sum(pg.monto) filter (where pg.medio = 'transferencia') as transferencia,
         sum(pg.monto) filter (where pg.medio = 'tarjeta') as tarjeta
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

-- Turnos abiertos para elegir la caja donde trabajar: sin dinero. Como la RLS de `turnos` es solo del
-- admin, la lectura pasa por una función security definer que devuelve únicamente estas cuatro
-- columnas; la vista (security_invoker, como todas) la envuelve para que el cliente siga consultando
-- `v_turnos_abiertos`. Un usuario desactivado recibe el error de `_exigir_usuario()`.
create function public.turnos_abiertos()
returns table (id bigint, caja_id bigint, caja_nombre text, abierto_en timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_usuario();

  return query
  select t.id, t.caja_id, c.nombre, t.abierto_en
  from public.turnos t
  join public.cajas c on c.id = t.caja_id
  where t.cerrado_en is null
  order by c.nombre;
end;
$$;

revoke execute on function public.turnos_abiertos() from public, anon;
grant execute on function public.turnos_abiertos() to authenticated;

create view public.v_turnos_abiertos
with (security_invoker = true) as
select ta.id, ta.caja_id, ta.caja_nombre, ta.abierto_en
from public.turnos_abiertos() ta;

grant select on public.v_turnos_abiertos to authenticated;

-- v_comprobantes: + quién corrigió por última vez los datos del cliente y cuándo cambió (al final:
-- create or replace solo permite agregar columnas al final). `arca` (service_role) la lee entera.
create or replace view public.v_comprobantes
with (security_invoker = true)
as
select
  c.id, c.venta_id, v.turno_id, c.tipo, c.asociado_id, c.clase, c.cbte_tipo, c.ambiente,
  c.cuit_emisor, c.punto_venta, c.numero, c.estado, c.fecha, c.fecha_servicio, c.doc_tipo,
  c.doc_nro, c.receptor_nombre, c.condicion_iva_receptor_id, ci.descripcion as condicion_iva_receptor,
  c.neto, c.iva, c.total, c.cae, c.cae_vencimiento, c.mensaje, c.intentos,
  (c.numero_intentado is not null) as a_reconciliar, c.creado_en, c.autorizado_en,
  v.servicio_nombre, v.patente,
  a.cbte_tipo as asociado_cbte_tipo, a.punto_venta as asociado_punto_venta,
  a.numero as asociado_numero, a.fecha as asociado_fecha,
  case when c.estado = 'autorizado' then
    'https://www.arca.gob.ar/fe/qr/?p=' || replace(encode(convert_to(jsonb_build_object(
      'ver', 1,
      'fecha', to_char(c.fecha, 'YYYY-MM-DD'),
      'cuit', c.cuit_emisor::bigint,
      'ptoVta', c.punto_venta,
      'tipoCmp', c.cbte_tipo,
      'nroCmp', c.numero,
      'importe', c.total,
      'moneda', 'PES',
      'ctz', 1,
      'tipoDocRec', c.doc_tipo,
      'nroDocRec', c.doc_nro,
      'tipoCodAut', 'E',
      'codAut', c.cae::bigint
    )::text, 'UTF8'), 'base64'), E'\n', '')
  end as qr_url,
  c.emisor_razon_social, c.emisor_domicilio, c.emisor_iibb, c.emisor_inicio_actividades,
  c.creado_por, c.actualizado_por, c.actualizado_en
from public.comprobantes c
join public.ventas v on v.id = c.venta_id
join public.arca_condiciones_iva ci on ci.id = c.condicion_iva_receptor_id
left join public.comprobantes a on a.id = c.asociado_id;

-- Cajas para abrir turno (admin): libre u ocupada, sin persona. ------------------------------------

drop function public.cajas_para_turno();

create function public.cajas_para_turno()
returns table (id bigint, nombre text, ocupada boolean, turno_id bigint, abierto_en timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();

  return query
  select c.id, c.nombre, t.id is not null, t.id, t.abierto_en
  from public.cajas c
  left join public.turnos t on t.caja_id = c.id and t.cerrado_en is null
  where c.activa
  order by c.nombre;
end;
$$;

grant execute on function public.cajas_para_turno() to authenticated;

-- ---------------------------------------------------------------------
-- 20261122000034_fondos.sql
-- ---------------------------------------------------------------------
-- Fondos (decisiones del negocio, 2026-11-22): la sección "Caja de efectivo" del admin pasa a ser
-- "Fondos", con pestañas Efectivo · Transferencia · Crédito/Débito · Mixto. Solo admin.
--
-- * Cuentas (`cuenta_fondos`): 'efectivo' (la caja de cambio de siempre, sin cambios de
--   comportamiento), 'transferencia' y 'tarjeta' (la pestaña "Crédito/Débito": el sistema tiene un
--   solo medio 'tarjeta', no se separa). "Mixto" NO es una cuenta: es informativa (ver más abajo).
--   El enum incluye 'efectivo' para que el libro unificado y el resumen tengan una sola columna
--   `cuenta`; `movimiento_fondos('efectivo', ...)` deriva en `movimiento_efectivo` (la misma regla y
--   el mismo libro de siempre). `create type` (no `alter type add value`): se puede usar en la misma
--   transacción de `npm run sql:produccion`.
--
-- * El libro de transferencia y tarjeta se CALCULA (vista `v_movimientos_fondos`), no se copia con
--   triggers: nunca se desincroniza con ventas, pagos, gastos ni compras. Sus filas:
--     - venta           (+) cada fila de `venta_pagos` del medio, con monto > 0 (incluye la parte de
--                           un pago mixto y las ventas pasadas), fecha = `ventas.creado_en`.
--     - venta_anulada   (−) el reverso de esa fila si la venta se anuló, fecha = `ventas.anulada_en`.
--     - gasto / compra  (−) `gastos` con `fuente = 'transferencia'`, fecha = `gastos.creado_en`.
--     - gasto_anulado / compra_anulada (+) su reverso, fecha = `gastos.anulado_en`.
--     - manual          (±) `movimientos_fondos` (fondo inicial, ingreso, retiro).
--   Compras de certificados: se cuentan por su GASTO automático (`compras_certificado.gasto_id`),
--   nunca por la fila de la compra, así no hay doble conteo. Corregir una compra anula su gasto
--   (reverso `compra_anulada` en la fecha de la corrección) y la corregida trae su gasto nuevo.
--   La tarjeta no tiene egresos automáticos (`fuente_fondos` es efectivo o transferencia).
--   Los egresos automáticos nunca se rechazan (comportamiento de siempre): el saldo de transferencia
--   puede quedar negativo y se muestra así. Un retiro MANUAL no puede dejarlo negativo.
--
-- * Efectivo en el libro unificado: una fila por cada `movimientos_efectivo` (mismos montos y
--   fechas): el saldo es el de `caja_efectivo`. Las ventas en efectivo de un turno abierto están en
--   el cajón, no en la caja de cambio: llegan con el `cierre_turno`.
--
-- * Mixto: `v_ventas_mixtas` (detalle) y `resumen_ventas_mixtas()` (totales). Cada parte de una venta
--   mixta YA está en su cuenta (transferencia y tarjeta como fila `venta`; efectivo vía cajón →
--   cierre de turno), así que estas cifras nunca se suman a las cuentas.
--
-- * Paginación del libro: clave estable (fecha desc, clave desc). `clave` es única en toda la vista:
--   '<origen>:<id 19 dígitos>' (+ ':<medio>' en ventas).

-- Tipos ---------------------------------------------------------------------------------------------

create type public.cuenta_fondos as enum ('efectivo', 'transferencia', 'tarjeta');
create type public.tipo_mov_fondos as enum ('fondo_inicial', 'ingreso', 'retiro');

-- Cuentas (una fila por cuenta): se bloquea con `for update` para serializar los retiros manuales. --

create table public.cuentas_fondos (
  cuenta public.cuenta_fondos primary key
);

comment on table public.cuentas_fondos is
  'Una fila por cuenta de Fondos. Se bloquea (for update) para que dos retiros simultáneos no dejen el saldo negativo.';

insert into public.cuentas_fondos (cuenta) values ('efectivo'), ('transferencia'), ('tarjeta');

alter table public.cuentas_fondos enable row level security;
create policy "admin lee cuentas de fondos" on public.cuentas_fondos
  for select to authenticated using ((select public.es_admin()));
grant select on public.cuentas_fondos to authenticated;

-- Movimientos manuales de transferencia y tarjeta (el efectivo sigue en movimientos_efectivo). ------

create table public.movimientos_fondos (
  id         bigint generated always as identity primary key,
  cuenta     public.cuenta_fondos not null
    constraint movimientos_fondos_cuenta_no_efectivo check (cuenta <> 'efectivo'),
  tipo       public.tipo_mov_fondos not null,
  -- Con signo: + entra, − sale (solo el retiro resta).
  monto      numeric(12,2) not null
    constraint movimientos_fondos_monto_valido check (monto <> 'NaN'::numeric and monto <> 0),
  nota       text not null
    constraint movimientos_fondos_nota_largo check (char_length(btrim(nota)) between 1 and 500),
  usuario_id uuid not null references public.perfiles (id),
  creado_en  timestamptz not null default now(),
  constraint movimientos_fondos_signo check ((tipo = 'retiro') = (monto < 0))
);

create index movimientos_fondos_cuenta on public.movimientos_fondos (cuenta, creado_en desc);

alter table public.movimientos_fondos enable row level security;
create policy "admin lee movimientos de fondos" on public.movimientos_fondos
  for select to authenticated using ((select public.es_admin()));
grant select on public.movimientos_fondos to authenticated;

-- Índices para armar el libro. ----------------------------------------------------------------------

create index venta_pagos_medio on public.venta_pagos (medio, venta_id);
create index gastos_transferencia on public.gastos (creado_en desc) where fuente = 'transferencia';
create index ventas_mixtas on public.ventas (id desc) where medio_pago is null;

-- Libro unificado -----------------------------------------------------------------------------------
-- security_invoker: cada tabla base aplica su RLS. Además se filtra por es_admin(): la RLS de
-- ventas, venta_pagos y gastos deja al cajero leer lo de los turnos abiertos, y Fondos es solo admin.
-- De `ventas` usa solo columnas con grant (nunca costos).

create view public.v_movimientos_fondos
with (security_invoker = true) as
with libro as (
  -- Ventas por transferencia o tarjeta (también la parte de un pago mixto y las ventas pasadas).
  select
    p.medio::text::public.cuenta_fondos               as cuenta,
    format('venta:%s:%s', lpad(v.id::text, 19, '0'), p.medio) as clave,
    v.creado_en                                        as fecha,
    'venta'::text                                      as origen,
    'venta'::text                                      as tipo,
    'ingreso'::text                                    as sentido,
    v.servicio_nombre || coalesce(' — ' || v.patente, '') as descripcion,
    null::text                                         as nota,
    p.monto                                            as monto,
    v.usuario_id                                       as usuario_id,
    v.id                                               as venta_id,
    null::bigint                                       as gasto_id,
    null::bigint                                       as compra_id,
    null::bigint                                       as movimiento_id,
    v.turno_id                                         as turno_id,
    v.caja_id                                          as caja_id,
    (v.medio_pago is null)                             as pago_mixto,
    (v.turno_id is null)                               as venta_pasada
  from public.venta_pagos p
  join public.ventas v on v.id = p.venta_id
  where p.medio in ('transferencia', 'tarjeta') and p.monto > 0

  union all
  -- Reverso de una venta anulada, en la fecha de la anulación.
  select
    p.medio::text::public.cuenta_fondos,
    format('venta_anulada:%s:%s', lpad(v.id::text, 19, '0'), p.medio),
    v.anulada_en,
    'venta_anulada', 'venta_anulada', 'ingreso',
    'Anulación de venta #' || v.id || ': ' || v.servicio_nombre || coalesce(' — ' || v.patente, ''),
    v.anulada_motivo,
    -p.monto,
    v.anulada_por,
    v.id, null, null, null,
    v.turno_id, v.caja_id,
    (v.medio_pago is null), (v.turno_id is null)
  from public.venta_pagos p
  join public.ventas v on v.id = p.venta_id
  where p.medio in ('transferencia', 'tarjeta') and p.monto > 0 and v.anulada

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
    false, false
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
    false, false
  from public.gastos g
  join public.categorias_gasto sub on sub.id = g.categoria_id
  left join public.categorias_gasto rubro on rubro.id = sub.padre_id
  left join public.compras_certificado c on c.gasto_id = g.id
  left join public.certificados cert on cert.id = c.certificado_id
  where g.fuente = 'transferencia' and g.anulado

  union all
  -- Movimientos manuales de transferencia y tarjeta.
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
    false, false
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
    case when e.tipo in ('fondo_inicial', 'ingreso', 'venta', 'anulacion_venta', 'cierre_turno')
         then 'ingreso' else 'egreso' end,
    case
      when e.tipo = 'fondo_inicial' then 'Fondo inicial'
      when e.tipo = 'ingreso' then 'Ingreso'
      when e.tipo = 'retiro' then 'Retiro'
      when e.tipo = 'venta' then v.servicio_nombre || coalesce(' — ' || v.patente, '')
      when e.tipo = 'anulacion_venta' then
        'Anulación de venta #' || v.id || ': ' || v.servicio_nombre || coalesce(' — ' || v.patente, '')
      when e.tipo = 'gasto' then
        case when c.id is null then coalesce(rubro.nombre || ' › ', '') || sub.nombre
             else 'Compra de certificados: ' || cert.nombre end
      when e.tipo = 'anulacion_gasto' then
        case when c.id is null then 'Anulación de gasto: ' || coalesce(rubro.nombre || ' › ', '') || sub.nombre
             else 'Corrección de compra de certificados: ' || cert.nombre end
      when e.tipo = 'apertura_turno' then 'Apertura de turno'
      when e.tipo = 'cierre_turno' then 'Cierre de turno'
      else e.tipo::text
    end,
    e.nota,
    e.monto,
    e.usuario_id,
    e.venta_id, e.gasto_id, c.id, e.id,
    coalesce(e.turno_id, v.turno_id, g.turno_id),
    coalesce(t.caja_id, v.caja_id, g.caja_id),
    coalesce(v.id is not null and v.medio_pago is null, false), coalesce(v.id is not null and v.turno_id is null, false)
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
  public.fecha_local(l.fecha) as fecha_local,
  l.origen,
  l.tipo,
  l.sentido,
  l.descripcion,
  l.nota,
  l.monto::numeric(12,2)     as monto,
  l.usuario_id,
  u.nombre_completo           as usuario_nombre,
  l.venta_id,
  l.gasto_id,
  l.compra_id,
  l.movimiento_id,
  l.turno_id,
  l.caja_id,
  cj.nombre                   as caja_nombre,
  l.pago_mixto,
  l.venta_pasada
from libro l
left join public.perfiles u on u.id = l.usuario_id
left join public.cajas cj on cj.id = l.caja_id
where (select public.es_admin());

comment on view public.v_movimientos_fondos is
  'Libro de Fondos (solo admin): efectivo (caja de cambio), transferencia y tarjeta. Monto con signo. Paginar por (fecha desc, clave desc).';

grant select on public.v_movimientos_fondos to authenticated;

-- Ventas con pago mixto (pestaña informativa "Mixto"). -----------------------------------------------

create view public.v_ventas_mixtas
with (security_invoker = true) as
select
  v.id,
  v.creado_en,
  public.fecha_local(v.creado_en) as fecha_local,
  v.turno_id,
  v.caja_id,
  cj.nombre                       as caja_nombre,
  v.servicio_nombre,
  v.patente,
  v.usuario_id,
  u.nombre_completo               as usuario_nombre,
  v.precio,
  coalesce(pg.efectivo, 0)::numeric(12,2)      as pago_efectivo,
  coalesce(pg.transferencia, 0)::numeric(12,2) as pago_transferencia,
  coalesce(pg.tarjeta, 0)::numeric(12,2)       as pago_tarjeta,
  pg.pagos,
  v.anulada,
  v.anulada_en,
  v.anulada_motivo
from public.ventas v
left join public.cajas cj on cj.id = v.caja_id
left join public.perfiles u on u.id = v.usuario_id
left join lateral (
  select sum(p.monto) filter (where p.medio = 'efectivo')      as efectivo,
         sum(p.monto) filter (where p.medio = 'transferencia') as transferencia,
         sum(p.monto) filter (where p.medio = 'tarjeta')       as tarjeta,
         jsonb_agg(jsonb_build_object('medio', p.medio, 'monto', p.monto) order by p.medio) as pagos
  from public.venta_pagos p
  where p.venta_id = v.id
) pg on true
where v.medio_pago is null
  and v.turno_id is not null
  and (select public.es_admin());

comment on view public.v_ventas_mixtas is
  'Ventas con pago mixto (solo admin, informativa): cada parte ya cuenta en su cuenta de Fondos. Paginar por id desc.';

grant select on public.v_ventas_mixtas to authenticated;

-- Movimiento manual ---------------------------------------------------------------------------------

create function public.movimiento_fondos(
  p_cuenta public.cuenta_fondos,
  p_tipo   public.tipo_mov_fondos,
  p_monto  numeric,
  p_nota   text
)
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
    raise exception 'Elegí la cuenta (efectivo, transferencia o tarjeta)' using errcode = '22023';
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
        raise exception 'No alcanza el saldo de %: hay $ % y el retiro es de $ %',
          case p_cuenta when 'transferencia' then 'transferencias' else 'crédito/débito' end,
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

revoke all on function public.movimiento_fondos(public.cuenta_fondos, public.tipo_mov_fondos, numeric, text)
  from public, anon;
grant execute on function public.movimiento_fondos(public.cuenta_fondos, public.tipo_mov_fondos, numeric, text)
  to authenticated;

-- Totales por cuenta --------------------------------------------------------------------------------
-- saldo: de todos los tiempos. ingresos / egresos / neto: filas del libro con fecha_local en el rango.
-- ingresos = suma de las filas de sentido 'ingreso' (ventas menos sus anulaciones, ingresos manuales,
-- cierres de turno); egresos = −suma de las de sentido 'egreso' (gastos y compras menos sus
-- anulaciones, retiros, aperturas de turno). neto = ingresos − egresos = suma del libro en el rango.

create function public.resumen_fondos(p_desde date default null, p_hasta date default null)
returns table (
  cuenta               public.cuenta_fondos,
  saldo                numeric(14,2),
  ingresos             numeric(14,2),
  egresos              numeric(14,2),
  neto                 numeric(14,2),
  cantidad_movimientos bigint
)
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
  with en_rango as (
    select f.cuenta, f.sentido, f.monto
    from public.v_movimientos_fondos f
    where (p_desde is null or f.fecha_local >= p_desde)
      and (p_hasta is null or f.fecha_local <= p_hasta)
  )
  select
    c.c,
    coalesce((select sum(f.monto) from public.v_movimientos_fondos f where f.cuenta = c.c), 0)::numeric(14,2),
    coalesce((select sum(r.monto) from en_rango r where r.cuenta = c.c and r.sentido = 'ingreso'), 0)::numeric(14,2),
    coalesce((select -sum(r.monto) from en_rango r where r.cuenta = c.c and r.sentido = 'egreso'), 0)::numeric(14,2),
    coalesce((select sum(r.monto) from en_rango r where r.cuenta = c.c), 0)::numeric(14,2),
    (select count(*) from en_rango r where r.cuenta = c.c)
  from unnest(enum_range(null::public.cuenta_fondos)) as c(c)
  order by c.c;
end;
$$;

revoke all on function public.resumen_fondos(date, date) from public, anon;
grant execute on function public.resumen_fondos(date, date) to authenticated;

-- Totales de ventas mixtas (informativo) ------------------------------------------------------------
-- Ventas mixtas no anuladas con fecha de venta (día de negocio) en el rango, como resumen_diario().
-- `incluido_en_cuentas` es siempre true: estas cifras ya están en las cuentas, no se suman.

create function public.resumen_ventas_mixtas(p_desde date default null, p_hasta date default null)
returns table (
  cantidad_ventas     bigint,
  total               numeric(14,2),
  total_efectivo      numeric(14,2),
  total_transferencia numeric(14,2),
  total_tarjeta       numeric(14,2),
  incluido_en_cuentas boolean
)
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
    coalesce(sum(p.monto) filter (where p.medio = 'transferencia'), 0)::numeric(14,2),
    coalesce(sum(p.monto) filter (where p.medio = 'tarjeta'), 0)::numeric(14,2),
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

revoke all on function public.resumen_ventas_mixtas(date, date) from public, anon;
grant execute on function public.resumen_ventas_mixtas(date, date) to authenticated;

-- ---------------------------------------------------------------------
-- 20261123000035_ventas_tiempo_real.sql
-- ---------------------------------------------------------------------
-- Ventas en tiempo real (decisión del negocio, 2026-11-23).
--
-- La pantalla de Ventas del admin muestra los turnos abiertos con sus totales y sus ventas EN VIVO
-- (Realtime) y el historial de turnos filtrado por fecha de apertura, con los totales del rango.
--
-- 1. `v_turnos.fecha_apertura` = día de negocio (hora AR) de la apertura, para filtrar por fecha sin
--    calcular husos horarios en el cliente. Se agrega AL FINAL (create or replace view no deja
--    reordenar columnas); el resto de la vista no cambia.
-- 2. `resumen_turnos(p_desde, p_hasta)`: totales sumados de los turnos abiertos en el rango (solo
--    admin). La suma la hace la BD: el frontend nunca suma dinero.
-- 3. Realtime (`postgres_changes`) de `ventas`, `venta_pagos`, `gastos`, `turnos` y `comprobantes`.
--    Seguridad: Realtime evalúa la RLS de cada suscriptor sobre cada cambio y solo envía las columnas
--    con privilegio SELECT (`has_column_privilege` en `realtime.apply_rls`). Por eso:
--      - los costos de `ventas` (sin grant por columna) nunca viajan;
--      - el cajero no recibe nada de `turnos` (RLS solo admin) ni de turnos cerrados;
--      - recibe solo lo que ya puede leer por REST (ventas, pagos, gastos y comprobantes de los
--        turnos abiertos).
--    La UI usa los eventos solo como aviso para volver a consultar (las vistas siguen siendo la
--    fuente de los totales).

-- 1. v_turnos + fecha_apertura ----------------------------------------------------------------------

create or replace view public.v_turnos
with (security_invoker = true) as
select
  t.id,
  t.caja_id,
  t.abierto_en,
  t.cerrado_en,
  t.observaciones,
  t.cantidad_ventas,
  t.total_efectivo,
  t.total_transferencia,
  t.total_tarjeta,
  t.total_gastos,
  c.nombre as caja_nombre,
  t.cerrado_en is null as abierto,
  coalesce(v.cantidad, 0::bigint) as ventas_cantidad,
  coalesce(vp.efectivo, 0::numeric)::numeric(14,2) as ventas_efectivo,
  coalesce(vp.transferencia, 0::numeric)::numeric(14,2) as ventas_transferencia,
  coalesce(vp.tarjeta, 0::numeric)::numeric(14,2) as ventas_tarjeta,
  coalesce(v.total, 0::numeric)::numeric(14,2) as ventas_total,
  coalesce(g.total, 0::numeric)::numeric(14,2) as gastos_total,
  (coalesce(v.total, 0::numeric) - coalesce(g.total, 0::numeric))::numeric(14,2) as neto,
  t.efectivo_inicial,
  coalesce(g.efectivo, 0::numeric)::numeric(14,2) as gastos_efectivo,
  (case
     when t.cerrado_en is null
       then coalesce(t.efectivo_inicial, 0) + coalesce(vp.efectivo, 0) - coalesce(g.efectivo, 0)
     else t.efectivo_cierre
   end)::numeric(14,2) as efectivo_en_caja,
  t.efectivo_cierre,
  t.abierto_por,
  ap.nombre_completo as abierto_por_nombre,
  coalesce(a.nombres, '{}'::text[]) as atendido_por,
  public.fecha_local(t.abierto_en) as fecha_apertura
from public.turnos t
join public.cajas c on c.id = t.caja_id
left join public.perfiles ap on ap.id = t.abierto_por
left join lateral (
  select count(*) as cantidad,
         sum(ventas.precio) as total
  from public.ventas
  where ventas.turno_id = t.id and not ventas.anulada
) v on true
left join lateral (
  select sum(pg.monto) filter (where pg.medio = 'efectivo') as efectivo,
         sum(pg.monto) filter (where pg.medio = 'transferencia') as transferencia,
         sum(pg.monto) filter (where pg.medio = 'tarjeta') as tarjeta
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

-- 2. resumen_turnos ---------------------------------------------------------------------------------
-- Turnos con apertura (día de negocio) en el rango; sin rango, todos. Totales en vivo de `v_turnos`
-- (sin anulados), sumados.

create function public.resumen_turnos(p_desde date default null, p_hasta date default null)
returns table (
  cantidad_turnos      bigint,
  turnos_abiertos      bigint,
  ventas_cantidad      bigint,
  ventas_efectivo      numeric(14,2),
  ventas_transferencia numeric(14,2),
  ventas_tarjeta       numeric(14,2),
  ventas_total         numeric(14,2),
  gastos_total         numeric(14,2),
  neto                 numeric(14,2)
)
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
    coalesce(sum(t.ventas_transferencia), 0)::numeric(14,2),
    coalesce(sum(t.ventas_tarjeta), 0)::numeric(14,2),
    coalesce(sum(t.ventas_total), 0)::numeric(14,2),
    coalesce(sum(t.gastos_total), 0)::numeric(14,2),
    coalesce(sum(t.neto), 0)::numeric(14,2)
  from public.v_turnos t
  where (p_desde is null or t.fecha_apertura >= p_desde)
    and (p_hasta is null or t.fecha_apertura <= p_hasta);
end;
$$;

revoke all on function public.resumen_turnos(date, date) from public, anon;
grant execute on function public.resumen_turnos(date, date) to authenticated;

-- 3. Realtime ---------------------------------------------------------------------------------------

alter publication supabase_realtime
  add table public.ventas, public.venta_pagos, public.gastos, public.turnos, public.comprobantes;

-- ---------------------------------------------------------------------
-- 20261123000036_impuestos.sql
-- ---------------------------------------------------------------------
-- Impuestos (decisiones del negocio, 2026-11-23). Solo admin; es un REPORTE.
--
-- * Catálogo `impuestos`: nombre (normalizado, único sin mayúsculas), tipo (porcentaje o monto fijo
--   por venta), valor, medios de pago alcanzados (uno o más; "todos" = los tres) y activo. CRUD
--   directo con grants por columna; un impuesto usado en una venta no se borra (FK): se desactiva.
-- * Servicios alcanzados: todos (`todos_servicios`, incluye los que se creen después) o una lista
--   (`impuesto_servicios`). Se fijan de una vez con `fijar_servicios_impuesto()` (atómica).
-- * NO cambia lo que paga el cliente: el precio, el cobro, el cajón, la factura y Fondos siguen igual.
--   Del precio cobrado, la BD calcula cuánto corresponde a cada impuesto y lo guarda como FOTO en
--   `venta_impuestos` al registrarse la venta (también las de fecha pasada). Cambiar o desactivar un
--   impuesto después no cambia las ventas anteriores; un impuesto nuevo cuenta desde que se crea.
-- * Cálculo por venta (una fila por impuesto y medio, solo si el monto es > 0):
--     base alcanzada = suma de las partes de `venta_pagos` pagadas con medios del impuesto;
--     porcentaje → total = round(base alcanzada × valor / 100, 2);
--     monto fijo → total = round(valor × base alcanzada / precio, 2) (todo el valor si la venta se
--                  pagó entera con medios alcanzados; precio $ 0 → el valor entero);
--     el total se reparte entre los medios alcanzados en proporción a lo pagado con cada uno
--     (prorrateo, como en un pago mixto) y la parte más grande se lleva el redondeo: la suma por
--     medio da exactamente el total.
-- * Lo calcula un trigger de sentencia sobre `venta_pagos` (las RPC insertan todos los pagos de una
--   venta en una sola sentencia), con todos los pagos de la venta: no hace falta tocar las RPC de
--   venta y no hay forma de registrar una venta sin su cálculo. Las anuladas conservan su foto y los
--   reportes las excluyen.
-- * Reporte (admin): `resumen_impuestos(desde, hasta, turno)`: total y por impuesto, con cantidad de
--   ventas y el monto por efectivo, transferencia y tarjeta. Período por día de negocio de la venta.

create type public.tipo_impuesto as enum ('porcentaje', 'monto_fijo');

-- Catálogo ------------------------------------------------------------------------------------------

create table public.impuestos (
  id              bigint generated always as identity primary key,
  nombre          text not null
    constraint impuestos_nombre_valido check (btrim(nombre) <> '' and char_length(nombre) <= 100),
  tipo            public.tipo_impuesto not null,
  -- Porcentaje: 0 < valor < 100 (hasta 2 decimales). Monto fijo: pesos por venta, > 0.
  valor           numeric(12,2) not null
    constraint impuestos_valor_valido
      check (valor <> 'NaN'::numeric and valor > 0 and (tipo <> 'porcentaje' or valor < 100)),
  medios          public.medio_pago[] not null default array['efectivo', 'transferencia', 'tarjeta']::public.medio_pago[]
    -- Al menos uno, sin nulos ni repetidos.
    constraint impuestos_medios_validos check (
      cardinality(medios) >= 1
      and array_position(medios, null) is null
      and cardinality(array_positions(medios, 'efectivo')) <= 1
      and cardinality(array_positions(medios, 'transferencia')) <= 1
      and cardinality(array_positions(medios, 'tarjeta')) <= 1),
  todos_servicios boolean not null default false,
  activo          boolean not null default true,
  creado_en       timestamptz not null default now(),
  actualizado_en  timestamptz not null default now()
);

create unique index impuestos_nombre_unico on public.impuestos (lower(nombre));

create trigger impuestos_normalizar_nombre
  before insert or update of nombre on public.impuestos
  for each row execute function public.tg_normalizar_nombre();
create trigger impuestos_actualizado_en
  before update on public.impuestos
  for each row execute function public.tg_actualizado_en();

create table public.impuesto_servicios (
  impuesto_id bigint not null references public.impuestos (id) on delete cascade,
  servicio_id bigint not null references public.servicios (id) on delete cascade,
  primary key (impuesto_id, servicio_id)
);

create index impuesto_servicios_servicio on public.impuesto_servicios (servicio_id);

-- Foto de cada venta -------------------------------------------------------------------------------

create table public.venta_impuestos (
  venta_id        bigint not null references public.ventas (id) on delete cascade,
  -- Sin cascade: un impuesto usado no se borra (se desactiva).
  impuesto_id     bigint not null references public.impuestos (id),
  impuesto_nombre text not null check (char_length(impuesto_nombre) <= 100),
  tipo            public.tipo_impuesto not null,
  valor           numeric(12,2) not null check (valor <> 'NaN'::numeric and valor > 0),
  medio           public.medio_pago not null,
  -- Lo pagado con este medio (la parte de `venta_pagos`).
  base            numeric(12,2) not null check (base <> 'NaN'::numeric and base >= 0),
  monto           numeric(12,2) not null check (monto <> 'NaN'::numeric and monto > 0),
  primary key (venta_id, impuesto_id, medio)
);

create index venta_impuestos_impuesto on public.venta_impuestos (impuesto_id);

-- RLS y grants (todo solo admin) -------------------------------------------------------------------

alter table public.impuestos enable row level security;
alter table public.impuesto_servicios enable row level security;
alter table public.venta_impuestos enable row level security;

create policy "admin lee impuestos" on public.impuestos
  for select to authenticated using ((select public.es_admin()));
create policy "admin crea impuestos" on public.impuestos
  for insert to authenticated with check ((select public.es_admin()));
create policy "admin edita impuestos" on public.impuestos
  for update to authenticated using ((select public.es_admin())) with check ((select public.es_admin()));
create policy "admin borra impuestos" on public.impuestos
  for delete to authenticated using ((select public.es_admin()));

create policy "admin lee servicios de impuestos" on public.impuesto_servicios
  for select to authenticated using ((select public.es_admin()));

create policy "admin lee impuestos de ventas" on public.venta_impuestos
  for select to authenticated using ((select public.es_admin()));

grant select (id, nombre, tipo, valor, medios, todos_servicios, activo, creado_en, actualizado_en)
  on public.impuestos to authenticated;
-- Los servicios (todos o la lista) se fijan solo con fijar_servicios_impuesto().
grant insert (nombre, tipo, valor, medios, activo), update (nombre, tipo, valor, medios, activo), delete
  on public.impuestos to authenticated;
grant select on public.impuesto_servicios to authenticated;
grant select on public.venta_impuestos to authenticated;

-- Fijar de una vez los servicios alcanzados (admin) -----------------------------------------------
-- p_todos = true: todos los servicios, también los que se creen después (la lista queda vacía).
-- p_todos = false: solo los de p_servicio_ids ('{}' = ninguno).

create function public.fijar_servicios_impuesto(
  p_impuesto_id  bigint,
  p_todos        boolean,
  p_servicio_ids bigint[]
)
returns public.impuestos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_impuesto public.impuestos;
  v_ids      bigint[];
begin
  perform public._exigir_admin();

  if p_todos is null then
    raise exception 'Indicá si el impuesto alcanza a todos los servicios' using errcode = '22023';
  end if;
  if not p_todos and p_servicio_ids is null then
    raise exception 'Indicá los servicios del impuesto (la lista puede estar vacía)' using errcode = '22023';
  end if;
  select coalesce(array_agg(distinct x), '{}') into v_ids
  from unnest(case when p_todos then '{}'::bigint[] else p_servicio_ids end) x;
  if array_position(v_ids, null) is not null then
    raise exception 'Hay un servicio inválido en la lista' using errcode = '22023';
  end if;

  select * into v_impuesto from public.impuestos where id = p_impuesto_id for update;
  if v_impuesto.id is null then
    raise exception 'El impuesto no existe' using errcode = '22023';
  end if;

  if exists (select 1 from unnest(v_ids) x where not exists (select 1 from public.servicios s where s.id = x)) then
    raise exception 'Hay un servicio que no existe en la lista' using errcode = '22023';
  end if;

  update public.impuestos set todos_servicios = p_todos where id = p_impuesto_id
  returning * into v_impuesto;

  delete from public.impuesto_servicios
  where impuesto_id = p_impuesto_id and servicio_id <> all (v_ids);

  insert into public.impuesto_servicios (impuesto_id, servicio_id)
  select p_impuesto_id, x from unnest(v_ids) x
  on conflict do nothing;

  return v_impuesto;
end;
$$;

revoke all on function public.fijar_servicios_impuesto(bigint, boolean, bigint[]) from public, anon;
grant execute on function public.fijar_servicios_impuesto(bigint, boolean, bigint[]) to authenticated;

-- Cálculo de la foto de una venta. Uso interno (lo llama el trigger) -------------------------------

create function public._calcular_impuestos_venta(p_venta_id bigint)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_venta public.ventas;
begin
  select * into v_venta from public.ventas where id = p_venta_id;
  if v_venta.id is null then
    return;
  end if;

  delete from public.venta_impuestos where venta_id = p_venta_id;

  insert into public.venta_impuestos
    (venta_id, impuesto_id, impuesto_nombre, tipo, valor, medio, base, monto)
  with alcanzados as (
    select i.id, i.nombre, i.tipo, i.valor, i.medios
    from public.impuestos i
    where i.activo
      and (i.todos_servicios
           or exists (select 1 from public.impuesto_servicios s
                      where s.impuesto_id = i.id and s.servicio_id = v_venta.servicio_id))
  ),
  partes as (
    select a.id, a.nombre, a.tipo, a.valor, p.medio, p.monto as base,
           sum(p.monto) over (partition by a.id) as base_alcanzada,
           row_number() over (partition by a.id order by p.monto desc, p.medio) as orden
    from alcanzados a
    join public.venta_pagos p on p.venta_id = p_venta_id and p.medio = any (a.medios)
  ),
  con_total as (
    select pt.*,
           (case pt.tipo
              when 'porcentaje' then round(pt.base_alcanzada * pt.valor / 100, 2)
              else round(pt.valor * case when v_venta.precio = 0 then 1
                                         else pt.base_alcanzada / v_venta.precio end, 2)
            end) as total
    from partes pt
  ),
  repartido as (
    select ct.*,
           (case when ct.base_alcanzada = 0 then (case when ct.orden = 1 then ct.total else 0 end)
                 else round(ct.total * ct.base / ct.base_alcanzada, 2) end) as parte
    from con_total ct
  ),
  final as (
    select r.id, r.nombre, r.tipo, r.valor, r.medio, r.base,
           (case when r.orden = 1
                 then r.total - (sum(r.parte) over (partition by r.id) - r.parte)
                 else r.parte end) as monto
    from repartido r
    where r.total > 0
  )
  select p_venta_id, f.id, f.nombre, f.tipo, f.valor, f.medio, f.base, f.monto
  from final f
  where f.monto > 0;
end;
$$;

revoke execute on function public._calcular_impuestos_venta(bigint) from public, anon, authenticated;

create function public.tg_impuestos_de_pagos()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public._calcular_impuestos_venta(x.venta_id)
  from (select distinct n.venta_id from nuevos n) x;
  return null;
end;
$$;

revoke execute on function public.tg_impuestos_de_pagos() from public, anon, authenticated;

create trigger venta_pagos_impuestos
  after insert on public.venta_pagos
  referencing new table as nuevos
  for each statement execute function public.tg_impuestos_de_pagos();

-- Reporte (admin) -----------------------------------------------------------------------------------
-- Ventas no anuladas con día de negocio en el rango (NULL = sin límite) y, si se indica, de un turno.
-- agrupacion = 'total' (una fila, id NULL, aunque no haya nada: todo en 0) · 'impuesto' (nombre
-- actual del catálogo), de mayor a menor total.

create function public.resumen_impuestos(
  p_desde    date default null,
  p_hasta    date default null,
  p_turno_id bigint default null
)
returns table (
  agrupacion          text,
  id                  bigint,
  nombre              text,
  cantidad_ventas     bigint,
  total               numeric(14,2),
  total_efectivo      numeric(14,2),
  total_transferencia numeric(14,2),
  total_tarjeta       numeric(14,2)
)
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
           coalesce(sum(f.monto) filter (where f.medio = 'transferencia'), 0) as t_tr,
           coalesce(sum(f.monto) filter (where f.medio = 'tarjeta'), 0) as t_ta
    from filas f
    union all
    select 'impuesto', 1, i.id, i.nombre,
           count(distinct f.venta_id),
           sum(f.monto),
           coalesce(sum(f.monto) filter (where f.medio = 'efectivo'), 0),
           coalesce(sum(f.monto) filter (where f.medio = 'transferencia'), 0),
           coalesce(sum(f.monto) filter (where f.medio = 'tarjeta'), 0)
    from filas f
    join public.impuestos i on i.id = f.impuesto_id
    group by i.id, i.nombre
  )
  select a.grupo, a.clave, a.etiqueta, a.cantidad,
         a.t::numeric(14,2), a.t_ef::numeric(14,2), a.t_tr::numeric(14,2), a.t_ta::numeric(14,2)
  from agrupado a
  order by a.orden, a.t desc, a.etiqueta;
end;
$$;

revoke all on function public.resumen_impuestos(date, date, bigint) from public, anon;
grant execute on function public.resumen_impuestos(date, date, bigint) to authenticated;

-- ---------------------------------------------------------------------
-- 20261123000037_dashboard.sql
-- ---------------------------------------------------------------------
-- =====================================================================
-- Migración 37: Dashboard del admin (decisiones del negocio, 2026-11-23)
--
-- Solo lectura y solo admin. La BD arma todos los números; el frontend los dibuja.
-- * `ventas_por_dia(desde, hasta)`: cantidad y total vendido por día de negocio (hora AR), un
--   día por fila, desde `desde` hasta `hasta` **o hasta hoy** (los días que todavía no pasaron no
--   vienen: el gráfico de "esta semana" un lunes trae solo el lunes). Máximo 366 días.
-- * `resumen_dashboard(desde, hasta, turno)`: ventas del período o del turno, agrupadas en
--   `total` (siempre 1 fila), `servicio`, `categoria` (nombres actuales del catálogo) y `descuento`
--   (cuántas ventas lo usaron, lo cobrado y lo descontado).
-- * `resumen_gastos(desde, hasta, turno)`: gastos del período o del turno en `total` (1 fila),
--   `compra_certificados` y `otros_gastos` (1 fila cada uno, en 0 si no hay), `rubro` y
--   `subcategoria` ("Rubro › Subcategoría"). Las compras de certificados se cuentan por su gasto
--   automático (categoría del sistema `compra_certificados`): nunca dos veces. Nunca tienen turno.
-- En todas: sin anuladas, día de negocio = `fecha_local(creado_en)` (las ventas con fecha pasada
-- cuentan en su fecha) y, con turno, solo lo de ese turno.
-- =====================================================================

create function public._validar_rango_reporte(p_desde date, p_hasta date)
returns void
language plpgsql
immutable
set search_path = ''
as $$
begin
  if p_desde is not null and p_hasta is not null and p_desde > p_hasta then
    raise exception 'La fecha "desde" no puede ser posterior a "hasta"' using errcode = '22023';
  end if;
end;
$$;

revoke all on function public._validar_rango_reporte(date, date) from public, authenticated, anon;

-- Ventas por día ------------------------------------------------------------------------------------
create function public.ventas_por_dia(p_desde date, p_hasta date)
returns table (fecha date, cantidad bigint, total numeric(14,2))
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_hasta date;
begin
  perform public._exigir_admin();
  if p_desde is null or p_hasta is null then
    raise exception 'Indicá las fechas desde y hasta' using errcode = '22023';
  end if;
  perform public._validar_rango_reporte(p_desde, p_hasta);
  if p_hasta - p_desde > 366 then
    raise exception 'El rango no puede superar un año' using errcode = '22023';
  end if;
  -- Los días que todavía no llegaron no se devuelven.
  v_hasta := least(p_hasta, public.fecha_local(now()));

  return query
  with por_dia as (
    select public.fecha_local(v.creado_en) as dia, count(*) as cant, sum(v.precio) as monto
    from public.ventas v
    where not v.anulada
      and public.fecha_local(v.creado_en) between p_desde and v_hasta
    group by 1
  )
  select d::date, coalesce(p.cant, 0), coalesce(p.monto, 0)::numeric(14,2)
  from generate_series(p_desde, v_hasta, interval '1 day') as d
  left join por_dia p on p.dia = d::date
  order by d;
end;
$$;

grant execute on function public.ventas_por_dia(date, date) to authenticated;

-- Ventas: servicios, categorías y descuentos ----------------------------------------------------------
create function public.resumen_dashboard(
  p_desde    date   default null,
  p_hasta    date   default null,
  p_turno_id bigint default null
)
returns table (
  agrupacion       text,
  id               bigint,
  nombre           text,
  cantidad         bigint,
  total            numeric(14,2),
  total_descontado numeric(14,2)
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  perform public._validar_rango_reporte(p_desde, p_hasta);

  return query
  with del_periodo as (
    select v.servicio_id, v.servicio_nombre, v.categoria_id, v.descuento_id, v.descuento_nombre,
           v.precio, v.monto_descuento
    from public.ventas v
    where not v.anulada
      and (p_turno_id is null or v.turno_id = p_turno_id)
      and (p_desde is null or public.fecha_local(v.creado_en) >= p_desde)
      and (p_hasta is null or public.fecha_local(v.creado_en) <= p_hasta)
  ),
  filas as (
    select 'total'::text as grupo, 0 as orden, null::bigint as clave, 'Total'::text as etiqueta,
           count(*) as cant, coalesce(sum(p.precio), 0) as monto,
           coalesce(sum(p.monto_descuento), 0) as descontado
    from del_periodo p
    union all
    select 'servicio', 1, p.servicio_id, coalesce(max(s.nombre), max(p.servicio_nombre)),
           count(*), sum(p.precio), sum(p.monto_descuento)
    from del_periodo p
    left join public.servicios s on s.id = p.servicio_id
    group by p.servicio_id
    union all
    select 'categoria', 2, p.categoria_id, coalesce(max(c.nombre), 'Sin categoría'),
           count(*), sum(p.precio), sum(p.monto_descuento)
    from del_periodo p
    left join public.categorias_servicio c on c.id = p.categoria_id
    group by p.categoria_id
    union all
    select 'descuento', 3, p.descuento_id, coalesce(max(d.nombre), max(p.descuento_nombre)),
           count(*), sum(p.precio), sum(p.monto_descuento)
    from del_periodo p
    left join public.descuentos d on d.id = p.descuento_id
    where p.descuento_id is not null
    group by p.descuento_id
  )
  select f.grupo, f.clave, f.etiqueta, f.cant, f.monto::numeric(14,2), f.descontado::numeric(14,2)
  from filas f
  order by f.orden, f.cant desc, f.monto desc, f.etiqueta;
end;
$$;

grant execute on function public.resumen_dashboard(date, date, bigint) to authenticated;

-- Gastos -------------------------------------------------------------------------------------------
create function public.resumen_gastos(
  p_desde    date   default null,
  p_hasta    date   default null,
  p_turno_id bigint default null
)
returns table (
  agrupacion text,
  id         bigint,
  nombre     text,
  cantidad   bigint,
  total      numeric(14,2)
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  perform public._validar_rango_reporte(p_desde, p_hasta);

  return query
  with del_periodo as (
    select g.monto, sub.id as sub_id, sub.nombre as sub_nombre, rub.id as rubro_id,
           rub.nombre as rubro_nombre, (sub.sistema = 'compra_certificados') is true as es_compra
    from public.gastos g
    join public.categorias_gasto sub on sub.id = g.categoria_id
    join public.categorias_gasto rub on rub.id = sub.padre_id
    where not g.anulado
      and (p_turno_id is null or g.turno_id = p_turno_id)
      and (p_desde is null or public.fecha_local(g.creado_en) >= p_desde)
      and (p_hasta is null or public.fecha_local(g.creado_en) <= p_hasta)
  ),
  filas as (
    select 'total'::text as grupo, 0 as orden, null::bigint as clave, 'Total'::text as etiqueta,
           count(*) as cant, coalesce(sum(p.monto), 0) as monto
    from del_periodo p
    union all
    select 'compra_certificados', 1, null, 'Compra de certificados',
           count(*), coalesce(sum(p.monto), 0)
    from del_periodo p
    where p.es_compra
    union all
    select 'otros_gastos', 2, null, 'Otros gastos', count(*), coalesce(sum(p.monto), 0)
    from del_periodo p
    where not p.es_compra
    union all
    select 'rubro', 3, p.rubro_id, max(p.rubro_nombre), count(*), sum(p.monto)
    from del_periodo p
    group by p.rubro_id
    union all
    select 'subcategoria', 4, p.sub_id, max(p.rubro_nombre) || ' › ' || max(p.sub_nombre),
           count(*), sum(p.monto)
    from del_periodo p
    group by p.sub_id
  )
  select f.grupo, f.clave, f.etiqueta, f.cant, f.monto::numeric(14,2)
  from filas f
  order by f.orden, f.monto desc, f.cant desc, f.etiqueta;
end;
$$;

grant execute on function public.resumen_gastos(date, date, bigint) to authenticated;

-- ---------------------------------------------------------------------
-- 20261123000038_patente_obligatoria.sql
-- ---------------------------------------------------------------------
-- =====================================================================
-- Migración 38: patente obligatoria en las ventas de la caja (decisión del negocio, 2026-11-23)
--
-- Toda venta con turno (la que registra `registrar_venta` desde una caja abierta) lleva patente.
-- `registrar_venta` ya la normaliza (mayúsculas, sin espacios; vacía → NULL), así que el control
-- va en un trigger BEFORE INSERT de `ventas`: cubre cualquier camino de alta, sin reescribir la RPC.
-- Las ventas con fecha pasada (sin turno, carga histórica del admin) siguen con patente opcional.
-- Las ventas existentes sin patente no cambian (el control es solo al insertar).
-- =====================================================================

create function public.tg_ventas_patente_obligatoria()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.turno_id is not null and nullif(btrim(coalesce(new.patente, '')), '') is null then
    raise exception 'Ingresá la patente del vehículo' using errcode = '22023';
  end if;
  return new;
end;
$$;

revoke all on function public.tg_ventas_patente_obligatoria() from public, authenticated, anon;

create trigger ventas_patente_obligatoria
  before insert on public.ventas
  for each row execute function public.tg_ventas_patente_obligatoria();

-- ---------------------------------------------------------------------
-- 20261123000039_certificados_destinos.sql
-- ---------------------------------------------------------------------
-- =====================================================================
-- Migración 39: un certificado se usa en una o más categorías y/o servicios
-- (decisión del negocio, 2026-11-23)
--
-- Antes cada certificado tenía UN destino (`alcance` global / categoría / servicio). Ahora:
-- * `certificados.todos_servicios` = se usa en todos los servicios (el "global" de antes).
-- * Si no, `certificado_destinos`: una fila por categoría entera (también los servicios que se
--   agreguen después a esa categoría) o por servicio suelto; se pueden mezclar.
-- * Un certificado nuevo no se usa en ningún servicio hasta que se le fijan los destinos.
-- * Al vender se usa el activo más específico, como siempre: servicio > categoría > todos.
-- * Un solo certificado activo por destino y nivel (para que la elección sea inequívoca):
--   índices únicos parciales sobre `certificado_destinos.activo` (copia de `certificados.activo`,
--   la mantiene un trigger) y sobre `certificados (todos_servicios) where activo`. Antes de chocar
--   con el índice, la BD avisa con el nombre del destino y del otro certificado.
-- * Los destinos se fijan de una vez con `fijar_destinos_certificado()` (admin, atómica).
-- Los certificados existentes conservan su destino (global → todos_servicios; categoría o
-- servicio → una fila en certificado_destinos).
-- =====================================================================

alter table public.certificados add column todos_servicios boolean not null default false;

create table public.certificado_destinos (
  id             bigint generated always as identity primary key,
  certificado_id bigint not null references public.certificados (id) on delete cascade,
  categoria_id   bigint references public.categorias_servicio (id) on delete cascade,
  servicio_id    bigint references public.servicios (id) on delete cascade,
  -- Copia de certificados.activo (para los índices únicos de abajo); la mantiene un trigger.
  activo         boolean not null,
  constraint certificado_destinos_uno check ((categoria_id is null) <> (servicio_id is null))
);

create index certificado_destinos_certificado on public.certificado_destinos (certificado_id);
create unique index certificado_destinos_categoria_unica
  on public.certificado_destinos (certificado_id, categoria_id) where categoria_id is not null;
create unique index certificado_destinos_servicio_unico
  on public.certificado_destinos (certificado_id, servicio_id) where servicio_id is not null;

-- Pasar los destinos existentes al modelo nuevo.
update public.certificados set todos_servicios = true where alcance = 'global';
insert into public.certificado_destinos (certificado_id, categoria_id, activo)
  select id, categoria_id, activo from public.certificados where alcance = 'categoria';
insert into public.certificado_destinos (certificado_id, servicio_id, activo)
  select id, servicio_id, activo from public.certificados where alcance = 'servicio';

-- Quitar el modelo viejo (la vista y la RPC de stock se rehacen abajo).
drop function public.stock_certificados_valorizado();
drop view public.v_stock_certificados;
drop index public.certificados_un_global_activo;
drop index public.certificados_uno_por_categoria;
drop index public.certificados_uno_por_servicio;
alter table public.certificados
  drop constraint certificados_alcance_coherente,
  drop column alcance,
  drop column categoria_id,
  drop column servicio_id;
drop type public.alcance_certificado;

-- Un solo certificado activo por destino y nivel. Mismos nombres que antes (la UI los traduce).
create unique index certificados_un_global_activo
  on public.certificados (todos_servicios) where todos_servicios and activo;
create unique index certificados_uno_por_categoria
  on public.certificado_destinos (categoria_id) where activo and categoria_id is not null;
create unique index certificados_uno_por_servicio
  on public.certificado_destinos (servicio_id) where activo and servicio_id is not null;

-- Permisos: todos leen los destinos (como los certificados); se escriben solo por la RPC.
alter table public.certificado_destinos enable row level security;
create policy "usuarios activos leen destinos de certificados" on public.certificado_destinos
  for select to authenticated using ((select public.rol_actual()) is not null);
grant select on public.certificado_destinos to authenticated;
-- todos_servicios es legible; no editable por columna (se fija con fijar_destinos_certificado).
grant select (todos_servicios) on public.certificados to authenticated;

-- Choques con otro certificado activo (interna) -------------------------------------------------
-- Avisa con nombres antes de que lo rechace un índice único. Los índices siguen siendo la garantía
-- ante dos cambios simultáneos (23505, la UI lo traduce por el nombre del índice).

create function public._validar_destinos_certificado(
  p_certificado_id bigint,
  p_todos          boolean,
  p_categoria_ids  bigint[],
  p_servicio_ids   bigint[]
)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_destino text;
  v_otro    text;
begin
  if p_todos then
    select c.nombre into v_otro
    from public.certificados c
    where c.activo and c.todos_servicios and c.id <> p_certificado_id
    limit 1;
    if v_otro is not null then
      raise exception 'Ya hay un certificado activo para todos los servicios: "%". Desactivalo antes.', v_otro
        using errcode = 'P0001';
    end if;
  end if;

  select cs.nombre, c.nombre into v_destino, v_otro
  from public.certificado_destinos d
  join public.certificados c on c.id = d.certificado_id
  join public.categorias_servicio cs on cs.id = d.categoria_id
  where d.activo and d.certificado_id <> p_certificado_id
    and d.categoria_id = any (coalesce(p_categoria_ids, '{}'))
  order by cs.nombre
  limit 1;
  if v_destino is not null then
    raise exception 'La categoría "%" ya usa el certificado activo "%". Desactivalo o quitale esa categoría antes.',
      v_destino, v_otro using errcode = 'P0001';
  end if;

  select s.nombre, c.nombre into v_destino, v_otro
  from public.certificado_destinos d
  join public.certificados c on c.id = d.certificado_id
  join public.servicios s on s.id = d.servicio_id
  where d.activo and d.certificado_id <> p_certificado_id
    and d.servicio_id = any (coalesce(p_servicio_ids, '{}'))
  order by s.nombre
  limit 1;
  if v_destino is not null then
    raise exception 'El servicio "%" ya usa el certificado activo "%". Desactivalo o quitale ese servicio antes.',
      v_destino, v_otro using errcode = 'P0001';
  end if;
end;
$$;

revoke all on function public._validar_destinos_certificado(bigint, boolean, bigint[], bigint[])
  from public, authenticated, anon;

-- Activar / desactivar un certificado: copia `activo` a sus destinos ----------------------------

create function public.tg_certificados_destinos_activo()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.activo then
    perform public._validar_destinos_certificado(
      new.id,
      new.todos_servicios,
      array(select d.categoria_id from public.certificado_destinos d
            where d.certificado_id = new.id and d.categoria_id is not null),
      array(select d.servicio_id from public.certificado_destinos d
            where d.certificado_id = new.id and d.servicio_id is not null));
  end if;
  update public.certificado_destinos set activo = new.activo
  where certificado_id = new.id and activo <> new.activo;
  return new;
end;
$$;

revoke all on function public.tg_certificados_destinos_activo() from public, authenticated, anon;

-- BEFORE: el aviso con nombres sale antes de que el índice único del global rechace la fila.
create trigger certificados_destinos_activo
  before update of activo on public.certificados
  for each row when (old.activo is distinct from new.activo)
  execute function public.tg_certificados_destinos_activo();

-- Fijar los destinos de una vez (admin) ---------------------------------------------------------
-- p_todos = true: todos los servicios (las listas quedan vacías).
-- p_todos = false: las categorías enteras de p_categoria_ids y los servicios de p_servicio_ids
-- ('{}' = ninguno: el certificado no se usa en ninguna venta).

create function public.fijar_destinos_certificado(
  p_certificado_id bigint,
  p_todos          boolean,
  p_categoria_ids  bigint[],
  p_servicio_ids   bigint[]
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_activo     boolean;
  v_categorias bigint[];
  v_servicios  bigint[];
begin
  perform public._exigir_admin();

  if p_todos is null then
    raise exception 'Indicá si el certificado se usa en todos los servicios' using errcode = '22023';
  end if;
  if not p_todos and (p_categoria_ids is null or p_servicio_ids is null) then
    raise exception 'Indicá las categorías y los servicios del certificado (las listas pueden estar vacías)'
      using errcode = '22023';
  end if;

  select coalesce(array_agg(distinct x), '{}') into v_categorias
  from unnest(case when p_todos then '{}'::bigint[] else p_categoria_ids end) x;
  select coalesce(array_agg(distinct x), '{}') into v_servicios
  from unnest(case when p_todos then '{}'::bigint[] else p_servicio_ids end) x;
  if array_position(v_categorias, null) is not null then
    raise exception 'Hay una categoría inválida en la lista' using errcode = '22023';
  end if;
  if array_position(v_servicios, null) is not null then
    raise exception 'Hay un servicio inválido en la lista' using errcode = '22023';
  end if;

  select c.activo into v_activo from public.certificados c where c.id = p_certificado_id for update;
  if v_activo is null then
    raise exception 'El certificado no existe' using errcode = '22023';
  end if;

  if exists (select 1 from unnest(v_categorias) x
             where not exists (select 1 from public.categorias_servicio cs where cs.id = x)) then
    raise exception 'Hay una categoría que no existe en la lista' using errcode = '22023';
  end if;
  if exists (select 1 from unnest(v_servicios) x
             where not exists (select 1 from public.servicios s where s.id = x)) then
    raise exception 'Hay un servicio que no existe en la lista' using errcode = '22023';
  end if;

  if v_activo then
    perform public._validar_destinos_certificado(p_certificado_id, p_todos, v_categorias, v_servicios);
  end if;

  update public.certificados set todos_servicios = p_todos where id = p_certificado_id;

  delete from public.certificado_destinos
  where certificado_id = p_certificado_id
    and (   (categoria_id is not null and categoria_id <> all (v_categorias))
         or (servicio_id  is not null and servicio_id  <> all (v_servicios)));

  insert into public.certificado_destinos (certificado_id, categoria_id, activo)
  select p_certificado_id, x, v_activo from unnest(v_categorias) x
  where not exists (select 1 from public.certificado_destinos d
                    where d.certificado_id = p_certificado_id and d.categoria_id = x);

  insert into public.certificado_destinos (certificado_id, servicio_id, activo)
  select p_certificado_id, x, v_activo from unnest(v_servicios) x
  where not exists (select 1 from public.certificado_destinos d
                    where d.certificado_id = p_certificado_id and d.servicio_id = x);
end;
$$;

revoke all on function public.fijar_destinos_certificado(bigint, boolean, bigint[], bigint[]) from public, anon;
grant execute on function public.fijar_destinos_certificado(bigint, boolean, bigint[], bigint[]) to authenticated;

-- Certificado que corresponde a un servicio: el activo más específico ---------------------------
-- (servicio > categoría > todos). Null si el servicio no lleva certificado o no hay ninguno.

create or replace function public.certificado_para_servicio(p_servicio_id bigint)
returns bigint
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_id bigint;
begin
  perform public._exigir_usuario();

  select x.id into v_id
  from public.servicios s
  cross join lateral (
    select d.certificado_id as id, 1 as prioridad
    from public.certificado_destinos d
    where d.activo and d.servicio_id = s.id
    union all
    select d.certificado_id, 2
    from public.certificado_destinos d
    where d.activo and d.categoria_id = s.categoria_id
    union all
    select c.id, 3
    from public.certificados c
    where c.activo and c.todos_servicios
  ) x
  where s.id = p_servicio_id
    and s.requiere_certificado
  order by x.prioridad
  limit 1;

  return v_id;
end;
$$;

-- Stock para todos (sin costos) ------------------------------------------------------------------
-- aplica_a: "Todos los servicios", "Sin asignar" o la lista ("Categoría Autos, Reverificación":
-- primero las categorías enteras y después los servicios sueltos, por nombre).

create view public.v_stock_certificados
with (security_invoker = true) as
select
  c.id,
  c.nombre,
  c.unidad_compra,
  c.hojas_por_unidad,
  c.todos_servicios,
  coalesce(d.categoria_ids, '{}')                    as categoria_ids,
  coalesce(d.servicio_ids, '{}')                     as servicio_ids,
  case
    when c.todos_servicios then 'Todos los servicios'
    when d.nombres is null then 'Sin asignar'
    else d.nombres
  end                                                as aplica_a,
  c.stock_minimo,
  c.stock_hojas,
  case
    when c.stock_hojas = 0               then 'sin_stock'
    when c.stock_hojas <= c.stock_minimo then 'bajo'
    else 'ok'
  end                                                as semaforo,
  c.activo
from public.certificados c
left join lateral (
  select
    array_agg(x.categoria_id order by x.categoria_id) filter (where x.categoria_id is not null)
      as categoria_ids,
    array_agg(x.servicio_id order by x.servicio_id) filter (where x.servicio_id is not null)
      as servicio_ids,
    string_agg(x.etiqueta, ', ' order by x.orden, x.nombre) as nombres
  from (
    select
      cd.categoria_id,
      cd.servicio_id,
      case when cd.categoria_id is not null then 'Categoría ' || cs.nombre else s.nombre end as etiqueta,
      case when cd.categoria_id is not null then 1 else 2 end as orden,
      coalesce(cs.nombre, s.nombre) as nombre
    from public.certificado_destinos cd
    left join public.categorias_servicio cs on cs.id = cd.categoria_id
    left join public.servicios s on s.id = cd.servicio_id
    where cd.certificado_id = c.id
  ) x
) d on true;

grant select on public.v_stock_certificados to authenticated;

-- Stock valorizado: solo admin ------------------------------------------------------------------

create function public.stock_certificados_valorizado()
returns table (
  id               bigint,
  nombre           text,
  unidad_compra    public.unidad_compra,
  hojas_por_unidad integer,
  todos_servicios  boolean,
  categoria_ids    bigint[],
  servicio_ids     bigint[],
  aplica_a         text,
  stock_minimo     integer,
  stock_hojas      integer,
  costo_promedio   numeric(14,2),
  valor_stock      numeric(14,2),
  semaforo         text,
  activo           boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();

  return query
  select
    v.id, v.nombre, v.unidad_compra, v.hojas_por_unidad, v.todos_servicios, v.categoria_ids,
    v.servicio_ids, v.aplica_a, v.stock_minimo, v.stock_hojas,
    round(c.costo_promedio, 2)::numeric(14,2),
    round(c.stock_hojas * c.costo_promedio, 2)::numeric(14,2),
    v.semaforo, v.activo
  from public.v_stock_certificados v
  join public.certificados c on c.id = v.id
  order by v.activo desc, v.nombre;
end;
$$;

revoke all on function public.stock_certificados_valorizado() from public, anon;
grant execute on function public.stock_certificados_valorizado() to authenticated;

-- ---------------------------------------------------------------------
-- 20261123000040_condicionales.sql
-- ---------------------------------------------------------------------
-- =====================================================================
-- Migración 40: condicionales y búsqueda por patente (decisiones del negocio, 2026-11-23)
--
-- Condicional: un servicio puede ser la "condicional" de otro (el aprobado). Se cobra a su precio y
-- consume su propia hoja (el certificado que tenga asignado con "Se usa en"). Si el vehículo vuelve
-- dentro del plazo (días configurables en el servicio condicional) y aprueba, la venta del servicio
-- aprobado para esa patente es **sin cargo ($ 0)**, pero descuenta igual la hoja del servicio aprobado.
--   - `servicios.condicional_de` = el servicio aprobado; `servicios.dias_vuelta` = plazo en días.
--   - La venta de una condicional guarda una foto: `ventas.condicional_servicio_id` (aprobado) y
--     `ventas.condicional_vence` (día de negocio de la venta + días). Cambiar el servicio después no la
--     cambia.
--   - La vuelta es automática: `registrar_venta` del servicio aprobado con una patente que tiene una
--     condicional vigente y sin usar la registra a $ 0 (`ventas.vuelta_de` = la condicional). Una sola
--     vuelta sin cargo por condicional (índice único sin anuladas). Anular la vuelta libera la
--     condicional; una condicional con su vuelta no se anula hasta anular la vuelta.
--   - `condicionales_vigentes(patente)`: para que la caja avise "Vuelve de condicional".
-- Búsqueda por patente: `ventas_por_patente(texto)` (admin), con servicio, certificado entregado y
-- la relación condicional ↔ vuelta.
-- =====================================================================

-- Servicios: condicional de otro servicio ------------------------------------------------------------

alter table public.servicios
  add column condicional_de bigint references public.servicios (id),
  add column dias_vuelta smallint,
  add constraint servicios_condicional_completa
    check ((condicional_de is null) = (dias_vuelta is null)),
  add constraint servicios_dias_vuelta_validos check (dias_vuelta between 1 and 365),
  add constraint servicios_condicional_de_otro check (condicional_de <> id);

create index servicios_condicional_de on public.servicios (condicional_de);

comment on column public.servicios.condicional_de is
  'Si no es NULL, este servicio es una condicional: el servicio aprobado que se entrega sin cargo al volver.';
comment on column public.servicios.dias_vuelta is
  'Días desde la condicional para volver sin cargo (1 a 365). Solo en servicios condicionales.';

-- Una condicional apunta a un servicio aprobado (que no es condicional), y un servicio aprobado no
-- puede pasar a ser condicional: no hay cadenas.
create function public.tg_servicios_condicional()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_destino public.servicios;
  v_otro    text;
begin
  if new.condicional_de is null then
    return new;
  end if;
  select * into v_destino from public.servicios where id = new.condicional_de;
  if v_destino.id is not null and v_destino.condicional_de is not null then
    raise exception 'El servicio "%" también es una condicional: elegí el servicio que se entrega al aprobar',
      v_destino.nombre using errcode = '22023';
  end if;
  select nombre into v_otro from public.servicios
  where condicional_de = new.id order by nombre limit 1;
  if v_otro is not null then
    raise exception 'El servicio "%" es el que se entrega al volver de "%": no puede ser una condicional',
      new.nombre, v_otro using errcode = '22023';
  end if;
  return new;
end;
$$;

revoke all on function public.tg_servicios_condicional() from public, authenticated, anon;

create trigger servicios_condicional
  before insert or update of condicional_de, dias_vuelta on public.servicios
  for each row execute function public.tg_servicios_condicional();

grant insert (condicional_de, dias_vuelta), update (condicional_de, dias_vuelta)
  on public.servicios to authenticated;

-- Ventas: foto de la condicional y vuelta ------------------------------------------------------------

alter table public.ventas
  add column condicional_servicio_id bigint references public.servicios (id),
  add column condicional_vence date,
  add column vuelta_de bigint references public.ventas (id),
  add constraint ventas_condicional_completa
    check ((condicional_servicio_id is null) = (condicional_vence is null)),
  add constraint ventas_vuelta_sin_cargo check (vuelta_de is null or precio = 0),
  add constraint ventas_vuelta_no_condicional
    check (vuelta_de is null or condicional_servicio_id is null);

comment on column public.ventas.condicional_servicio_id is
  'Venta de una condicional: servicio aprobado que se entrega sin cargo al volver (foto).';
comment on column public.ventas.condicional_vence is
  'Venta de una condicional: último día (de negocio) para volver sin cargo (foto).';
comment on column public.ventas.vuelta_de is
  'Vuelta sin cargo: la venta de la condicional que la habilitó.';

-- Una sola vuelta sin cargo por condicional (anular la vuelta la libera).
create unique index ventas_una_vuelta_por_condicional on public.ventas (vuelta_de) where not anulada;
create index ventas_patente on public.ventas (patente text_pattern_ops);
create index ventas_condicional_patente on public.ventas (patente, condicional_servicio_id)
  where condicional_servicio_id is not null and not anulada;

grant select (condicional_servicio_id, condicional_vence, vuelta_de) on public.ventas to authenticated;

-- La foto se toma al insertar, por cualquier camino (caja o venta con fecha pasada).
create function public.tg_ventas_condicional()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_servicio public.servicios;
begin
  if new.vuelta_de is not null then
    new.condicional_servicio_id := null;
    new.condicional_vence := null;
    return new;
  end if;
  select * into v_servicio from public.servicios where id = new.servicio_id;
  if v_servicio.condicional_de is not null then
    new.condicional_servicio_id := v_servicio.condicional_de;
    new.condicional_vence := public.fecha_local(new.creado_en) + v_servicio.dias_vuelta;
  else
    new.condicional_servicio_id := null;
    new.condicional_vence := null;
  end if;
  return new;
end;
$$;

revoke all on function public.tg_ventas_condicional() from public, authenticated, anon;

create trigger ventas_condicional
  before insert on public.ventas
  for each row execute function public.tg_ventas_condicional();

-- Una condicional que ya tuvo su vuelta sin cargo no se anula (el vehículo se llevó la hoja sin pagar).
create function public.tg_ventas_condicional_anulada()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_vuelta bigint;
begin
  select id into v_vuelta from public.ventas
  where vuelta_de = new.id and not anulada
  order by id limit 1;
  if v_vuelta is not null then
    raise exception 'Esta condicional ya se usó en la venta N° % (vuelta sin cargo): anulá primero esa venta',
      v_vuelta using errcode = 'P0001';
  end if;
  return new;
end;
$$;

revoke all on function public.tg_ventas_condicional_anulada() from public, authenticated, anon;

create trigger ventas_condicional_anulada
  before update of anulada on public.ventas
  for each row
  when (new.anulada and not old.anulada and old.condicional_servicio_id is not null)
  execute function public.tg_ventas_condicional_anulada();

-- Condicional vigente ---------------------------------------------------------------------------------

create function public._normalizar_patente(p_patente text)
returns text
language sql
immutable
set search_path = ''
as $$
  select nullif(upper(regexp_replace(coalesce(p_patente, ''), '\s', '', 'g')), '')
$$;

revoke all on function public._normalizar_patente(text) from public, authenticated, anon;

/**
 * Condicionales vigentes y sin usar de una patente (las más viejas primero: vencen antes). Sin montos.
 * La caja la usa para avisar "Vuelve de condicional"; la regla la aplica `registrar_venta`.
 */
create function public.condicionales_vigentes(p_patente text)
returns table (
  venta_id               bigint,
  fecha                  date,
  condicional_nombre     text,
  servicio_id            bigint,
  servicio_nombre        text,
  vence                  date
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_patente text := public._normalizar_patente(p_patente);
begin
  perform public._exigir_usuario();
  return query
    select v.id, public.fecha_local(v.creado_en), v.servicio_nombre,
           s.id, s.nombre, v.condicional_vence
    from public.ventas v
    join public.servicios s on s.id = v.condicional_servicio_id
    where v.patente = v_patente
      and not v.anulada
      and v.condicional_vence >= public.fecha_local(now())
      and not exists (select 1 from public.ventas r where r.vuelta_de = v.id and not r.anulada)
    order by v.creado_en, v.id;
end;
$$;

revoke execute on function public.condicionales_vigentes(text) from public, anon;
grant execute on function public.condicionales_vigentes(text) to authenticated;

-- Registrar venta: la vuelta de una condicional es sin cargo ------------------------------------------
-- Misma firma que la migración 33. Cambios: si el servicio es el aprobado de una condicional vigente y
-- sin usar de esa patente, la venta es la vuelta (precio $ 0, sin descuento, `vuelta_de`). La hoja se
-- descuenta como en cualquier venta del servicio.

create or replace function public.registrar_venta(
  p_turno_id        bigint,
  p_servicio_id     bigint,
  p_medio_pago      public.medio_pago default null,
  p_patente         text default null,
  p_pagos           jsonb default null,
  p_descuento_id    bigint default null,
  p_precio_esperado numeric default null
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
  v_cert        public.certificados;
  v_cert_id     bigint;
  v_venta       public.ventas;
  v_pagos       jsonb;
  v_suma        numeric;
  v_condicional public.ventas;
  v_patente     text := public._normalizar_patente(p_patente);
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
  -- $ 0 exacto se acepta (servicio sin cargo o vuelta); cualquier otro valor tiene que ser un monto válido.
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

  -- ¿Vuelve de una condicional? La más vieja vigente y sin usar (for update: dos vueltas a la vez
  -- de la misma condicional se serializan; el índice único es la garantía final).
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

  v_lista := v_servicio.precio;
  v_precio := v_servicio.precio;

  if v_condicional.id is not null then
    if p_descuento_id is not null then
      raise exception 'La patente % vuelve de la condicional del %: es sin cargo y no lleva descuento',
        v_patente, to_char(public.fecha_local(v_condicional.creado_en), 'DD/MM/YYYY')
        using errcode = 'P0001';
    end if;
    if p_precio_esperado is not null and p_precio_esperado <> 0 then
      raise exception 'La patente % vuelve de la condicional del %: la venta es sin cargo ($ 0). Revisá la venta.',
        v_patente, to_char(public.fecha_local(v_condicional.creado_en), 'DD/MM/YYYY')
        using errcode = 'P0001';
    end if;
    v_lista := 0;
    v_precio := 0;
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
       vuelta_de)
    values
      (v_turno.id, v_turno.caja_id, auth.uid(), v_servicio.id, v_servicio.nombre, v_servicio.categoria_id,
       v_precio, p_medio_pago, v_patente,
       v_lista, v_monto_desc, v_descuento.id, v_descuento.nombre, v_descuento.tipo, v_descuento.valor,
       v_condicional.id)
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
    v_cert_id := public.certificado_para_servicio(v_servicio.id);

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

  -- La parte en efectivo queda en el cajón de la caja hasta el cierre del turno.
  return v_venta;
end;
$$;

-- Búsqueda por patente (admin) ------------------------------------------------------------------------

/**
 * Ventas cuya patente empieza con el texto (mínimo 3 caracteres, normalizado como al vender), de la más
 * nueva a la más vieja, hasta 500. Con el servicio, el certificado entregado y la relación condicional
 * ↔ vuelta. Sin costos.
 */
create function public.ventas_por_patente(p_patente text)
returns table (
  id                   bigint,
  creado_en            timestamptz,
  patente              text,
  caja_nombre          text,
  usuario_nombre       text,
  servicio_nombre      text,
  categoria_nombre     text,
  precio               numeric,
  medio                text,
  anulada              boolean,
  venta_pasada         boolean,
  certificado_nombre   text,
  sin_stock            boolean,
  condicional_vence    date,
  condicional_servicio text,
  vuelta_de            bigint,
  vuelta_venta_id      bigint
)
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
           cert.nombre, v.sin_stock, v.condicional_vence, sc.nombre, v.vuelta_de,
           (select r.id from public.ventas r where r.vuelta_de = v.id and not r.anulada
            order by r.id limit 1)
    from public.ventas v
    join public.cajas c on c.id = v.caja_id
    join public.perfiles p on p.id = v.usuario_id
    join public.categorias_servicio cat on cat.id = v.categoria_id
    left join public.certificados cert on cert.id = v.certificado_id
    left join public.servicios sc on sc.id = v.condicional_servicio_id
    where v.patente like replace(replace(replace(v_patente, '\', '\\'), '%', '\%'), '_', '\_') || '%'
    order by v.creado_en desc, v.id desc
    limit 500;
end;
$$;

revoke execute on function public.ventas_por_patente(text) from public, anon;
grant execute on function public.ventas_por_patente(text) to authenticated;

-- ---------------------------------------------------------------------
-- 20261123000041_condicional_mitad.sql
-- ---------------------------------------------------------------------
-- =====================================================================
-- Migración 41: condicional al 50% (decisiones del negocio, 2026-11-23)
--
-- Sobre la 40 (condicionales con vuelta sin cargo), ya aplicada en la nube:
--   - Una condicional sin descuento se puede pagar al 50%: `registrar_venta(..., p_condicional_mitad)`
--     cobra round(precio / 2, 2) y guarda el resto en `ventas.condicional_saldo` (foto). Pagada entera,
--     el saldo es 0. Con descuento se paga completa.
--   - La vuelta dentro del plazo cobra el saldo de la condicional ($ 0 si se pagó entera; el 50% que
--     faltaba si no), sin descuento, y descuenta la hoja del aprobado (como en la 40).
--   - Vencido el plazo no hay vuelta: lo pagado queda en la patente. `condicionales_de_patente(patente)`
--     (reemplaza a `condicionales_vigentes`) lista las condicionales sin usar, vigentes y vencidas, con
--     lo pagado y el saldo, para que la caja avise y ofrezca otra condicional o el aprobado completo.
--   - Impuestos: el monto fijo se reparte por la parte del servicio que cobra cada venta (mitad y mitad;
--     la vuelta a $ 0 no lleva). El porcentaje ya va sobre lo pagado.
--   - `ventas_por_patente` suma `condicional_saldo`.
-- =====================================================================

-- Ventas: saldo de la condicional ---------------------------------------------------------------------

alter table public.ventas add column condicional_saldo numeric(12,2);

-- Las condicionales ya vendidas (con la 40) se pagaron enteras.
update public.ventas set condicional_saldo = 0 where condicional_servicio_id is not null;

alter table public.ventas
  drop constraint ventas_condicional_completa,
  add constraint ventas_condicional_completa
    check ((condicional_servicio_id is null) = (condicional_vence is null)
           and (condicional_servicio_id is null) = (condicional_saldo is null)),
  add constraint ventas_condicional_saldo_valido
    check (condicional_saldo <> 'NaN'::numeric and condicional_saldo >= 0),
  -- Al 50% solo sin descuento (con descuento, la condicional se paga completa).
  add constraint ventas_condicional_mitad_sin_descuento
    check (coalesce(condicional_saldo, 0) = 0 or descuento_id is null),
  -- La vuelta ya no es siempre $ 0 (cobra el saldo), pero nunca lleva descuento.
  drop constraint ventas_vuelta_sin_cargo,
  add constraint ventas_vuelta_sin_descuento check (vuelta_de is null or descuento_id is null),
  -- Lo cobrado = lista − descuento − lo que queda para la vuelta (reemplaza el CHECK de la migración 31).
  drop constraint ventas_precio_con_descuento,
  add constraint ventas_precio_cobrado
    check (precio = precio_lista - monto_descuento - coalesce(condicional_saldo, 0));

comment on column public.ventas.condicional_servicio_id is
  'Venta de una condicional: servicio aprobado que se entrega sin cargo al volver (foto).';
comment on column public.ventas.condicional_vence is
  'Venta de una condicional: último día (de negocio) para volver sin cargo (foto).';
comment on column public.ventas.condicional_saldo is
  'Venta de una condicional: lo que falta pagar al volver dentro del plazo (0 si pagó el total; foto).';
comment on column public.ventas.vuelta_de is
  'Vuelta sin cargo: la venta de la condicional que la habilitó.';

grant select (condicional_servicio_id, condicional_vence, condicional_saldo, vuelta_de)
  on public.ventas to authenticated;

-- La foto se toma al insertar, por cualquier camino (caja o venta con fecha pasada).
create or replace function public.tg_ventas_condicional()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_servicio public.servicios;
begin
  if new.vuelta_de is null then
    select * into v_servicio from public.servicios where id = new.servicio_id;
  end if;
  if v_servicio.condicional_de is not null then
    new.condicional_servicio_id := v_servicio.condicional_de;
    new.condicional_vence := public.fecha_local(new.creado_en) + v_servicio.dias_vuelta;
    -- El saldo lo pone `registrar_venta` (pago al 50%); por cualquier otro camino, pagó el total.
    new.condicional_saldo := coalesce(new.condicional_saldo, 0);
  else
    new.condicional_servicio_id := null;
    new.condicional_vence := null;
    new.condicional_saldo := null;
  end if;
  return new;
end;
$$;

-- Una condicional que ya tuvo su vuelta no se anula (la vuelta cobró contando con lo pagado en ella).
create or replace function public.tg_ventas_condicional_anulada()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_vuelta bigint;
begin
  select id into v_vuelta from public.ventas
  where vuelta_de = new.id and not anulada
  order by id limit 1;
  if v_vuelta is not null then
    raise exception 'Esta condicional ya se usó en la venta N° % (vuelta de la condicional): anulá primero esa venta',
      v_vuelta using errcode = 'P0001';
  end if;
  return new;
end;
$$;

-- Condicionales de una patente (reemplaza a `condicionales_vigentes`) --------------------------------

drop function public.condicionales_vigentes(text);

/**
 * Condicionales sin usar (no anuladas y sin vuelta) de una patente, sin costos: primero las vigentes (la
 * más vieja primero: vence antes) y después las vencidas (la más nueva primero), hasta 20. La caja la usa
 * para avisar "Vuelve de condicional" o "La condicional venció"; la regla la aplica `registrar_venta`.
 * `condicional_id` = el servicio condicional (para hacer otra); `servicio_id` = el aprobado.
 */
create function public.condicionales_de_patente(p_patente text)
returns table (
  venta_id           bigint,
  fecha              date,
  condicional_id     bigint,
  condicional_nombre text,
  servicio_id        bigint,
  servicio_nombre    text,
  vence              date,
  vigente            boolean,
  pagado             numeric,
  saldo              numeric
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_patente text := public._normalizar_patente(p_patente);
  v_hoy     date := public.fecha_local(now());
begin
  perform public._exigir_usuario();
  return query
    select v.id, public.fecha_local(v.creado_en), v.servicio_id, v.servicio_nombre,
           s.id, s.nombre, v.condicional_vence, v.condicional_vence >= v_hoy,
           v.precio::numeric, v.condicional_saldo::numeric
    from public.ventas v
    join public.servicios s on s.id = v.condicional_servicio_id
    where v.patente = v_patente
      and not v.anulada
      and not exists (select 1 from public.ventas r where r.vuelta_de = v.id and not r.anulada)
    order by (v.condicional_vence >= v_hoy) desc,
             case when v.condicional_vence >= v_hoy then v.creado_en end asc,
             v.creado_en desc, v.id
    limit 20;
end;
$$;

revoke execute on function public.condicionales_de_patente(text) from public, anon;
grant execute on function public.condicionales_de_patente(text) to authenticated;

-- Registrar venta: condicional al 50% y vuelta de una condicional ---------------------------------------
-- Firma de la migración 33 + `p_condicional_mitad` (pagar al 50% una condicional sin descuento). Si el
-- servicio es el aprobado de una condicional vigente y sin usar de esa patente, la venta es la vuelta:
-- cobra el saldo de la condicional ($ 0 o la otra mitad), sin descuento, con `vuelta_de`. La hoja se
-- descuenta como en cualquier venta del servicio.

drop function public.registrar_venta(bigint, bigint, public.medio_pago, text, jsonb, bigint, numeric);

create function public.registrar_venta(
  p_turno_id          bigint,
  p_servicio_id       bigint,
  p_medio_pago        public.medio_pago default null,
  p_patente           text default null,
  p_pagos             jsonb default null,
  p_descuento_id      bigint default null,
  p_precio_esperado   numeric default null,
  p_condicional_mitad boolean default false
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
  v_patente     text := public._normalizar_patente(p_patente);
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

  -- ¿Vuelve de una condicional? La más vieja vigente y sin usar (for update: dos vueltas a la vez
  -- de la misma condicional se serializan; el índice único es la garantía final).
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

  v_lista := v_servicio.precio;
  v_precio := v_servicio.precio;

  if coalesce(p_condicional_mitad, false) then
    if v_servicio.condicional_de is null then
      raise exception 'Solo una condicional se puede pagar al 50%%' using errcode = '22023';
    end if;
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
  elsif coalesce(p_condicional_mitad, false) then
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
       condicional_saldo, vuelta_de)
    values
      (v_turno.id, v_turno.caja_id, auth.uid(), v_servicio.id, v_servicio.nombre, v_servicio.categoria_id,
       v_precio, p_medio_pago, v_patente,
       v_lista, v_monto_desc, v_descuento.id, v_descuento.nombre, v_descuento.tipo, v_descuento.valor,
       v_saldo, v_condicional.id)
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
    v_cert_id := public.certificado_para_servicio(v_servicio.id);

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

  -- La parte en efectivo queda en el cajón de la caja hasta el cierre del turno.
  return v_venta;
end;
$$;

grant execute on function public.registrar_venta(bigint, bigint, public.medio_pago, text, jsonb, bigint, numeric, boolean)
  to authenticated;

-- Impuestos: el monto fijo se reparte entre la condicional y su vuelta ---------------------------------
-- Igual que la migración 36, con una fracción del servicio que cobra esta venta: la condicional al 50%
-- lleva su parte (precio / (precio + saldo)) y la vuelta la suya (precio / total de la condicional); la
-- vuelta de una condicional pagada completa lleva 0. El resto de las ventas, 1 (sin cambios).

create or replace function public._calcular_impuestos_venta(p_venta_id bigint)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_venta    public.ventas;
  v_origen   public.ventas;
  v_fraccion numeric := 1;
begin
  select * into v_venta from public.ventas where id = p_venta_id;
  if v_venta.id is null then
    return;
  end if;

  if v_venta.condicional_saldo > 0 then
    v_fraccion := v_venta.precio / (v_venta.precio + v_venta.condicional_saldo);
  elsif v_venta.vuelta_de is not null then
    select * into v_origen from public.ventas where id = v_venta.vuelta_de;
    v_fraccion := case when v_origen.precio + v_origen.condicional_saldo > 0
                       then v_venta.precio / (v_origen.precio + v_origen.condicional_saldo)
                       else 0 end;
  end if;

  delete from public.venta_impuestos where venta_id = p_venta_id;

  insert into public.venta_impuestos
    (venta_id, impuesto_id, impuesto_nombre, tipo, valor, medio, base, monto)
  with alcanzados as (
    select i.id, i.nombre, i.tipo, i.valor, i.medios
    from public.impuestos i
    where i.activo
      and (i.todos_servicios
           or exists (select 1 from public.impuesto_servicios s
                      where s.impuesto_id = i.id and s.servicio_id = v_venta.servicio_id))
  ),
  partes as (
    select a.id, a.nombre, a.tipo, a.valor, p.medio, p.monto as base,
           sum(p.monto) over (partition by a.id) as base_alcanzada,
           row_number() over (partition by a.id order by p.monto desc, p.medio) as orden
    from alcanzados a
    join public.venta_pagos p on p.venta_id = p_venta_id and p.medio = any (a.medios)
  ),
  con_total as (
    select pt.*,
           (case pt.tipo
              when 'porcentaje' then round(pt.base_alcanzada * pt.valor / 100, 2)
              else round(pt.valor * v_fraccion
                         * case when v_venta.precio = 0 then 1
                                else pt.base_alcanzada / v_venta.precio end, 2)
            end) as total
    from partes pt
  ),
  repartido as (
    select ct.*,
           (case when ct.base_alcanzada = 0 then (case when ct.orden = 1 then ct.total else 0 end)
                 else round(ct.total * ct.base / ct.base_alcanzada, 2) end) as parte
    from con_total ct
  ),
  final as (
    select r.id, r.nombre, r.tipo, r.valor, r.medio, r.base,
           (case when r.orden = 1
                 then r.total - (sum(r.parte) over (partition by r.id) - r.parte)
                 else r.parte end) as monto
    from repartido r
    where r.total > 0
  )
  select p_venta_id, f.id, f.nombre, f.tipo, f.valor, f.medio, f.base, f.monto
  from final f
  where f.monto > 0;
end;
$$;

revoke execute on function public._calcular_impuestos_venta(bigint) from public, anon, authenticated;

-- Búsqueda por patente (admin): suma `condicional_saldo` (cambia el tipo de retorno: se recrea) ---------

drop function public.ventas_por_patente(text);

/**
 * Ventas cuya patente empieza con el texto (mínimo 3 caracteres, normalizado como al vender), de la más
 * nueva a la más vieja, hasta 500. Con el servicio, el certificado entregado y la relación condicional
 * ↔ vuelta. Sin costos.
 */
create function public.ventas_por_patente(p_patente text)
returns table (
  id                   bigint,
  creado_en            timestamptz,
  patente              text,
  caja_nombre          text,
  usuario_nombre       text,
  servicio_nombre      text,
  categoria_nombre     text,
  precio               numeric,
  medio                text,
  anulada              boolean,
  venta_pasada         boolean,
  certificado_nombre   text,
  sin_stock            boolean,
  condicional_vence    date,
  condicional_saldo    numeric,
  condicional_servicio text,
  vuelta_de            bigint,
  vuelta_venta_id      bigint
)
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
            order by r.id limit 1)
    from public.ventas v
    join public.cajas c on c.id = v.caja_id
    join public.perfiles p on p.id = v.usuario_id
    join public.categorias_servicio cat on cat.id = v.categoria_id
    left join public.certificados cert on cert.id = v.certificado_id
    left join public.servicios sc on sc.id = v.condicional_servicio_id
    where v.patente like replace(replace(replace(v_patente, '\', '\\'), '%', '\%'), '_', '\_') || '%'
    order by v.creado_en desc, v.id desc
    limit 500;
end;
$$;

revoke execute on function public.ventas_por_patente(text) from public, anon;
grant execute on function public.ventas_por_patente(text) to authenticated;

-- ---------------------------------------------------------------------
-- 20261123000042_certificados_condicionales.sql
-- ---------------------------------------------------------------------
-- =====================================================================
-- Migración 42: la condicional es un certificado, no un servicio (decisiones del negocio, 2026-11-23)
--
-- Reemplaza el modelo de la 40 (servicio condicional ligado a un servicio aprobado):
--   - Un certificado se marca **condicional** (`certificados.condicional`) con los **días para volver**
--     (`certificados.dias_vuelta`, 1–365). Se asigna a servicios/categorías con "Se usa en" como
--     cualquier otro. Cada destino tiene a lo sumo un certificado activo común y uno condicional.
--   - En la caja, un servicio con certificado condicional ofrece dos opciones: el certificado de siempre
--     (aprobado) o el condicional. La condicional cuesta lo mismo que el servicio (total o, sin
--     descuento, el 50%) y descuenta su hoja; `registrar_venta(..., p_condicional)`.
--   - La vuelta: la misma patente, dentro del plazo, con el **mismo servicio** y el certificado de
--     siempre: cobra el saldo ($ 0 o el 50% que faltaba) y descuenta la hoja común (como en la 41).
--   - La foto de la venta no cambia (`condicional_servicio_id` = el mismo servicio, `condicional_vence`
--     = día de negocio + días del certificado, `condicional_saldo`); la pone `registrar_venta`.
--     Las ventas con fecha pasada no llevan certificado: nunca son condicionales.
--   - Se quitan `servicios.condicional_de` y `servicios.dias_vuelta`. Las condicionales configuradas
--     con la 40 se pasan solas: el certificado que se usaba solo en el servicio condicional pasa a ser
--     el certificado condicional del servicio aprobado (con los mismos días) y el servicio condicional
--     queda desactivado (conserva su historial).
--   - `certificado_condicional_para_servicio()` (para la caja) y `condicionales_de_patente()` sin
--     `condicional_id` (la condicional nueva se hace con el mismo servicio).
-- =====================================================================

-- Certificados condicionales ---------------------------------------------------------------------

alter table public.certificados
  add column condicional boolean not null default false,
  add column dias_vuelta smallint,
  add constraint certificados_condicional_dias check (condicional = (dias_vuelta is not null)),
  add constraint certificados_dias_vuelta_validos check (dias_vuelta between 1 and 365);

comment on column public.certificados.condicional is
  'Certificado de condicional: en la caja se ofrece como alternativa al de siempre del servicio.';
comment on column public.certificados.dias_vuelta is
  'Certificado de condicional: días para volver y pagar lo que falta (foto en la venta).';

grant select (condicional, dias_vuelta),
      insert (condicional, dias_vuelta),
      update (condicional, dias_vuelta)
  on public.certificados to authenticated;

-- Copia de certificados.condicional en los destinos (para los índices únicos), como `activo`.
alter table public.certificado_destinos add column condicional boolean not null default false;

-- Un solo certificado activo por destino, nivel y tipo (común o condicional). Mismos nombres.
drop index public.certificados_un_global_activo;
drop index public.certificados_uno_por_categoria;
drop index public.certificados_uno_por_servicio;
create unique index certificados_un_global_activo
  on public.certificados (todos_servicios, condicional) where todos_servicios and activo;
create unique index certificados_uno_por_categoria
  on public.certificado_destinos (categoria_id, condicional) where activo and categoria_id is not null;
create unique index certificados_uno_por_servicio
  on public.certificado_destinos (servicio_id, condicional) where activo and servicio_id is not null;

-- Pasar las condicionales de la 40: el certificado que se usa solo en el servicio condicional (sin
-- "todos los servicios") pasa a ser el condicional del aprobado. Uno por aprobado (el primero).
do $$
declare
  r record;
begin
  for r in
    select distinct on (s.condicional_de) c.id as certificado_id, s.id as servicio_id,
           s.condicional_de as aprobado_id, s.dias_vuelta
    from public.servicios s
    join public.certificado_destinos d on d.servicio_id = s.id
    join public.certificados c on c.id = d.certificado_id
    where s.condicional_de is not null
      and not c.todos_servicios
      and not exists (select 1 from public.certificado_destinos o
                      where o.certificado_id = c.id and o.id <> d.id)
    order by s.condicional_de, c.activo desc, c.id
  loop
    update public.certificados
    set condicional = true, dias_vuelta = r.dias_vuelta
    where id = r.certificado_id;
    update public.certificado_destinos
    set servicio_id = r.aprobado_id, condicional = true
    where certificado_id = r.certificado_id;
  end loop;
end;
$$;

-- Los servicios condicionales de la 40 dejan de venderse (conservan su historial).
update public.servicios set activo = false where condicional_de is not null and activo;

-- Servicios: sin condicional ----------------------------------------------------------------------

drop trigger servicios_condicional on public.servicios;
drop function public.tg_servicios_condicional();
alter table public.servicios
  drop constraint servicios_condicional_completa,
  drop constraint servicios_dias_vuelta_validos,
  drop constraint servicios_condicional_de_otro,
  drop column condicional_de,
  drop column dias_vuelta;

-- La foto de la condicional la pone registrar_venta (ya no sale del servicio).
drop trigger ventas_condicional on public.ventas;
drop function public.tg_ventas_condicional();

-- Choques con otro certificado activo del mismo tipo (interna) ----------------------------------

drop function public._validar_destinos_certificado(bigint, boolean, bigint[], bigint[]);

create function public._validar_destinos_certificado(
  p_certificado_id bigint,
  p_todos          boolean,
  p_categoria_ids  bigint[],
  p_servicio_ids   bigint[],
  p_condicional    boolean
)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_destino text;
  v_otro    text;
  v_tipo    text := case when p_condicional then 'condicional ' else '' end;
begin
  if p_todos then
    select c.nombre into v_otro
    from public.certificados c
    where c.activo and c.todos_servicios and c.condicional = p_condicional
      and c.id <> p_certificado_id
    limit 1;
    if v_otro is not null then
      raise exception 'Ya hay un certificado %activo para todos los servicios: "%". Desactivalo antes.',
        v_tipo, v_otro using errcode = 'P0001';
    end if;
  end if;

  select cs.nombre, c.nombre into v_destino, v_otro
  from public.certificado_destinos d
  join public.certificados c on c.id = d.certificado_id
  join public.categorias_servicio cs on cs.id = d.categoria_id
  where d.activo and d.condicional = p_condicional and d.certificado_id <> p_certificado_id
    and d.categoria_id = any (coalesce(p_categoria_ids, '{}'))
  order by cs.nombre
  limit 1;
  if v_destino is not null then
    raise exception 'La categoría "%" ya usa el certificado %activo "%". Desactivalo o quitale esa categoría antes.',
      v_destino, v_tipo, v_otro using errcode = 'P0001';
  end if;

  select s.nombre, c.nombre into v_destino, v_otro
  from public.certificado_destinos d
  join public.certificados c on c.id = d.certificado_id
  join public.servicios s on s.id = d.servicio_id
  where d.activo and d.condicional = p_condicional and d.certificado_id <> p_certificado_id
    and d.servicio_id = any (coalesce(p_servicio_ids, '{}'))
  order by s.nombre
  limit 1;
  if v_destino is not null then
    raise exception 'El servicio "%" ya usa el certificado %activo "%". Desactivalo o quitale ese servicio antes.',
      v_destino, v_tipo, v_otro using errcode = 'P0001';
  end if;
end;
$$;

revoke all on function public._validar_destinos_certificado(bigint, boolean, bigint[], bigint[], boolean)
  from public, authenticated, anon;

-- Activar / desactivar o cambiar el tipo: valida y copia `activo` y `condicional` a los destinos ---

create or replace function public.tg_certificados_destinos_activo()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.activo then
    perform public._validar_destinos_certificado(
      new.id,
      new.todos_servicios,
      array(select d.categoria_id from public.certificado_destinos d
            where d.certificado_id = new.id and d.categoria_id is not null),
      array(select d.servicio_id from public.certificado_destinos d
            where d.certificado_id = new.id and d.servicio_id is not null),
      new.condicional);
  end if;
  update public.certificado_destinos set activo = new.activo, condicional = new.condicional
  where certificado_id = new.id and (activo <> new.activo or condicional <> new.condicional);
  return new;
end;
$$;

drop trigger certificados_destinos_activo on public.certificados;
create trigger certificados_destinos_activo
  before update of activo, condicional on public.certificados
  for each row when (old.activo is distinct from new.activo
                     or old.condicional is distinct from new.condicional)
  execute function public.tg_certificados_destinos_activo();

-- Fijar los destinos de una vez (admin): igual que la 39, con el tipo del certificado ------------

create or replace function public.fijar_destinos_certificado(
  p_certificado_id bigint,
  p_todos          boolean,
  p_categoria_ids  bigint[],
  p_servicio_ids   bigint[]
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_activo      boolean;
  v_condicional boolean;
  v_categorias  bigint[];
  v_servicios   bigint[];
begin
  perform public._exigir_admin();

  if p_todos is null then
    raise exception 'Indicá si el certificado se usa en todos los servicios' using errcode = '22023';
  end if;
  if not p_todos and (p_categoria_ids is null or p_servicio_ids is null) then
    raise exception 'Indicá las categorías y los servicios del certificado (las listas pueden estar vacías)'
      using errcode = '22023';
  end if;

  select coalesce(array_agg(distinct x), '{}') into v_categorias
  from unnest(case when p_todos then '{}'::bigint[] else p_categoria_ids end) x;
  select coalesce(array_agg(distinct x), '{}') into v_servicios
  from unnest(case when p_todos then '{}'::bigint[] else p_servicio_ids end) x;
  if array_position(v_categorias, null) is not null then
    raise exception 'Hay una categoría inválida en la lista' using errcode = '22023';
  end if;
  if array_position(v_servicios, null) is not null then
    raise exception 'Hay un servicio inválido en la lista' using errcode = '22023';
  end if;

  select c.activo, c.condicional into v_activo, v_condicional
  from public.certificados c where c.id = p_certificado_id for update;
  if v_activo is null then
    raise exception 'El certificado no existe' using errcode = '22023';
  end if;

  if exists (select 1 from unnest(v_categorias) x
             where not exists (select 1 from public.categorias_servicio cs where cs.id = x)) then
    raise exception 'Hay una categoría que no existe en la lista' using errcode = '22023';
  end if;
  if exists (select 1 from unnest(v_servicios) x
             where not exists (select 1 from public.servicios s where s.id = x)) then
    raise exception 'Hay un servicio que no existe en la lista' using errcode = '22023';
  end if;

  if v_activo then
    perform public._validar_destinos_certificado(
      p_certificado_id, p_todos, v_categorias, v_servicios, v_condicional);
  end if;

  update public.certificados set todos_servicios = p_todos where id = p_certificado_id;

  delete from public.certificado_destinos
  where certificado_id = p_certificado_id
    and (   (categoria_id is not null and categoria_id <> all (v_categorias))
         or (servicio_id  is not null and servicio_id  <> all (v_servicios)));

  insert into public.certificado_destinos (certificado_id, categoria_id, activo, condicional)
  select p_certificado_id, x, v_activo, v_condicional from unnest(v_categorias) x
  where not exists (select 1 from public.certificado_destinos d
                    where d.certificado_id = p_certificado_id and d.categoria_id = x);

  insert into public.certificado_destinos (certificado_id, servicio_id, activo, condicional)
  select p_certificado_id, x, v_activo, v_condicional from unnest(v_servicios) x
  where not exists (select 1 from public.certificado_destinos d
                    where d.certificado_id = p_certificado_id and d.servicio_id = x);
end;
$$;

-- Certificado de un servicio por tipo: el activo más específico (servicio > categoría > todos) -----

create function public._certificado_para(p_servicio_id bigint, p_condicional boolean)
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select x.id
  from public.servicios s
  cross join lateral (
    select d.certificado_id as id, 1 as prioridad
    from public.certificado_destinos d
    where d.activo and d.condicional = p_condicional and d.servicio_id = s.id
    union all
    select d.certificado_id, 2
    from public.certificado_destinos d
    where d.activo and d.condicional = p_condicional and d.categoria_id = s.categoria_id
    union all
    select c.id, 3
    from public.certificados c
    where c.activo and c.condicional = p_condicional and c.todos_servicios
  ) x
  where s.id = p_servicio_id
    and s.requiere_certificado
  order by x.prioridad
  limit 1
$$;

revoke all on function public._certificado_para(bigint, boolean) from public, authenticated, anon;

-- El de siempre (el que se entrega al aprobar). Misma firma que la 39.
create or replace function public.certificado_para_servicio(p_servicio_id bigint)
returns bigint
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_usuario();
  return public._certificado_para(p_servicio_id, false);
end;
$$;

-- El condicional del servicio (null si no tiene): la caja ofrece "Condicional" solo si existe.
create function public.certificado_condicional_para_servicio(p_servicio_id bigint)
returns bigint
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_usuario();
  return public._certificado_para(p_servicio_id, true);
end;
$$;

revoke all on function public.certificado_condicional_para_servicio(bigint) from public, anon;
grant execute on function public.certificado_condicional_para_servicio(bigint) to authenticated;

-- Stock: el tipo y los días (al final de la vista; la RPC valorizada se rehace) ------------------

create or replace view public.v_stock_certificados
with (security_invoker = true) as
select
  c.id,
  c.nombre,
  c.unidad_compra,
  c.hojas_por_unidad,
  c.todos_servicios,
  coalesce(d.categoria_ids, '{}')                    as categoria_ids,
  coalesce(d.servicio_ids, '{}')                     as servicio_ids,
  case
    when c.todos_servicios then 'Todos los servicios'
    when d.nombres is null then 'Sin asignar'
    else d.nombres
  end                                                as aplica_a,
  c.stock_minimo,
  c.stock_hojas,
  case
    when c.stock_hojas = 0               then 'sin_stock'
    when c.stock_hojas <= c.stock_minimo then 'bajo'
    else 'ok'
  end                                                as semaforo,
  c.activo,
  c.condicional,
  c.dias_vuelta
from public.certificados c
left join lateral (
  select
    array_agg(x.categoria_id order by x.categoria_id) filter (where x.categoria_id is not null)
      as categoria_ids,
    array_agg(x.servicio_id order by x.servicio_id) filter (where x.servicio_id is not null)
      as servicio_ids,
    string_agg(x.etiqueta, ', ' order by x.orden, x.nombre) as nombres
  from (
    select
      cd.categoria_id,
      cd.servicio_id,
      case when cd.categoria_id is not null then 'Categoría ' || cs.nombre else s.nombre end as etiqueta,
      case when cd.categoria_id is not null then 1 else 2 end as orden,
      coalesce(cs.nombre, s.nombre) as nombre
    from public.certificado_destinos cd
    left join public.categorias_servicio cs on cs.id = cd.categoria_id
    left join public.servicios s on s.id = cd.servicio_id
    where cd.certificado_id = c.id
  ) x
) d on true;

drop function public.stock_certificados_valorizado();

create function public.stock_certificados_valorizado()
returns table (
  id               bigint,
  nombre           text,
  unidad_compra    public.unidad_compra,
  hojas_por_unidad integer,
  todos_servicios  boolean,
  categoria_ids    bigint[],
  servicio_ids     bigint[],
  aplica_a         text,
  stock_minimo     integer,
  stock_hojas      integer,
  costo_promedio   numeric(14,2),
  valor_stock      numeric(14,2),
  semaforo         text,
  activo           boolean,
  condicional      boolean,
  dias_vuelta      smallint
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();

  return query
  select
    v.id, v.nombre, v.unidad_compra, v.hojas_por_unidad, v.todos_servicios, v.categoria_ids,
    v.servicio_ids, v.aplica_a, v.stock_minimo, v.stock_hojas,
    round(c.costo_promedio, 2)::numeric(14,2),
    round(c.stock_hojas * c.costo_promedio, 2)::numeric(14,2),
    v.semaforo, v.activo, v.condicional, v.dias_vuelta
  from public.v_stock_certificados v
  join public.certificados c on c.id = v.id
  order by v.activo desc, v.nombre;
end;
$$;

revoke all on function public.stock_certificados_valorizado() from public, anon;
grant execute on function public.stock_certificados_valorizado() to authenticated;

-- Condicionales de una patente: sin `condicional_id` (la nueva se hace con el mismo servicio) ------

drop function public.condicionales_de_patente(text);

/**
 * Condicionales sin usar (no anuladas y sin vuelta) de una patente, sin costos: primero las vigentes (la
 * más vieja primero: vence antes) y después las vencidas (la más nueva primero), hasta 20.
 * `condicional_nombre` = el certificado condicional entregado; `servicio_id` = el servicio al que vuelve.
 */
create function public.condicionales_de_patente(p_patente text)
returns table (
  venta_id           bigint,
  fecha              date,
  condicional_nombre text,
  servicio_id        bigint,
  servicio_nombre    text,
  vence              date,
  vigente            boolean,
  pagado             numeric,
  saldo              numeric
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_patente text := public._normalizar_patente(p_patente);
  v_hoy     date := public.fecha_local(now());
begin
  perform public._exigir_usuario();
  return query
    select v.id, public.fecha_local(v.creado_en), coalesce(c.nombre, 'Condicional'),
           s.id, s.nombre, v.condicional_vence, v.condicional_vence >= v_hoy,
           v.precio::numeric, v.condicional_saldo::numeric
    from public.ventas v
    join public.servicios s on s.id = v.condicional_servicio_id
    left join public.certificados c on c.id = v.certificado_id
    where v.patente = v_patente
      and not v.anulada
      and not exists (select 1 from public.ventas r where r.vuelta_de = v.id and not r.anulada)
    order by (v.condicional_vence >= v_hoy) desc,
             case when v.condicional_vence >= v_hoy then v.creado_en end asc,
             v.creado_en desc, v.id
    limit 20;
end;
$$;

revoke execute on function public.condicionales_de_patente(text) from public, anon;
grant execute on function public.condicionales_de_patente(text) to authenticated;

-- Registrar venta: con el certificado condicional (p_condicional) --------------------------------
-- Firma de la 41 + `p_condicional`. Con `p_condicional` usa el certificado condicional del servicio
-- (si no tiene, 22023) y guarda la foto: vuelve al mismo servicio, vence en los días del certificado,
-- saldo 0 o la otra mitad (`p_condicional_mitad`, solo sin descuento). Sin `p_condicional`, si la
-- patente tiene una condicional vigente y sin usar de este servicio, la venta es la vuelta: cobra el
-- saldo, sin descuento, con el certificado de siempre. Una condicional nueva con otra vigente del mismo
-- servicio se rechaza (hay que registrar la vuelta).

drop function public.registrar_venta(bigint, bigint, public.medio_pago, text, jsonb, bigint, numeric, boolean);

create function public.registrar_venta(
  p_turno_id          bigint,
  p_servicio_id       bigint,
  p_medio_pago        public.medio_pago default null,
  p_patente           text default null,
  p_pagos             jsonb default null,
  p_descuento_id      bigint default null,
  p_precio_esperado   numeric default null,
  p_condicional_mitad boolean default false,
  p_condicional       boolean default false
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

  if v_mitad and not v_es_cond then
    raise exception 'Solo una condicional se puede pagar al 50%%' using errcode = '22023';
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
       condicional_servicio_id, condicional_vence, condicional_saldo, vuelta_de)
    values
      (v_turno.id, v_turno.caja_id, auth.uid(), v_servicio.id, v_servicio.nombre, v_servicio.categoria_id,
       v_precio, p_medio_pago, v_patente,
       v_lista, v_monto_desc, v_descuento.id, v_descuento.nombre, v_descuento.tipo, v_descuento.valor,
       case when v_es_cond then v_servicio.id end,
       case when v_es_cond then public.fecha_local(now()) + v_cert_cond.dias_vuelta end,
       case when v_es_cond then coalesce(v_saldo, 0) end,
       v_condicional.id)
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

  -- La parte en efectivo queda en el cajón de la caja hasta el cierre del turno.
  return v_venta;
end;
$$;

grant execute on function public.registrar_venta(bigint, bigint, public.medio_pago, text, jsonb, bigint, numeric, boolean, boolean)
  to authenticated;

-- ---------------------------------------------------------------------
-- 20261124000043_gastos_eliminar_corregir.sql
-- ---------------------------------------------------------------------
-- Gastos: eliminar rubros y subcategorías sin uso, y corregir un gasto del historial
-- (decisiones del negocio, 2026-11-24).
--
-- * `eliminar_categoria_gasto(id)` (solo admin): una subcategoría sin gastos, o un rubro cuyas
--   subcategorías no tienen gastos (se eliminan con él). Con gastos se rechaza con un mensaje que
--   dice desactivarla: el historial nunca cambia. Las del sistema (compra de certificados) y el rubro
--   que las contiene no se eliminan. Es el único camino para borrar: se quita el DELETE directo.
-- * `corregir_gasto(...)` (solo admin, motivo obligatorio), como `corregir_compra_certificado`: en
--   una transacción se anula el original (en efectivo, el dinero vuelve al cajón si su turno sigue
--   abierto o a la caja de cambio) y se registra el corregido con la subcategoría, el monto, la fuente
--   y la nota nuevos. El corregido conserva la fecha, el turno, la caja y quién lo cargó (es el mismo
--   gasto, bien cargado); en efectivo se paga con el cajón si el turno sigue abierto o con la caja de
--   cambio si no (si no alcanza, se rechaza y no cambia nada). El original queda tachado con el
--   motivo y enlazado: `gastos.reemplazado_por` (en el original) y `gastos.corrige_a` (en el
--   corregido). Los gastos automáticos de compras se corrigen desde la compra.

-- Columnas de la corrección ---------------------------------------------------------------------------

alter table public.gastos
  add column reemplazado_por bigint references public.gastos (id),
  add column corrige_a       bigint references public.gastos (id),
  add constraint gastos_reemplazado_anulado check (reemplazado_por is null or anulado),
  add constraint gastos_corrige_a_unico unique (corrige_a);

comment on column public.gastos.reemplazado_por is
  'Gasto que lo reemplazó al corregirlo (corregir_gasto). El original queda anulado.';
comment on column public.gastos.corrige_a is
  'Gasto original que este corrige (corregir_gasto).';

-- authenticated lee la tabla entera (migración 13): las columnas nuevas quedan legibles con la RLS.

-- Historial: las columnas nuevas al final ------------------------------------------------------------

create or replace view public.v_movimientos_caja
with (security_invoker = true) as
select
  'venta'::text as tipo,
  v.id,
  v.creado_en as fecha,
  public.fecha_local(v.creado_en) as fecha_local,
  v.turno_id,
  v.caja_id,
  c.nombre as caja_nombre,
  v.usuario_id,
  coalesce(p.nombre_completo, public.nombre_usuario(v.usuario_id)) as usuario_nombre,
  v.servicio_nombre as concepto,
  cs.nombre as detalle,
  coalesce(v.medio_pago::text, 'mixto') as medio,
  v.precio as monto,
  v.patente,
  v.sin_stock,
  v.anulada,
  v.anulada_motivo as motivo_anulacion,
  null::text as nota,
  v.servicio_id,
  null::bigint as categoria_gasto_id,
  (select jsonb_agg(jsonb_build_object('medio', vp.medio, 'monto', vp.monto) order by vp.medio)
   from public.venta_pagos vp where vp.venta_id = v.id) as pagos,
  v.descuento_nombre,
  v.monto_descuento,
  v.precio_lista,
  null::bigint as reemplazado_por,
  null::bigint as corrige_a
from public.ventas v
join public.cajas c on c.id = v.caja_id
left join public.perfiles p on p.id = v.usuario_id
left join public.categorias_servicio cs on cs.id = v.categoria_id
union all
select
  'gasto'::text as tipo,
  g.id,
  g.creado_en as fecha,
  public.fecha_local(g.creado_en) as fecha_local,
  g.turno_id,
  g.caja_id,
  c.nombre as caja_nombre,
  g.usuario_id,
  coalesce(p.nombre_completo, public.nombre_usuario(g.usuario_id)) as usuario_nombre,
  sub.nombre as concepto,
  rubro.nombre as detalle,
  g.fuente::text as medio,
  - g.monto as monto,
  null::text as patente,
  false as sin_stock,
  g.anulado as anulada,
  g.anulado_motivo as motivo_anulacion,
  g.nota,
  null::bigint as servicio_id,
  g.categoria_id as categoria_gasto_id,
  null::jsonb as pagos,
  null::text as descuento_nombre,
  null::numeric(12,2) as monto_descuento,
  null::numeric(12,2) as precio_lista,
  g.reemplazado_por,
  g.corrige_a
from public.gastos g
left join public.cajas c on c.id = g.caja_id
left join public.perfiles p on p.id = g.usuario_id
join public.categorias_gasto sub on sub.id = g.categoria_id
left join public.categorias_gasto rubro on rubro.id = sub.padre_id;

-- Eliminar categorías ---------------------------------------------------------------------------------

create function public.eliminar_categoria_gasto(p_categoria_id bigint)
returns public.categorias_gasto
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cat     public.categorias_gasto;
  v_sub     public.categorias_gasto;
  v_usada   text;
begin
  perform public._exigir_admin();

  -- for update: una carga de gasto en paralelo (la FK toma un lock sobre la categoría) espera o
  -- hace fallar el borrado; nunca queda un gasto apuntando a nada.
  select * into v_cat from public.categorias_gasto where id = p_categoria_id for update;
  if v_cat.id is null then
    raise exception 'La categoría de gasto no existe' using errcode = '22023';
  end if;
  if v_cat.sistema is not null then
    raise exception 'La categoría "%" la usa el sistema y no se puede eliminar', v_cat.nombre
      using errcode = '42501';
  end if;

  if v_cat.padre_id is not null then
    if exists (select 1 from public.gastos where categoria_id = v_cat.id) then
      raise exception 'La subcategoría "%" ya tiene gastos: desactivala en vez de eliminarla', v_cat.nombre
        using errcode = 'P0001';
    end if;
    delete from public.categorias_gasto where id = v_cat.id;
    return v_cat;
  end if;

  perform 1 from public.categorias_gasto where padre_id = v_cat.id for update;
  select * into v_sub from public.categorias_gasto
  where padre_id = v_cat.id and sistema is not null
  limit 1;
  if v_sub.id is not null then
    raise exception 'El rubro "%" tiene la subcategoría automática "%": no se puede eliminar',
      v_cat.nombre, v_sub.nombre using errcode = 'P0001';
  end if;
  select s.nombre into v_usada
  from public.categorias_gasto s
  where s.padre_id = v_cat.id and exists (select 1 from public.gastos g where g.categoria_id = s.id)
  order by s.nombre
  limit 1;
  if v_usada is not null then
    raise exception 'El rubro "%" ya tiene gastos en "%": desactivalo en vez de eliminarlo',
      v_cat.nombre, v_usada using errcode = 'P0001';
  end if;

  delete from public.categorias_gasto where padre_id = v_cat.id;
  delete from public.categorias_gasto where id = v_cat.id;
  return v_cat;
end;
$$;

grant execute on function public.eliminar_categoria_gasto(bigint) to authenticated;

revoke delete on public.categorias_gasto from authenticated;
drop policy "admin borra categorias de gasto" on public.categorias_gasto;

-- Corregir un gasto -----------------------------------------------------------------------------------

create function public.corregir_gasto(
  p_gasto_id     bigint,
  p_categoria_id bigint,
  p_monto        numeric,
  p_fuente       public.fuente_fondos,
  p_nota         text,
  p_motivo       text
)
returns public.gastos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_original  public.gastos;
  v_corregido public.gastos;
  v_turno     public.turnos;
  v_cat       public.categorias_gasto;
  v_motivo    text;
  v_nota      text;
  v_en_cajon  boolean;
begin
  perform public._exigir_admin();
  v_motivo := public._texto_obligatorio(p_motivo, 'El motivo es obligatorio');
  if char_length(v_motivo) > 500 then
    raise exception 'El motivo no puede superar los 500 caracteres' using errcode = '22023';
  end if;
  perform public._validar_monto(p_monto, 'El monto');
  if p_fuente is null then
    raise exception 'Indicá la fuente del gasto (efectivo o transferencia)' using errcode = '22023';
  end if;
  v_nota := public._texto_obligatorio(p_nota, 'La nota es obligatoria');

  -- Mismo orden de locks que anular_gasto: el turno (serializa con el cierre y el cajón) y el gasto.
  select * into v_original from public.gastos where id = p_gasto_id;
  if v_original.id is null then
    raise exception 'El gasto no existe' using errcode = '22023';
  end if;
  if v_original.turno_id is not null then
    select * into v_turno from public.turnos where id = v_original.turno_id for update;
  end if;
  select * into v_original from public.gastos where id = p_gasto_id for update;
  if v_original.anulado then
    raise exception 'El gasto ya estaba anulado: no se puede corregir' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.categorias_gasto where id = v_original.categoria_id and sistema is not null) then
    raise exception 'Este gasto lo generó una compra de certificados: corregí la compra' using errcode = 'P0001';
  end if;

  -- La subcategoría nueva: como en registrar_gasto, salvo que puede quedar la del original aunque
  -- hoy esté desactivada (corregir el monto de un gasto viejo no obliga a cambiarle la categoría).
  select * into v_cat from public.categorias_gasto where id = p_categoria_id;
  if v_cat.id is null then
    raise exception 'La categoría de gasto no existe' using errcode = '22023';
  end if;
  if v_cat.padre_id is null then
    raise exception 'Elegí una subcategoría, no un rubro' using errcode = '22023';
  end if;
  if v_cat.sistema is not null then
    raise exception 'La categoría "%" se registra automáticamente; no se carga a mano', v_cat.nombre
      using errcode = '22023';
  end if;
  if v_cat.id <> v_original.categoria_id then
    if not v_cat.activa then
      raise exception 'La categoría "%" está desactivada', v_cat.nombre using errcode = '22023';
    end if;
    if not exists (select 1 from public.categorias_gasto where id = v_cat.padre_id and activa) then
      raise exception 'El rubro de la categoría "%" está desactivado', v_cat.nombre using errcode = '22023';
    end if;
  end if;

  v_en_cajon := v_turno.id is not null and v_turno.cerrado_en is null;

  -- 1) Anular el original (en efectivo: con el turno abierto el cajón se recalcula solo; si no,
  --    el dinero vuelve a la caja de cambio).
  update public.gastos
  set anulado = true, anulado_motivo = v_motivo, anulado_por = auth.uid(), anulado_en = now()
  where id = v_original.id;
  if v_original.fuente = 'efectivo' and not v_en_cajon then
    perform public._mover_efectivo('anulacion_gasto', v_original.monto,
      'Corrección de gasto #' || v_original.id || ': ' || v_motivo, null, null, v_original.id);
  end if;

  -- 2) Registrar el corregido: misma fecha, turno, caja y quién lo cargó.
  insert into public.gastos (categoria_id, monto, fuente, nota, usuario_id, turno_id, caja_id,
                             creado_en, corrige_a)
  values (v_cat.id, p_monto, p_fuente, v_nota, v_original.usuario_id, v_original.turno_id,
          v_original.caja_id, v_original.creado_en, v_original.id)
  returning * into v_corregido;

  update public.gastos set reemplazado_por = v_corregido.id where id = v_original.id;

  if p_fuente = 'efectivo' then
    if v_en_cajon then
      if public._efectivo_en_caja(v_turno.id) < 0 then
        raise exception 'No hay suficiente efectivo en la caja del turno (disponible: $%, necesario: $%)',
          translate(to_char(public._efectivo_en_caja(v_turno.id) + p_monto, 'FM9,999,999,990.00'), ',.', '.,'),
          translate(to_char(p_monto, 'FM9,999,999,990.00'), ',.', '.,')
          using errcode = 'P0001';
      end if;
    else
      perform public._mover_efectivo('gasto', -p_monto,
        'Gasto #' || v_corregido.id || ' (corrige al #' || v_original.id || '): ' || v_nota,
        null, null, v_corregido.id);
    end if;
  end if;

  return v_corregido;
end;
$$;

grant execute on function public.corregir_gasto(bigint, bigint, numeric, public.fuente_fondos, text, text)
  to authenticated;

-- ---------------------------------------------------------------------
-- 20261124000044_certificados_costo_unidad.sql
-- ---------------------------------------------------------------------
-- Costo vigente del certificado (decisión del negocio, 2026-11-24).
--
-- Al crear o editar un certificado el admin carga cuánto le cuesta **una unidad de compra** (la
-- libreta, la caja o la hoja suelta): `certificados.costo_unidad`. La BD divide por las hojas de la
-- unidad y eso pasa a ser el **costo por hoja de todo el stock** (`costo_promedio`). Ej.: libreta de
-- 25 hojas a $ 3.700 → $ 148 por hoja; con 300 hojas en stock, el stock vale $ 44.400. Las ventas y
-- los ajustes posteriores se valúan a ese costo.
--
-- * Lo hace el trigger `certificados_costo_unidad` (BEFORE INSERT/UPDATE): cuando cambia `costo_unidad`
--   o las hojas por unidad (con un costo cargado). Vaciar el costo no toca el costo por hoja.
-- * Las compras siguen recalculando el costo promedio ponderado como siempre y no tocan
--   `costo_unidad` (la pantalla de compra lo propone como costo por unidad).
-- * Cada cambio de costo con el certificado ya creado queda en el kardex como movimiento
--   `revaluacion` (0 hojas, costo por hoja nuevo, `costo_total` = cuánto cambió el valor del stock).
--   Así `corregir_compra_certificado` ve que la compra ya no es el último movimiento (no puede volver
--   al promedio anterior) y el kardex explica el salto del costo promedio.
-- * Costos solo admin (migración 17): `costo_unidad` se escribe por columna, no se lee de la tabla; el
--   admin lo lee con `stock_certificados_valorizado()` (al final).

alter type public.tipo_mov_certificado add value if not exists 'revaluacion';

alter table public.certificados
  add column costo_unidad numeric(12,2),
  add constraint certificados_costo_unidad_valido
    check (costo_unidad is null or (costo_unidad > 0 and costo_unidad <> 'NaN'::numeric));

comment on column public.certificados.costo_unidad is
  'Costo vigente de una unidad de compra (libreta, caja u hoja suelta). Al cambiar fija costo_promedio = costo_unidad / hojas_por_unidad.';

grant insert (costo_unidad), update (costo_unidad) on public.certificados to authenticated;

-- Una revaluación no mueve hojas: el CHECK de hojas ≠ 0 la exceptúa. Se compara como texto porque
-- el valor nuevo del enum no se puede usar en la misma transacción en que se agrega (sql:produccion).
alter table public.movimientos_certificado drop constraint movimientos_certificado_hojas_check;
alter table public.movimientos_certificado add constraint movimientos_certificado_hojas_check
  check (hojas <> 0 or tipo::text = 'revaluacion');

-- Costo por hoja desde el costo de la unidad -------------------------------------------------------------

create function public.tg_certificados_costo_unidad()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.costo_unidad is not null
     and (tg_op = 'INSERT'
          or new.costo_unidad is distinct from old.costo_unidad
          or new.hojas_por_unidad <> old.hojas_por_unidad) then
    new.costo_promedio := round(new.costo_unidad / new.hojas_por_unidad, 4);
  end if;
  return new;
end;
$$;

revoke execute on function public.tg_certificados_costo_unidad() from public, anon, authenticated;

create trigger certificados_costo_unidad
  before insert or update of costo_unidad, hojas_por_unidad on public.certificados
  for each row execute function public.tg_certificados_costo_unidad();

-- Kardex del cambio de costo (security definer: el admin no inserta en el kardex directo).
create function public.tg_certificados_revaluacion()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.movimientos_certificado
    (certificado_id, tipo, hojas, costo_unitario, costo_total, stock_resultante,
     costo_promedio_resultante, nota, usuario_id)
  values
    (new.id, 'revaluacion', 0, new.costo_promedio,
     round(new.stock_hojas * (new.costo_promedio - old.costo_promedio), 2), new.stock_hojas,
     new.costo_promedio,
     format('Costo por %s: $ %s (%s hojas)',
            case new.unidad_compra when 'caja' then 'caja' when 'libreta' then 'libreta' else 'hoja' end,
            translate(to_char(new.costo_unidad, 'FM999,999,999,990.00'), ',.', '.,'),
            new.hojas_por_unidad),
     auth.uid());
  return null;
end;
$$;

revoke execute on function public.tg_certificados_revaluacion() from public, anon, authenticated;

create trigger certificados_revaluacion
  after update of costo_unidad, hojas_por_unidad on public.certificados
  for each row
  when (new.costo_promedio is distinct from old.costo_promedio)
  execute function public.tg_certificados_revaluacion();

-- Stock valorizado con el costo de la unidad (al final) ---------------------------------------------------

drop function public.stock_certificados_valorizado();

create function public.stock_certificados_valorizado()
returns table (
  id               bigint,
  nombre           text,
  unidad_compra    public.unidad_compra,
  hojas_por_unidad integer,
  todos_servicios  boolean,
  categoria_ids    bigint[],
  servicio_ids     bigint[],
  aplica_a         text,
  stock_minimo     integer,
  stock_hojas      integer,
  costo_promedio   numeric(14,2),
  valor_stock      numeric(14,2),
  semaforo         text,
  activo           boolean,
  condicional      boolean,
  dias_vuelta      smallint,
  costo_unidad     numeric(12,2)
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();

  return query
  select
    v.id, v.nombre, v.unidad_compra, v.hojas_por_unidad, v.todos_servicios, v.categoria_ids,
    v.servicio_ids, v.aplica_a, v.stock_minimo, v.stock_hojas,
    round(c.costo_promedio, 2)::numeric(14,2),
    round(c.stock_hojas * c.costo_promedio, 2)::numeric(14,2),
    v.semaforo, v.activo, v.condicional, v.dias_vuelta, c.costo_unidad
  from public.v_stock_certificados v
  join public.certificados c on c.id = v.id
  order by v.activo desc, v.nombre;
end;
$$;

revoke all on function public.stock_certificados_valorizado() from public, anon;
grant execute on function public.stock_certificados_valorizado() to authenticated;

-- ---------------------------------------------------------------------
-- 20261124000045_ventas_anteriores_patente.sql
-- ---------------------------------------------------------------------
-- Patente repetida en la caja (decisión del negocio, 2026-11-24).
--
-- Al pasar el paso de la patente, si el vehículo ya tiene ventas, la caja muestra un aviso con la
-- fecha de cada venta, el servicio y el certificado que se entregó, y pregunta si se sigue con la
-- venta. Si se sigue, el flujo es el mismo de siempre (condicional vigente o vencida, categoría…).
--
-- * `ventas_anteriores_de_patente(p_patente)`: para todos los usuarios activos (cajero incluido),
--   ventas sin anular de la patente exacta (normalizada), de la más nueva a la más vieja, hasta 20.
--   Solo fecha, servicio, certificado y si fue condicional o vuelta: **sin montos, sin medio, sin caja
--   ni quién vendió y sin costos** (la búsqueda completa por patente sigue siendo del admin,
--   `ventas_por_patente`). El cajero ve ventas de turnos ya cerrados solo en estos datos.
-- * Las ventas con fecha pasada no llevan certificado: `certificado_nombre` NULL.

create function public.ventas_anteriores_de_patente(p_patente text)
returns table (
  venta_id           bigint,
  fecha              date,
  servicio_nombre    text,
  certificado_nombre text,
  condicional        boolean,
  vuelta             boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_patente text := public._normalizar_patente(p_patente);
begin
  perform public._exigir_usuario();
  if v_patente is null then
    raise exception 'Ingresá la patente del vehículo' using errcode = '22023';
  end if;
  return query
    select v.id, public.fecha_local(v.creado_en), v.servicio_nombre, c.nombre,
           v.condicional_vence is not null, v.vuelta_de is not null
    from public.ventas v
    left join public.certificados c on c.id = v.certificado_id
    where v.patente = v_patente
      and not v.anulada
    order by v.creado_en desc, v.id desc
    limit 20;
end;
$$;

revoke execute on function public.ventas_anteriores_de_patente(text) from public, anon;
grant execute on function public.ventas_anteriores_de_patente(text) to authenticated;

-- ---------------------------------------------------------------------
-- 20261124000046_condicional_vencida_vuelta.sql
-- ---------------------------------------------------------------------
-- Condicional vencida: vuelta fuera de plazo (decisiones del negocio, 2026-11-24).
--
-- Si la patente vuelve con una condicional **vencida** (pasaron los días del certificado), la caja
-- avisa con un modal que se pasó el límite y deja elegir: continuar con el certificado (la vuelta
-- fuera de plazo), cobrar el servicio completo, generar otra condicional o es otra venta.
--
-- * `registrar_venta(..., p_vuelta_vencida bigint)`: el id de la condicional vencida que se honra. La
--   venta es su vuelta (`vuelta_de`) igual que dentro del plazo: cobra el saldo ($ 0 si se pagó entera;
--   el 50% que faltaba si se pagó la mitad), sin descuento, con el certificado de siempre. Puede
--   hacerlo cualquier usuario activo (cajero o admin); queda quién la hizo.
-- * Tiene que ser una condicional de esa patente y ese servicio, sin anular y sin vuelta (si no, 22023
--   o P0001). Si la patente tiene además una condicional **vigente** del servicio, la vuelta es esa
--   (P0001 "…: registrá la vuelta", la caja vuelve a revisar la patente). No se combina con
--   `p_condicional` (22023).
-- * Sin `p_vuelta_vencida` nada cambia: vencida, se cobra entera (o se hace otra condicional).
-- * Una sola vuelta por condicional (índice `ventas_una_vuelta_por_condicional`); anular la vuelta la
--   libera, como siempre. Fuera de plazo se reconoce porque el día de la vuelta es posterior a
--   `condicional_vence` de la condicional.

drop function public.registrar_venta(bigint, bigint, public.medio_pago, text, jsonb, bigint, numeric, boolean, boolean);

create function public.registrar_venta(
  p_turno_id          bigint,
  p_servicio_id       bigint,
  p_medio_pago        public.medio_pago default null,
  p_patente           text default null,
  p_pagos             jsonb default null,
  p_descuento_id      bigint default null,
  p_precio_esperado   numeric default null,
  p_condicional_mitad boolean default false,
  p_condicional       boolean default false,
  p_vuelta_vencida    bigint default null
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
       condicional_servicio_id, condicional_vence, condicional_saldo, vuelta_de)
    values
      (v_turno.id, v_turno.caja_id, auth.uid(), v_servicio.id, v_servicio.nombre, v_servicio.categoria_id,
       v_precio, p_medio_pago, v_patente,
       v_lista, v_monto_desc, v_descuento.id, v_descuento.nombre, v_descuento.tipo, v_descuento.valor,
       case when v_es_cond then v_servicio.id end,
       case when v_es_cond then public.fecha_local(now()) + v_cert_cond.dias_vuelta end,
       case when v_es_cond then coalesce(v_saldo, 0) end,
       v_condicional.id)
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

  -- La parte en efectivo queda en el cajón de la caja hasta el cierre del turno.
  return v_venta;
end;
$$;

grant execute on function public.registrar_venta(bigint, bigint, public.medio_pago, text, jsonb, bigint, numeric, boolean, boolean, bigint)
  to authenticated;

-- ---------------------------------------------------------------------
-- 20261124000047_caja_efectivo_anular.sql
-- ---------------------------------------------------------------------
-- Caja del cajero: efectivo del cajón y anular sus ventas (decisiones del negocio, 2026-11-24).
--
-- * `efectivo_en_caja_de_turno(p_turno_id)`: cualquier usuario activo, de un turno **abierto**, ve el
--   efectivo del cajón (efectivo inicial + parte en efectivo de las ventas − gastos en efectivo, sin
--   anulados; `_efectivo_en_caja`). Es lo único de dinero del turno que ve el cajero: los totales por
--   medio, las observaciones y la foto del cierre siguen siendo solo del admin (`turnos`, `v_turnos`).
--   Un turno cerrado o inexistente se rechaza (como `registrar_venta`).
-- * `anular_venta`: el cajero anula **solo sus ventas** de un turno abierto (motivo obligatorio; queda
--   `anulada_por`, `anulada_en`, `anulada_motivo`). Las de otros, las de turnos cerrados y las cargadas
--   con fecha pasada las sigue anulando solo el admin (42501). Si la venta estaba facturada, la nota de
--   crédito queda pendiente: emitirla sigue siendo del admin (`puede_emitir_comprobante`).
-- * `nombre_usuario`: el cajero ve también el nombre de quien anuló una venta de un turno abierto
--   ("Anuló" en el historial de la caja).

-- Efectivo del cajón -----------------------------------------------------------------------------------

create function public.efectivo_en_caja_de_turno(p_turno_id bigint)
returns numeric
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno public.turnos;
begin
  perform public._exigir_usuario();
  -- Turno abierto (mismas validaciones y mensajes que vender en la caja); lo bloquea `for share`
  -- para leer el cajón coherente con un cierre en curso.
  v_turno := public._turno_para_trabajar(p_turno_id, false);
  return public._efectivo_en_caja(v_turno.id)::numeric(14,2);
end;
$$;

revoke execute on function public.efectivo_en_caja_de_turno(bigint) from public, anon;
grant execute on function public.efectivo_en_caja_de_turno(bigint) to authenticated;

-- Anular venta: el cajero, las suyas de un turno abierto -------------------------------------------------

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
  v_factura  public.comprobantes;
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

  select * into v_factura from public.comprobantes
  where venta_id = p_venta_id and tipo = 'factura' for update;
  if v_factura.estado = 'procesando' or v_factura.numero_intentado is not null then
    raise exception 'La factura de esta venta se envió a ARCA y falta confirmar el resultado: reintentá la emisión y después anulá la venta'
      using errcode = 'P0001';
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

  if v_factura.estado = 'autorizado' then
    -- Queda pendiente; la emite el admin (o el admin que anuló, desde la pantalla, en el momento).
    insert into public.comprobantes (
      venta_id, tipo, asociado_id, clase, cbte_tipo, ambiente, cuit_emisor, punto_venta,
      fecha_servicio, doc_tipo, doc_nro, receptor_nombre, condicion_iva_receptor_id,
      neto, iva, total, creado_por)
    values (
      v_venta.id, 'nota_credito', v_factura.id, v_factura.clase,
      case v_factura.clase when 'A' then 3 else 8 end, v_factura.ambiente, v_factura.cuit_emisor,
      v_factura.punto_venta, v_factura.fecha_servicio, v_factura.doc_tipo, v_factura.doc_nro,
      v_factura.receptor_nombre, v_factura.condicion_iva_receptor_id,
      v_factura.neto, v_factura.iva, v_factura.total, auth.uid());
  elsif v_factura.id is not null then
    -- Nunca llegó a ARCA: no hay nada que compensar.
    update public.comprobantes
    set estado = 'cancelado', mensaje = 'Venta anulada antes de facturarse', actualizado_en = now()
    where id = v_factura.id;
  end if;

  return v_venta;
end;
$$;

-- Nombre de quien anuló ----------------------------------------------------------------------------------

create or replace function public.nombre_usuario(p_usuario_id uuid)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_usuario();

  return (
    select p.nombre_completo
    from public.perfiles p
    where p.id = p_usuario_id
      and (public.es_admin()
           or p.id = auth.uid()
           or exists (select 1 from public.turnos t join public.ventas v on v.turno_id = t.id
                      where t.cerrado_en is null and (v.usuario_id = p.id or v.anulada_por = p.id))
           or exists (select 1 from public.turnos t join public.gastos g on g.turno_id = t.id
                      where t.cerrado_en is null and g.usuario_id = p.id))
  -- security definer: lee `turnos` sin su RLS (solo admin); devuelve un nombre, nunca datos del turno.
  );
end;
$$;

-- ---------------------------------------------------------------------
-- 20261124000048_condicional_vencida_estado.sql
-- ---------------------------------------------------------------------
-- Condicional vencida: qué se hizo queda registrado en la venta (decisión del negocio, 2026-11-24).
--
-- Cuando una patente vuelve con una condicional **vencida** del servicio, la caja avisa que se pasó el
-- límite de días y el cajero elige continuar con el certificado (vuelta fuera de plazo, migración 46) o
-- cobrar de nuevo (el servicio completo u otra condicional). Lo elegido queda en la venta y se ve en
-- "Estado" del historial:
--
-- * `ventas.vuelta_fuera_de_plazo`: la vuelta se hizo después del vencimiento de su condicional.
-- * `ventas.condicional_vencida_de`: la venta (con turno, del mismo servicio y la misma patente) se
--   cobró de nuevo teniendo una condicional vencida y sin usar; esa condicional queda **resuelta**: deja
--   de aparecer en `condicionales_de_patente` y ya no admite la vuelta. Anular esta venta la libera.
--
-- Los llena el trigger `ventas_condicional_vencida` (BEFORE INSERT) con lo que ya decidió
-- `registrar_venta`: no cambia ninguna firma. Las ventas con fecha pasada no se marcan.

alter table public.ventas
  add column vuelta_fuera_de_plazo boolean not null default false,
  add column condicional_vencida_de bigint references public.ventas (id),
  add constraint ventas_vuelta_o_recobro check (vuelta_de is null or condicional_vencida_de is null);

create index ventas_condicional_vencida_de on public.ventas (condicional_vencida_de)
  where condicional_vencida_de is not null;

grant select (vuelta_fuera_de_plazo, condicional_vencida_de) on public.ventas to authenticated;

-- Las vueltas que ya se hicieron fuera de plazo (migración 46).
update public.ventas r
set vuelta_fuera_de_plazo = true
from public.ventas c
where r.vuelta_de = c.id
  and public.fecha_local(r.creado_en) > c.condicional_vence;

create function public._ventas_condicional_vencida()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_vence date;
begin
  if new.vuelta_de is not null then
    -- Una condicional que se cobró de nuevo ya está resuelta: no tiene vuelta.
    if exists (select 1 from public.ventas x
               where x.condicional_vencida_de = new.vuelta_de and not x.anulada) then
      raise exception 'La condicional de la patente % ya se cobró de nuevo en otra venta: revisá el historial',
        new.patente using errcode = 'P0001';
    end if;
    select c.condicional_vence into v_vence from public.ventas c where c.id = new.vuelta_de;
    new.vuelta_fuera_de_plazo := public.fecha_local(now()) > v_vence;
  elsif new.turno_id is not null and new.patente is not null then
    -- La condicional vencida y sin usar de esta patente y servicio (la más nueva), si la hay.
    new.condicional_vencida_de := (
      select v.id
      from public.ventas v
      where v.patente = new.patente
        and v.condicional_servicio_id = new.servicio_id
        and not v.anulada
        and v.condicional_vence < public.fecha_local(now())
        and not exists (select 1 from public.ventas r where r.vuelta_de = v.id and not r.anulada)
        and not exists (select 1 from public.ventas x
                        where x.condicional_vencida_de = v.id and not x.anulada)
      order by v.creado_en desc, v.id desc
      limit 1);
  end if;
  return new;
end;
$$;

revoke execute on function public._ventas_condicional_vencida() from public, anon, authenticated;

create trigger ventas_condicional_vencida
  before insert on public.ventas
  for each row execute function public._ventas_condicional_vencida();

-- Condicionales de una patente: sin las vencidas que ya se cobraron de nuevo ----------------------------

create or replace function public.condicionales_de_patente(p_patente text)
returns table (
  venta_id           bigint,
  fecha              date,
  condicional_nombre text,
  servicio_id        bigint,
  servicio_nombre    text,
  vence              date,
  vigente            boolean,
  pagado             numeric,
  saldo              numeric
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_patente text := public._normalizar_patente(p_patente);
  v_hoy     date := public.fecha_local(now());
begin
  perform public._exigir_usuario();
  return query
    select v.id, public.fecha_local(v.creado_en), coalesce(c.nombre, 'Condicional'),
           s.id, s.nombre, v.condicional_vence, v.condicional_vence >= v_hoy,
           v.precio::numeric, v.condicional_saldo::numeric
    from public.ventas v
    join public.servicios s on s.id = v.condicional_servicio_id
    left join public.certificados c on c.id = v.certificado_id
    where v.patente = v_patente
      and not v.anulada
      and not exists (select 1 from public.ventas r where r.vuelta_de = v.id and not r.anulada)
      and not exists (select 1 from public.ventas x where x.condicional_vencida_de = v.id and not x.anulada)
    order by (v.condicional_vence >= v_hoy) desc,
             case when v.condicional_vence >= v_hoy then v.creado_en end asc,
             v.creado_en desc, v.id
    limit 20;
end;
$$;

-- ---------------------------------------------------------------------
-- 20261125000049_patente_repetida_del_dia.sql
-- ---------------------------------------------------------------------
-- Patente repetida: solo las ventas de hoy (decisión del negocio, 2026-11-25).
--
-- El aviso de patente repetida de la caja (migración 45) salta solo si la patente ya se vendió **el
-- mismo día** (día de negocio, hora AR: mismo día, mes y año). Las ventas de otros días no avisan
-- (la condicional vigente o vencida se sigue detectando aparte, con `condicionales_de_patente`).
--
-- `ventas_anteriores_de_patente(p_patente)` mantiene la firma y las columnas; ahora devuelve solo las
-- ventas sin anular de la patente exacta cuyo día de negocio es hoy (también una venta con fecha
-- pasada cargada con la fecha de hoy), de la más nueva a la más vieja, hasta 20.

create or replace function public.ventas_anteriores_de_patente(p_patente text)
returns table (
  venta_id           bigint,
  fecha              date,
  servicio_nombre    text,
  certificado_nombre text,
  condicional        boolean,
  vuelta             boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_patente text := public._normalizar_patente(p_patente);
  v_hoy     date := public.fecha_local(now());
begin
  perform public._exigir_usuario();
  if v_patente is null then
    raise exception 'Ingresá la patente del vehículo' using errcode = '22023';
  end if;
  return query
    select v.id, public.fecha_local(v.creado_en), v.servicio_nombre, c.nombre,
           v.condicional_vence is not null, v.vuelta_de is not null
    from public.ventas v
    left join public.certificados c on c.id = v.certificado_id
    where v.patente = v_patente
      and not v.anulada
      and public.fecha_local(v.creado_en) = v_hoy
    order by v.creado_en desc, v.id desc
    limit 20;
end;
$$;

revoke execute on function public.ventas_anteriores_de_patente(text) from public, anon;
grant execute on function public.ventas_anteriores_de_patente(text) to authenticated;

-- ---------------------------------------------------------------------
-- 20261125000050_resumen_ventas_de_turno.sql
-- ---------------------------------------------------------------------
-- Total de ventas realizadas y anuladas de un turno (decisión del negocio, 2026-11-25).
--
-- * `resumen_ventas_de_turno(p_turno_id)`: cantidad y monto de las ventas **realizadas** (sin anular) y de
--   las **anuladas** del turno entero (no depende de los filtros de la pantalla). `precio` es lo cobrado
--   (con descuento; una vuelta de condicional a $ 0 cuenta como venta de $ 0).
-- * La ven el cajero y el admin: cambia la decisión del 2026-11-20 ("el cajero no ve totales") solo para
--   estos dos totales. El cajero, de un turno **abierto** (mismas validaciones que `registrar_venta`); el
--   admin, de cualquier turno. Los totales por medio, gastos, neto y la foto del cierre siguen siendo
--   solo del admin (`v_turnos`).

create function public.resumen_ventas_de_turno(p_turno_id bigint)
returns table (
  realizadas_cantidad integer,
  realizadas_total    numeric(14,2),
  anuladas_cantidad   integer,
  anuladas_total      numeric(14,2)
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno public.turnos;
begin
  perform public._exigir_usuario();
  if public.es_admin() then
    if p_turno_id is null then
      raise exception 'Elegí el turno' using errcode = '22023';
    end if;
    select * into v_turno from public.turnos where id = p_turno_id;
    if v_turno.id is null then
      raise exception 'El turno elegido no existe' using errcode = '22023';
    end if;
  else
    -- Turno abierto (mismos mensajes que vender en la caja).
    v_turno := public._turno_para_trabajar(p_turno_id, false);
  end if;

  return query
  select
    (count(*) filter (where not v.anulada))::integer,
    coalesce(sum(v.precio) filter (where not v.anulada), 0)::numeric(14,2),
    (count(*) filter (where v.anulada))::integer,
    coalesce(sum(v.precio) filter (where v.anulada), 0)::numeric(14,2)
  from public.ventas v
  where v.turno_id = v_turno.id;
end;
$$;

revoke execute on function public.resumen_ventas_de_turno(bigint) from public, anon;
grant execute on function public.resumen_ventas_de_turno(bigint) to authenticated;

-- ---------------------------------------------------------------------
-- 20261125000051_estadisticas.sql
-- ---------------------------------------------------------------------
  -- =====================================================================
  -- Migración 51: Estadísticas del admin (decisión del negocio, 2026-11-25)
  --
  -- Solo lectura y solo admin. La BD arma todos los números; el frontend los dibuja.
  -- Rango por día de negocio (hora AR), ambas fechas obligatorias. Las ventas anuladas no cuentan
  -- (salvo en `anuladas_*`). Las ventas con fecha pasada cuentan en su fecha (sin patente no suman
  -- vehículos), salvo en los horarios: su hora es opcional (00:00) y deformaría las horas pico.
  -- El rango se filtra por `creado_en` entre el inicio de `desde` y el de `hasta + 1` en hora AR
  -- (`_inicio_dia_local`): así usa el índice `ventas_creado` en vez de recorrer todas las ventas.
  --
  -- * `estadisticas_vehiculos(desde, hasta)`: 1 fila. Ventas, total, ticket promedio, ventas sin
  --   patente, **vehículos** (patentes distintas), **nuevos** (primera venta de la patente) y **que
  --   vuelven** (la patente ya tenía una venta antes del rango), **repetidos** (más de una venta en el
  --   rango sin contar la vuelta de una condicional) y anuladas (cantidad y monto).
  -- * `estadisticas_categorias(desde, hasta)`: tipo de vehículo = categoría de servicio (nombre
  --   actual): ventas, vehículos distintos y total, de más a menos vehículos.
  -- * `estadisticas_condicionales(desde, hasta)`: 1 fila sobre las condicionales vendidas en el rango:
  --   cuántas, al 50%, volvieron en plazo, volvieron fuera de plazo, se cobraron de nuevo
  --   (`condicional_vencida_de`), siguen vigentes sin volver y vencieron sin volver.
  -- * `estadisticas_horarios(desde, hasta)`: `agrupacion` = `dia` (los 7 días, 1 = lunes) y `hora`
  --   (de la primera a la última hora con ventas, sin huecos), con cantidad y total.
  -- * `comparacion_anual(anio)`: 12 filas (una por mes) con ventas, total y vehículos del año y del
  --   anterior.
  -- =====================================================================

  create function public._inicio_dia_local(p_dia date)
  returns timestamptz
  language sql
  immutable
  parallel safe
  set search_path = ''
  as $$
    select p_dia::timestamp at time zone 'America/Argentina/Buenos_Aires'
  $$;

  revoke all on function public._inicio_dia_local(date) from public, authenticated, anon;

  create function public._validar_rango_estadisticas(p_desde date, p_hasta date)
  returns void
  language plpgsql
  immutable
  set search_path = ''
  as $$
  begin
    if p_desde is null or p_hasta is null then
      raise exception 'Indicá las fechas desde y hasta' using errcode = '22023';
    end if;
    perform public._validar_rango_reporte(p_desde, p_hasta);
  end;
  $$;

  revoke all on function public._validar_rango_estadisticas(date, date) from public, authenticated, anon;

  -- Vehículos ----------------------------------------------------------------------------------------
  create function public.estadisticas_vehiculos(p_desde date, p_hasta date)
  returns table (
    ventas_cantidad       bigint,
    ventas_total          numeric(14,2),
    ticket_promedio       numeric(14,2),
    ventas_sin_patente    bigint,
    vehiculos             bigint,
    vehiculos_nuevos      bigint,
    vehiculos_que_vuelven bigint,
    vehiculos_repetidos   bigint,
    anuladas_cantidad     bigint,
    anuladas_total        numeric(14,2)
  )
  language plpgsql
  stable
  security definer
  set search_path = ''
  as $$
  declare
    v_inicio timestamptz;
    v_fin    timestamptz;
  begin
    perform public._exigir_admin();
    perform public._validar_rango_estadisticas(p_desde, p_hasta);
    v_inicio := public._inicio_dia_local(p_desde);
    v_fin := public._inicio_dia_local(p_hasta + 1);

    return query
    with del_rango as (
      select v.patente, v.precio, v.anulada, v.vuelta_de
      from public.ventas v
      where v.creado_en >= v_inicio and v.creado_en < v_fin
    ),
    validas as (
      select * from del_rango where not anulada
    ),
    patentes as (
      select d.patente,
            count(*) filter (where d.vuelta_de is null) as visitas,
            exists (
              select 1 from public.ventas a
              where a.patente = d.patente and not a.anulada and a.creado_en < v_inicio
            ) as ya_vino
      from validas d
      where d.patente is not null
      group by d.patente
    )
    select
      (select count(*) from validas),
      (select coalesce(sum(precio), 0) from validas)::numeric(14,2),
      (select coalesce(round(avg(precio), 2), 0) from validas)::numeric(14,2),
      (select count(*) from validas where patente is null),
      (select count(*) from patentes),
      (select count(*) from patentes where not ya_vino),
      (select count(*) from patentes where ya_vino),
      (select count(*) from patentes where visitas > 1),
      (select count(*) from del_rango where anulada),
      (select coalesce(sum(precio), 0) from del_rango where anulada)::numeric(14,2);
  end;
  $$;

  revoke execute on function public.estadisticas_vehiculos(date, date) from public, anon;
  grant execute on function public.estadisticas_vehiculos(date, date) to authenticated;

  -- Tipo de vehículo (categoría) ---------------------------------------------------------------------
  create function public.estadisticas_categorias(p_desde date, p_hasta date)
  returns table (
    categoria_id bigint,
    nombre       text,
    ventas       bigint,
    vehiculos    bigint,
    total        numeric(14,2)
  )
  language plpgsql
  stable
  security definer
  set search_path = ''
  as $$
  begin
    perform public._exigir_admin();
    perform public._validar_rango_estadisticas(p_desde, p_hasta);

    return query
    select v.categoria_id,
          coalesce(max(c.nombre), 'Sin categoría'),
          count(*),
          count(distinct v.patente),
          sum(v.precio)::numeric(14,2)
    from public.ventas v
    left join public.categorias_servicio c on c.id = v.categoria_id
    where not v.anulada
      and v.creado_en >= public._inicio_dia_local(p_desde)
      and v.creado_en < public._inicio_dia_local(p_hasta + 1)
    group by v.categoria_id
    order by 4 desc, 3 desc, 2;
  end;
  $$;

  revoke execute on function public.estadisticas_categorias(date, date) from public, anon;
  grant execute on function public.estadisticas_categorias(date, date) to authenticated;

  -- Condicionales ------------------------------------------------------------------------------------
  create function public.estadisticas_condicionales(p_desde date, p_hasta date)
  returns table (
    condicionales          bigint,
    al_50                  bigint,
    volvieron_en_plazo     bigint,
    volvieron_fuera_plazo  bigint,
    cobradas_de_nuevo      bigint,
    vigentes_sin_volver    bigint,
    vencidas_sin_volver    bigint
  )
  language plpgsql
  stable
  security definer
  set search_path = ''
  as $$
  declare
    v_hoy date := public.fecha_local(now());
  begin
    perform public._exigir_admin();
    perform public._validar_rango_estadisticas(p_desde, p_hasta);

    return query
    with condicionales as (
      select c.condicional_vence, c.condicional_saldo,
            vu.vuelta_fuera_de_plazo as fuera_de_plazo,
            vu.id is not null as volvio,
            exists (
              select 1 from public.ventas r
              where r.condicional_vencida_de = c.id and not r.anulada
            ) as recobrada
      from public.ventas c
      left join public.ventas vu on vu.vuelta_de = c.id and not vu.anulada
      where not c.anulada
        and c.condicional_vence is not null
        and c.creado_en >= public._inicio_dia_local(p_desde)
        and c.creado_en < public._inicio_dia_local(p_hasta + 1)
    )
    select
      count(*),
      count(*) filter (where condicional_saldo > 0),
      count(*) filter (where volvio and not fuera_de_plazo),
      count(*) filter (where volvio and fuera_de_plazo),
      count(*) filter (where not volvio and recobrada),
      count(*) filter (where not volvio and not recobrada and condicional_vence >= v_hoy),
      count(*) filter (where not volvio and not recobrada and condicional_vence < v_hoy)
    from condicionales;
  end;
  $$;

  revoke execute on function public.estadisticas_condicionales(date, date) from public, anon;
  grant execute on function public.estadisticas_condicionales(date, date) to authenticated;

  -- Horarios pico ------------------------------------------------------------------------------------
  create function public.estadisticas_horarios(p_desde date, p_hasta date)
  returns table (
    agrupacion text,
    valor      integer,
    cantidad   bigint,
    total      numeric(14,2)
  )
  language plpgsql
  stable
  security definer
  set search_path = ''
  as $$
  begin
    perform public._exigir_admin();
    perform public._validar_rango_estadisticas(p_desde, p_hasta);

    return query
    with del_rango as (
      select (v.creado_en at time zone 'America/Argentina/Buenos_Aires') as local, v.precio
      from public.ventas v
      where not v.anulada
        and v.cargada_en is null
        and v.creado_en >= public._inicio_dia_local(p_desde)
        and v.creado_en < public._inicio_dia_local(p_hasta + 1)
    ),
    por_dia as (
      select extract(isodow from d.local)::integer as dia, count(*) as cant, sum(d.precio) as monto
      from del_rango d group by 1
    ),
    por_hora as (
      select extract(hour from d.local)::integer as hora, count(*) as cant, sum(d.precio) as monto
      from del_rango d group by 1
    )
    select 'dia'::text, g.dia, coalesce(p.cant, 0), coalesce(p.monto, 0)::numeric(14,2)
    from generate_series(1, 7) as g(dia)
    left join por_dia p on p.dia = g.dia
    union all
    select 'hora'::text, g.hora, coalesce(p.cant, 0), coalesce(p.monto, 0)::numeric(14,2)
    from generate_series(
          coalesce((select min(hora) from por_hora), 0),
          coalesce((select max(hora) from por_hora), -1)
        ) as g(hora)
    left join por_hora p on p.hora = g.hora
    order by 1, 2;
  end;
  $$;

  revoke execute on function public.estadisticas_horarios(date, date) from public, anon;
  grant execute on function public.estadisticas_horarios(date, date) to authenticated;

  -- Año contra año -----------------------------------------------------------------------------------
  create function public.comparacion_anual(p_anio integer)
  returns table (
    mes                integer,
    ventas             bigint,
    total              numeric(14,2),
    vehiculos          bigint,
    ventas_anterior    bigint,
    total_anterior     numeric(14,2),
    vehiculos_anterior bigint
  )
  language plpgsql
  stable
  security definer
  set search_path = ''
  as $$
  begin
    perform public._exigir_admin();
    if p_anio is null or p_anio < 2000 or p_anio > 2100 then
      raise exception 'Elegí un año entre 2000 y 2100' using errcode = '22023';
    end if;

    return query
    with del_rango as (
      select extract(year from public.fecha_local(v.creado_en))::integer as anio,
            extract(month from public.fecha_local(v.creado_en))::integer as m,
            v.patente, v.precio
      from public.ventas v
      where not v.anulada
        and v.creado_en >= public._inicio_dia_local(make_date(p_anio - 1, 1, 1))
        and v.creado_en < public._inicio_dia_local(make_date(p_anio + 1, 1, 1))
    ),
    por_mes as (
      select d.anio, d.m, count(*) as cant, sum(d.precio) as monto, count(distinct d.patente) as autos
      from del_rango d group by 1, 2
    )
    select g.m,
          coalesce(a.cant, 0), coalesce(a.monto, 0)::numeric(14,2), coalesce(a.autos, 0),
          coalesce(b.cant, 0), coalesce(b.monto, 0)::numeric(14,2), coalesce(b.autos, 0)
    from generate_series(1, 12) as g(m)
    left join por_mes a on a.anio = p_anio and a.m = g.m
    left join por_mes b on b.anio = p_anio - 1 and b.m = g.m
    order by g.m;
  end;
  $$;

  revoke execute on function public.comparacion_anual(integer) from public, anon;
  grant execute on function public.comparacion_anual(integer) to authenticated;

-- ---------------------------------------------------------------------
-- 20261127000052_arreglos_auditoria_contable.sql
-- ---------------------------------------------------------------------
-- =====================================================================
-- Migración 52: arreglos de la auditoría contable (2026-11-27)
--
-- 1. Impuesto de monto fijo en una condicional al 50% + su vuelta: cada venta redondeaba su parte por
--    separado y, con un valor de centavos impares, las dos sumaban 1 centavo de más (150,01 → 75,01 +
--    75,01). Ahora la vuelta lleva lo que falta para el total del par: round(valor × (base de la
--    condicional + base de la vuelta) / total del servicio, 2) − lo ya registrado en la condicional,
--    siempre que la condicional tenga ese impuesto con el mismo valor (si el impuesto cambió en el
--    medio, cada venta usa su valor, como hasta ahora). Con la venta entera alcanzada, el par suma
--    exactamente el valor.
-- 2. `resumen_diario.costo_certificados` sumaba el costo de cada venta con 4 decimales y redondeaba al
--    final, mientras que el kardex (`movimientos_certificado`) registra cada venta redondeada a 2
--    decimales: podían diferir en centavos. Ahora el reporte suma el costo de cada venta redondeado a 2
--    decimales (el mismo criterio que el kardex); también el margen bruto.
-- 3. La patente se normalizaba distinto en la BD (mayúsculas y sin espacios) que en la UI (solo letras
--    y números): "AB-123-CD" y "AB123CD" quedaban como dos vehículos (vuelta de condicional, aviso de
--    patente repetida, estadísticas). `_normalizar_patente` ahora deja solo A-Z y 0-9, y el trigger
--    `ventas_a_normalizar_patente` la aplica a toda venta (también las de fecha pasada, que tenían su
--    propia normalización). Se llama "a_" para correr antes que los demás BEFORE INSERT de `ventas`
--    (Postgres los ejecuta por orden alfabético). Las ventas existentes se normalizan.
-- =====================================================================

-- 3. Patente ------------------------------------------------------------------------------------------
create or replace function public._normalizar_patente(p_patente text)
returns text
language sql
immutable
set search_path = ''
as $$
  select nullif(regexp_replace(upper(coalesce(p_patente, '')), '[^A-Z0-9]', '', 'g'), '')
$$;

create function public._ventas_normalizar_patente()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.patente := public._normalizar_patente(new.patente);
  return new;
end;
$$;

revoke all on function public._ventas_normalizar_patente() from public, authenticated, anon;

create trigger ventas_a_normalizar_patente
  before insert or update of patente on public.ventas
  for each row execute function public._ventas_normalizar_patente();

update public.ventas
set patente = public._normalizar_patente(patente)
where patente is distinct from public._normalizar_patente(patente);

-- 1. Impuesto fijo de la vuelta ------------------------------------------------------------------------
create or replace function public._calcular_impuestos_venta(p_venta_id bigint)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_venta    public.ventas;
  v_origen   public.ventas;
  v_fraccion numeric := 1;
  -- Total del servicio de la condicional (lo cobrado + el saldo); 0 si no es una vuelta.
  v_total_condicional numeric := 0;
begin
  select * into v_venta from public.ventas where id = p_venta_id;
  if v_venta.id is null then
    return;
  end if;

  if v_venta.condicional_saldo > 0 then
    v_fraccion := v_venta.precio / (v_venta.precio + v_venta.condicional_saldo);
  elsif v_venta.vuelta_de is not null then
    select * into v_origen from public.ventas where id = v_venta.vuelta_de;
    v_total_condicional := v_origen.precio + v_origen.condicional_saldo;
    v_fraccion := case when v_total_condicional > 0
                       then v_venta.precio / v_total_condicional
                       else 0 end;
  end if;

  delete from public.venta_impuestos where venta_id = p_venta_id;

  insert into public.venta_impuestos
    (venta_id, impuesto_id, impuesto_nombre, tipo, valor, medio, base, monto)
  with alcanzados as (
    select i.id, i.nombre, i.tipo, i.valor, i.medios
    from public.impuestos i
    where i.activo
      and (i.todos_servicios
           or exists (select 1 from public.impuesto_servicios s
                      where s.impuesto_id = i.id and s.servicio_id = v_venta.servicio_id))
  ),
  -- Lo que ya registró la condicional de cada impuesto (solo en una vuelta).
  de_la_condicional as (
    select vi.impuesto_id, vi.valor, sum(vi.base) as base, sum(vi.monto) as monto
    from public.venta_impuestos vi
    where v_origen.id is not null and vi.venta_id = v_origen.id
    group by vi.impuesto_id, vi.valor
  ),
  partes as (
    select a.id, a.nombre, a.tipo, a.valor, p.medio, p.monto as base,
           sum(p.monto) over (partition by a.id) as base_alcanzada,
           row_number() over (partition by a.id order by p.monto desc, p.medio) as orden
    from alcanzados a
    join public.venta_pagos p on p.venta_id = p_venta_id and p.medio = any (a.medios)
  ),
  con_total as (
    select pt.*,
           (case
              when pt.tipo = 'porcentaje' then round(pt.base_alcanzada * pt.valor / 100, 2)
              -- Vuelta de una condicional que ya registró este impuesto con el mismo valor: lo que
              -- falta para el total del par (el redondeo se hace una sola vez).
              when dc.impuesto_id is not null and v_total_condicional > 0 then
                greatest(round(pt.valor * (dc.base + pt.base_alcanzada) / v_total_condicional, 2)
                         - dc.monto, 0)
              else round(pt.valor * v_fraccion
                         * case when v_venta.precio = 0 then 1
                                else pt.base_alcanzada / v_venta.precio end, 2)
            end) as total
    from partes pt
    left join de_la_condicional dc
      on pt.tipo = 'monto_fijo' and dc.impuesto_id = pt.id and dc.valor = pt.valor
  ),
  repartido as (
    select ct.*,
           (case when ct.base_alcanzada = 0 then (case when ct.orden = 1 then ct.total else 0 end)
                 else round(ct.total * ct.base / ct.base_alcanzada, 2) end) as parte
    from con_total ct
  ),
  final as (
    select r.id, r.nombre, r.tipo, r.valor, r.medio, r.base,
           (case when r.orden = 1
                 then r.total - (sum(r.parte) over (partition by r.id) - r.parte)
                 else r.parte end) as monto
    from repartido r
    where r.total > 0
  )
  select p_venta_id, f.id, f.nombre, f.tipo, f.valor, f.medio, f.base, f.monto
  from final f
  where f.monto > 0;
end;
$$;

revoke execute on function public._calcular_impuestos_venta(bigint) from public, anon, authenticated;

-- 2. Costo de certificados del resumen diario ------------------------------------------------------------
create or replace function public.resumen_diario(p_desde date default null, p_hasta date default null)
returns table (
  fecha               date,
  cantidad_ventas     bigint,
  total_ventas        numeric(14,2),
  total_efectivo      numeric(14,2),
  total_transferencia numeric(14,2),
  total_tarjeta       numeric(14,2),
  total_gastos        numeric(14,2),
  flujo_neto          numeric(14,2),
  costo_certificados  numeric(14,2),
  margen_bruto        numeric(14,2),
  ventas_sin_stock    bigint
)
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
           -- Cada venta redondeada a 2 decimales, como la registra el kardex.
           sum(round(v.costo_certificado, 2)) as costo,
           count(*) filter (where v.sin_stock) as sin_stock
    from public.ventas v
    where not v.anulada
    group by 1
  ),
  pd as (
    select public.fecha_local(v.creado_en) as dia,
           sum(p.monto) filter (where p.medio = 'efectivo') as efectivo,
           sum(p.monto) filter (where p.medio = 'transferencia') as transferencia,
           sum(p.monto) filter (where p.medio = 'tarjeta') as tarjeta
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
    coalesce(pd.transferencia, 0)::numeric(14,2),
    coalesce(pd.tarjeta, 0)::numeric(14,2),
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

-- ---------------------------------------------------------------------
-- 20261127000053_certificados_servicios_de_turno.sql
-- ---------------------------------------------------------------------
-- =====================================================================
-- Migración 53: certificados y servicios de un turno (decisión del negocio, 2026-11-27)
--
-- `certificados_servicios_de_turno(p_turno_id)`: lo que muestra la ventana "Certificados y servicios"
-- del turno, en la caja y en las ventas de cada turno del admin.
--   * agrupacion = 'certificado': una fila por certificado entregado en el turno. `cantidad` = hojas
--     entregadas en ventas sin anular; `anuladas` = hojas que se fueron en ventas anuladas (la hoja no
--     vuelve al stock al anular). Una venta sin stock no entregó hoja y no cuenta.
--   * agrupacion = 'servicio': los servicios activos (de categorías activas) y los que se vendieron en
--     el turno aunque hoy estén desactivados, con su `precio` actual del catálogo y cuántas ventas sin
--     anular se cobraron **solo en efectivo** y **solo por transferencia** (decisión: las de tarjeta y
--     las mixtas no se cuentan en esta ventana). `efectivo_total` / `transferencia_total` = lo cobrado
--     (precio de cada venta, con descuento): **solo el admin**; para el cajero vienen NULL (el cajero no
--     ve totales en $, decisión 2026-11-20).
-- Acceso: igual que `resumen_ventas_de_turno` (migración 50): el cajero, de un turno abierto (mismas
-- validaciones que vender); el admin, de cualquier turno. Sin costos.
-- =====================================================================

create function public.certificados_servicios_de_turno(p_turno_id bigint)
returns table (
  agrupacion             text,
  id                     bigint,
  nombre                 text,
  categoria_nombre       text,
  condicional            boolean,
  precio                 numeric(12,2),
  cantidad               integer,
  anuladas               integer,
  efectivo_cantidad      integer,
  transferencia_cantidad integer,
  efectivo_total         numeric(14,2),
  transferencia_total    numeric(14,2)
)
language plpgsql
stable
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
           0 as efectivo_cantidad, 0 as transferencia_cantidad,
           null::numeric(14,2) as efectivo_total, null::numeric(14,2) as transferencia_total,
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
           (count(d.id) filter (where not d.anulada and d.medio_pago = 'transferencia'))::integer,
           case when v_admin then coalesce(sum(d.precio) filter (
             where not d.anulada and d.medio_pago = 'efectivo'), 0) end::numeric(14,2),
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
         x.anuladas, x.efectivo_cantidad, x.transferencia_cantidad, x.efectivo_total,
         x.transferencia_total
  from (select * from certificados union all select * from servicios) x
  order by x.grupo, x.orden_categoria nulls first, x.nombre, x.id;
end;
$$;

revoke execute on function public.certificados_servicios_de_turno(bigint) from public, anon;
grant execute on function public.certificados_servicios_de_turno(bigint) to authenticated;

-- ---------------------------------------------------------------------
-- 20261127000054_quitar_tarjeta.sql
-- ---------------------------------------------------------------------
-- =====================================================================
-- Migración 54: se quita la tarjeta (crédito/débito) como medio de pago (decisión del negocio,
-- 2026-11-27). Solo se cobra en **efectivo** o por **transferencia**, o mixto (efectivo +
-- transferencia).
--
-- Datos existentes (decisiones 2026-11-27):
--   * Toda parte cobrada con tarjeta pasa a transferencia: una venta "tarjeta" queda "transferencia";
--     una mixta efectivo + tarjeta queda efectivo + transferencia (el efectivo no cambia: ya entró al
--     cajón y a la caja de cambio, ningún cierre ni saldo de efectivo cambia). Si una venta ya tenía
--     transferencia y tarjeta, las dos partes se suman; si así queda con un solo medio, deja de ser
--     mixta (`ventas.medio_pago` = ese medio).
--   * La foto de impuestos (`venta_impuestos`) se mueve igual (sin recalcular: los montos no cambian),
--     y los impuestos que alcanzaban a tarjeta pasan a alcanzar a transferencia.
--   * Los cierres de turno suman su `total_tarjeta` a `total_transferencia` y la columna se quita.
--   * Fondos: la cuenta Crédito/Débito se suma a Transferencia (sus movimientos manuales pasan a
--     transferencia; las ventas ya pasaron arriba). Queda el libro de dos cuentas: efectivo y
--     transferencia.
--
-- Esquema: Postgres no permite quitar un valor de un enum. Se crean `medio_pago` y `cuenta_fondos`
-- nuevos sin 'tarjeta' (los viejos se renombran y se borran). Las vistas y funciones que dependen de
-- esos tipos se borran y se vuelven a crear: las que tenían tarjeta, reescritas acá sin ella; las que
-- no (`registrar_venta`, `registrar_venta_pasada`, `v_movimientos_caja`) se recrean con su definición
-- actual leída de la base, idéntica salvo el tipo nuevo. Sin tarjeta salen de las firmas:
-- `v_turnos.total_tarjeta`/`ventas_tarjeta`, `v_ventas_mixtas.pago_tarjeta`,
-- `resumen_turnos.ventas_tarjeta`, `resumen_ventas_mixtas.total_tarjeta`,
-- `resumen_diario.total_tarjeta`, `resumen_impuestos.total_tarjeta` y la fila 'tarjeta' de
-- `resumen_fondos`.
-- =====================================================================

-- 1. Datos -----------------------------------------------------------------------------------------

-- Cobro: la tarjeta se suma a la transferencia de la misma venta, si tenía.
update public.venta_pagos t
set monto = t.monto + k.monto
from public.venta_pagos k
where k.venta_id = t.venta_id and k.medio = 'tarjeta' and t.medio = 'transferencia';

delete from public.venta_pagos k
where k.medio = 'tarjeta'
  and exists (select 1 from public.venta_pagos t where t.venta_id = k.venta_id and t.medio = 'transferencia');

update public.venta_pagos set medio = 'transferencia' where medio = 'tarjeta';

update public.ventas set medio_pago = 'transferencia' where medio_pago = 'tarjeta';

-- Mixtas transferencia + tarjeta: ahora tienen un solo medio.
update public.ventas v
set medio_pago = (select p.medio from public.venta_pagos p where p.venta_id = v.id)
where v.medio_pago is null
  and (select count(*) from public.venta_pagos p where p.venta_id = v.id) = 1;

-- Foto de impuestos: mismo movimiento, sumando base y monto.
update public.venta_impuestos t
set base = t.base + k.base, monto = t.monto + k.monto
from public.venta_impuestos k
where k.venta_id = t.venta_id and k.impuesto_id = t.impuesto_id
  and k.medio = 'tarjeta' and t.medio = 'transferencia';

delete from public.venta_impuestos k
where k.medio = 'tarjeta'
  and exists (select 1 from public.venta_impuestos t
              where t.venta_id = k.venta_id and t.impuesto_id = k.impuesto_id and t.medio = 'transferencia');

update public.venta_impuestos set medio = 'transferencia' where medio = 'tarjeta';

-- Catálogo de impuestos: tarjeta → transferencia, sin repetir.
update public.impuestos i
set medios = array(select distinct m
                   from unnest(array_replace(i.medios, 'tarjeta'::public.medio_pago,
                                             'transferencia'::public.medio_pago)) m
                   order by m)
where 'tarjeta' = any (i.medios);

-- Foto de los cierres.
update public.turnos
set total_transferencia = coalesce(total_transferencia, 0) + total_tarjeta
where total_tarjeta is not null and total_tarjeta <> 0;

-- Fondos: Crédito/Débito se suma a Transferencia.
update public.movimientos_fondos set cuenta = 'transferencia' where cuenta = 'tarjeta';
delete from public.cuentas_fondos where cuenta = 'tarjeta';

-- Revisa ya la coherencia ventas ↔ pagos (triggers diferidos): ALTER TABLE no corre con eventos
-- de trigger pendientes.
set constraints all immediate;

-- 2. Definiciones que se recrean tal cual -------------------------------------------------------------
create temp table _recrear (orden int, sentencia text);

insert into _recrear
select 1, pg_get_functiondef(
  'public.registrar_venta(bigint,bigint,public.medio_pago,text,jsonb,bigint,numeric,boolean,boolean,bigint)'::regprocedure)
union all
select 2, pg_get_functiondef(
  'public.registrar_venta_pasada(date,time without time zone,bigint,bigint,public.medio_pago,numeric,text)'::regprocedure)
union all
select 3, 'create view public.v_movimientos_caja with (security_invoker = true) as '
          || pg_get_viewdef('public.v_movimientos_caja'::regclass);

-- 3. Se borra lo que depende de los tipos viejos ----------------------------------------------------
drop function public.registrar_venta(bigint, bigint, public.medio_pago, text, jsonb, bigint, numeric,
                                     boolean, boolean, bigint);
drop function public.registrar_venta_pasada(date, time without time zone, bigint, bigint,
                                            public.medio_pago, numeric, text);
drop function public.movimiento_fondos(public.cuenta_fondos, public.tipo_mov_fondos, numeric, text);
drop function public.resumen_fondos(date, date);
drop function public.resumen_turnos(date, date);
drop function public.resumen_ventas_mixtas(date, date);
drop function public.resumen_diario(date, date);
drop function public.resumen_impuestos(date, date, bigint);
drop view public.v_movimientos_fondos;
drop view public.v_ventas_mixtas;
drop view public.v_turnos;
drop view public.v_movimientos_caja;

drop trigger ventas_pagos_coherentes on public.ventas;
alter table public.impuestos drop constraint impuestos_medios_validos;
alter table public.impuestos alter column medios drop default;
alter table public.movimientos_fondos drop constraint movimientos_fondos_cuenta_no_efectivo;

alter table public.turnos drop column total_tarjeta;

-- 4. Tipos nuevos ---------------------------------------------------------------------------------
alter type public.medio_pago rename to medio_pago_con_tarjeta;
create type public.medio_pago as enum ('efectivo', 'transferencia');

alter table public.ventas
  alter column medio_pago type public.medio_pago using medio_pago::text::public.medio_pago;
alter table public.venta_pagos
  alter column medio type public.medio_pago using medio::text::public.medio_pago;
alter table public.venta_impuestos
  alter column medio type public.medio_pago using medio::text::public.medio_pago;
alter table public.impuestos
  alter column medios type public.medio_pago[] using medios::text[]::public.medio_pago[];

drop type public.medio_pago_con_tarjeta;

alter type public.cuenta_fondos rename to cuenta_fondos_con_tarjeta;
create type public.cuenta_fondos as enum ('efectivo', 'transferencia');

alter table public.cuentas_fondos
  alter column cuenta type public.cuenta_fondos using cuenta::text::public.cuenta_fondos;
alter table public.movimientos_fondos
  alter column cuenta type public.cuenta_fondos using cuenta::text::public.cuenta_fondos;

drop type public.cuenta_fondos_con_tarjeta;

-- 5. Restricciones y trigger ------------------------------------------------------------------------
alter table public.impuestos
  alter column medios set default array['efectivo', 'transferencia']::public.medio_pago[],
  add constraint impuestos_medios_validos check (
    cardinality(medios) >= 1
    and array_position(medios, null) is null
    and cardinality(array_positions(medios, 'efectivo'::public.medio_pago)) <= 1
    and cardinality(array_positions(medios, 'transferencia'::public.medio_pago)) <= 1
  );

alter table public.movimientos_fondos
  add constraint movimientos_fondos_cuenta_no_efectivo check (cuenta <> 'efectivo');

create constraint trigger ventas_pagos_coherentes
  after insert or update of precio, medio_pago on public.ventas
  deferrable initially deferred
  for each row execute function public.tg_verificar_pagos_venta();

-- 6. Lo recreado tal cual -----------------------------------------------------------------------------
do $$
declare
  r record;
begin
  for r in select sentencia from _recrear order by orden loop
    execute r.sentencia;
  end loop;
end;
$$;

drop table _recrear;

revoke execute on function public.registrar_venta(bigint, bigint, public.medio_pago, text, jsonb, bigint,
  numeric, boolean, boolean, bigint) from public, anon;
grant execute on function public.registrar_venta(bigint, bigint, public.medio_pago, text, jsonb, bigint,
  numeric, boolean, boolean, bigint) to authenticated;
revoke execute on function public.registrar_venta_pasada(date, time without time zone, bigint, bigint,
  public.medio_pago, numeric, text) from public, anon;
grant execute on function public.registrar_venta_pasada(date, time without time zone, bigint, bigint,
  public.medio_pago, numeric, text) to authenticated;
grant select on public.v_movimientos_caja to authenticated;

-- 7. Vistas sin tarjeta ---------------------------------------------------------------------------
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
  t.total_transferencia,
  t.total_gastos,
  c.nombre                                                   as caja_nombre,
  (t.cerrado_en is null)                                     as abierto,
  coalesce(v.cantidad, 0)                                    as ventas_cantidad,
  coalesce(vp.efectivo, 0)::numeric(14,2)                    as ventas_efectivo,
  coalesce(vp.transferencia, 0)::numeric(14,2)               as ventas_transferencia,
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
  public.fecha_local(t.abierto_en)                           as fecha_apertura
from public.turnos t
join public.cajas c on c.id = t.caja_id
left join public.perfiles ap on ap.id = t.abierto_por
left join lateral (
  select count(*) as cantidad, sum(ventas.precio) as total
  from public.ventas
  where ventas.turno_id = t.id and not ventas.anulada
) v on true
left join lateral (
  select sum(pg.monto) filter (where pg.medio = 'efectivo') as efectivo,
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
  coalesce(pg.transferencia, 0)::numeric(12,2)       as pago_transferencia,
  pg.pagos,
  v.anulada,
  v.anulada_en,
  v.anulada_motivo
from public.ventas v
left join public.cajas cj on cj.id = v.caja_id
left join public.perfiles u on u.id = v.usuario_id
left join lateral (
  select sum(p.monto) filter (where p.medio = 'efectivo') as efectivo,
         sum(p.monto) filter (where p.medio = 'transferencia') as transferencia,
         jsonb_agg(jsonb_build_object('medio', p.medio, 'monto', p.monto) order by p.medio) as pagos
  from public.venta_pagos p
  where p.venta_id = v.id
) pg on true
where v.medio_pago is null and v.turno_id is not null and (select public.es_admin());

grant select on public.v_ventas_mixtas to authenticated;

create view public.v_movimientos_fondos
with (security_invoker = true) as
with libro as (
  -- Ventas por transferencia (también la parte de un pago mixto y las ventas pasadas).
  select
    'transferencia'::public.cuenta_fondos              as cuenta,
    format('venta:%s:%s', lpad(v.id::text, 19, '0'), p.medio) as clave,
    v.creado_en                                        as fecha,
    'venta'::text                                      as origen,
    'venta'::text                                      as tipo,
    'ingreso'::text                                    as sentido,
    v.servicio_nombre || coalesce(' — ' || v.patente, '') as descripcion,
    null::text                                         as nota,
    p.monto                                            as monto,
    v.usuario_id                                       as usuario_id,
    v.id                                               as venta_id,
    null::bigint                                       as gasto_id,
    null::bigint                                       as compra_id,
    null::bigint                                       as movimiento_id,
    v.turno_id                                         as turno_id,
    v.caja_id                                          as caja_id,
    (v.medio_pago is null)                             as pago_mixto,
    (v.turno_id is null)                               as venta_pasada
  from public.venta_pagos p
  join public.ventas v on v.id = p.venta_id
  where p.medio = 'transferencia' and p.monto > 0

  union all
  -- Reverso de una venta anulada, en la fecha de la anulación.
  select
    'transferencia'::public.cuenta_fondos,
    format('venta_anulada:%s:%s', lpad(v.id::text, 19, '0'), p.medio),
    v.anulada_en,
    'venta_anulada', 'venta_anulada', 'ingreso',
    'Anulación de venta #' || v.id || ': ' || v.servicio_nombre || coalesce(' — ' || v.patente, ''),
    v.anulada_motivo,
    -p.monto,
    v.anulada_por,
    v.id, null, null, null,
    v.turno_id, v.caja_id,
    (v.medio_pago is null), (v.turno_id is null)
  from public.venta_pagos p
  join public.ventas v on v.id = p.venta_id
  where p.medio = 'transferencia' and p.monto > 0 and v.anulada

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
    false, false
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
    false, false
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
    false, false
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
    case when e.tipo in ('fondo_inicial', 'ingreso', 'venta', 'anulacion_venta', 'cierre_turno')
         then 'ingreso' else 'egreso' end,
    case
      when e.tipo = 'fondo_inicial' then 'Fondo inicial'
      when e.tipo = 'ingreso' then 'Ingreso'
      when e.tipo = 'retiro' then 'Retiro'
      when e.tipo = 'venta' then v.servicio_nombre || coalesce(' — ' || v.patente, '')
      when e.tipo = 'anulacion_venta' then
        'Anulación de venta #' || v.id || ': ' || v.servicio_nombre || coalesce(' — ' || v.patente, '')
      when e.tipo = 'gasto' then
        case when c.id is null then coalesce(rubro.nombre || ' › ', '') || sub.nombre
             else 'Compra de certificados: ' || cert.nombre end
      when e.tipo = 'anulacion_gasto' then
        case when c.id is null then 'Anulación de gasto: ' || coalesce(rubro.nombre || ' › ', '') || sub.nombre
             else 'Corrección de compra de certificados: ' || cert.nombre end
      when e.tipo = 'apertura_turno' then 'Apertura de turno'
      when e.tipo = 'cierre_turno' then 'Cierre de turno'
      else e.tipo::text
    end,
    e.nota,
    e.monto,
    e.usuario_id,
    e.venta_id, e.gasto_id, c.id, e.id,
    coalesce(e.turno_id, v.turno_id, g.turno_id),
    coalesce(t.caja_id, v.caja_id, g.caja_id),
    coalesce(v.id is not null and v.medio_pago is null, false), coalesce(v.id is not null and v.turno_id is null, false)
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
  public.fecha_local(l.fecha) as fecha_local,
  l.origen,
  l.tipo,
  l.sentido,
  l.descripcion,
  l.nota,
  l.monto::numeric(12,2)     as monto,
  l.usuario_id,
  u.nombre_completo           as usuario_nombre,
  l.venta_id,
  l.gasto_id,
  l.compra_id,
  l.movimiento_id,
  l.turno_id,
  l.caja_id,
  cj.nombre                   as caja_nombre,
  l.pago_mixto,
  l.venta_pasada
from libro l
left join public.perfiles u on u.id = l.usuario_id
left join public.cajas cj on cj.id = l.caja_id
where (select public.es_admin());

grant select on public.v_movimientos_fondos to authenticated;

-- 8. Funciones sin tarjeta --------------------------------------------------------------------------
create or replace function public.cerrar_turno(p_turno_id bigint, p_observaciones text default null)
returns public.turnos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno    public.turnos;
  v_efectivo numeric(12,2);
begin
  perform public._exigir_admin();

  if p_turno_id is null then
    raise exception 'Elegí el turno que vas a cerrar' using errcode = '22023';
  end if;
  -- for update: espera a las ventas y gastos en curso (toman el turno con for share / for update).
  select * into v_turno from public.turnos where id = p_turno_id for update;
  if v_turno.id is null then
    raise exception 'El turno no existe' using errcode = '22023';
  end if;
  if v_turno.cerrado_en is not null then
    raise exception 'El turno ya estaba cerrado' using errcode = 'P0001';
  end if;

  v_efectivo := public._efectivo_en_caja(v_turno.id);

  update public.turnos t
  -- clock_timestamp(): la hora real del cierre, posterior a toda venta o gasto que se esperó con el
  -- for update (now() es el inicio de la transacción y podría quedar antes de la última venta).
  set cerrado_en          = clock_timestamp(),
      observaciones       = nullif(btrim(p_observaciones), ''),
      cantidad_ventas     = r.cantidad,
      total_efectivo      = r.efectivo,
      total_transferencia = r.transferencia,
      total_gastos        = r.gastos,
      efectivo_cierre     = v_efectivo
  from (
    select
      (select count(*) from public.ventas v
        where v.turno_id = v_turno.id and not v.anulada)                         as cantidad,
      coalesce(sum(p.monto) filter (where p.medio = 'efectivo'), 0)               as efectivo,
      coalesce(sum(p.monto) filter (where p.medio = 'transferencia'), 0)          as transferencia,
      (select coalesce(sum(g.monto), 0) from public.gastos g
        where g.turno_id = v_turno.id and not g.anulado)                         as gastos
    from public.ventas v
    join public.venta_pagos p on p.venta_id = v.id
    where v.turno_id = v_turno.id and not v.anulada
  ) r
  where t.id = v_turno.id
  returning t.* into v_turno;

  if v_efectivo > 0 then
    perform public._mover_efectivo('cierre_turno', v_efectivo,
      format('Cierre del turno #%s', v_turno.id), v_turno.id);
  end if;

  return v_turno;
end;
$$;

create function public.resumen_turnos(p_desde date default null, p_hasta date default null)
returns table (
  cantidad_turnos      bigint,
  turnos_abiertos      bigint,
  ventas_cantidad      bigint,
  ventas_efectivo      numeric(14,2),
  ventas_transferencia numeric(14,2),
  ventas_total         numeric(14,2),
  gastos_total         numeric(14,2),
  neto                 numeric(14,2)
)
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
    coalesce(sum(t.ventas_transferencia), 0)::numeric(14,2),
    coalesce(sum(t.ventas_total), 0)::numeric(14,2),
    coalesce(sum(t.gastos_total), 0)::numeric(14,2),
    coalesce(sum(t.neto), 0)::numeric(14,2)
  from public.v_turnos t
  where (p_desde is null or t.fecha_apertura >= p_desde)
    and (p_hasta is null or t.fecha_apertura <= p_hasta);
end;
$$;

create function public.resumen_ventas_mixtas(p_desde date default null, p_hasta date default null)
returns table (
  cantidad_ventas     bigint,
  total               numeric(14,2),
  total_efectivo      numeric(14,2),
  total_transferencia numeric(14,2),
  incluido_en_cuentas boolean
)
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
    coalesce(sum(p.monto) filter (where p.medio = 'transferencia'), 0)::numeric(14,2),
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

create function public.resumen_diario(p_desde date default null, p_hasta date default null)
returns table (
  fecha               date,
  cantidad_ventas     bigint,
  total_ventas        numeric(14,2),
  total_efectivo      numeric(14,2),
  total_transferencia numeric(14,2),
  total_gastos        numeric(14,2),
  flujo_neto          numeric(14,2),
  costo_certificados  numeric(14,2),
  margen_bruto        numeric(14,2),
  ventas_sin_stock    bigint
)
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
           count(*) filter (where v.sin_stock) as sin_stock
    from public.ventas v
    where not v.anulada
    group by 1
  ),
  pd as (
    select public.fecha_local(v.creado_en) as dia,
           sum(p.monto) filter (where p.medio = 'efectivo') as efectivo,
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
    coalesce(pd.transferencia, 0)::numeric(14,2),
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

create function public.resumen_impuestos(p_desde date default null, p_hasta date default null,
                                         p_turno_id bigint default null)
returns table (
  agrupacion          text,
  id                  bigint,
  nombre              text,
  cantidad_ventas     bigint,
  total               numeric(14,2),
  total_efectivo      numeric(14,2),
  total_transferencia numeric(14,2)
)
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
           coalesce(sum(f.monto) filter (where f.medio = 'transferencia'), 0) as t_tr
    from filas f
    union all
    select 'impuesto', 1, i.id, i.nombre,
           count(distinct f.venta_id),
           sum(f.monto),
           coalesce(sum(f.monto) filter (where f.medio = 'efectivo'), 0),
           coalesce(sum(f.monto) filter (where f.medio = 'transferencia'), 0)
    from filas f
    join public.impuestos i on i.id = f.impuesto_id
    group by i.id, i.nombre
  )
  select a.grupo, a.clave, a.etiqueta, a.cantidad,
         a.t::numeric(14,2), a.t_ef::numeric(14,2), a.t_tr::numeric(14,2)
  from agrupado a
  order by a.orden, a.t desc, a.etiqueta;
end;
$$;

create function public.resumen_fondos(p_desde date default null, p_hasta date default null)
returns table (
  cuenta               public.cuenta_fondos,
  saldo                numeric(14,2),
  ingresos             numeric(14,2),
  egresos              numeric(14,2),
  neto                 numeric(14,2),
  cantidad_movimientos bigint
)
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
  with en_rango as (
    select f.cuenta, f.sentido, f.monto
    from public.v_movimientos_fondos f
    where (p_desde is null or f.fecha_local >= p_desde)
      and (p_hasta is null or f.fecha_local <= p_hasta)
  )
  select
    c.c,
    coalesce((select sum(f.monto) from public.v_movimientos_fondos f where f.cuenta = c.c), 0)::numeric(14,2),
    coalesce((select sum(r.monto) from en_rango r where r.cuenta = c.c and r.sentido = 'ingreso'), 0)::numeric(14,2),
    coalesce((select -sum(r.monto) from en_rango r where r.cuenta = c.c and r.sentido = 'egreso'), 0)::numeric(14,2),
    coalesce((select sum(r.monto) from en_rango r where r.cuenta = c.c), 0)::numeric(14,2),
    (select count(*) from en_rango r where r.cuenta = c.c)
  from unnest(enum_range(null::public.cuenta_fondos)) as c(c)
  order by c.c;
end;
$$;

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

revoke execute on function public.resumen_turnos(date, date) from public, anon;
grant execute on function public.resumen_turnos(date, date) to authenticated;
revoke execute on function public.resumen_ventas_mixtas(date, date) from public, anon;
grant execute on function public.resumen_ventas_mixtas(date, date) to authenticated;
revoke execute on function public.resumen_diario(date, date) from public, anon;
grant execute on function public.resumen_diario(date, date) to authenticated;
revoke execute on function public.resumen_impuestos(date, date, bigint) from public, anon;
grant execute on function public.resumen_impuestos(date, date, bigint) to authenticated;
revoke execute on function public.resumen_fondos(date, date) from public, anon;
grant execute on function public.resumen_fondos(date, date) to authenticated;
revoke execute on function public.movimiento_fondos(public.cuenta_fondos, public.tipo_mov_fondos, numeric, text)
  from public, anon;
grant execute on function public.movimiento_fondos(public.cuenta_fondos, public.tipo_mov_fondos, numeric, text)
  to authenticated;

-- ---------------------------------------------------------------------
-- 20261127000055_certificados_servicios_volatile.sql
-- ---------------------------------------------------------------------
-- =====================================================================
-- Migración 55: `certificados_servicios_de_turno` deja de ser `stable` (arreglo de la 53, 2026-11-27)
--
-- PostgREST ejecuta las funciones `stable` en una transacción de solo lectura. Para el cajero, la
-- función valida el turno con `_turno_para_trabajar`, que lo bloquea con `for share`, y en solo
-- lectura eso falla (25006 "cannot execute SELECT FOR SHARE in a read-only transaction"): la ventana
-- "Certificados y servicios" de la caja mostraba un error. Como `resumen_ventas_de_turno` (50) y
-- `efectivo_en_caja_de_turno` (47), queda `volatile`. No cambia lo que devuelve.
-- =====================================================================

alter function public.certificados_servicios_de_turno(bigint) volatile;

-- ---------------------------------------------------------------------
-- 20261130000056_efectivo_inicial_de_turno.sql
-- ---------------------------------------------------------------------
-- Efectivo con el que se inició la caja (decisión del negocio, 2026-11-30).
--
-- * `efectivo_inicial_de_turno(p_turno_id)`: cualquier usuario activo, de un turno **abierto**, ve el
--   efectivo inicial de la caja donde trabaja (se muestra en el historial, al lado del efectivo en
--   caja). Devuelve solo ese monto: `turnos` y `v_turnos` siguen siendo solo del admin. Un turno cerrado
--   o inexistente se rechaza (como `registrar_venta`).
-- * `volatile` (por defecto): `_turno_para_trabajar` bloquea el turno y PostgREST corre las `stable` en
--   solo lectura (migración 55).

create function public.efectivo_inicial_de_turno(p_turno_id bigint)
returns numeric
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno public.turnos;
begin
  perform public._exigir_usuario();
  v_turno := public._turno_para_trabajar(p_turno_id, false);
  return v_turno.efectivo_inicial;
end;
$$;

revoke execute on function public.efectivo_inicial_de_turno(bigint) from public, anon;
grant execute on function public.efectivo_inicial_de_turno(bigint) to authenticated;

-- ---------------------------------------------------------------------
-- 20261202000057_conteo_cierre_turno.sql
-- ---------------------------------------------------------------------
-- Conteo del efectivo al cerrar un turno (decisión del negocio, 2026-12-02).
--
-- Hasta acá `cerrar_turno` devolvía a la caja de cambio exactamente el efectivo que el sistema esperaba
-- en el cajón (`_efectivo_en_caja`): nadie cargaba cuánta plata había de verdad, así que nunca se veía
-- un faltante ni un sobrante. Ahora el conteo es **obligatorio**:
--
-- * `cerrar_turno(p_turno_id, p_efectivo_contado, p_observaciones)`: el admin carga el efectivo que
--   contó en el cajón (>= 0, dos decimales, sin NaN; NULL → 22023 "Contá el efectivo de la caja…").
--   La firma vieja se borra: un cierre sin conteo ya no es posible.
-- * A la caja de cambio vuelve **lo contado** (es la plata que existe); si es 0 no se mueve nada.
-- * Foto del cierre en `turnos`: `efectivo_esperado` (lo que calculaba el sistema), `efectivo_contado`
--   y `diferencia_cierre` = contado − esperado (generada: negativa = faltante, positiva = sobrante).
--   `efectivo_cierre` sigue siendo lo que volvió a la caja de cambio (= contado en los cierres nuevos).
-- * Los turnos cerrados antes de esta migración quedan con `efectivo_esperado` = lo devuelto y
--   `efectivo_contado` NULL: no se contaron, así que no tienen diferencia (no se inventa que cuadraron).
-- * `v_turnos` suma al final `efectivo_esperado`, `efectivo_contado`, `diferencia_cierre`.
-- * El movimiento `cierre_turno` de la caja de cambio anota el faltante o sobrante en la nota.

alter table public.turnos
  add column efectivo_esperado numeric(12,2),
  add column efectivo_contado  numeric(12,2),
  add column diferencia_cierre numeric(12,2)
    generated always as (efectivo_contado - efectivo_esperado) stored;

alter table public.turnos
  add constraint turnos_efectivo_esperado_no_nan check (efectivo_esperado <> 'NaN'::numeric),
  add constraint turnos_efectivo_contado_valido
    check (efectivo_contado <> 'NaN'::numeric and efectivo_contado >= 0),
  -- Un conteo solo existe en un turno cerrado, con lo esperado al lado y devolviendo lo contado.
  add constraint turnos_conteo_coherente
    check (efectivo_contado is null
           or (cerrado_en is not null
               and efectivo_esperado is not null
               and efectivo_cierre = efectivo_contado));

-- Cierres anteriores: lo esperado es lo que se devolvió (no hubo conteo).
update public.turnos
set efectivo_esperado = efectivo_cierre
where cerrado_en is not null and efectivo_cierre is not null;

drop function public.cerrar_turno(bigint, text);

create function public.cerrar_turno(
  p_turno_id         bigint,
  p_efectivo_contado numeric,
  p_observaciones    text default null
)
returns public.turnos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_turno      public.turnos;
  v_esperado   numeric(12,2);
  v_diferencia numeric(12,2);
  v_nota       text;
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
      observaciones       = nullif(btrim(p_observaciones), ''),
      cantidad_ventas     = r.cantidad,
      total_efectivo      = r.efectivo,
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
      coalesce(sum(p.monto) filter (where p.medio = 'transferencia'), 0)          as transferencia,
      (select coalesce(sum(g.monto), 0) from public.gastos g
        where g.turno_id = v_turno.id and not g.anulado)                         as gastos
    from public.ventas v
    join public.venta_pagos p on p.venta_id = v.id
    where v.turno_id = v_turno.id and not v.anulada
  ) r
  where t.id = v_turno.id
  returning t.* into v_turno;

  if p_efectivo_contado > 0 then
    v_diferencia := v_turno.diferencia_cierre;
    v_nota := format('Cierre del turno #%s', v_turno.id)
      || case
           when v_diferencia < 0 then format(' (faltante de $ %s)', public._pesos(-v_diferencia))
           when v_diferencia > 0 then format(' (sobrante de $ %s)', public._pesos(v_diferencia))
           else ''
         end;
    perform public._mover_efectivo('cierre_turno', p_efectivo_contado, v_nota, v_turno.id);
  end if;

  return v_turno;
end;
$$;

revoke execute on function public.cerrar_turno(bigint, numeric, text) from public, anon;
grant execute on function public.cerrar_turno(bigint, numeric, text) to authenticated;

create or replace view public.v_turnos
with (security_invoker = true) as
select
  t.id,
  t.caja_id,
  t.abierto_en,
  t.cerrado_en,
  t.observaciones,
  t.cantidad_ventas,
  t.total_efectivo,
  t.total_transferencia,
  t.total_gastos,
  c.nombre                                                   as caja_nombre,
  (t.cerrado_en is null)                                     as abierto,
  coalesce(v.cantidad, 0)                                    as ventas_cantidad,
  coalesce(vp.efectivo, 0)::numeric(14,2)                    as ventas_efectivo,
  coalesce(vp.transferencia, 0)::numeric(14,2)               as ventas_transferencia,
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
  t.diferencia_cierre
from public.turnos t
join public.cajas c on c.id = t.caja_id
left join public.perfiles ap on ap.id = t.abierto_por
left join lateral (
  select count(*) as cantidad, sum(ventas.precio) as total
  from public.ventas
  where ventas.turno_id = t.id and not ventas.anulada
) v on true
left join lateral (
  select sum(pg.monto) filter (where pg.medio = 'efectivo') as efectivo,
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

-- ---------------------------------------------------------------------
-- 20261203000058_faltante_sobrante_caja.sql
-- ---------------------------------------------------------------------
-- Faltante y sobrante de caja como movimientos propios en Fondos (decisión del negocio, 2026-12-03).
--
-- Con la 57, al cerrar un turno entraba a la caja de cambio un solo movimiento `cierre_turno` por lo
-- contado: el faltante o sobrante quedaba solo en el turno y en la nota. Ahora el libro lo muestra
-- separado:
--
-- * `cierre_turno` = lo que **esperaba** el sistema (como antes de la 57).
-- * `faltante_cierre` (egreso, monto negativo) o `sobrante_cierre` (ingreso) = contado − esperado.
--   La nota dice cuánto se esperaba y cuánto se contó.
-- * Entre los dos suman lo contado: el saldo de la caja de cambio queda igual que con la 57 y
--   `turnos.efectivo_cierre` sigue siendo lo contado (lo que quedó de verdad en la caja de cambio).
-- * El faltante se registra después del cierre, así la caja de cambio nunca pasa por un saldo
--   negativo (lo contado es >= 0).
-- * `v_movimientos_fondos`: origen `faltante_cierre` / `sobrante_cierre`, descripción "Faltante de
--   caja" / "Sobrante de caja", sentido egreso / ingreso. `resumen_fondos` los suma solo (lee la vista).
-- * Los cierres hechos con la 57 (un solo movimiento por lo contado) no se reescriben: el libro de la
--   caja de cambio encadena saldos y no se toca su historia.

alter type public.tipo_mov_efectivo add value if not exists 'faltante_cierre';
alter type public.tipo_mov_efectivo add value if not exists 'sobrante_cierre';

create or replace function public.cerrar_turno(
  p_turno_id         bigint,
  p_efectivo_contado numeric,
  p_observaciones    text default null
)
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
      observaciones       = nullif(btrim(p_observaciones), ''),
      cantidad_ventas     = r.cantidad,
      total_efectivo      = r.efectivo,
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

  return v_turno;
end;
$$;

create or replace view public.v_movimientos_fondos
with (security_invoker = true) as
with libro as (
  -- Ventas por transferencia (también la parte de un pago mixto y las ventas pasadas).
  select
    'transferencia'::public.cuenta_fondos              as cuenta,
    format('venta:%s:%s', lpad(v.id::text, 19, '0'), p.medio) as clave,
    v.creado_en                                        as fecha,
    'venta'::text                                      as origen,
    'venta'::text                                      as tipo,
    'ingreso'::text                                    as sentido,
    v.servicio_nombre || coalesce(' — ' || v.patente, '') as descripcion,
    null::text                                         as nota,
    p.monto                                            as monto,
    v.usuario_id                                       as usuario_id,
    v.id                                               as venta_id,
    null::bigint                                       as gasto_id,
    null::bigint                                       as compra_id,
    null::bigint                                       as movimiento_id,
    v.turno_id                                         as turno_id,
    v.caja_id                                          as caja_id,
    (v.medio_pago is null)                             as pago_mixto,
    (v.turno_id is null)                               as venta_pasada
  from public.venta_pagos p
  join public.ventas v on v.id = p.venta_id
  where p.medio = 'transferencia' and p.monto > 0

  union all
  -- Reverso de una venta anulada, en la fecha de la anulación.
  select
    'transferencia'::public.cuenta_fondos,
    format('venta_anulada:%s:%s', lpad(v.id::text, 19, '0'), p.medio),
    v.anulada_en,
    'venta_anulada', 'venta_anulada', 'ingreso',
    'Anulación de venta #' || v.id || ': ' || v.servicio_nombre || coalesce(' — ' || v.patente, ''),
    v.anulada_motivo,
    -p.monto,
    v.anulada_por,
    v.id, null, null, null,
    v.turno_id, v.caja_id,
    (v.medio_pago is null), (v.turno_id is null)
  from public.venta_pagos p
  join public.ventas v on v.id = p.venta_id
  where p.medio = 'transferencia' and p.monto > 0 and v.anulada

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
    false, false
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
    false, false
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
    false, false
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
    -- Los tipos nuevos se comparan como texto: un valor de enum agregado en esta misma transacción
    -- (sql:produccion corre todo junto) no se puede usar como constante.
    case when e.tipo::text in ('fondo_inicial', 'ingreso', 'venta', 'anulacion_venta', 'cierre_turno',
                               'sobrante_cierre')
         then 'ingreso' else 'egreso' end,
    case
      when e.tipo = 'fondo_inicial' then 'Fondo inicial'
      when e.tipo = 'ingreso' then 'Ingreso'
      when e.tipo = 'retiro' then 'Retiro'
      when e.tipo = 'venta' then v.servicio_nombre || coalesce(' — ' || v.patente, '')
      when e.tipo = 'anulacion_venta' then
        'Anulación de venta #' || v.id || ': ' || v.servicio_nombre || coalesce(' — ' || v.patente, '')
      when e.tipo = 'gasto' then
        case when c.id is null then coalesce(rubro.nombre || ' › ', '') || sub.nombre
             else 'Compra de certificados: ' || cert.nombre end
      when e.tipo = 'anulacion_gasto' then
        case when c.id is null then 'Anulación de gasto: ' || coalesce(rubro.nombre || ' › ', '') || sub.nombre
             else 'Corrección de compra de certificados: ' || cert.nombre end
      when e.tipo = 'apertura_turno' then 'Apertura de turno'
      when e.tipo = 'cierre_turno' then 'Cierre de turno'
      when e.tipo::text = 'faltante_cierre' then 'Faltante de caja'
      when e.tipo::text = 'sobrante_cierre' then 'Sobrante de caja'
      else e.tipo::text
    end,
    e.nota,
    e.monto,
    e.usuario_id,
    e.venta_id, e.gasto_id, c.id, e.id,
    coalesce(e.turno_id, v.turno_id, g.turno_id),
    coalesce(t.caja_id, v.caja_id, g.caja_id),
    coalesce(v.id is not null and v.medio_pago is null, false), coalesce(v.id is not null and v.turno_id is null, false)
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
  public.fecha_local(l.fecha) as fecha_local,
  l.origen,
  l.tipo,
  l.sentido,
  l.descripcion,
  l.nota,
  l.monto::numeric(12,2)     as monto,
  l.usuario_id,
  u.nombre_completo           as usuario_nombre,
  l.venta_id,
  l.gasto_id,
  l.compra_id,
  l.movimiento_id,
  l.turno_id,
  l.caja_id,
  cj.nombre                   as caja_nombre,
  l.pago_mixto,
  l.venta_pasada
from libro l
left join public.perfiles u on u.id = l.usuario_id
left join public.cajas cj on cj.id = l.caja_id
where (select public.es_admin());

grant select on public.v_movimientos_fondos to authenticated;

-- ---------------------------------------------------------------------
-- 20261209000059_quitar_arca_antigua.sql
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- 20261209000060_facturacion_ventas.sql
-- ---------------------------------------------------------------------
-- Facturación electrónica nueva (decisión del negocio, 2026-12-09; Facturacion/PROMPT.md §1 y §2).
--
-- La factura vive en la propia venta (columnas `factura_*` y `nc_*`, como pide Facturacion/factura.md)
-- y la emite la app `Facturacion/` (Node + @arcasdk/core) con la service_role. La service_role no tiene
-- DML ni SELECT de tablas (migración 28): lee y escribe SOLO con las RPC internas `_facturacion_*` de
-- esta migración (security definer, EXECUTE solo para service_role; nunca authenticated ni anon).
-- La app principal solo LEE las columnas nuevas de `ventas` (grant select por columna) para mostrar
-- "Factura B 00003-00000012" o "NC pendiente" (= anulada + factura_cae + sin nc_cae).
--
-- Tablas nuevas (RLS habilitada, sin grants a authenticated/anon): `facturacion_configuracion` (fila
-- única), `facturacion_clientes`, `facturacion_emisiones` (cada factura/NC y su log),
-- `facturacion_tutorial` (progreso del asistente por usuario). Sin enums: los valores van con CHECK
-- (sql:produccion corre todo en una transacción y un enum nuevo no se usa en la misma).
--
-- =====================================================================================================
-- CONTRATO DE LAS RPC (para la app Node). Todas: `supabase.rpc(nombre, {parámetros})` con service_role.
-- OJO: `_facturacion_clientes`, `_facturacion_emisiones`, `_facturacion_tutorial` y
-- `_facturacion_configuracion` son también los nombres de los tipos array de las tablas. Con UN solo
-- argumento literal sin tipo, `select _facturacion_clientes('x')` en SQL es un cast a ese array, no la
-- RPC: llamar siempre con argumentos con nombre (`p_buscar => 'x'`, como hace supabase.rpc) o tipados.
-- Errores: `raise exception` con mensaje en español listo para mostrar; SQLSTATE 42501 (permiso),
-- 22023 (dato inválido), P0001 (regla). Fechas `date` = 'AAAA-MM-DD'; día de negocio = hora AR.
-- "EmisionJSON" = el jsonb que devuelve `_facturacion_emision` (ver más abajo).
--
-- Usuario y configuración
--   _facturacion_usuario(p_usuario_id uuid)
--       → setof (id uuid, email text, nombre_completo text, rol rol_usuario, activo boolean) — 1 fila.
--       42501 "Tu usuario no existe o está desactivado…" si no existe o está desactivado.
--       Todas las RPC que reciben p_usuario_id la llaman primero.
--   _facturacion_config() → jsonb
--       {cuit, razon_social, domicilio, iibb, inicio_actividades, condicion_iva, punto_venta, ambiente
--        ('homologacion'|'produccion'), papel_mm (58|80), logo (data URL o null), impresora_modo
--        ('navegador'|'agente'), agente_url, impresora_nombre, tope_identificacion, actualizado_en,
--        actualizado_por, actualizado_por_nombre, completa boolean, faltan text[] (nombres legibles)}
--   _facturacion_guardar_config(p_datos jsonb, p_usuario_id uuid) → jsonb (igual que _facturacion_config)
--       Actualiza SOLO las claves presentes en p_datos (las de arriba salvo ambiente/actualizado_*;
--       una clave con null o "" borra el dato opcional). `ambiente` → 22023 (se cambia aparte).
--       No cambia CUIT ni punto de venta con emisiones en curso (P0001).
--   _facturacion_cambiar_ambiente(p_ambiente text, p_confirmacion text, p_usuario_id uuid) → jsonb (config)
--       A 'produccion' exige p_confirmacion = 'Las facturas tendrán validez fiscal' (P0001 si no) y la
--       configuración completa. Nunca con emisiones en curso (enviando / a_confirmar) (P0001).
--       Al cambiar: cancela las emisiones 'preparada'. Al pasar a producción, además, las ventas
--       facturadas en homologación (CAE sin validez fiscal) vuelven a quedar sin facturar (se borran sus
--       columnas factura_*/nc_*; las emisiones quedan en el historial).
--
-- Ventas
--   _facturacion_vendedores() → setof (id uuid, nombre text): usuarios con ventas facturables o facturadas.
--   _facturacion_ventas(p_estado text, p_desde date = null, p_hasta date = null, p_vendedor uuid = null,
--                       p_cursor bigint = null, p_limite integer = 50)
--       → setof (id, creado_en, fecha, usuario_id, vendedor, caja_id, caja_nombre, servicio_nombre,
--                patente, medio ('efectivo'|'transferencia'|'mixto'), precio, anulada, anulada_en,
--                anulada_motivo, factura_tipo, factura_clase, factura_pto_vta, factura_numero,
--                factura_numero_texto ('00003-00000012'), factura_cae, factura_cae_vto, factura_fecha,
--                factura_cliente_id, factura_neto, factura_iva, facturado_at, factura_emision_id, nc_tipo,
--                nc_pto_vta, nc_numero, nc_numero_texto, nc_cae, nc_cae_vto, nc_fecha, nc_neto, nc_iva,
--                nc_at, nc_emision_id, emision_en_curso_id, emision_en_curso_estado)
--       p_estado: 'sin_facturar' (sin CAE, sin anular, con turno, precio > 0) | 'facturadas' (con CAE)
--       | 'nc_pendiente' (anulada + CAE + sin NC). Orden id desc; página siguiente: p_cursor = último id.
--       p_limite 1–500. emision_en_curso_*: emisión 'enviando'/'a_confirmar' que ya la incluye.
--   _facturacion_total_seleccion(p_venta_ids bigint[])
--       → setof (cantidad integer, total numeric, neto numeric, iva numeric, no_facturables bigint[]) — 1
--       fila. Suma solo las facturables; neto/IVA como una factura que las agrupe.
--
-- Clientes
--   _facturacion_clientes(p_buscar text = null, p_cursor bigint = null, p_limite integer = 50)
--       → setof facturacion_clientes (id, nombre, doc_tipo, doc_nro, condicion_iva_id, domicilio, email,
--         activo, creado_en, actualizado_en, actualizado_por). Busca por nombre (contiene) o documento
--         (empieza con los números escritos). Orden id desc, cursor = último id.
--   _facturacion_guardar_cliente(p_id bigint, p_datos jsonb, p_usuario_id uuid) → facturacion_clientes
--       p_id null = alta (exige nombre, doc_tipo 80|96, doc_nro, condicion_iva_id 1|4|5|6|13|15|16);
--       con p_id, cambia solo las claves presentes. Claves: nombre, doc_tipo, doc_nro (número o texto,
--       se quitan guiones), condicion_iva_id, domicilio, email, activo. DNI solo con condición 5.
--
-- Preparar (no habla con ARCA: arma la emisión en estado 'preparada' y devuelve EmisionJSON)
--   _facturacion_preparar(p_venta_ids bigint[], p_cliente_id bigint, p_clase text, p_usuario_id uuid) → jsonb
--       1–50 ventas (repetidas se ignoran). p_cliente_id null = consumidor final sin identificar (doc 99,
--       nro 0, condición 5; solo por debajo de `tope_identificacion`). p_clase 'A' | 'B' | null (null =
--       la que corresponde al cliente). A ⇔ CUIT + condición 1/6/13/16; B ⇔ 4/5/15 o sin cliente.
--       Neto = round(total / 1,21, 2), IVA = total − neto. Cancela las 'preparada' viejas de esas ventas.
--   _facturacion_preparar_nc(p_venta_id bigint, p_usuario_id uuid) → jsonb
--       Venta anulada, con factura y sin NC. Importe = el de esa venta (su parte de neto/IVA), asociada a
--       la emisión de su factura; A → 3, B → 8; mismo receptor que la factura.
--   _facturacion_preparar_prueba(p_clase text, p_cliente jsonb, p_usuario_id uuid) → jsonb
--       Solo en homologación. 'B': $ 121 (neto 100, IVA 21) a consumidor final. 'A': $ 121 al CUIT de
--       p_cliente = {"cuit": "20…", "nombre"?: "…", "condicion_iva_id"?: 1|6|13|16 (por defecto 1)}.
--       prueba = true, sin ventas.
--
-- Emitir (protocolo; la app serializa por punto de venta y tipo)
--   1. Reconciliar primero: _facturacion_emisiones('en_curso'): cada 'a_confirmar' (o 'enviando' de hace
--      más de 10 minutos) se retoma con _facturacion_tomar y, si tiene `numero`, se consulta en ARCA
--      (getVoucherInfo): si existe → _facturacion_autorizar; si no → _facturacion_descartar_numero.
--   2. _facturacion_tomar(p_emision_id bigint, p_usuario_id uuid) → jsonb
--       'preparada' → 'enviando' con la configuración vigente (ambiente, CUIT, punto de venta) y la foto
--       del emisor; vuelve a validar las ventas. Retoma 'a_confirmar' / 'enviando' vencida conservando
--       su número (si `numero` no es null hay que reconciliar antes de seguir). Rechaza (P0001,
--       nombrándola) si hay otra emisión en curso del mismo ambiente/CUIT/punto de venta/tipo.
--   3. _facturacion_registrar_numero(p_id bigint, p_numero bigint, p_fecha date) → jsonb
--       Antes de createVoucher (número = getLastVoucher + 1; fecha a ±10 días de hoy).
--   4a. _facturacion_autorizar(p_id bigint, p_numero bigint, p_fecha date, p_cae text, p_cae_vto date,
--                              p_observaciones jsonb = '[]') → jsonb
--       'autorizada'; escribe factura_* en cada venta (agrupada: cada una su parte de neto/IVA; la de
--       mayor precio —a igual precio, la de mayor número— absorbe el redondeo) o nc_* en la venta.
--   4b. _facturacion_rechazar(p_id bigint, p_errores jsonb, p_observaciones jsonb, p_mensaje text) → jsonb
--       'rechazada' (el número no se consumió; se prepara de nuevo).
--   4c. _facturacion_sin_respuesta(p_id bigint, p_mensaje text) → jsonb
--       Con número registrado → 'a_confirmar'; sin número → 'preparada'.
--   _facturacion_descartar_numero(p_id bigint) → jsonb
--       Reconciliación: el número no figura en ARCA → 'enviando' sin número (pedir uno nuevo).
--
-- Historial y ticket
--   _facturacion_emisiones(p_estado text = null, p_cursor bigint = null, p_limite integer = 50)
--       → setof (id, tipo, clase, cbte_tipo, ambiente, cuit_emisor, pto_vta, numero, numero_texto,
--                estado, prueba, venta_ids, cantidad_ventas, cliente_id, doc_tipo, doc_nro,
--                receptor_nombre, neto, iva, total, fecha, cae, cae_vto, asociada_id, mensaje, intentos,
--                usuario_id, usuario_nombre, creado_en, actualizado_en)
--       p_estado null = todas; 'preparada' | 'enviando' | 'a_confirmar' | 'autorizada' | 'rechazada' |
--       'cancelada' | 'en_curso' (enviando + a_confirmar). Orden id desc, cursor = último id.
--   _facturacion_emision(p_id bigint) → jsonb = EmisionJSON:
--       {id, tipo ('factura'|'nota_credito'), clase ('A'|'B'), cbte_tipo (1|3|6|8), ambiente, cuit_emisor,
--        pto_vta, numero, numero_texto, estado, prueba, venta_ids, cliente_id, doc_tipo (80|96|99), doc_nro,
--        receptor_nombre, receptor_domicilio, condicion_iva_id, condicion_iva (texto), neto, iva, total,
--        fecha, fecha_serv_desde, fecha_serv_hasta, fecha_vto_pago (= fecha), cae, cae_vto, errores,
--        observaciones, mensaje, intentos, usuario_id, usuario_nombre, creado_en, actualizado_en,
--        asociada: {id, cbte_tipo, pto_vta, numero, numero_texto, fecha, cuit} | null,
--        emisor: {cuit, razon_social, domicilio, iibb, inicio_actividades, condicion_iva} (foto al enviar;
--                 null en una 'preparada'),
--        items: [{venta_id, servicio, patente, fecha, precio}],
--        qr_url: 'https://www.arca.gob.ar/fe/qr/?p=' + base64 del JSON de la RG 4892 (solo autorizada)}
--
-- Tutorial y verificación
--   _facturacion_tutorial_leer(p_usuario_id uuid)
--       → setof (paso integer, hechos jsonb, terminado boolean, actualizado_en timestamptz) — 1 fila
--       (paso 0, {} y false si nunca guardó).
--   _facturacion_tutorial_guardar(p_usuario_id uuid, p_paso integer, p_hechos jsonb, p_terminado boolean)
--       → igual que _facturacion_tutorial_leer.
--   _facturacion_estado_base()
--       → setof (ventas_sin_facturar bigint, total_sin_facturar numeric, nc_pendientes bigint,
--                emisiones_en_curso bigint, configuracion_completa boolean, faltan text[], ambiente text)
-- =====================================================================================================

-- -----------------------------------------------------------------------------------------------------
-- Configuración (fila única)
-- -----------------------------------------------------------------------------------------------------
create table public.facturacion_configuracion (
  id                  boolean primary key default true check (id),
  cuit                text check (cuit is null or public.cuit_valido(cuit)),
  razon_social        text check (char_length(razon_social) between 1 and 200),
  domicilio           text check (char_length(domicilio) between 1 and 300),
  iibb                text check (char_length(iibb) between 1 and 50),
  inicio_actividades  date,
  condicion_iva       text not null default 'IVA Responsable Inscripto'
                        check (char_length(condicion_iva) between 1 and 100),
  punto_venta         integer check (punto_venta between 1 and 99998),
  ambiente            text not null default 'homologacion'
                        check (ambiente in ('homologacion', 'produccion')),
  papel_mm            smallint not null default 80 check (papel_mm in (58, 80)),
  logo                text check (char_length(logo) <= 300000
                        and logo ~ '^data:image/(png|jpeg|gif|webp|svg\+xml);base64,'),
  impresora_modo      text not null default 'navegador' check (impresora_modo in ('navegador', 'agente')),
  agente_url          text check (char_length(agente_url) <= 200 and agente_url ~ '^https?://'),
  impresora_nombre    text check (char_length(impresora_nombre) between 1 and 200),
  -- Desde este total el consumidor final se identifica (RG 5700/2025: $ 10.000.000).
  tope_identificacion numeric(14,2) not null default 10000000
                        check (tope_identificacion > 0 and tope_identificacion <> 'NaN'::numeric),
  actualizado_en      timestamptz not null default now(),
  actualizado_por     uuid references public.perfiles (id)
);
insert into public.facturacion_configuracion (id) values (true);

-- -----------------------------------------------------------------------------------------------------
-- Clientes
-- -----------------------------------------------------------------------------------------------------
create table public.facturacion_clientes (
  id               bigint generated always as identity primary key,
  nombre           text not null check (char_length(nombre) between 1 and 200),
  doc_tipo         smallint not null check (doc_tipo in (80, 96)),
  doc_nro          bigint not null,
  condicion_iva_id smallint not null check (condicion_iva_id in (1, 4, 5, 6, 13, 15, 16)),
  domicilio        text check (char_length(domicilio) between 1 and 300),
  email            text check (char_length(email) <= 200 and email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  activo           boolean not null default true,
  creado_en        timestamptz not null default now(),
  actualizado_en   timestamptz not null default now(),
  actualizado_por  uuid references public.perfiles (id),
  constraint facturacion_clientes_documento check (
    (doc_tipo = 80 and public.cuit_valido(lpad(doc_nro::text, 11, '0')))
    or (doc_tipo = 96 and doc_nro between 1000000 and 99999999)),
  -- Con DNI solo un consumidor final (las demás condiciones tienen CUIT).
  constraint facturacion_clientes_dni_consumidor check (doc_tipo = 80 or condicion_iva_id = 5),
  constraint facturacion_clientes_documento_unico unique (doc_tipo, doc_nro)
);

-- -----------------------------------------------------------------------------------------------------
-- Emisiones (cada factura / NC y su log)
-- -----------------------------------------------------------------------------------------------------
create table public.facturacion_emisiones (
  id                  bigint generated always as identity primary key,
  tipo                text not null check (tipo in ('factura', 'nota_credito')),
  cbte_tipo           smallint not null check (cbte_tipo in (1, 3, 6, 8)),
  ambiente            text not null check (ambiente in ('homologacion', 'produccion')),
  cuit_emisor         text not null check (public.cuit_valido(cuit_emisor)),
  pto_vta             integer not null check (pto_vta between 1 and 99998),
  numero              bigint check (numero between 1 and 99999999),
  estado              text not null default 'preparada' check (estado in
                        ('preparada', 'enviando', 'a_confirmar', 'autorizada', 'rechazada', 'cancelada')),
  venta_ids           bigint[] not null default '{}',
  cliente_id          bigint references public.facturacion_clientes (id),
  doc_tipo            smallint not null check (doc_tipo in (80, 96, 99)),
  doc_nro             bigint not null check (doc_nro >= 0),
  receptor_nombre     text check (char_length(receptor_nombre) <= 200),
  receptor_domicilio  text check (char_length(receptor_domicilio) <= 300),
  condicion_iva_id    smallint not null check (condicion_iva_id in (1, 4, 5, 6, 13, 15, 16)),
  neto                numeric(12,2) not null check (neto > 0 and neto <> 'NaN'::numeric),
  iva                 numeric(12,2) not null check (iva >= 0 and iva <> 'NaN'::numeric),
  total               numeric(12,2) not null check (total > 0 and total <> 'NaN'::numeric),
  fecha               date,
  fecha_serv_desde    date not null,
  fecha_serv_hasta    date not null,
  cae                 text check (cae ~ '^\d{14}$'),
  cae_vto             date,
  asociada_id         bigint references public.facturacion_emisiones (id),
  prueba              boolean not null default false,
  errores             jsonb not null default '[]' check (jsonb_typeof(errores) = 'array'),
  observaciones       jsonb not null default '[]' check (jsonb_typeof(observaciones) = 'array'),
  mensaje             text check (char_length(mensaje) <= 2000),
  intentos            integer not null default 0 check (intentos >= 0),
  enviando_desde      timestamptz,
  usuario_id          uuid not null references public.perfiles (id),
  actualizado_por     uuid references public.perfiles (id),
  creado_en           timestamptz not null default now(),
  actualizado_en      timestamptz not null default now(),
  -- Foto del emisor al enviar (para reimprimir lo que se autorizó aunque cambie la configuración).
  emisor_razon_social       text check (char_length(emisor_razon_social) <= 200),
  emisor_domicilio          text check (char_length(emisor_domicilio) <= 300),
  emisor_iibb               text check (char_length(emisor_iibb) <= 50),
  emisor_inicio_actividades date,
  emisor_condicion_iva      text check (char_length(emisor_condicion_iva) <= 100),
  constraint facturacion_emisiones_importes check (neto + iva = total),
  constraint facturacion_emisiones_tipo check ((tipo = 'factura') = (cbte_tipo in (1, 6))),
  constraint facturacion_emisiones_asociada check ((tipo = 'nota_credito') = (asociada_id is not null)),
  constraint facturacion_emisiones_clase_a check (
    cbte_tipo not in (1, 3) or (doc_tipo = 80 and condicion_iva_id in (1, 6, 13, 16))),
  constraint facturacion_emisiones_clase_b check (cbte_tipo not in (6, 8) or condicion_iva_id in (4, 5, 15)),
  constraint facturacion_emisiones_consumidor_final check (
    doc_tipo <> 99 or (doc_nro = 0 and condicion_iva_id = 5)),
  constraint facturacion_emisiones_autorizada check (
    (estado = 'autorizada') = (cae is not null)
    and (estado <> 'autorizada' or (numero is not null and fecha is not null and cae_vto is not null))),
  constraint facturacion_emisiones_numero check (
    estado not in ('preparada', 'rechazada', 'cancelada') or numero is null),
  constraint facturacion_emisiones_a_confirmar check (estado <> 'a_confirmar' or numero is not null),
  constraint facturacion_emisiones_enviando check ((estado = 'enviando') = (enviando_desde is not null)),
  constraint facturacion_emisiones_prueba check (
    not prueba or (ambiente = 'homologacion' and tipo = 'factura' and venta_ids = '{}')),
  constraint facturacion_emisiones_ventas check (
    prueba or (tipo = 'factura' and cardinality(venta_ids) between 1 and 50)
    or (tipo = 'nota_credito' and cardinality(venta_ids) = 1)),
  constraint facturacion_emisiones_fechas_servicio check (fecha_serv_desde <= fecha_serv_hasta)
);
-- Numeración única por ambiente, emisor, punto de venta y tipo.
create unique index facturacion_emisiones_numeracion on public.facturacion_emisiones
  (ambiente, cuit_emisor, pto_vta, cbte_tipo, numero) where numero is not null;
-- Una sola emisión en curso por ambiente, emisor, punto de venta y tipo (la numeración es correlativa
-- y un número a confirmar queda reservado hasta reconciliarlo).
create unique index facturacion_emisiones_una_en_curso on public.facturacion_emisiones
  (ambiente, cuit_emisor, pto_vta, cbte_tipo) where estado in ('enviando', 'a_confirmar');
create index facturacion_emisiones_ventas on public.facturacion_emisiones using gin (venta_ids)
  where estado in ('preparada', 'enviando', 'a_confirmar');
create index facturacion_emisiones_estado on public.facturacion_emisiones (estado, id desc);

-- -----------------------------------------------------------------------------------------------------
-- Tutorial (progreso por usuario)
-- -----------------------------------------------------------------------------------------------------
create table public.facturacion_tutorial (
  usuario_id     uuid primary key references public.perfiles (id) on delete cascade,
  paso           integer not null default 0 check (paso between 0 and 1000),
  hechos         jsonb not null default '{}'
                   check (jsonb_typeof(hechos) = 'object' and octet_length(hechos::text) <= 20000),
  terminado      boolean not null default false,
  actualizado_en timestamptz not null default now()
);

alter table public.facturacion_configuracion enable row level security;
alter table public.facturacion_clientes      enable row level security;
alter table public.facturacion_emisiones     enable row level security;
alter table public.facturacion_tutorial      enable row level security;
-- Sin políticas ni grants: nadie las lee ni escribe directo (solo las RPC _facturacion_*).

-- -----------------------------------------------------------------------------------------------------
-- Columnas de factura y nota de crédito en ventas
-- -----------------------------------------------------------------------------------------------------
alter table public.ventas
  add column factura_tipo       smallint check (factura_tipo in (1, 6)),
  add column factura_pto_vta    integer check (factura_pto_vta between 1 and 99998),
  add column factura_numero     bigint check (factura_numero between 1 and 99999999),
  add column factura_cae        text check (factura_cae ~ '^\d{14}$'),
  add column factura_cae_vto    date,
  add column factura_fecha      date,
  add column factura_cliente_id bigint references public.facturacion_clientes (id),
  add column factura_neto       numeric(12,2)
    check (factura_neto > 0 and factura_neto <> 'NaN'::numeric),
  add column factura_iva        numeric(12,2)
    check (factura_iva >= 0 and factura_iva <> 'NaN'::numeric),
  add column facturado_at       timestamptz,
  add column factura_emision_id bigint references public.facturacion_emisiones (id),
  add column nc_tipo            smallint check (nc_tipo in (3, 8)),
  add column nc_pto_vta         integer check (nc_pto_vta between 1 and 99998),
  add column nc_numero          bigint check (nc_numero between 1 and 99999999),
  add column nc_cae             text check (nc_cae ~ '^\d{14}$'),
  add column nc_cae_vto         date,
  add column nc_fecha           date,
  add column nc_neto            numeric(12,2) check (nc_neto > 0 and nc_neto <> 'NaN'::numeric),
  add column nc_iva             numeric(12,2) check (nc_iva >= 0 and nc_iva <> 'NaN'::numeric),
  add column nc_at              timestamptz,
  add column nc_emision_id      bigint references public.facturacion_emisiones (id);

alter table public.ventas
  -- Todas las factura_* juntas (el cliente es opcional: consumidor final sin identificar).
  add constraint ventas_factura_completa check (
    num_nonnulls(factura_tipo, factura_pto_vta, factura_numero, factura_cae, factura_cae_vto,
                 factura_fecha, factura_neto, factura_iva, facturado_at, factura_emision_id) in (0, 10)
    and (factura_cliente_id is null or factura_tipo is not null)),
  -- Su parte de neto + IVA es exactamente lo cobrado; solo ventas con turno y precio > 0.
  add constraint ventas_factura_importes check (
    factura_tipo is null or (factura_neto + factura_iva = precio and precio > 0 and turno_id is not null)),
  add constraint ventas_nc_completa check (
    num_nonnulls(nc_tipo, nc_pto_vta, nc_numero, nc_cae, nc_cae_vto, nc_fecha, nc_neto, nc_iva,
                 nc_at, nc_emision_id) in (0, 10)),
  -- La NC solo de una venta anulada y facturada, de la misma clase y por el mismo importe.
  add constraint ventas_nc_de_factura check (
    nc_tipo is null or (anulada and factura_tipo is not null
                        and nc_tipo = case factura_tipo when 1 then 3 else 8 end
                        and nc_neto = factura_neto and nc_iva = factura_iva));

create index ventas_sin_facturar on public.ventas (id desc)
  where factura_cae is null and not anulada and turno_id is not null and precio > 0;
create index ventas_facturadas on public.ventas (id desc) where factura_cae is not null;
create index ventas_nc_pendiente on public.ventas (id desc)
  where anulada and factura_cae is not null and nc_cae is null;

-- La app principal las muestra; nadie las escribe (solo _facturacion_autorizar y, al pasar a
-- producción, _facturacion_cambiar_ambiente). Realtime de ventas las manda a quien las puede leer.
grant select (factura_tipo, factura_pto_vta, factura_numero, factura_cae, factura_cae_vto, factura_fecha,
  factura_cliente_id, factura_neto, factura_iva, facturado_at, factura_emision_id, nc_tipo, nc_pto_vta,
  nc_numero, nc_cae, nc_cae_vto, nc_fecha, nc_neto, nc_iva, nc_at, nc_emision_id)
  on public.ventas to authenticated;

-- -----------------------------------------------------------------------------------------------------
-- Auxiliares internas
-- -----------------------------------------------------------------------------------------------------

-- Texto libre: sin espacios de más; vacío = NULL.
create function public._facturacion_texto(p_valor text)
returns text
language sql
immutable
set search_path = ''
as $$
  select nullif(regexp_replace(btrim(p_valor), '\s+', ' ', 'g'), '')
$$;

-- "00003-00000012"
create function public._facturacion_numero_texto(p_pto_vta integer, p_numero bigint)
returns text
language sql
immutable
set search_path = ''
as $$
  select lpad(p_pto_vta::text, 5, '0') || '-' || lpad(p_numero::text, 8, '0')
$$;

create function public._facturacion_clase(p_cbte_tipo smallint)
returns text
language sql
immutable
set search_path = ''
as $$
  select case when p_cbte_tipo in (1, 3) then 'A' when p_cbte_tipo in (6, 8) then 'B' end
$$;

-- Condición frente al IVA del receptor (tabla de ARCA, CondicionIVAReceptorId).
create function public._facturacion_condicion_nombre(p_id smallint)
returns text
language sql
immutable
set search_path = ''
as $$
  select case p_id
    when 1 then 'IVA Responsable Inscripto'
    when 4 then 'IVA Sujeto Exento'
    when 5 then 'Consumidor Final'
    when 6 then 'Responsable Monotributo'
    when 13 then 'Monotributista Social'
    when 15 then 'IVA No Alcanzado'
    when 16 then 'Monotributo Trabajador Independiente Promovido'
  end
$$;

-- Número entero escrito por el usuario (texto o número JSON); vacío = NULL.
create function public._facturacion_entero(p_valor text, p_mensaje text)
returns bigint
language plpgsql
immutable
set search_path = ''
as $$
begin
  if p_valor is null or btrim(p_valor) = '' then
    return null;
  end if;
  if btrim(p_valor) !~ '^\d{1,15}$' then
    raise exception '%', p_mensaje using errcode = '22023';
  end if;
  return btrim(p_valor)::bigint;
end;
$$;

-- Fecha 'AAAA-MM-DD'; vacío = NULL.
create function public._facturacion_fecha(p_valor text, p_mensaje text)
returns date
language plpgsql
stable
set search_path = ''
as $$
begin
  if p_valor is null or btrim(p_valor) = '' then
    return null;
  end if;
  if btrim(p_valor) !~ '^\d{4}-\d{2}-\d{2}$' then
    raise exception '%', p_mensaje using errcode = '22023';
  end if;
  begin
    return to_date(btrim(p_valor), 'YYYY-MM-DD');
  exception when others then
    raise exception '%', p_mensaje using errcode = '22023';
  end;
end;
$$;

-- Qué falta para poder facturar (nombres para mostrar).
create function public._facturacion_config_faltan(p public.facturacion_configuracion)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array_remove(array[
    case when p.cuit is null then 'CUIT' end,
    case when p.razon_social is null then 'Razón social' end,
    case when p.domicilio is null then 'Domicilio' end,
    case when p.inicio_actividades is null then 'Inicio de actividades' end,
    case when p.punto_venta is null then 'Punto de venta' end
  ], null)
$$;

-- Configuración completa (bloqueada para compartir); si no, rechaza diciendo qué falta.
create function public._facturacion_config_lista()
returns public.facturacion_configuracion
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_config public.facturacion_configuracion;
  v_faltan text[];
begin
  select * into v_config from public.facturacion_configuracion where id for share;
  v_faltan := public._facturacion_config_faltan(v_config);
  if cardinality(v_faltan) > 0 then
    raise exception 'Completá la configuración del emisor antes de facturar: falta %',
      array_to_string(v_faltan, ', ') using errcode = 'P0001';
  end if;
  return v_config;
end;
$$;

-- Ventas que esa emisión en curso (enviando / a confirmar) ya incluye, salvo la propia.
create function public._facturacion_en_curso_de_venta(p_venta_id bigint, p_tipo text, p_excepto bigint)
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select e.id from public.facturacion_emisiones e
  where e.estado in ('enviando', 'a_confirmar') and e.tipo = p_tipo
    and e.venta_ids @> array[p_venta_id] and e.id is distinct from p_excepto
  order by e.id
  limit 1
$$;

-- -----------------------------------------------------------------------------------------------------
-- Usuario y configuración
-- -----------------------------------------------------------------------------------------------------
create function public._facturacion_usuario(p_usuario_id uuid)
returns table (id uuid, email text, nombre_completo text, rol public.rol_usuario, activo boolean)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  if p_usuario_id is null or not exists (
    select 1 from public.perfiles p where p.id = p_usuario_id and p.activo
  ) then
    raise exception 'Tu usuario no existe o está desactivado en el sistema de ventas: pedile al administrador que lo active'
      using errcode = '42501';
  end if;
  return query
    select p.id, p.email, p.nombre_completo, p.rol, p.activo
    from public.perfiles p where p.id = p_usuario_id;
end;
$$;

create function public._facturacion_config()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select (to_jsonb(c) - 'id')
    || jsonb_build_object(
         'actualizado_por_nombre', (select p.nombre_completo from public.perfiles p where p.id = c.actualizado_por),
         'completa', cardinality(public._facturacion_config_faltan(c)) = 0,
         'faltan', to_jsonb(public._facturacion_config_faltan(c)))
  from public.facturacion_configuracion c
  where c.id
$$;

create function public._facturacion_guardar_config(p_datos jsonb, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_c        public.facturacion_configuracion;
  v_antes    public.facturacion_configuracion;
  v_clave    text;
  v_texto    text;
  v_numero   numeric;
  v_en_curso bigint;
begin
  perform public._facturacion_usuario(p_usuario_id);
  if p_datos is null or jsonb_typeof(p_datos) <> 'object' then
    raise exception 'Faltan los datos de la configuración' using errcode = '22023';
  end if;
  if p_datos ? 'ambiente' then
    raise exception 'El ambiente no se cambia desde acá: usá «Pasar a producción» o «Volver a homologación»'
      using errcode = '22023';
  end if;
  select k into v_clave from jsonb_object_keys(p_datos) k
  where k not in ('cuit', 'razon_social', 'domicilio', 'iibb', 'inicio_actividades', 'condicion_iva',
                  'punto_venta', 'papel_mm', 'logo', 'impresora_modo', 'agente_url',
                  'impresora_nombre', 'tope_identificacion')
  limit 1;
  if v_clave is not null then
    raise exception 'Dato de configuración desconocido: %', v_clave using errcode = '22023';
  end if;

  select * into v_c from public.facturacion_configuracion where id for update;
  v_antes := v_c;

  if p_datos ? 'cuit' then
    v_c.cuit := nullif(regexp_replace(coalesce(p_datos ->> 'cuit', ''), '\D', '', 'g'), '');
    if v_c.cuit is not null and not public.cuit_valido(v_c.cuit) then
      raise exception 'El CUIT del emisor no es válido: revisá los 11 números' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'razon_social' then
    v_c.razon_social := public._facturacion_texto(p_datos ->> 'razon_social');
    if char_length(v_c.razon_social) > 200 then
      raise exception 'La razón social no puede superar los 200 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'domicilio' then
    v_c.domicilio := public._facturacion_texto(p_datos ->> 'domicilio');
    if char_length(v_c.domicilio) > 300 then
      raise exception 'El domicilio no puede superar los 300 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'iibb' then
    v_c.iibb := public._facturacion_texto(p_datos ->> 'iibb');
    if char_length(v_c.iibb) > 50 then
      raise exception 'Ingresos Brutos no puede superar los 50 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'inicio_actividades' then
    v_c.inicio_actividades := public._facturacion_fecha(p_datos ->> 'inicio_actividades',
      'La fecha de inicio de actividades no es válida');
    if v_c.inicio_actividades > public.fecha_local(now()) then
      raise exception 'La fecha de inicio de actividades no puede ser futura' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'condicion_iva' then
    v_c.condicion_iva := public._facturacion_texto(p_datos ->> 'condicion_iva');
    if v_c.condicion_iva is null then
      raise exception 'Ingresá la condición frente al IVA del emisor' using errcode = '22023';
    end if;
    if char_length(v_c.condicion_iva) > 100 then
      raise exception 'La condición frente al IVA no puede superar los 100 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'punto_venta' then
    v_numero := public._facturacion_entero(p_datos ->> 'punto_venta',
      'El punto de venta tiene que ser un número entre 1 y 99998');
    if v_numero is not null and v_numero not between 1 and 99998 then
      raise exception 'El punto de venta tiene que ser un número entre 1 y 99998' using errcode = '22023';
    end if;
    v_c.punto_venta := v_numero;
  end if;
  if p_datos ? 'papel_mm' then
    v_numero := public._facturacion_entero(p_datos ->> 'papel_mm', 'El papel tiene que ser de 58 u 80 mm');
    if v_numero is null or v_numero not in (58, 80) then
      raise exception 'El papel tiene que ser de 58 u 80 mm' using errcode = '22023';
    end if;
    v_c.papel_mm := v_numero;
  end if;
  if p_datos ? 'logo' then
    v_texto := nullif(btrim(coalesce(p_datos ->> 'logo', '')), '');
    if v_texto is not null then
      if char_length(v_texto) > 300000 then
        raise exception 'El logo es demasiado grande: usá una imagen más chica (hasta unos 200 KB)'
          using errcode = '22023';
      end if;
      if v_texto !~ '^data:image/(png|jpeg|gif|webp|svg\+xml);base64,[A-Za-z0-9+/=]+$' then
        raise exception 'El logo tiene que ser una imagen PNG, JPG, GIF, WEBP o SVG' using errcode = '22023';
      end if;
    end if;
    v_c.logo := v_texto;
  end if;
  if p_datos ? 'impresora_modo' then
    v_texto := p_datos ->> 'impresora_modo';
    if v_texto is null or v_texto not in ('navegador', 'agente') then
      raise exception 'Elegí cómo se imprime: desde el navegador o con el agente de impresión'
        using errcode = '22023';
    end if;
    v_c.impresora_modo := v_texto;
  end if;
  if p_datos ? 'agente_url' then
    v_texto := nullif(btrim(coalesce(p_datos ->> 'agente_url', '')), '');
    if v_texto is not null and (char_length(v_texto) > 200 or v_texto !~ '^https?://') then
      raise exception 'La dirección del agente de impresión tiene que empezar con http:// (hasta 200 caracteres)'
        using errcode = '22023';
    end if;
    v_c.agente_url := v_texto;
  end if;
  if p_datos ? 'impresora_nombre' then
    v_c.impresora_nombre := public._facturacion_texto(p_datos ->> 'impresora_nombre');
    if char_length(v_c.impresora_nombre) > 200 then
      raise exception 'El nombre de la impresora no puede superar los 200 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'tope_identificacion' then
    begin
      v_numero := (p_datos ->> 'tope_identificacion')::numeric;
    exception when others then
      raise exception 'El tope para identificar al consumidor final no es válido' using errcode = '22023';
    end;
    perform public._validar_monto(v_numero, 'El tope para identificar al consumidor final');
    v_c.tope_identificacion := v_numero;
  end if;

  -- CUIT y punto de venta fijan la numeración: no cambian con una emisión en curso.
  if (v_c.cuit, v_c.punto_venta) is distinct from (v_antes.cuit, v_antes.punto_venta) then
    select e.id into v_en_curso from public.facturacion_emisiones e
    where e.estado in ('enviando', 'a_confirmar') order by e.id limit 1;
    if v_en_curso is not null then
      raise exception 'No se puede cambiar el CUIT ni el punto de venta mientras la emisión N° % está en curso: terminala o reconciliala primero',
        v_en_curso using errcode = 'P0001';
    end if;
  end if;

  update public.facturacion_configuracion set
    cuit = v_c.cuit, razon_social = v_c.razon_social, domicilio = v_c.domicilio, iibb = v_c.iibb,
    inicio_actividades = v_c.inicio_actividades, condicion_iva = v_c.condicion_iva,
    punto_venta = v_c.punto_venta, papel_mm = v_c.papel_mm, logo = v_c.logo,
    impresora_modo = v_c.impresora_modo, agente_url = v_c.agente_url,
    impresora_nombre = v_c.impresora_nombre, tope_identificacion = v_c.tope_identificacion,
    actualizado_en = now(), actualizado_por = p_usuario_id
  where id;
  return public._facturacion_config();
end;
$$;

create function public._facturacion_cambiar_ambiente(p_ambiente text, p_confirmacion text, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_c        public.facturacion_configuracion;
  v_en_curso bigint;
begin
  perform public._facturacion_usuario(p_usuario_id);
  if p_ambiente is null or p_ambiente not in ('homologacion', 'produccion') then
    raise exception 'Elegí el ambiente: homologación (pruebas) o producción' using errcode = '22023';
  end if;
  select * into v_c from public.facturacion_configuracion where id for update;
  if v_c.ambiente = p_ambiente then
    return public._facturacion_config();
  end if;

  if p_ambiente = 'produccion' then
    if p_confirmacion is distinct from 'Las facturas tendrán validez fiscal' then
      raise exception 'Para pasar a producción confirmá escribiendo exactamente: Las facturas tendrán validez fiscal'
        using errcode = 'P0001';
    end if;
    if cardinality(public._facturacion_config_faltan(v_c)) > 0 then
      raise exception 'Completá la configuración del emisor antes de pasar a producción: falta %',
        array_to_string(public._facturacion_config_faltan(v_c), ', ') using errcode = 'P0001';
    end if;
  end if;

  select e.id into v_en_curso from public.facturacion_emisiones e
  where e.estado in ('enviando', 'a_confirmar') order by e.id limit 1 for update;
  if v_en_curso is not null then
    raise exception 'La emisión N° % está en curso: terminala o reconciliala antes de cambiar de ambiente',
      v_en_curso using errcode = 'P0001';
  end if;

  -- Lo preparado se arma de nuevo en el ambiente nuevo.
  update public.facturacion_emisiones
  set estado = 'cancelada', mensaje = 'Se cambió el ambiente de facturación: prepará la factura de nuevo',
      actualizado_en = now(), actualizado_por = p_usuario_id
  where estado = 'preparada';

  -- Al pasar a producción, lo facturado en homologación (sin validez fiscal) vuelve a quedar sin
  -- facturar. Las emisiones de homologación quedan en el historial.
  if p_ambiente = 'produccion' then
    update public.ventas v set
      factura_tipo = null, factura_pto_vta = null, factura_numero = null, factura_cae = null,
      factura_cae_vto = null, factura_fecha = null, factura_cliente_id = null, factura_neto = null,
      factura_iva = null, facturado_at = null, factura_emision_id = null,
      nc_tipo = null, nc_pto_vta = null, nc_numero = null, nc_cae = null, nc_cae_vto = null,
      nc_fecha = null, nc_neto = null, nc_iva = null, nc_at = null, nc_emision_id = null
    where v.factura_emision_id in (
      select e.id from public.facturacion_emisiones e where e.ambiente = 'homologacion');
  end if;

  update public.facturacion_configuracion
  set ambiente = p_ambiente, actualizado_en = now(), actualizado_por = p_usuario_id
  where id;
  return public._facturacion_config();
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Ventas
-- -----------------------------------------------------------------------------------------------------
create function public._facturacion_vendedores()
returns table (id uuid, nombre text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, p.nombre_completo
  from public.perfiles p
  where exists (select 1 from public.ventas v
                where v.usuario_id = p.id and v.turno_id is not null and v.precio > 0)
  order by p.nombre_completo, p.id
$$;

create function public._facturacion_ventas(
  p_estado text,
  p_desde date default null,
  p_hasta date default null,
  p_vendedor uuid default null,
  p_cursor bigint default null,
  p_limite integer default 50
)
returns table (
  id bigint, creado_en timestamptz, fecha date, usuario_id uuid, vendedor text, caja_id bigint,
  caja_nombre text, servicio_nombre text, patente text, medio text, precio numeric, anulada boolean,
  anulada_en timestamptz, anulada_motivo text,
  factura_tipo smallint, factura_clase text, factura_pto_vta integer, factura_numero bigint,
  factura_numero_texto text, factura_cae text, factura_cae_vto date, factura_fecha date,
  factura_cliente_id bigint, factura_neto numeric, factura_iva numeric, facturado_at timestamptz,
  factura_emision_id bigint,
  nc_tipo smallint, nc_pto_vta integer, nc_numero bigint, nc_numero_texto text, nc_cae text,
  nc_cae_vto date, nc_fecha date, nc_neto numeric, nc_iva numeric, nc_at timestamptz,
  nc_emision_id bigint,
  emision_en_curso_id bigint, emision_en_curso_estado text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  if p_estado is null or p_estado not in ('sin_facturar', 'facturadas', 'nc_pendiente') then
    raise exception 'Elegí qué ventas ver: sin facturar, facturadas o con nota de crédito pendiente'
      using errcode = '22023';
  end if;
  if p_desde is not null and p_hasta is not null and p_desde > p_hasta then
    raise exception 'La fecha "desde" no puede ser posterior a "hasta"' using errcode = '22023';
  end if;
  if p_limite is null or p_limite not between 1 and 500 then
    raise exception 'La cantidad por página tiene que estar entre 1 y 500' using errcode = '22023';
  end if;

  return query
    select
      v.id, v.creado_en, public.fecha_local(v.creado_en), v.usuario_id, pf.nombre_completo, v.caja_id,
      c.nombre, v.servicio_nombre, v.patente, coalesce(v.medio_pago::text, 'mixto'), v.precio,
      v.anulada, v.anulada_en, v.anulada_motivo,
      v.factura_tipo, public._facturacion_clase(v.factura_tipo), v.factura_pto_vta, v.factura_numero,
      public._facturacion_numero_texto(v.factura_pto_vta, v.factura_numero), v.factura_cae,
      v.factura_cae_vto, v.factura_fecha, v.factura_cliente_id, v.factura_neto, v.factura_iva,
      v.facturado_at, v.factura_emision_id,
      v.nc_tipo, v.nc_pto_vta, v.nc_numero, public._facturacion_numero_texto(v.nc_pto_vta, v.nc_numero),
      v.nc_cae, v.nc_cae_vto, v.nc_fecha, v.nc_neto, v.nc_iva, v.nc_at, v.nc_emision_id,
      ec.id, ec.estado
    from public.ventas v
    left join public.perfiles pf on pf.id = v.usuario_id
    left join public.cajas c on c.id = v.caja_id
    left join lateral (
      select e.id, e.estado from public.facturacion_emisiones e
      where e.estado in ('enviando', 'a_confirmar') and e.venta_ids @> array[v.id]
        and e.tipo = case when p_estado = 'nc_pendiente' then 'nota_credito' else 'factura' end
      order by e.id limit 1
    ) ec on true
    where case p_estado
            when 'sin_facturar' then
              v.factura_cae is null and not v.anulada and v.turno_id is not null and v.precio > 0
            when 'facturadas' then v.factura_cae is not null
            else v.anulada and v.factura_cae is not null and v.nc_cae is null
          end
      and (p_desde is null or public.fecha_local(v.creado_en) >= p_desde)
      and (p_hasta is null or public.fecha_local(v.creado_en) <= p_hasta)
      and (p_vendedor is null or v.usuario_id = p_vendedor)
      and (p_cursor is null or v.id < p_cursor)
    order by v.id desc
    limit p_limite;
end;
$$;

create function public._facturacion_total_seleccion(p_venta_ids bigint[])
returns table (cantidad integer, total numeric, neto numeric, iva numeric, no_facturables bigint[])
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_ids bigint[] := array(select distinct x from unnest(coalesce(p_venta_ids, '{}')) x where x is not null);
begin
  if cardinality(v_ids) > 500 then
    raise exception 'Elegiste demasiadas ventas: hasta 500' using errcode = '22023';
  end if;
  return query
    with f as (
      select v.id, v.precio from public.ventas v
      where v.id = any (v_ids)
        and v.factura_cae is null and not v.anulada and v.turno_id is not null and v.precio > 0
    ), s as (
      select count(*)::integer as cantidad, coalesce(sum(f.precio), 0)::numeric(12,2) as total from f
    )
    select s.cantidad, s.total, round(s.total / 1.21, 2)::numeric(12,2),
           (s.total - round(s.total / 1.21, 2))::numeric(12,2),
           array(select x from unnest(v_ids) x where x not in (select f.id from f) order by x)
    from s;
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Clientes
-- -----------------------------------------------------------------------------------------------------
create function public._facturacion_clientes(
  p_buscar text default null,
  p_cursor bigint default null,
  p_limite integer default 50
)
returns setof public.facturacion_clientes
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_texto   text := public._facturacion_texto(p_buscar);
  v_digitos text := regexp_replace(coalesce(p_buscar, ''), '\D', '', 'g');
  v_patron  text;
begin
  if p_limite is null or p_limite not between 1 and 500 then
    raise exception 'La cantidad por página tiene que estar entre 1 y 500' using errcode = '22023';
  end if;
  if char_length(v_texto) > 200 then
    raise exception 'La búsqueda no puede superar los 200 caracteres' using errcode = '22023';
  end if;
  v_patron := '%' || replace(replace(replace(v_texto, '\', '\\'), '%', '\%'), '_', '\_') || '%';
  return query
    select c.* from public.facturacion_clientes c
    where (v_texto is null
           or c.nombre ilike v_patron
           or (v_digitos <> '' and c.doc_nro::text like v_digitos || '%'))
      and (p_cursor is null or c.id < p_cursor)
    order by c.id desc
    limit p_limite;
end;
$$;

create function public._facturacion_guardar_cliente(p_id bigint, p_datos jsonb, p_usuario_id uuid)
returns public.facturacion_clientes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_c     public.facturacion_clientes;
  v_clave text;
  v_otro  public.facturacion_clientes;
  v_nro   text;
  v_num   bigint;
begin
  perform public._facturacion_usuario(p_usuario_id);
  if p_datos is null or jsonb_typeof(p_datos) <> 'object' then
    raise exception 'Faltan los datos del cliente' using errcode = '22023';
  end if;
  select k into v_clave from jsonb_object_keys(p_datos) k
  where k not in ('nombre', 'doc_tipo', 'doc_nro', 'condicion_iva_id', 'domicilio', 'email', 'activo')
  limit 1;
  if v_clave is not null then
    raise exception 'Dato del cliente desconocido: %', v_clave using errcode = '22023';
  end if;

  if p_id is not null then
    select * into v_c from public.facturacion_clientes where id = p_id for update;
    if v_c.id is null then
      raise exception 'El cliente no existe' using errcode = '22023';
    end if;
  else
    v_c.activo := true;
  end if;

  if p_id is null or p_datos ? 'nombre' then
    v_c.nombre := public._facturacion_texto(p_datos ->> 'nombre');
    if v_c.nombre is null then
      raise exception 'Ingresá el nombre o la razón social del cliente' using errcode = '22023';
    end if;
    if char_length(v_c.nombre) > 200 then
      raise exception 'El nombre del cliente no puede superar los 200 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_id is null or p_datos ? 'doc_tipo' then
    v_num := public._facturacion_entero(p_datos ->> 'doc_tipo',
      'Elegí el tipo de documento del cliente: CUIT o DNI');
    if v_num is null or v_num not in (80, 96) then
      raise exception 'Elegí el tipo de documento del cliente: CUIT o DNI' using errcode = '22023';
    end if;
    v_c.doc_tipo := v_num;
  end if;
  if p_id is null or p_datos ? 'doc_nro' then
    v_nro := nullif(regexp_replace(coalesce(p_datos ->> 'doc_nro', ''), '[\s.\-/]', '', 'g'), '');
    if v_nro is null then
      raise exception 'Ingresá el número de documento del cliente' using errcode = '22023';
    end if;
    if v_nro !~ '^\d{1,11}$' then
      raise exception 'El número de documento solo lleva números' using errcode = '22023';
    end if;
    v_c.doc_nro := v_nro::bigint;
  end if;
  if v_c.doc_tipo = 80 and not public.cuit_valido(lpad(v_c.doc_nro::text, 11, '0')) then
    raise exception 'El CUIT del cliente no es válido: revisá los 11 números' using errcode = '22023';
  end if;
  if v_c.doc_tipo = 96 and v_c.doc_nro not between 1000000 and 99999999 then
    raise exception 'El DNI del cliente no es válido: tiene que tener 7 u 8 números' using errcode = '22023';
  end if;
  if p_id is null or p_datos ? 'condicion_iva_id' then
    v_num := public._facturacion_entero(p_datos ->> 'condicion_iva_id',
      'Elegí la condición frente al IVA del cliente');
    if v_num is null or v_num not in (1, 4, 5, 6, 13, 15, 16) then
      raise exception 'Elegí la condición frente al IVA del cliente' using errcode = '22023';
    end if;
    v_c.condicion_iva_id := v_num;
  end if;
  if v_c.doc_tipo = 96 and v_c.condicion_iva_id <> 5 then
    raise exception 'Con DNI solo se carga un consumidor final: para otra condición frente al IVA ingresá el CUIT'
      using errcode = '22023';
  end if;
  if p_datos ? 'domicilio' then
    v_c.domicilio := public._facturacion_texto(p_datos ->> 'domicilio');
    if char_length(v_c.domicilio) > 300 then
      raise exception 'El domicilio no puede superar los 300 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'email' then
    v_c.email := lower(nullif(btrim(coalesce(p_datos ->> 'email', '')), ''));
    if v_c.email is not null
       and (char_length(v_c.email) > 200 or v_c.email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$') then
      raise exception 'El email del cliente no es válido' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'activo' then
    if jsonb_typeof(p_datos -> 'activo') <> 'boolean' then
      raise exception 'Indicá si el cliente está activo (sí o no)' using errcode = '22023';
    end if;
    v_c.activo := (p_datos ->> 'activo')::boolean;
  end if;

  select * into v_otro from public.facturacion_clientes
  where doc_tipo = v_c.doc_tipo and doc_nro = v_c.doc_nro and id is distinct from v_c.id;
  if v_otro.id is not null then
    raise exception 'Ya hay un cliente con ese % : «%»',
      case v_c.doc_tipo when 80 then 'CUIT' else 'DNI' end, v_otro.nombre using errcode = 'P0001';
  end if;

  if p_id is null then
    insert into public.facturacion_clientes (nombre, doc_tipo, doc_nro, condicion_iva_id, domicilio,
      email, activo, actualizado_por)
    values (v_c.nombre, v_c.doc_tipo, v_c.doc_nro, v_c.condicion_iva_id, v_c.domicilio, v_c.email,
      v_c.activo, p_usuario_id)
    returning * into v_c;
  else
    update public.facturacion_clientes set
      nombre = v_c.nombre, doc_tipo = v_c.doc_tipo, doc_nro = v_c.doc_nro,
      condicion_iva_id = v_c.condicion_iva_id, domicilio = v_c.domicilio, email = v_c.email,
      activo = v_c.activo, actualizado_en = now(), actualizado_por = p_usuario_id
    where id = p_id
    returning * into v_c;
  end if;
  return v_c;
exception when unique_violation then
  raise exception 'Ya hay un cliente con ese documento' using errcode = 'P0001';
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Detalle de una emisión (EmisionJSON): lo devuelven todas las RPC que la cambian
-- -----------------------------------------------------------------------------------------------------
create function public._facturacion_emision(p_id bigint)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  e       public.facturacion_emisiones;
  a       public.facturacion_emisiones;
  v_items jsonb;
  v_qr    text;
begin
  select * into e from public.facturacion_emisiones where id = p_id;
  if e.id is null then
    raise exception 'La emisión N° % no existe', p_id using errcode = '22023';
  end if;
  if e.asociada_id is not null then
    select * into a from public.facturacion_emisiones where id = e.asociada_id;
  end if;

  if e.prueba then
    v_items := jsonb_build_array(jsonb_build_object('venta_id', null,
      'servicio', 'Servicio de prueba (homologación)', 'patente', null,
      'fecha', e.fecha_serv_desde, 'precio', e.total));
  else
    select coalesce(jsonb_agg(jsonb_build_object(
             'venta_id', v.id, 'servicio', v.servicio_nombre, 'patente', v.patente,
             'fecha', public.fecha_local(v.creado_en), 'precio', v.precio) order by v.id), '[]')
    into v_items
    from public.ventas v where v.id = any (e.venta_ids);
  end if;

  -- QR de ARCA (RG 4892): URL + base64 del JSON con los datos del comprobante.
  if e.estado = 'autorizada' then
    v_qr := 'https://www.arca.gob.ar/fe/qr/?p=' || replace(encode(convert_to(jsonb_build_object(
      'ver', 1,
      'fecha', to_char(e.fecha, 'YYYY-MM-DD'),
      'cuit', e.cuit_emisor::bigint,
      'ptoVta', e.pto_vta,
      'tipoCmp', e.cbte_tipo,
      'nroCmp', e.numero,
      'importe', e.total,
      'moneda', 'PES',
      'ctz', 1,
      'tipoDocRec', e.doc_tipo,
      'nroDocRec', e.doc_nro,
      'tipoCodAut', 'E',
      'codAut', e.cae::bigint
    )::text, 'UTF8'), 'base64'), E'\n', '');
  end if;

  return jsonb_build_object(
      'id', e.id, 'tipo', e.tipo, 'clase', public._facturacion_clase(e.cbte_tipo),
      'cbte_tipo', e.cbte_tipo, 'ambiente', e.ambiente, 'cuit_emisor', e.cuit_emisor,
      'pto_vta', e.pto_vta, 'numero', e.numero,
      'numero_texto', public._facturacion_numero_texto(e.pto_vta, e.numero),
      'estado', e.estado, 'prueba', e.prueba, 'venta_ids', to_jsonb(e.venta_ids),
      'cliente_id', e.cliente_id, 'doc_tipo', e.doc_tipo, 'doc_nro', e.doc_nro,
      'receptor_nombre', e.receptor_nombre, 'receptor_domicilio', e.receptor_domicilio,
      'condicion_iva_id', e.condicion_iva_id,
      'condicion_iva', public._facturacion_condicion_nombre(e.condicion_iva_id))
    || jsonb_build_object(
      'neto', e.neto, 'iva', e.iva, 'total', e.total, 'fecha', e.fecha,
      'fecha_serv_desde', e.fecha_serv_desde, 'fecha_serv_hasta', e.fecha_serv_hasta,
      'fecha_vto_pago', e.fecha, 'cae', e.cae, 'cae_vto', e.cae_vto,
      'errores', e.errores, 'observaciones', e.observaciones, 'mensaje', e.mensaje,
      'intentos', e.intentos, 'usuario_id', e.usuario_id,
      'usuario_nombre', (select p.nombre_completo from public.perfiles p where p.id = e.usuario_id),
      'creado_en', e.creado_en, 'actualizado_en', e.actualizado_en)
    || jsonb_build_object(
      'asociada', case when a.id is null then null else jsonb_build_object(
        'id', a.id, 'cbte_tipo', a.cbte_tipo, 'pto_vta', a.pto_vta, 'numero', a.numero,
        'numero_texto', public._facturacion_numero_texto(a.pto_vta, a.numero),
        'fecha', a.fecha, 'cuit', a.cuit_emisor) end,
      'emisor', case when e.emisor_razon_social is null then null else jsonb_build_object(
        'cuit', e.cuit_emisor, 'razon_social', e.emisor_razon_social,
        'domicilio', e.emisor_domicilio, 'iibb', e.emisor_iibb,
        'inicio_actividades', e.emisor_inicio_actividades,
        'condicion_iva', e.emisor_condicion_iva) end,
      'items', v_items,
      'qr_url', v_qr);
end;
$$;

create function public._facturacion_emisiones(
  p_estado text default null,
  p_cursor bigint default null,
  p_limite integer default 50
)
returns table (
  id bigint, tipo text, clase text, cbte_tipo smallint, ambiente text, cuit_emisor text,
  pto_vta integer, numero bigint, numero_texto text, estado text, prueba boolean, venta_ids bigint[],
  cantidad_ventas integer, cliente_id bigint, doc_tipo smallint, doc_nro bigint, receptor_nombre text,
  neto numeric, iva numeric, total numeric, fecha date, cae text, cae_vto date, asociada_id bigint,
  mensaje text, intentos integer, usuario_id uuid, usuario_nombre text, creado_en timestamptz,
  actualizado_en timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  if p_estado is not null and p_estado not in
     ('preparada', 'enviando', 'a_confirmar', 'autorizada', 'rechazada', 'cancelada', 'en_curso') then
    raise exception 'Estado de emisión desconocido: %', p_estado using errcode = '22023';
  end if;
  if p_limite is null or p_limite not between 1 and 500 then
    raise exception 'La cantidad por página tiene que estar entre 1 y 500' using errcode = '22023';
  end if;
  return query
    select e.id, e.tipo, public._facturacion_clase(e.cbte_tipo), e.cbte_tipo, e.ambiente, e.cuit_emisor,
           e.pto_vta, e.numero, public._facturacion_numero_texto(e.pto_vta, e.numero), e.estado,
           e.prueba, e.venta_ids, cardinality(e.venta_ids), e.cliente_id, e.doc_tipo, e.doc_nro,
           e.receptor_nombre, e.neto, e.iva, e.total, e.fecha, e.cae, e.cae_vto, e.asociada_id,
           e.mensaje, e.intentos, e.usuario_id, p.nombre_completo, e.creado_en, e.actualizado_en
    from public.facturacion_emisiones e
    left join public.perfiles p on p.id = e.usuario_id
    where (p_estado is null
           or (p_estado = 'en_curso' and e.estado in ('enviando', 'a_confirmar'))
           or e.estado = p_estado)
      and (p_cursor is null or e.id < p_cursor)
    order by e.id desc
    limit p_limite;
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Preparar
-- -----------------------------------------------------------------------------------------------------
create function public._facturacion_preparar(
  p_venta_ids bigint[], p_cliente_id bigint, p_clase text, p_usuario_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_config    public.facturacion_configuracion;
  v_ids       bigint[];
  v_venta     public.ventas;
  v_cliente   public.facturacion_clientes;
  v_clase     text;
  v_cbte      smallint;
  v_total     numeric(12,2) := 0;
  v_neto      numeric(12,2);
  v_mayor     numeric(12,2);
  v_suma_neto numeric(12,2);
  v_desde     date;
  v_hasta     date;
  v_en_curso  bigint;
  v_id        bigint;
begin
  perform public._facturacion_usuario(p_usuario_id);
  v_config := public._facturacion_config_lista();

  v_ids := array(select distinct x from unnest(coalesce(p_venta_ids, '{}')) x where x is not null order by x);
  if cardinality(v_ids) = 0 then
    raise exception 'Elegí al menos una venta para facturar' using errcode = '22023';
  end if;
  if cardinality(v_ids) > 50 then
    raise exception 'Una factura agrupa hasta 50 ventas: elegiste %', cardinality(v_ids)
      using errcode = '22023';
  end if;
  if p_clase is not null and upper(btrim(p_clase)) not in ('A', 'B') then
    raise exception 'La factura tiene que ser A o B' using errcode = '22023';
  end if;

  -- Ventas bloqueadas (en orden de id: sin abrazos mortales con otra preparación).
  for v_id in select x from unnest(v_ids) x order by x loop
    select * into v_venta from public.ventas where id = v_id for update;
    if v_venta.id is null then
      raise exception 'La venta N° % no existe', v_id using errcode = '22023';
    end if;
    if v_venta.factura_cae is not null then
      raise exception 'La venta N° % ya está facturada (Factura % %)', v_venta.id,
        public._facturacion_clase(v_venta.factura_tipo),
        public._facturacion_numero_texto(v_venta.factura_pto_vta, v_venta.factura_numero)
        using errcode = 'P0001';
    end if;
    if v_venta.anulada then
      raise exception 'La venta N° % está anulada: no se factura', v_venta.id using errcode = 'P0001';
    end if;
    if v_venta.turno_id is null then
      raise exception 'La venta N° % se cargó con fecha pasada: esas ventas no se facturan', v_venta.id
        using errcode = 'P0001';
    end if;
    if v_venta.precio <= 0 then
      raise exception 'La venta N° % es de $ 0: no se factura', v_venta.id using errcode = 'P0001';
    end if;
    v_en_curso := public._facturacion_en_curso_de_venta(v_venta.id, 'factura', null);
    if v_en_curso is not null then
      raise exception 'La venta N° % ya se está facturando en la emisión N° %: esperá que termine o reconciliala',
        v_venta.id, v_en_curso using errcode = 'P0001';
    end if;
    v_total := v_total + v_venta.precio;
    v_desde := least(v_desde, public.fecha_local(v_venta.creado_en));
    v_hasta := greatest(v_hasta, public.fecha_local(v_venta.creado_en));
  end loop;

  -- Clase según el cliente.
  if p_cliente_id is null then
    if upper(btrim(p_clase)) = 'A' then
      raise exception 'La Factura A necesita un cliente con CUIT que sea Responsable Inscripto o Monotributista: elegí el cliente'
        using errcode = 'P0001';
    end if;
    if v_total >= v_config.tope_identificacion then
      raise exception 'Desde $ % hay que identificar al consumidor final: elegí un cliente con CUIT o DNI',
        public._pesos(v_config.tope_identificacion) using errcode = 'P0001';
    end if;
    v_clase := 'B';
  else
    select * into v_cliente from public.facturacion_clientes where id = p_cliente_id;
    if v_cliente.id is null then
      raise exception 'El cliente no existe' using errcode = '22023';
    end if;
    if not v_cliente.activo then
      raise exception 'El cliente «%» está desactivado: activalo para facturarle', v_cliente.nombre
        using errcode = 'P0001';
    end if;
    v_clase := case when v_cliente.condicion_iva_id in (1, 6, 13, 16) then 'A' else 'B' end;
    if p_clase is not null and upper(btrim(p_clase)) <> v_clase then
      if v_clase = 'A' then
        raise exception '«%» es %: le corresponde Factura A, no B', v_cliente.nombre,
          public._facturacion_condicion_nombre(v_cliente.condicion_iva_id) using errcode = 'P0001';
      else
        raise exception '«%» es %: le corresponde Factura B. La Factura A es solo para clientes con CUIT que sean Responsables Inscriptos o Monotributistas',
          v_cliente.nombre, public._facturacion_condicion_nombre(v_cliente.condicion_iva_id)
          using errcode = 'P0001';
      end if;
    end if;
  end if;
  v_cbte := case v_clase when 'A' then 1 else 6 end;

  v_neto := round(v_total / 1.21, 2);

  -- Agrupada: cada venta su parte; la de mayor precio absorbe el redondeo y tiene que quedar con
  -- neto > 0 e IVA ≥ 0 (solo puede fallar con importes de centavos).
  if cardinality(v_ids) > 1 then
    select sum(round(v.precio / 1.21, 2)) filter (where rn < cardinality(v_ids)),
           max(v.precio) filter (where rn = cardinality(v_ids))
    into v_suma_neto, v_mayor
    from (select v.*, row_number() over (order by v.precio, v.id) as rn
          from public.ventas v where v.id = any (v_ids)) v;
    if v_neto - v_suma_neto <= 0 or v_neto - v_suma_neto > v_mayor then
      raise exception 'Estas ventas no se pueden agrupar en una factura (importes demasiado chicos): facturalas por separado'
        using errcode = 'P0001';
    end if;
  end if;

  -- Las preparadas viejas de estas ventas quedan reemplazadas.
  update public.facturacion_emisiones
  set estado = 'cancelada', mensaje = 'Reemplazada por una factura preparada después',
      actualizado_en = now(), actualizado_por = p_usuario_id
  where estado = 'preparada' and tipo = 'factura' and venta_ids && v_ids;

  insert into public.facturacion_emisiones (
    tipo, cbte_tipo, ambiente, cuit_emisor, pto_vta, venta_ids, cliente_id, doc_tipo, doc_nro,
    receptor_nombre, receptor_domicilio, condicion_iva_id, neto, iva, total, fecha_serv_desde,
    fecha_serv_hasta, usuario_id)
  values (
    'factura', v_cbte, v_config.ambiente, v_config.cuit, v_config.punto_venta, v_ids, v_cliente.id,
    coalesce(v_cliente.doc_tipo, 99), coalesce(v_cliente.doc_nro, 0), v_cliente.nombre,
    v_cliente.domicilio, coalesce(v_cliente.condicion_iva_id, 5), v_neto, v_total - v_neto, v_total,
    v_desde, v_hasta, p_usuario_id)
  returning id into v_id;
  return public._facturacion_emision(v_id);
end;
$$;

create function public._facturacion_preparar_nc(p_venta_id bigint, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_config   public.facturacion_configuracion;
  v_venta    public.ventas;
  v_factura  public.facturacion_emisiones;
  v_en_curso bigint;
  v_id       bigint;
begin
  perform public._facturacion_usuario(p_usuario_id);
  v_config := public._facturacion_config_lista();

  select * into v_venta from public.ventas where id = p_venta_id for update;
  if v_venta.id is null then
    raise exception 'La venta N° % no existe', p_venta_id using errcode = '22023';
  end if;
  if v_venta.factura_cae is null then
    raise exception 'La venta N° % no está facturada: no lleva nota de crédito', v_venta.id
      using errcode = 'P0001';
  end if;
  if not v_venta.anulada then
    raise exception 'La venta N° % no está anulada: la nota de crédito se emite solo al anular una venta facturada',
      v_venta.id using errcode = 'P0001';
  end if;
  if v_venta.nc_cae is not null then
    raise exception 'La venta N° % ya tiene su nota de crédito (% %)', v_venta.id,
      public._facturacion_clase(v_venta.nc_tipo),
      public._facturacion_numero_texto(v_venta.nc_pto_vta, v_venta.nc_numero) using errcode = 'P0001';
  end if;
  v_en_curso := public._facturacion_en_curso_de_venta(v_venta.id, 'nota_credito', null);
  if v_en_curso is not null then
    raise exception 'La nota de crédito de la venta N° % ya se está emitiendo (emisión N° %)',
      v_venta.id, v_en_curso using errcode = 'P0001';
  end if;

  select * into v_factura from public.facturacion_emisiones where id = v_venta.factura_emision_id;
  if v_factura.ambiente <> v_config.ambiente then
    raise exception 'La factura de la venta N° % se emitió en %: la nota de crédito se emite en ese mismo ambiente',
      v_venta.id, v_factura.ambiente using errcode = 'P0001';
  end if;

  update public.facturacion_emisiones
  set estado = 'cancelada', mensaje = 'Reemplazada por una nota de crédito preparada después',
      actualizado_en = now(), actualizado_por = p_usuario_id
  where estado = 'preparada' and tipo = 'nota_credito' and venta_ids @> array[v_venta.id];

  insert into public.facturacion_emisiones (
    tipo, cbte_tipo, ambiente, cuit_emisor, pto_vta, venta_ids, cliente_id, doc_tipo, doc_nro,
    receptor_nombre, receptor_domicilio, condicion_iva_id, neto, iva, total, fecha_serv_desde,
    fecha_serv_hasta, asociada_id, usuario_id)
  values (
    'nota_credito', case v_venta.factura_tipo when 1 then 3 else 8 end, v_factura.ambiente,
    v_factura.cuit_emisor, v_config.punto_venta, array[v_venta.id], v_factura.cliente_id,
    v_factura.doc_tipo, v_factura.doc_nro, v_factura.receptor_nombre, v_factura.receptor_domicilio,
    v_factura.condicion_iva_id, v_venta.factura_neto, v_venta.factura_iva, v_venta.precio,
    public.fecha_local(v_venta.creado_en), public.fecha_local(v_venta.creado_en), v_factura.id,
    p_usuario_id)
  returning id into v_id;
  return public._facturacion_emision(v_id);
end;
$$;

create function public._facturacion_preparar_prueba(p_clase text, p_cliente jsonb, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_config    public.facturacion_configuracion;
  v_clase     text := upper(btrim(p_clase));
  v_cuit      text;
  v_nombre    text;
  v_condicion bigint;
  v_hoy       date := public.fecha_local(now());
  v_id        bigint;
begin
  perform public._facturacion_usuario(p_usuario_id);
  v_config := public._facturacion_config_lista();
  if v_config.ambiente <> 'homologacion' then
    raise exception 'Las facturas de prueba se emiten solo en homologación' using errcode = 'P0001';
  end if;
  if v_clase is null or v_clase not in ('A', 'B') then
    raise exception 'La factura de prueba tiene que ser A o B' using errcode = '22023';
  end if;

  if v_clase = 'A' then
    if p_cliente is null or jsonb_typeof(p_cliente) <> 'object' then
      raise exception 'Para la Factura A de prueba ingresá el CUIT del cliente' using errcode = '22023';
    end if;
    v_cuit := regexp_replace(coalesce(p_cliente ->> 'cuit', ''), '\D', '', 'g');
    if not public.cuit_valido(v_cuit) then
      raise exception 'El CUIT del cliente de prueba no es válido: revisá los 11 números' using errcode = '22023';
    end if;
    v_nombre := coalesce(public._facturacion_texto(p_cliente ->> 'nombre'), 'Cliente de prueba');
    if char_length(v_nombre) > 200 then
      raise exception 'El nombre del cliente no puede superar los 200 caracteres' using errcode = '22023';
    end if;
    v_condicion := coalesce(public._facturacion_entero(p_cliente ->> 'condicion_iva_id',
      'Elegí la condición frente al IVA del cliente'), 1);
    if v_condicion not in (1, 6, 13, 16) then
      raise exception 'La Factura A es solo para Responsables Inscriptos o Monotributistas'
        using errcode = 'P0001';
    end if;
  end if;

  update public.facturacion_emisiones
  set estado = 'cancelada', mensaje = 'Reemplazada por otra factura de prueba',
      actualizado_en = now(), actualizado_por = p_usuario_id
  where estado = 'preparada' and prueba;

  insert into public.facturacion_emisiones (
    tipo, cbte_tipo, ambiente, cuit_emisor, pto_vta, venta_ids, doc_tipo, doc_nro, receptor_nombre,
    condicion_iva_id, neto, iva, total, fecha_serv_desde, fecha_serv_hasta, prueba, usuario_id)
  values (
    'factura', case v_clase when 'A' then 1 else 6 end, 'homologacion', v_config.cuit,
    v_config.punto_venta, '{}', case v_clase when 'A' then 80 else 99 end,
    case v_clase when 'A' then v_cuit::bigint else 0 end, v_nombre,
    case v_clase when 'A' then v_condicion else 5 end, 100, 21, 121, v_hoy, v_hoy, true, p_usuario_id)
  returning id into v_id;
  return public._facturacion_emision(v_id);
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Emitir
-- -----------------------------------------------------------------------------------------------------
create function public._facturacion_tomar(p_emision_id bigint, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e          public.facturacion_emisiones;
  o          public.facturacion_emisiones;
  f          public.facturacion_emisiones;
  v_config   public.facturacion_configuracion;
  v_venta    public.ventas;
  v_en_curso bigint;
begin
  perform public._facturacion_usuario(p_usuario_id);
  select * into e from public.facturacion_emisiones where id = p_emision_id for update;
  if e.id is null then
    raise exception 'La emisión N° % no existe', p_emision_id using errcode = '22023';
  end if;
  if e.estado = 'autorizada' then
    raise exception 'La emisión N° % ya está autorizada (CAE %)', e.id, e.cae using errcode = 'P0001';
  end if;
  if e.estado = 'cancelada' then
    raise exception 'La emisión N° % está cancelada: prepará la factura de nuevo', e.id
      using errcode = 'P0001';
  end if;
  if e.estado = 'rechazada' then
    raise exception 'ARCA rechazó la emisión N° %: revisá el motivo y prepará la factura de nuevo', e.id
      using errcode = 'P0001';
  end if;
  if e.estado = 'enviando' and e.enviando_desde > now() - interval '10 minutes' then
    raise exception 'La emisión N° % se está enviando en este momento: esperá unos segundos', e.id
      using errcode = 'P0001';
  end if;

  v_config := public._facturacion_config_lista();

  if e.estado = 'preparada' then
    if e.prueba and v_config.ambiente <> 'homologacion' then
      raise exception 'Las facturas de prueba se emiten solo en homologación' using errcode = 'P0001';
    end if;
    if e.tipo = 'nota_credito' then
      select * into f from public.facturacion_emisiones where id = e.asociada_id;
      if (f.ambiente, f.cuit_emisor) is distinct from (v_config.ambiente, v_config.cuit) then
        raise exception 'La factura de esta nota de crédito se emitió en % con el CUIT %: la nota de crédito se emite con esa misma configuración',
          f.ambiente, f.cuit_emisor using errcode = 'P0001';
      end if;
    end if;
    -- Configuración vigente y foto del emisor.
    e.ambiente := v_config.ambiente;
    e.cuit_emisor := v_config.cuit;
    e.pto_vta := v_config.punto_venta;
    e.emisor_razon_social := v_config.razon_social;
    e.emisor_domicilio := v_config.domicilio;
    e.emisor_iibb := v_config.iibb;
    e.emisor_inicio_actividades := v_config.inicio_actividades;
    e.emisor_condicion_iva := v_config.condicion_iva;

    -- Las ventas siguen como cuando se preparó.
    for v_venta in
      select * from public.ventas where id = any (e.venta_ids) order by id for update
    loop
      if e.tipo = 'factura' then
        if v_venta.factura_cae is not null then
          raise exception 'La venta N° % ya está facturada: prepará la factura de nuevo sin ella', v_venta.id
            using errcode = 'P0001';
        end if;
        if v_venta.anulada then
          raise exception 'La venta N° % se anuló: prepará la factura de nuevo sin ella', v_venta.id
            using errcode = 'P0001';
        end if;
      elsif v_venta.nc_cae is not null then
        raise exception 'La venta N° % ya tiene su nota de crédito', v_venta.id using errcode = 'P0001';
      end if;
      v_en_curso := public._facturacion_en_curso_de_venta(v_venta.id, e.tipo, e.id);
      if v_en_curso is not null then
        raise exception 'La venta N° % ya se está facturando en la emisión N° %', v_venta.id, v_en_curso
          using errcode = 'P0001';
      end if;
    end loop;
  elsif (e.ambiente, e.cuit_emisor) is distinct from (v_config.ambiente, v_config.cuit) then
    -- A confirmar (o envío cortado): se reconcilia con la configuración con la que se mandó.
    raise exception 'La emisión N° % quedó a confirmar en % con el CUIT %: volvé a esa configuración para reconciliarla',
      e.id, e.ambiente, e.cuit_emisor using errcode = 'P0001';
  end if;

  -- Otra emisión en curso del mismo punto de venta y tipo.
  for o in
    select * from public.facturacion_emisiones
    where id <> e.id and ambiente = e.ambiente and cuit_emisor = e.cuit_emisor and pto_vta = e.pto_vta
      and cbte_tipo = e.cbte_tipo and estado in ('enviando', 'a_confirmar')
    for update
  loop
    if o.estado = 'enviando' and o.numero is null and o.enviando_desde <= now() - interval '10 minutes' then
      -- Envío cortado antes de pedir número: no llegó nada a ARCA, vuelve a preparada.
      update public.facturacion_emisiones
      set estado = 'preparada', enviando_desde = null,
          mensaje = 'El envío se cortó antes de pedir el número: quedó preparada de nuevo',
          actualizado_en = now()
      where id = o.id;
    elsif o.estado = 'a_confirmar' or o.numero is not null then
      raise exception 'La emisión N° % (% %) quedó a confirmar con ARCA: reconciliala primero (hasta confirmarla no se puede emitir otra del mismo tipo)',
        o.id, case o.tipo when 'factura' then 'Factura' else 'Nota de crédito' end
          || ' ' || public._facturacion_clase(o.cbte_tipo),
        public._facturacion_numero_texto(o.pto_vta, o.numero) using errcode = 'P0001';
    else
      raise exception 'Hay otra emisión del mismo tipo enviándose (N° %): probá de nuevo en unos segundos', o.id
        using errcode = 'P0001';
    end if;
  end loop;

  begin
    update public.facturacion_emisiones set
      ambiente = e.ambiente, cuit_emisor = e.cuit_emisor, pto_vta = e.pto_vta,
      emisor_razon_social = e.emisor_razon_social, emisor_domicilio = e.emisor_domicilio,
      emisor_iibb = e.emisor_iibb, emisor_inicio_actividades = e.emisor_inicio_actividades,
      emisor_condicion_iva = e.emisor_condicion_iva,
      estado = 'enviando', enviando_desde = now(), intentos = intentos + 1, mensaje = null,
      actualizado_en = now(), actualizado_por = p_usuario_id
    where id = e.id;
  exception when unique_violation then
    raise exception 'Hay otra emisión del mismo tipo enviándose: probá de nuevo en unos segundos'
      using errcode = 'P0001';
  end;
  return public._facturacion_emision(e.id);
end;
$$;

-- Emisión 'enviando' bloqueada (interna).
create function public._facturacion_enviando(p_id bigint)
returns public.facturacion_emisiones
language plpgsql
security definer
set search_path = ''
as $$
declare
  e public.facturacion_emisiones;
begin
  select * into e from public.facturacion_emisiones where id = p_id for update;
  if e.id is null then
    raise exception 'La emisión N° % no existe', p_id using errcode = '22023';
  end if;
  if e.estado <> 'enviando' then
    raise exception 'La emisión N° % no se está enviando (está %)', e.id, replace(e.estado, '_', ' ')
      using errcode = 'P0001';
  end if;
  return e;
end;
$$;

create function public._facturacion_registrar_numero(p_id bigint, p_numero bigint, p_fecha date)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e public.facturacion_emisiones := public._facturacion_enviando(p_id);
begin
  if e.numero is not null then
    raise exception 'La emisión N° % ya tiene registrado el número %: reconciliala con ARCA antes de pedir otro',
      e.id, public._facturacion_numero_texto(e.pto_vta, e.numero) using errcode = 'P0001';
  end if;
  if p_numero is null or p_numero not between 1 and 99999999 then
    raise exception 'El número de comprobante no es válido' using errcode = '22023';
  end if;
  if p_fecha is null then
    raise exception 'Falta la fecha del comprobante' using errcode = '22023';
  end if;
  if abs(p_fecha - public.fecha_local(now())) > 10 then
    raise exception 'La fecha del comprobante tiene que estar dentro de los 10 días de hoy' using errcode = '22023';
  end if;
  begin
    update public.facturacion_emisiones
    set numero = p_numero, fecha = p_fecha, actualizado_en = now()
    where id = e.id;
  exception when unique_violation then
    raise exception 'El número % ya es de otra emisión de este punto de venta y tipo: revisá el historial',
      public._facturacion_numero_texto(e.pto_vta, p_numero) using errcode = 'P0001';
  end;
  return public._facturacion_emision(e.id);
end;
$$;

create function public._facturacion_autorizar(
  p_id bigint, p_numero bigint, p_fecha date, p_cae text, p_cae_vto date,
  p_observaciones jsonb default '[]'
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e        public.facturacion_emisiones := public._facturacion_enviando(p_id);
  v_venta  public.ventas;
  v_n      integer;
  v_i      integer := 0;
  v_acum   numeric(12,2) := 0;
  v_neto   numeric(12,2);
begin
  if e.numero is null then
    raise exception 'Registrá el número de la emisión N° % antes de autorizarla', e.id using errcode = 'P0001';
  end if;
  if p_numero is distinct from e.numero then
    raise exception 'El número autorizado (%) no es el registrado (%) para la emisión N° %',
      p_numero, e.numero, e.id using errcode = 'P0001';
  end if;
  if p_fecha is null then
    raise exception 'Falta la fecha del comprobante' using errcode = '22023';
  end if;
  if p_cae is null or p_cae !~ '^\d{14}$' then
    raise exception 'El CAE tiene que tener 14 números' using errcode = '22023';
  end if;
  if p_cae_vto is null then
    raise exception 'Falta el vencimiento del CAE' using errcode = '22023';
  end if;
  if p_observaciones is not null and jsonb_typeof(p_observaciones) <> 'array' then
    raise exception 'Las observaciones de ARCA tienen que ser una lista' using errcode = '22023';
  end if;

  if e.tipo = 'factura' and not e.prueba then
    -- Cada venta guarda su parte; la última (mayor precio, a igual precio mayor número) absorbe el
    -- redondeo: las partes suman exacto el neto y el IVA de la factura. Una venta anulada mientras
    -- se enviaba queda facturada igual (ARCA ya la autorizó) y pasa a "NC pendiente".
    v_n := cardinality(e.venta_ids);
    for v_venta in
      select * from public.ventas where id = any (e.venta_ids) order by precio, id for update
    loop
      v_i := v_i + 1;
      if v_venta.factura_cae is not null then
        raise exception 'La venta N° % ya tiene otra factura (CAE %)', v_venta.id, v_venta.factura_cae
          using errcode = 'P0001';
      end if;
      v_neto := case when v_i = v_n then e.neto - v_acum else round(v_venta.precio / 1.21, 2) end;
      v_acum := v_acum + v_neto;
      update public.ventas set
        factura_tipo = e.cbte_tipo, factura_pto_vta = e.pto_vta, factura_numero = p_numero,
        factura_cae = p_cae, factura_cae_vto = p_cae_vto, factura_fecha = p_fecha,
        factura_cliente_id = e.cliente_id, factura_neto = v_neto, factura_iva = v_venta.precio - v_neto,
        facturado_at = now(), factura_emision_id = e.id
      where id = v_venta.id;
    end loop;
    if v_i <> v_n then
      raise exception 'Faltan ventas de la emisión N° %', e.id using errcode = 'P0001';
    end if;
  elsif e.tipo = 'nota_credito' then
    select * into v_venta from public.ventas where id = e.venta_ids[1] for update;
    if v_venta.nc_cae is not null then
      raise exception 'La venta N° % ya tiene otra nota de crédito (CAE %)', v_venta.id, v_venta.nc_cae
        using errcode = 'P0001';
    end if;
    update public.ventas set
      nc_tipo = e.cbte_tipo, nc_pto_vta = e.pto_vta, nc_numero = p_numero, nc_cae = p_cae,
      nc_cae_vto = p_cae_vto, nc_fecha = p_fecha, nc_neto = e.neto, nc_iva = e.iva, nc_at = now(),
      nc_emision_id = e.id
    where id = v_venta.id;
  end if;

  update public.facturacion_emisiones set
    estado = 'autorizada', fecha = p_fecha, cae = p_cae, cae_vto = p_cae_vto,
    observaciones = coalesce(p_observaciones, '[]'), errores = '[]', mensaje = null,
    enviando_desde = null, actualizado_en = now()
  where id = e.id;
  return public._facturacion_emision(e.id);
end;
$$;

create function public._facturacion_rechazar(
  p_id bigint, p_errores jsonb, p_observaciones jsonb, p_mensaje text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e public.facturacion_emisiones := public._facturacion_enviando(p_id);
begin
  if (p_errores is not null and jsonb_typeof(p_errores) <> 'array')
     or (p_observaciones is not null and jsonb_typeof(p_observaciones) <> 'array') then
    raise exception 'Los errores y observaciones de ARCA tienen que ser listas' using errcode = '22023';
  end if;
  update public.facturacion_emisiones set
    estado = 'rechazada', numero = null, fecha = null, enviando_desde = null,
    errores = coalesce(p_errores, '[]'), observaciones = coalesce(p_observaciones, '[]'),
    mensaje = left(public._facturacion_texto(p_mensaje), 2000), actualizado_en = now()
  where id = e.id;
  return public._facturacion_emision(e.id);
end;
$$;

create function public._facturacion_sin_respuesta(p_id bigint, p_mensaje text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e public.facturacion_emisiones := public._facturacion_enviando(p_id);
begin
  update public.facturacion_emisiones set
    estado = case when numero is null then 'preparada' else 'a_confirmar' end,
    fecha = case when numero is null then null else fecha end,
    enviando_desde = null,
    mensaje = left(public._facturacion_texto(p_mensaje), 2000), actualizado_en = now()
  where id = e.id;
  return public._facturacion_emision(e.id);
end;
$$;

create function public._facturacion_descartar_numero(p_id bigint)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e public.facturacion_emisiones;
begin
  select * into e from public.facturacion_emisiones where id = p_id for update;
  if e.id is null then
    raise exception 'La emisión N° % no existe', p_id using errcode = '22023';
  end if;
  if e.estado not in ('enviando', 'a_confirmar') then
    raise exception 'La emisión N° % no está en curso (está %)', e.id, replace(e.estado, '_', ' ')
      using errcode = 'P0001';
  end if;
  if e.numero is null then
    raise exception 'La emisión N° % no tiene un número para descartar', e.id using errcode = 'P0001';
  end if;
  update public.facturacion_emisiones set
    estado = 'enviando', numero = null, fecha = null,
    enviando_desde = coalesce(enviando_desde, now()), actualizado_en = now()
  where id = e.id;
  return public._facturacion_emision(e.id);
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Tutorial y verificación
-- -----------------------------------------------------------------------------------------------------
create function public._facturacion_tutorial_leer(p_usuario_id uuid)
returns table (paso integer, hechos jsonb, terminado boolean, actualizado_en timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  perform public._facturacion_usuario(p_usuario_id);
  return query
    select coalesce(t.paso, 0), coalesce(t.hechos, '{}'::jsonb), coalesce(t.terminado, false),
           t.actualizado_en
    from (select 1) uno
    left join public.facturacion_tutorial t on t.usuario_id = p_usuario_id;
end;
$$;

create function public._facturacion_tutorial_guardar(
  p_usuario_id uuid, p_paso integer, p_hechos jsonb, p_terminado boolean
)
returns table (paso integer, hechos jsonb, terminado boolean, actualizado_en timestamptz)
language plpgsql
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  perform public._facturacion_usuario(p_usuario_id);
  if p_paso is null or p_paso not between 0 and 1000 then
    raise exception 'El paso del tutorial no es válido' using errcode = '22023';
  end if;
  if p_hechos is null or jsonb_typeof(p_hechos) <> 'object' then
    raise exception 'La lista de verificación del tutorial no es válida' using errcode = '22023';
  end if;
  if octet_length(p_hechos::text) > 20000 then
    raise exception 'La lista de verificación del tutorial es demasiado grande' using errcode = '22023';
  end if;
  insert into public.facturacion_tutorial as t (usuario_id, paso, hechos, terminado, actualizado_en)
  values (p_usuario_id, p_paso, p_hechos, coalesce(p_terminado, false), now())
  on conflict (usuario_id) do update
    set paso = excluded.paso, hechos = excluded.hechos, terminado = excluded.terminado,
        actualizado_en = now();
  return query select * from public._facturacion_tutorial_leer(p_usuario_id);
end;
$$;

create function public._facturacion_estado_base()
returns table (
  ventas_sin_facturar bigint, total_sin_facturar numeric, nc_pendientes bigint,
  emisiones_en_curso bigint, configuracion_completa boolean, faltan text[], ambiente text
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    (select count(*) from public.ventas v
     where v.factura_cae is null and not v.anulada and v.turno_id is not null and v.precio > 0),
    (select coalesce(sum(v.precio), 0)::numeric(14,2) from public.ventas v
     where v.factura_cae is null and not v.anulada and v.turno_id is not null and v.precio > 0),
    (select count(*) from public.ventas v
     where v.anulada and v.factura_cae is not null and v.nc_cae is null),
    (select count(*) from public.facturacion_emisiones e where e.estado in ('enviando', 'a_confirmar')),
    cardinality(public._facturacion_config_faltan(c)) = 0,
    public._facturacion_config_faltan(c),
    c.ambiente
  from public.facturacion_configuracion c
  where c.id
$$;

-- -----------------------------------------------------------------------------------------------------
-- Privilegios: nada para los clientes; las RPC, solo para la service_role (app Facturacion/).
-- -----------------------------------------------------------------------------------------------------
revoke all on function
  public._facturacion_texto(text),
  public._facturacion_numero_texto(integer, bigint),
  public._facturacion_clase(smallint),
  public._facturacion_condicion_nombre(smallint),
  public._facturacion_entero(text, text),
  public._facturacion_fecha(text, text),
  public._facturacion_config_faltan(public.facturacion_configuracion),
  public._facturacion_config_lista(),
  public._facturacion_en_curso_de_venta(bigint, text, bigint),
  public._facturacion_enviando(bigint),
  public._facturacion_usuario(uuid),
  public._facturacion_config(),
  public._facturacion_guardar_config(jsonb, uuid),
  public._facturacion_cambiar_ambiente(text, text, uuid),
  public._facturacion_vendedores(),
  public._facturacion_ventas(text, date, date, uuid, bigint, integer),
  public._facturacion_total_seleccion(bigint[]),
  public._facturacion_clientes(text, bigint, integer),
  public._facturacion_guardar_cliente(bigint, jsonb, uuid),
  public._facturacion_emision(bigint),
  public._facturacion_emisiones(text, bigint, integer),
  public._facturacion_preparar(bigint[], bigint, text, uuid),
  public._facturacion_preparar_nc(bigint, uuid),
  public._facturacion_preparar_prueba(text, jsonb, uuid),
  public._facturacion_tomar(bigint, uuid),
  public._facturacion_registrar_numero(bigint, bigint, date),
  public._facturacion_autorizar(bigint, bigint, date, text, date, jsonb),
  public._facturacion_rechazar(bigint, jsonb, jsonb, text),
  public._facturacion_sin_respuesta(bigint, text),
  public._facturacion_descartar_numero(bigint),
  public._facturacion_tutorial_leer(uuid),
  public._facturacion_tutorial_guardar(uuid, integer, jsonb, boolean),
  public._facturacion_estado_base()
from public, anon, authenticated;

-- Las auxiliares, ni siquiera la service_role (el local se la da por defecto; la nube no).
revoke all on function
  public._facturacion_texto(text),
  public._facturacion_numero_texto(integer, bigint),
  public._facturacion_clase(smallint),
  public._facturacion_condicion_nombre(smallint),
  public._facturacion_entero(text, text),
  public._facturacion_fecha(text, text),
  public._facturacion_config_faltan(public.facturacion_configuracion),
  public._facturacion_config_lista(),
  public._facturacion_en_curso_de_venta(bigint, text, bigint),
  public._facturacion_enviando(bigint)
from service_role;

grant execute on function
  public._facturacion_usuario(uuid),
  public._facturacion_config(),
  public._facturacion_guardar_config(jsonb, uuid),
  public._facturacion_cambiar_ambiente(text, text, uuid),
  public._facturacion_vendedores(),
  public._facturacion_ventas(text, date, date, uuid, bigint, integer),
  public._facturacion_total_seleccion(bigint[]),
  public._facturacion_clientes(text, bigint, integer),
  public._facturacion_guardar_cliente(bigint, jsonb, uuid),
  public._facturacion_emision(bigint),
  public._facturacion_emisiones(text, bigint, integer),
  public._facturacion_preparar(bigint[], bigint, text, uuid),
  public._facturacion_preparar_nc(bigint, uuid),
  public._facturacion_preparar_prueba(text, jsonb, uuid),
  public._facturacion_tomar(bigint, uuid),
  public._facturacion_registrar_numero(bigint, bigint, date),
  public._facturacion_autorizar(bigint, bigint, date, text, date, jsonb),
  public._facturacion_rechazar(bigint, jsonb, jsonb, text),
  public._facturacion_sin_respuesta(bigint, text),
  public._facturacion_descartar_numero(bigint),
  public._facturacion_tutorial_leer(uuid),
  public._facturacion_tutorial_guardar(uuid, integer, jsonb, boolean),
  public._facturacion_estado_base()
to service_role;

-- ---------------------------------------------------------------------
-- 20261210000061_facturacion_correcciones.sql
-- ---------------------------------------------------------------------
-- Facturación: correcciones de la revisión y la auditoría de seguridad (2026-12-10) sobre la migración 60
-- (que puede estar aplicada en la nube: no se edita).
--
-- 1. Solo un ADMIN configura (emitir facturas y NC sigue siendo de cualquier facturador habilitado y
--    activo): `_facturacion_guardar_config` y `_facturacion_cambiar_ambiente` exigen rol admin del
--    p_usuario_id (42501 "Solo un administrador puede cambiar la configuración de facturación").
--    `_facturacion_exigir_admin(p_usuario_id)` (service_role) para que el servidor lo pida antes de
--    generar/subir certificados y descargar la clave. Tabla de auditoría `facturacion_auditoria`
--    (RLS, sin grants) que escribe `_facturacion_auditar(p_usuario_id, p_accion, p_ambiente)`
--    (service_role; exige admin). `_facturacion_cambiar_ambiente` se audita sola.
-- 2. Nunca dos CAE tras descartar un número: `facturacion_emisiones.numero_registrado_en` (lo llena
--    `_facturacion_registrar_numero`); `_facturacion_descartar_numero` rechaza si pasaron menos de
--    5 minutos (ARCA puede estar procesando todavía ese número). `_facturacion_rechazar` no cambia de
--    regla (solo limpia también `numero_registrado_en`): una emisión rechazada después de descartar un
--    número la resuelve el servidor volviendo a consultar ARCA.
-- 3. Cambiar CUIT o punto de venta cancela las emisiones 'preparada' (como cambiar el ambiente).
-- 4. Orden de bloqueo único en las RPC que escriben emisiones: 1) configuración, 2) ventas (por id),
--    3) emisiones. `_facturacion_tomar` lo cumple ahora (antes bloqueaba la emisión y después la
--    configuración y las ventas: abrazo mortal con `_facturacion_cambiar_ambiente` y con
--    `_facturacion_preparar`).
-- 5. `_facturacion_emisiones` devuelve también `enviando_desde` y `numero_registrado_en` (al final);
--    EmisionJSON (`_facturacion_emision`) también los trae.
-- 6. Sin caracteres de control en los textos de `facturacion_clientes` y `facturacion_configuracion`:
--    `_facturacion_texto` los cambia por un espacio (y después junta los espacios como siempre), así
--    un salto de línea pegado en la razón social no rompe el ticket ni el XML de ARCA; los CHECK
--    `*_sin_control` son la garantía en la tabla. El email se rechaza con el mensaje de siempre.
--    Las filas existentes se normalizan antes de agregar los CHECK.
-- 7. `agente_url` solo `http://localhost:<puerto>` o `http://127.0.0.1:<puerto>` (1–65535; la barra
--    final se quita). Una dirección guardada que no cumpla se borra (hay que volver a cargarla).
-- 8. service_role sin TRUNCATE, REFERENCES ni TRIGGER sobre las tablas facturacion_*.
--
-- =====================================================================================================
-- CONTRATO (cambios respecto de la migración 60)
--   _facturacion_exigir_admin(p_usuario_id uuid) → void
--       42501 "Tu usuario no existe o está desactivado…" (de _facturacion_usuario) o
--       42501 "Solo un administrador puede cambiar la configuración de facturación".
--   _facturacion_auditar(p_usuario_id uuid, p_accion text, p_ambiente text) → facturacion_auditoria
--       (id, usuario_id, accion, ambiente, creado_en). Exige admin. p_accion: 'descargar_clave' |
--       'generar_clave' | 'subir_certificado' (22023 si no; 'cambiar_ambiente' lo registra
--       _facturacion_cambiar_ambiente). p_ambiente: 'homologacion' | 'produccion' (22023 si no).
--   _facturacion_guardar_config(p_datos jsonb, p_usuario_id uuid) → jsonb   (misma firma)
--       Exige admin. Si cambia CUIT o punto de venta, cancela las 'preparada' (mensaje "Se canceló
--       porque cambió el CUIT o el punto de venta"). agente_url: http://localhost:<puerto> o
--       http://127.0.0.1:<puerto> (22023 si no).
--   _facturacion_cambiar_ambiente(p_ambiente text, p_confirmacion text, p_usuario_id uuid) → jsonb
--       (misma firma) Exige admin. Si cambia el ambiente, deja una fila 'cambiar_ambiente' en la
--       auditoría (con el ambiente nuevo).
--   _facturacion_registrar_numero(p_id, p_numero, p_fecha) → jsonb   (misma firma) guarda
--       numero_registrado_en = now().
--   _facturacion_descartar_numero(p_id bigint) → jsonb   (misma firma)
--       P0001 "ARCA puede estar procesando todavía el comprobante N° 00003-00000012: reintentá en unos
--       minutos" si pasaron menos de 5 minutos desde numero_registrado_en. La emisión no cambia (el
--       servidor la deja a confirmar con _facturacion_sin_respuesta y la reconcilia más tarde).
--   _facturacion_emisiones(p_estado, p_cursor, p_limite) → setof (… las de la 60 …, enviando_desde
--       timestamptz, numero_registrado_en timestamptz)
--   EmisionJSON: + enviando_desde, numero_registrado_en.
--   _facturacion_guardar_cliente (misma firma): un email con caracteres de control → 22023 "El email del
--       cliente no es válido"; nombre y domicilio se limpian con _facturacion_texto.
--   _facturacion_tomar (misma firma): mismo comportamiento; solo cambia el orden de bloqueo.
-- =====================================================================================================

-- -----------------------------------------------------------------------------------------------------
-- 6. Textos sin caracteres de control
-- -----------------------------------------------------------------------------------------------------
-- Texto libre: caracteres de control → espacio; sin espacios de más; vacío = NULL.
create or replace function public._facturacion_texto(p_valor text)
returns text
language sql
immutable
set search_path = ''
as $$
  select nullif(btrim(regexp_replace(regexp_replace(p_valor, '[[:cntrl:]]', ' ', 'g'), '\s+', ' ', 'g')), '')
$$;

-- Filas existentes (antes de los CHECK).
update public.facturacion_clientes set
  nombre = coalesce(public._facturacion_texto(nombre), 'Sin nombre'),
  domicilio = public._facturacion_texto(domicilio),
  email = case
    when regexp_replace(email, '[[:cntrl:]]', '', 'g') ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'
      then regexp_replace(email, '[[:cntrl:]]', '', 'g')
  end
where coalesce(nombre, '') || coalesce(domicilio, '') || coalesce(email, '') ~ '[[:cntrl:]]';

update public.facturacion_configuracion set
  razon_social = public._facturacion_texto(razon_social),
  domicilio = public._facturacion_texto(domicilio),
  iibb = public._facturacion_texto(iibb),
  condicion_iva = coalesce(public._facturacion_texto(condicion_iva), 'IVA Responsable Inscripto'),
  impresora_nombre = public._facturacion_texto(impresora_nombre),
  logo = regexp_replace(logo, '[[:cntrl:]]', '', 'g'),
  -- 7. Solo el agente de esta misma PC; lo que no cumpla se borra.
  agente_url = case
    when lower(agente_url) ~ '^http://(localhost|127\.0\.0\.1):[1-9][0-9]{0,4}/?$'
         and substring(lower(agente_url) from ':([0-9]+)/?$')::numeric <= 65535
      then rtrim(lower(agente_url), '/')
  end
where id;

alter table public.facturacion_clientes
  add constraint facturacion_clientes_sin_control check (
    coalesce(nombre, '') || coalesce(domicilio, '') || coalesce(email, '') !~ '[[:cntrl:]]');

alter table public.facturacion_configuracion
  add constraint facturacion_configuracion_sin_control check (
    coalesce(cuit, '') || coalesce(razon_social, '') || coalesce(domicilio, '') || coalesce(iibb, '')
    || coalesce(condicion_iva, '') || coalesce(logo, '') || coalesce(agente_url, '')
    || coalesce(impresora_nombre, '') !~ '[[:cntrl:]]'),
  drop constraint facturacion_configuracion_agente_url_check,
  add constraint facturacion_configuracion_agente_url_check check (
    agente_url ~ '^http://(localhost|127\.0\.0\.1):[1-9][0-9]{0,4}$'
    and substring(agente_url from ':([0-9]+)$')::numeric <= 65535);

-- Clientes: el email con caracteres de control se rechaza con el mensaje de siempre (el resto de los
-- textos pasa por _facturacion_texto).
create or replace function public._facturacion_guardar_cliente(p_id bigint, p_datos jsonb, p_usuario_id uuid)
returns public.facturacion_clientes
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_c     public.facturacion_clientes;
  v_clave text;
  v_otro  public.facturacion_clientes;
  v_nro   text;
  v_num   bigint;
begin
  perform public._facturacion_usuario(p_usuario_id);
  if p_datos is null or jsonb_typeof(p_datos) <> 'object' then
    raise exception 'Faltan los datos del cliente' using errcode = '22023';
  end if;
  select k into v_clave from jsonb_object_keys(p_datos) k
  where k not in ('nombre', 'doc_tipo', 'doc_nro', 'condicion_iva_id', 'domicilio', 'email', 'activo')
  limit 1;
  if v_clave is not null then
    raise exception 'Dato del cliente desconocido: %', v_clave using errcode = '22023';
  end if;

  if p_id is not null then
    select * into v_c from public.facturacion_clientes where id = p_id for update;
    if v_c.id is null then
      raise exception 'El cliente no existe' using errcode = '22023';
    end if;
  else
    v_c.activo := true;
  end if;

  if p_id is null or p_datos ? 'nombre' then
    v_c.nombre := public._facturacion_texto(p_datos ->> 'nombre');
    if v_c.nombre is null then
      raise exception 'Ingresá el nombre o la razón social del cliente' using errcode = '22023';
    end if;
    if char_length(v_c.nombre) > 200 then
      raise exception 'El nombre del cliente no puede superar los 200 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_id is null or p_datos ? 'doc_tipo' then
    v_num := public._facturacion_entero(p_datos ->> 'doc_tipo',
      'Elegí el tipo de documento del cliente: CUIT o DNI');
    if v_num is null or v_num not in (80, 96) then
      raise exception 'Elegí el tipo de documento del cliente: CUIT o DNI' using errcode = '22023';
    end if;
    v_c.doc_tipo := v_num;
  end if;
  if p_id is null or p_datos ? 'doc_nro' then
    v_nro := nullif(regexp_replace(coalesce(p_datos ->> 'doc_nro', ''), '[\s.\-/]', '', 'g'), '');
    if v_nro is null then
      raise exception 'Ingresá el número de documento del cliente' using errcode = '22023';
    end if;
    if v_nro !~ '^\d{1,11}$' then
      raise exception 'El número de documento solo lleva números' using errcode = '22023';
    end if;
    v_c.doc_nro := v_nro::bigint;
  end if;
  if v_c.doc_tipo = 80 and not public.cuit_valido(lpad(v_c.doc_nro::text, 11, '0')) then
    raise exception 'El CUIT del cliente no es válido: revisá los 11 números' using errcode = '22023';
  end if;
  if v_c.doc_tipo = 96 and v_c.doc_nro not between 1000000 and 99999999 then
    raise exception 'El DNI del cliente no es válido: tiene que tener 7 u 8 números' using errcode = '22023';
  end if;
  if p_id is null or p_datos ? 'condicion_iva_id' then
    v_num := public._facturacion_entero(p_datos ->> 'condicion_iva_id',
      'Elegí la condición frente al IVA del cliente');
    if v_num is null or v_num not in (1, 4, 5, 6, 13, 15, 16) then
      raise exception 'Elegí la condición frente al IVA del cliente' using errcode = '22023';
    end if;
    v_c.condicion_iva_id := v_num;
  end if;
  if v_c.doc_tipo = 96 and v_c.condicion_iva_id <> 5 then
    raise exception 'Con DNI solo se carga un consumidor final: para otra condición frente al IVA ingresá el CUIT'
      using errcode = '22023';
  end if;
  if p_datos ? 'domicilio' then
    v_c.domicilio := public._facturacion_texto(p_datos ->> 'domicilio');
    if char_length(v_c.domicilio) > 300 then
      raise exception 'El domicilio no puede superar los 300 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'email' then
    v_c.email := lower(nullif(btrim(coalesce(p_datos ->> 'email', '')), ''));
    if v_c.email is not null
       and (char_length(v_c.email) > 200 or v_c.email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'
            or v_c.email ~ '[[:cntrl:]]') then
      raise exception 'El email del cliente no es válido' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'activo' then
    if jsonb_typeof(p_datos -> 'activo') <> 'boolean' then
      raise exception 'Indicá si el cliente está activo (sí o no)' using errcode = '22023';
    end if;
    v_c.activo := (p_datos ->> 'activo')::boolean;
  end if;

  select * into v_otro from public.facturacion_clientes
  where doc_tipo = v_c.doc_tipo and doc_nro = v_c.doc_nro and id is distinct from v_c.id;
  if v_otro.id is not null then
    raise exception 'Ya hay un cliente con ese % : «%»',
      case v_c.doc_tipo when 80 then 'CUIT' else 'DNI' end, v_otro.nombre using errcode = 'P0001';
  end if;

  if p_id is null then
    insert into public.facturacion_clientes (nombre, doc_tipo, doc_nro, condicion_iva_id, domicilio,
      email, activo, actualizado_por)
    values (v_c.nombre, v_c.doc_tipo, v_c.doc_nro, v_c.condicion_iva_id, v_c.domicilio, v_c.email,
      v_c.activo, p_usuario_id)
    returning * into v_c;
  else
    update public.facturacion_clientes set
      nombre = v_c.nombre, doc_tipo = v_c.doc_tipo, doc_nro = v_c.doc_nro,
      condicion_iva_id = v_c.condicion_iva_id, domicilio = v_c.domicilio, email = v_c.email,
      activo = v_c.activo, actualizado_en = now(), actualizado_por = p_usuario_id
    where id = p_id
    returning * into v_c;
  end if;
  return v_c;
exception when unique_violation then
  raise exception 'Ya hay un cliente con ese documento' using errcode = 'P0001';
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- 1. Auditoría y administración
-- -----------------------------------------------------------------------------------------------------
create table public.facturacion_auditoria (
  id         bigint generated always as identity primary key,
  usuario_id uuid not null references public.perfiles (id),
  accion     text not null
               check (accion in ('descargar_clave', 'generar_clave', 'subir_certificado', 'cambiar_ambiente')),
  ambiente   text not null check (ambiente in ('homologacion', 'produccion')),
  creado_en  timestamptz not null default now()
);
alter table public.facturacion_auditoria enable row level security;
-- Sin políticas ni grants: solo la escriben _facturacion_auditar y _facturacion_cambiar_ambiente.
revoke all on table public.facturacion_auditoria from public, anon, authenticated, service_role;

create function public._facturacion_exigir_admin(p_usuario_id uuid)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if (select u.rol from public._facturacion_usuario(p_usuario_id) u) is distinct from 'admin' then
    raise exception 'Solo un administrador puede cambiar la configuración de facturación'
      using errcode = '42501';
  end if;
end;
$$;

create function public._facturacion_auditar(p_usuario_id uuid, p_accion text, p_ambiente text)
returns public.facturacion_auditoria
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_fila public.facturacion_auditoria;
begin
  perform public._facturacion_exigir_admin(p_usuario_id);
  if p_accion = 'cambiar_ambiente' then
    raise exception 'El cambio de ambiente lo registra solo «Pasar a producción» / «Volver a homologación»'
      using errcode = '22023';
  end if;
  if p_accion is null or p_accion not in ('descargar_clave', 'generar_clave', 'subir_certificado') then
    raise exception 'Acción de auditoría desconocida: %', coalesce(p_accion, '(vacía)') using errcode = '22023';
  end if;
  if p_ambiente is null or p_ambiente not in ('homologacion', 'produccion') then
    raise exception 'Elegí el ambiente: homologación (pruebas) o producción' using errcode = '22023';
  end if;
  insert into public.facturacion_auditoria (usuario_id, accion, ambiente)
  values (p_usuario_id, p_accion, p_ambiente)
  returning * into v_fila;
  return v_fila;
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- 2. Momento en que se registró el número
-- -----------------------------------------------------------------------------------------------------
alter table public.facturacion_emisiones add column numero_registrado_en timestamptz;
update public.facturacion_emisiones set numero_registrado_en = actualizado_en where numero is not null;
alter table public.facturacion_emisiones
  add constraint facturacion_emisiones_numero_registrado check ((numero is null) = (numero_registrado_en is null));

-- -----------------------------------------------------------------------------------------------------
-- Configuración (1, 3, 4, 7)
-- -----------------------------------------------------------------------------------------------------
create or replace function public._facturacion_guardar_config(p_datos jsonb, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_c        public.facturacion_configuracion;
  v_antes    public.facturacion_configuracion;
  v_clave    text;
  v_texto    text;
  v_numero   numeric;
  v_en_curso bigint;
begin
  perform public._facturacion_exigir_admin(p_usuario_id);
  if p_datos is null or jsonb_typeof(p_datos) <> 'object' then
    raise exception 'Faltan los datos de la configuración' using errcode = '22023';
  end if;
  if p_datos ? 'ambiente' then
    raise exception 'El ambiente no se cambia desde acá: usá «Pasar a producción» o «Volver a homologación»'
      using errcode = '22023';
  end if;
  select k into v_clave from jsonb_object_keys(p_datos) k
  where k not in ('cuit', 'razon_social', 'domicilio', 'iibb', 'inicio_actividades', 'condicion_iva',
                  'punto_venta', 'papel_mm', 'logo', 'impresora_modo', 'agente_url',
                  'impresora_nombre', 'tope_identificacion')
  limit 1;
  if v_clave is not null then
    raise exception 'Dato de configuración desconocido: %', v_clave using errcode = '22023';
  end if;

  -- Orden de bloqueo: primero la configuración, después las emisiones.
  select * into v_c from public.facturacion_configuracion where id for update;
  v_antes := v_c;

  if p_datos ? 'cuit' then
    v_c.cuit := nullif(regexp_replace(coalesce(p_datos ->> 'cuit', ''), '\D', '', 'g'), '');
    if v_c.cuit is not null and not public.cuit_valido(v_c.cuit) then
      raise exception 'El CUIT del emisor no es válido: revisá los 11 números' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'razon_social' then
    v_c.razon_social := public._facturacion_texto(p_datos ->> 'razon_social');
    if char_length(v_c.razon_social) > 200 then
      raise exception 'La razón social no puede superar los 200 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'domicilio' then
    v_c.domicilio := public._facturacion_texto(p_datos ->> 'domicilio');
    if char_length(v_c.domicilio) > 300 then
      raise exception 'El domicilio no puede superar los 300 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'iibb' then
    v_c.iibb := public._facturacion_texto(p_datos ->> 'iibb');
    if char_length(v_c.iibb) > 50 then
      raise exception 'Ingresos Brutos no puede superar los 50 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'inicio_actividades' then
    v_c.inicio_actividades := public._facturacion_fecha(p_datos ->> 'inicio_actividades',
      'La fecha de inicio de actividades no es válida');
    if v_c.inicio_actividades > public.fecha_local(now()) then
      raise exception 'La fecha de inicio de actividades no puede ser futura' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'condicion_iva' then
    v_c.condicion_iva := public._facturacion_texto(p_datos ->> 'condicion_iva');
    if v_c.condicion_iva is null then
      raise exception 'Ingresá la condición frente al IVA del emisor' using errcode = '22023';
    end if;
    if char_length(v_c.condicion_iva) > 100 then
      raise exception 'La condición frente al IVA no puede superar los 100 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'punto_venta' then
    v_numero := public._facturacion_entero(p_datos ->> 'punto_venta',
      'El punto de venta tiene que ser un número entre 1 y 99998');
    if v_numero is not null and v_numero not between 1 and 99998 then
      raise exception 'El punto de venta tiene que ser un número entre 1 y 99998' using errcode = '22023';
    end if;
    v_c.punto_venta := v_numero;
  end if;
  if p_datos ? 'papel_mm' then
    v_numero := public._facturacion_entero(p_datos ->> 'papel_mm', 'El papel tiene que ser de 58 u 80 mm');
    if v_numero is null or v_numero not in (58, 80) then
      raise exception 'El papel tiene que ser de 58 u 80 mm' using errcode = '22023';
    end if;
    v_c.papel_mm := v_numero;
  end if;
  if p_datos ? 'logo' then
    v_texto := nullif(btrim(coalesce(p_datos ->> 'logo', '')), '');
    if v_texto is not null then
      if char_length(v_texto) > 300000 then
        raise exception 'El logo es demasiado grande: usá una imagen más chica (hasta unos 200 KB)'
          using errcode = '22023';
      end if;
      if v_texto !~ '^data:image/(png|jpeg|gif|webp|svg\+xml);base64,[A-Za-z0-9+/=]+$' then
        raise exception 'El logo tiene que ser una imagen PNG, JPG, GIF, WEBP o SVG' using errcode = '22023';
      end if;
    end if;
    v_c.logo := v_texto;
  end if;
  if p_datos ? 'impresora_modo' then
    v_texto := p_datos ->> 'impresora_modo';
    if v_texto is null or v_texto not in ('navegador', 'agente') then
      raise exception 'Elegí cómo se imprime: desde el navegador o con el agente de impresión'
        using errcode = '22023';
    end if;
    v_c.impresora_modo := v_texto;
  end if;
  if p_datos ? 'agente_url' then
    -- Solo el agente de esta misma PC (nunca una dirección de la red ni de internet).
    v_texto := lower(nullif(btrim(coalesce(p_datos ->> 'agente_url', '')), ''));
    if v_texto is not null then
      if v_texto !~ '^http://(localhost|127\.0\.0\.1):[1-9][0-9]{0,4}/?$'
         or substring(v_texto from ':([0-9]+)/?$')::numeric > 65535 then
        raise exception 'La dirección del agente de impresión tiene que ser http://localhost:<puerto> o http://127.0.0.1:<puerto> (por ejemplo http://localhost:9100)'
          using errcode = '22023';
      end if;
      v_texto := rtrim(v_texto, '/');
    end if;
    v_c.agente_url := v_texto;
  end if;
  if p_datos ? 'impresora_nombre' then
    v_c.impresora_nombre := public._facturacion_texto(p_datos ->> 'impresora_nombre');
    if char_length(v_c.impresora_nombre) > 200 then
      raise exception 'El nombre de la impresora no puede superar los 200 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'tope_identificacion' then
    begin
      v_numero := (p_datos ->> 'tope_identificacion')::numeric;
    exception when others then
      raise exception 'El tope para identificar al consumidor final no es válido' using errcode = '22023';
    end;
    perform public._validar_monto(v_numero, 'El tope para identificar al consumidor final');
    v_c.tope_identificacion := v_numero;
  end if;

  -- CUIT y punto de venta fijan la numeración: no cambian con una emisión en curso, y lo preparado
  -- con los datos viejos se cancela (se prepara de nuevo).
  if (v_c.cuit, v_c.punto_venta) is distinct from (v_antes.cuit, v_antes.punto_venta) then
    select e.id into v_en_curso from public.facturacion_emisiones e
    where e.estado in ('enviando', 'a_confirmar') order by e.id limit 1 for update;
    if v_en_curso is not null then
      raise exception 'No se puede cambiar el CUIT ni el punto de venta mientras la emisión N° % está en curso: terminala o reconciliala primero',
        v_en_curso using errcode = 'P0001';
    end if;
    update public.facturacion_emisiones
    set estado = 'cancelada', mensaje = 'Se canceló porque cambió el CUIT o el punto de venta',
        actualizado_en = now(), actualizado_por = p_usuario_id
    where estado = 'preparada';
  end if;

  update public.facturacion_configuracion set
    cuit = v_c.cuit, razon_social = v_c.razon_social, domicilio = v_c.domicilio, iibb = v_c.iibb,
    inicio_actividades = v_c.inicio_actividades, condicion_iva = v_c.condicion_iva,
    punto_venta = v_c.punto_venta, papel_mm = v_c.papel_mm, logo = v_c.logo,
    impresora_modo = v_c.impresora_modo, agente_url = v_c.agente_url,
    impresora_nombre = v_c.impresora_nombre, tope_identificacion = v_c.tope_identificacion,
    actualizado_en = now(), actualizado_por = p_usuario_id
  where id;
  return public._facturacion_config();
end;
$$;

create or replace function public._facturacion_cambiar_ambiente(p_ambiente text, p_confirmacion text, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_c        public.facturacion_configuracion;
  v_en_curso bigint;
begin
  perform public._facturacion_exigir_admin(p_usuario_id);
  if p_ambiente is null or p_ambiente not in ('homologacion', 'produccion') then
    raise exception 'Elegí el ambiente: homologación (pruebas) o producción' using errcode = '22023';
  end if;
  -- Orden de bloqueo: 1) configuración, 2) emisiones (el mismo que _facturacion_tomar).
  select * into v_c from public.facturacion_configuracion where id for update;
  if v_c.ambiente = p_ambiente then
    return public._facturacion_config();
  end if;

  if p_ambiente = 'produccion' then
    if p_confirmacion is distinct from 'Las facturas tendrán validez fiscal' then
      raise exception 'Para pasar a producción confirmá escribiendo exactamente: Las facturas tendrán validez fiscal'
        using errcode = 'P0001';
    end if;
    if cardinality(public._facturacion_config_faltan(v_c)) > 0 then
      raise exception 'Completá la configuración del emisor antes de pasar a producción: falta %',
        array_to_string(public._facturacion_config_faltan(v_c), ', ') using errcode = 'P0001';
    end if;
  end if;

  select e.id into v_en_curso from public.facturacion_emisiones e
  where e.estado in ('enviando', 'a_confirmar') order by e.id limit 1 for update;
  if v_en_curso is not null then
    raise exception 'La emisión N° % está en curso: terminala o reconciliala antes de cambiar de ambiente',
      v_en_curso using errcode = 'P0001';
  end if;

  -- Lo preparado se arma de nuevo en el ambiente nuevo.
  update public.facturacion_emisiones
  set estado = 'cancelada', mensaje = 'Se cambió el ambiente de facturación: prepará la factura de nuevo',
      actualizado_en = now(), actualizado_por = p_usuario_id
  where estado = 'preparada';

  -- Al pasar a producción, lo facturado en homologación (sin validez fiscal) vuelve a quedar sin
  -- facturar. Las emisiones de homologación quedan en el historial.
  if p_ambiente = 'produccion' then
    update public.ventas v set
      factura_tipo = null, factura_pto_vta = null, factura_numero = null, factura_cae = null,
      factura_cae_vto = null, factura_fecha = null, factura_cliente_id = null, factura_neto = null,
      factura_iva = null, facturado_at = null, factura_emision_id = null,
      nc_tipo = null, nc_pto_vta = null, nc_numero = null, nc_cae = null, nc_cae_vto = null,
      nc_fecha = null, nc_neto = null, nc_iva = null, nc_at = null, nc_emision_id = null
    where v.factura_emision_id in (
      select e.id from public.facturacion_emisiones e where e.ambiente = 'homologacion');
  end if;

  update public.facturacion_configuracion
  set ambiente = p_ambiente, actualizado_en = now(), actualizado_por = p_usuario_id
  where id;

  insert into public.facturacion_auditoria (usuario_id, accion, ambiente)
  values (p_usuario_id, 'cambiar_ambiente', p_ambiente);
  return public._facturacion_config();
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Emitir (2, 4)
-- -----------------------------------------------------------------------------------------------------
create or replace function public._facturacion_tomar(p_emision_id bigint, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e           public.facturacion_emisiones;
  o           public.facturacion_emisiones;
  f           public.facturacion_emisiones;
  v_config    public.facturacion_configuracion;
  v_venta     public.ventas;
  v_venta_ids bigint[];
  v_en_curso  bigint;
begin
  perform public._facturacion_usuario(p_usuario_id);

  -- Orden de bloqueo (el de _facturacion_cambiar_ambiente, _facturacion_guardar_config y
  -- _facturacion_preparar): 1) configuración, 2) ventas por id, 3) emisiones. Las ventas de una
  -- emisión no cambian después de prepararla, así que se pueden leer antes de bloquearla.
  perform 1 from public.facturacion_configuracion where id for share;
  select x.venta_ids into v_venta_ids from public.facturacion_emisiones x where x.id = p_emision_id;
  perform 1 from public.ventas where id = any (coalesce(v_venta_ids, '{}')) order by id for update;
  select * into e from public.facturacion_emisiones where id = p_emision_id for update;

  if e.id is null then
    raise exception 'La emisión N° % no existe', p_emision_id using errcode = '22023';
  end if;
  if e.estado = 'autorizada' then
    raise exception 'La emisión N° % ya está autorizada (CAE %)', e.id, e.cae using errcode = 'P0001';
  end if;
  if e.estado = 'cancelada' then
    raise exception 'La emisión N° % está cancelada: prepará la factura de nuevo', e.id
      using errcode = 'P0001';
  end if;
  if e.estado = 'rechazada' then
    raise exception 'ARCA rechazó la emisión N° %: revisá el motivo y prepará la factura de nuevo', e.id
      using errcode = 'P0001';
  end if;
  if e.estado = 'enviando' and e.enviando_desde > now() - interval '10 minutes' then
    raise exception 'La emisión N° % se está enviando en este momento: esperá unos segundos', e.id
      using errcode = 'P0001';
  end if;

  v_config := public._facturacion_config_lista();

  if e.estado = 'preparada' then
    if e.prueba and v_config.ambiente <> 'homologacion' then
      raise exception 'Las facturas de prueba se emiten solo en homologación' using errcode = 'P0001';
    end if;
    if e.tipo = 'nota_credito' then
      select * into f from public.facturacion_emisiones where id = e.asociada_id;
      if (f.ambiente, f.cuit_emisor) is distinct from (v_config.ambiente, v_config.cuit) then
        raise exception 'La factura de esta nota de crédito se emitió en % con el CUIT %: la nota de crédito se emite con esa misma configuración',
          f.ambiente, f.cuit_emisor using errcode = 'P0001';
      end if;
    end if;
    -- Configuración vigente y foto del emisor.
    e.ambiente := v_config.ambiente;
    e.cuit_emisor := v_config.cuit;
    e.pto_vta := v_config.punto_venta;
    e.emisor_razon_social := v_config.razon_social;
    e.emisor_domicilio := v_config.domicilio;
    e.emisor_iibb := v_config.iibb;
    e.emisor_inicio_actividades := v_config.inicio_actividades;
    e.emisor_condicion_iva := v_config.condicion_iva;

    -- Las ventas siguen como cuando se preparó (ya están bloqueadas).
    for v_venta in
      select * from public.ventas where id = any (e.venta_ids) order by id for update
    loop
      if e.tipo = 'factura' then
        if v_venta.factura_cae is not null then
          raise exception 'La venta N° % ya está facturada: prepará la factura de nuevo sin ella', v_venta.id
            using errcode = 'P0001';
        end if;
        if v_venta.anulada then
          raise exception 'La venta N° % se anuló: prepará la factura de nuevo sin ella', v_venta.id
            using errcode = 'P0001';
        end if;
      elsif v_venta.nc_cae is not null then
        raise exception 'La venta N° % ya tiene su nota de crédito', v_venta.id using errcode = 'P0001';
      end if;
      v_en_curso := public._facturacion_en_curso_de_venta(v_venta.id, e.tipo, e.id);
      if v_en_curso is not null then
        raise exception 'La venta N° % ya se está facturando en la emisión N° %', v_venta.id, v_en_curso
          using errcode = 'P0001';
      end if;
    end loop;
  elsif (e.ambiente, e.cuit_emisor) is distinct from (v_config.ambiente, v_config.cuit) then
    -- A confirmar (o envío cortado): se reconcilia con la configuración con la que se mandó.
    raise exception 'La emisión N° % quedó a confirmar en % con el CUIT %: volvé a esa configuración para reconciliarla',
      e.id, e.ambiente, e.cuit_emisor using errcode = 'P0001';
  end if;

  -- Otra emisión en curso del mismo punto de venta y tipo.
  for o in
    select * from public.facturacion_emisiones
    where id <> e.id and ambiente = e.ambiente and cuit_emisor = e.cuit_emisor and pto_vta = e.pto_vta
      and cbte_tipo = e.cbte_tipo and estado in ('enviando', 'a_confirmar')
    for update
  loop
    if o.estado = 'enviando' and o.numero is null and o.enviando_desde <= now() - interval '10 minutes' then
      -- Envío cortado antes de pedir número: no llegó nada a ARCA, vuelve a preparada.
      update public.facturacion_emisiones
      set estado = 'preparada', enviando_desde = null,
          mensaje = 'El envío se cortó antes de pedir el número: quedó preparada de nuevo',
          actualizado_en = now()
      where id = o.id;
    elsif o.estado = 'a_confirmar' or o.numero is not null then
      raise exception 'La emisión N° % (% %) quedó a confirmar con ARCA: reconciliala primero (hasta confirmarla no se puede emitir otra del mismo tipo)',
        o.id, case o.tipo when 'factura' then 'Factura' else 'Nota de crédito' end
          || ' ' || public._facturacion_clase(o.cbte_tipo),
        public._facturacion_numero_texto(o.pto_vta, o.numero) using errcode = 'P0001';
    else
      raise exception 'Hay otra emisión del mismo tipo enviándose (N° %): probá de nuevo en unos segundos', o.id
        using errcode = 'P0001';
    end if;
  end loop;

  begin
    update public.facturacion_emisiones set
      ambiente = e.ambiente, cuit_emisor = e.cuit_emisor, pto_vta = e.pto_vta,
      emisor_razon_social = e.emisor_razon_social, emisor_domicilio = e.emisor_domicilio,
      emisor_iibb = e.emisor_iibb, emisor_inicio_actividades = e.emisor_inicio_actividades,
      emisor_condicion_iva = e.emisor_condicion_iva,
      estado = 'enviando', enviando_desde = now(), intentos = intentos + 1, mensaje = null,
      actualizado_en = now(), actualizado_por = p_usuario_id
    where id = e.id;
  exception when unique_violation then
    raise exception 'Hay otra emisión del mismo tipo enviándose: probá de nuevo en unos segundos'
      using errcode = 'P0001';
  end;
  return public._facturacion_emision(e.id);
end;
$$;

create or replace function public._facturacion_registrar_numero(p_id bigint, p_numero bigint, p_fecha date)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e public.facturacion_emisiones := public._facturacion_enviando(p_id);
begin
  if e.numero is not null then
    raise exception 'La emisión N° % ya tiene registrado el número %: reconciliala con ARCA antes de pedir otro',
      e.id, public._facturacion_numero_texto(e.pto_vta, e.numero) using errcode = 'P0001';
  end if;
  if p_numero is null or p_numero not between 1 and 99999999 then
    raise exception 'El número de comprobante no es válido' using errcode = '22023';
  end if;
  if p_fecha is null then
    raise exception 'Falta la fecha del comprobante' using errcode = '22023';
  end if;
  if abs(p_fecha - public.fecha_local(now())) > 10 then
    raise exception 'La fecha del comprobante tiene que estar dentro de los 10 días de hoy' using errcode = '22023';
  end if;
  begin
    update public.facturacion_emisiones
    set numero = p_numero, fecha = p_fecha, numero_registrado_en = now(), actualizado_en = now()
    where id = e.id;
  exception when unique_violation then
    raise exception 'El número % ya es de otra emisión de este punto de venta y tipo: revisá el historial',
      public._facturacion_numero_texto(e.pto_vta, p_numero) using errcode = 'P0001';
  end;
  return public._facturacion_emision(e.id);
end;
$$;

-- Misma regla que en la 60; limpia también numero_registrado_en (el número no se consumió).
create or replace function public._facturacion_rechazar(
  p_id bigint, p_errores jsonb, p_observaciones jsonb, p_mensaje text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e public.facturacion_emisiones := public._facturacion_enviando(p_id);
begin
  if (p_errores is not null and jsonb_typeof(p_errores) <> 'array')
     or (p_observaciones is not null and jsonb_typeof(p_observaciones) <> 'array') then
    raise exception 'Los errores y observaciones de ARCA tienen que ser listas' using errcode = '22023';
  end if;
  update public.facturacion_emisiones set
    estado = 'rechazada', numero = null, numero_registrado_en = null, fecha = null, enviando_desde = null,
    errores = coalesce(p_errores, '[]'), observaciones = coalesce(p_observaciones, '[]'),
    mensaje = left(public._facturacion_texto(p_mensaje), 2000), actualizado_en = now()
  where id = e.id;
  return public._facturacion_emision(e.id);
end;
$$;

create or replace function public._facturacion_descartar_numero(p_id bigint)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e public.facturacion_emisiones;
begin
  select * into e from public.facturacion_emisiones where id = p_id for update;
  if e.id is null then
    raise exception 'La emisión N° % no existe', p_id using errcode = '22023';
  end if;
  if e.estado not in ('enviando', 'a_confirmar') then
    raise exception 'La emisión N° % no está en curso (está %)', e.id, replace(e.estado, '_', ' ')
      using errcode = 'P0001';
  end if;
  if e.numero is null then
    raise exception 'La emisión N° % no tiene un número para descartar', e.id using errcode = 'P0001';
  end if;
  -- Un número recién pedido puede no figurar todavía en ARCA aunque lo esté autorizando: descartarlo
  -- y pedir otro podría dar dos CAE para las mismas ventas.
  if e.numero_registrado_en > now() - interval '5 minutes' then
    raise exception 'ARCA puede estar procesando todavía el comprobante N° %: reintentá en unos minutos',
      public._facturacion_numero_texto(e.pto_vta, e.numero) using errcode = 'P0001';
  end if;
  update public.facturacion_emisiones set
    estado = 'enviando', numero = null, numero_registrado_en = null, fecha = null,
    enviando_desde = coalesce(enviando_desde, now()), actualizado_en = now()
  where id = e.id;
  return public._facturacion_emision(e.id);
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Historial y detalle (5)
-- -----------------------------------------------------------------------------------------------------
create or replace function public._facturacion_emision(p_id bigint)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  e       public.facturacion_emisiones;
  a       public.facturacion_emisiones;
  v_items jsonb;
  v_qr    text;
begin
  select * into e from public.facturacion_emisiones where id = p_id;
  if e.id is null then
    raise exception 'La emisión N° % no existe', p_id using errcode = '22023';
  end if;
  if e.asociada_id is not null then
    select * into a from public.facturacion_emisiones where id = e.asociada_id;
  end if;

  if e.prueba then
    v_items := jsonb_build_array(jsonb_build_object('venta_id', null,
      'servicio', 'Servicio de prueba (homologación)', 'patente', null,
      'fecha', e.fecha_serv_desde, 'precio', e.total));
  else
    select coalesce(jsonb_agg(jsonb_build_object(
             'venta_id', v.id, 'servicio', v.servicio_nombre, 'patente', v.patente,
             'fecha', public.fecha_local(v.creado_en), 'precio', v.precio) order by v.id), '[]')
    into v_items
    from public.ventas v where v.id = any (e.venta_ids);
  end if;

  -- QR de ARCA (RG 4892): URL + base64 del JSON con los datos del comprobante.
  if e.estado = 'autorizada' then
    v_qr := 'https://www.arca.gob.ar/fe/qr/?p=' || replace(encode(convert_to(jsonb_build_object(
      'ver', 1,
      'fecha', to_char(e.fecha, 'YYYY-MM-DD'),
      'cuit', e.cuit_emisor::bigint,
      'ptoVta', e.pto_vta,
      'tipoCmp', e.cbte_tipo,
      'nroCmp', e.numero,
      'importe', e.total,
      'moneda', 'PES',
      'ctz', 1,
      'tipoDocRec', e.doc_tipo,
      'nroDocRec', e.doc_nro,
      'tipoCodAut', 'E',
      'codAut', e.cae::bigint
    )::text, 'UTF8'), 'base64'), E'\n', '');
  end if;

  return jsonb_build_object(
      'id', e.id, 'tipo', e.tipo, 'clase', public._facturacion_clase(e.cbte_tipo),
      'cbte_tipo', e.cbte_tipo, 'ambiente', e.ambiente, 'cuit_emisor', e.cuit_emisor,
      'pto_vta', e.pto_vta, 'numero', e.numero,
      'numero_texto', public._facturacion_numero_texto(e.pto_vta, e.numero),
      'estado', e.estado, 'prueba', e.prueba, 'venta_ids', to_jsonb(e.venta_ids),
      'cliente_id', e.cliente_id, 'doc_tipo', e.doc_tipo, 'doc_nro', e.doc_nro,
      'receptor_nombre', e.receptor_nombre, 'receptor_domicilio', e.receptor_domicilio,
      'condicion_iva_id', e.condicion_iva_id,
      'condicion_iva', public._facturacion_condicion_nombre(e.condicion_iva_id))
    || jsonb_build_object(
      'neto', e.neto, 'iva', e.iva, 'total', e.total, 'fecha', e.fecha,
      'fecha_serv_desde', e.fecha_serv_desde, 'fecha_serv_hasta', e.fecha_serv_hasta,
      'fecha_vto_pago', e.fecha, 'cae', e.cae, 'cae_vto', e.cae_vto,
      'errores', e.errores, 'observaciones', e.observaciones, 'mensaje', e.mensaje,
      'intentos', e.intentos, 'usuario_id', e.usuario_id,
      'usuario_nombre', (select p.nombre_completo from public.perfiles p where p.id = e.usuario_id),
      'creado_en', e.creado_en, 'actualizado_en', e.actualizado_en,
      'enviando_desde', e.enviando_desde, 'numero_registrado_en', e.numero_registrado_en)
    || jsonb_build_object(
      'asociada', case when a.id is null then null else jsonb_build_object(
        'id', a.id, 'cbte_tipo', a.cbte_tipo, 'pto_vta', a.pto_vta, 'numero', a.numero,
        'numero_texto', public._facturacion_numero_texto(a.pto_vta, a.numero),
        'fecha', a.fecha, 'cuit', a.cuit_emisor) end,
      'emisor', case when e.emisor_razon_social is null then null else jsonb_build_object(
        'cuit', e.cuit_emisor, 'razon_social', e.emisor_razon_social,
        'domicilio', e.emisor_domicilio, 'iibb', e.emisor_iibb,
        'inicio_actividades', e.emisor_inicio_actividades,
        'condicion_iva', e.emisor_condicion_iva) end,
      'items', v_items,
      'qr_url', v_qr);
end;
$$;

drop function public._facturacion_emisiones(text, bigint, integer);
create function public._facturacion_emisiones(
  p_estado text default null,
  p_cursor bigint default null,
  p_limite integer default 50
)
returns table (
  id bigint, tipo text, clase text, cbte_tipo smallint, ambiente text, cuit_emisor text,
  pto_vta integer, numero bigint, numero_texto text, estado text, prueba boolean, venta_ids bigint[],
  cantidad_ventas integer, cliente_id bigint, doc_tipo smallint, doc_nro bigint, receptor_nombre text,
  neto numeric, iva numeric, total numeric, fecha date, cae text, cae_vto date, asociada_id bigint,
  mensaje text, intentos integer, usuario_id uuid, usuario_nombre text, creado_en timestamptz,
  actualizado_en timestamptz, enviando_desde timestamptz, numero_registrado_en timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  if p_estado is not null and p_estado not in
     ('preparada', 'enviando', 'a_confirmar', 'autorizada', 'rechazada', 'cancelada', 'en_curso') then
    raise exception 'Estado de emisión desconocido: %', p_estado using errcode = '22023';
  end if;
  if p_limite is null or p_limite not between 1 and 500 then
    raise exception 'La cantidad por página tiene que estar entre 1 y 500' using errcode = '22023';
  end if;
  return query
    select e.id, e.tipo, public._facturacion_clase(e.cbte_tipo), e.cbte_tipo, e.ambiente, e.cuit_emisor,
           e.pto_vta, e.numero, public._facturacion_numero_texto(e.pto_vta, e.numero), e.estado,
           e.prueba, e.venta_ids, cardinality(e.venta_ids), e.cliente_id, e.doc_tipo, e.doc_nro,
           e.receptor_nombre, e.neto, e.iva, e.total, e.fecha, e.cae, e.cae_vto, e.asociada_id,
           e.mensaje, e.intentos, e.usuario_id, p.nombre_completo, e.creado_en, e.actualizado_en,
           e.enviando_desde, e.numero_registrado_en
    from public.facturacion_emisiones e
    left join public.perfiles p on p.id = e.usuario_id
    where (p_estado is null
           or (p_estado = 'en_curso' and e.estado in ('enviando', 'a_confirmar'))
           or e.estado = p_estado)
      and (p_cursor is null or e.id < p_cursor)
    order by e.id desc
    limit p_limite;
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Privilegios
-- -----------------------------------------------------------------------------------------------------
revoke all on function
  public._facturacion_emisiones(text, bigint, integer),
  public._facturacion_exigir_admin(uuid),
  public._facturacion_auditar(uuid, text, text)
from public, anon, authenticated;

grant execute on function
  public._facturacion_emisiones(text, bigint, integer),
  public._facturacion_exigir_admin(uuid),
  public._facturacion_auditar(uuid, text, text)
to service_role;

-- 8. La service_role solo usa las RPC: ni TRUNCATE, ni REFERENCES, ni TRIGGER sobre estas tablas.
revoke truncate, references, trigger on table
  public.facturacion_configuracion,
  public.facturacion_clientes,
  public.facturacion_emisiones,
  public.facturacion_tutorial,
  public.facturacion_auditoria
from service_role;

-- ---------------------------------------------------------------------
-- 20261213000062_facturacion_rol_propio.sql
-- ---------------------------------------------------------------------
-- Facturación: rol propio para la app Facturacion/ y arreglos de la auditoría de seguridad (2026-12-13)
-- sobre las migraciones 60 y 61 (que pueden estar aplicadas en la nube: no se editan).
--
-- 1. Rol propio `facturacion_app` en vez de la service_role. La app `Facturacion/` (Node) se conecta
--    directo a Postgres con este rol (pooler de Supabase) y SOLO puede ejecutar las 25 RPC
--    `_facturacion_*` del contrato: sin BYPASSRLS, sin herencia, sin pertenecer a ningún rol, sin
--    privilegios sobre tablas (las RPC son security definer y corren como su dueño). Se crea NOLOGIN:
--    la contraseña y el LOGIN los pone el admin a mano (`supabase/produccion/61_rol_facturacion.sql`);
--    en local, `supabase/seed.sql`. La service_role pierde el EXECUTE de esas RPC (ya no las usa nadie
--    con ella): la service_role queda solo para la Edge Function `admin-usuarios`.
-- 2. Permiso para facturar por usuario: `perfiles.puede_facturar` (los admin facturan siempre). Lo
--    escribe solo la Edge Function `admin-usuarios` (grant select/update por columna a service_role).
--    `_facturacion_usuario` devuelve además `puede_facturar` y rechaza (42501) a quien no puede, así
--    todas las RPC que reciben p_usuario_id lo exigen.
-- 3. `_facturacion_autorizar` respeta el orden de bloqueo único de la 61 (1. configuración, 2. ventas
--    por id, 3. emisiones): bloquea las ventas ANTES que la emisión (antes bloqueaba la emisión y
--    después las ventas). `_facturacion_cambiar_ambiente` también: al pasar a producción bloquea las
--    ventas facturadas en homologación antes de las emisiones (antes las actualizaba al final). Las
--    demás ya lo cumplen: `_facturacion_tomar`, `_preparar`, `_preparar_nc` (configuración → ventas →
--    emisiones), `_guardar_config`, `_preparar_prueba` (configuración → emisiones) y
--    `_registrar_numero`, `_rechazar`, `_sin_respuesta`, `_descartar_numero` (solo la emisión).
-- 4. `_facturacion_vendedores` cumple el contrato: usuarios con ventas facturables (sin CAE, sin anular,
--    con turno y precio > 0, el mismo criterio que `_facturacion_ventas('sin_facturar')`) o facturadas
--    (con CAE, anuladas o no). Antes contaba también anuladas sin factura.
-- 5. Logo sin SVG (un SVG puede llevar scripts y se imprime dentro del ticket): solo PNG, JPG, GIF o
--    WEBP. Un logo SVG ya guardado se borra (el admin carga otro en Configuración).
-- 6. `facturacion_en_homologacion()` (todos los usuarios activos): true si la facturación está en
--    homologación, así la app principal avisa que las facturas que muestran las ventas son de prueba.
--
-- =====================================================================================================
-- CONTRATO (cambios respecto de las migraciones 60 y 61)
--   Rol: `facturacion_app` (conexión directa a Postgres; en local
--       postgresql://facturacion_app:facturacion_local@127.0.0.1:54322/postgres). Llama las RPC con
--       nombres calificados y argumentos con nombre: `select * from public._facturacion_x(p_a => $1)`.
--   _facturacion_usuario(p_usuario_id uuid)
--       → setof (id uuid, email text, nombre_completo text, rol rol_usuario, activo boolean,
--                puede_facturar boolean) — 1 fila; puede_facturar siempre true (si no, no devuelve).
--       42501 "Tu usuario no existe o está desactivado…" (igual que antes) o
--       42501 "Tu usuario no está habilitado para facturar: pedile al administrador que lo habilite en Usuarios".
--   _facturacion_vendedores() → (misma firma) usuarios con ventas facturables o facturadas.
--   _facturacion_guardar_config (misma firma): logo solo data:image/(png|jpeg|gif|webp);base64,…
--       (22023 "El logo tiene que ser una imagen PNG, JPG, GIF o WEBP").
--   _facturacion_autorizar, _facturacion_cambiar_ambiente (mismas firmas): solo cambia el orden de bloqueo.
--   facturacion_en_homologacion() → boolean (authenticated; 42501 si el usuario está desactivado).
-- =====================================================================================================

-- -----------------------------------------------------------------------------------------------------
-- 1. Rol de la app Facturacion/
-- -----------------------------------------------------------------------------------------------------
do $$
declare
  r record;
begin
  if not exists (select 1 from pg_roles where rolname = 'facturacion_app') then
    create role facturacion_app nologin noinherit nosuperuser nocreatedb nocreaterole noreplication
      nobypassrls;
  else
    -- Ya existe (en local sobrevive a `db reset`; en la nube, si se aplica de nuevo): se le quitan
    -- los atributos que no debe tener, sin tocar el LOGIN ni la contraseña que puso el admin.
    alter role facturacion_app noinherit nocreatedb nocreaterole;
    if exists (select 1 from pg_roles
               where rolname = 'facturacion_app' and (rolsuper or rolreplication or rolbypassrls)) then
      raise exception 'El rol facturacion_app ya existe con SUPERUSER, REPLICATION o BYPASSRLS: quitáselos (o borralo) antes de aplicar esta migración';
    end if;
    for r in
      select g.rolname from pg_auth_members m
      join pg_roles g on g.oid = m.roleid
      where m.member = (select oid from pg_roles where rolname = 'facturacion_app')
    loop
      execute format('revoke %I from facturacion_app', r.rolname);
    end loop;
  end if;
end;
$$;

grant usage on schema public to facturacion_app;

-- -----------------------------------------------------------------------------------------------------
-- 2. Permiso para facturar
-- -----------------------------------------------------------------------------------------------------
alter table public.perfiles add column puede_facturar boolean not null default false;
-- authenticated ya lee la tabla entera (migración 13, con la RLS de siempre: el propio perfil o admin).
-- La Edge Function admin-usuarios la lee y la escribe (migración 28: grants por columna).
grant select (puede_facturar), update (puede_facturar) on public.perfiles to service_role;

drop function public._facturacion_usuario(uuid);
create function public._facturacion_usuario(p_usuario_id uuid)
returns table (
  id uuid, email text, nombre_completo text, rol public.rol_usuario, activo boolean, puede_facturar boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_perfil public.perfiles;
begin
  select * into v_perfil from public.perfiles p where p.id = p_usuario_id;
  if v_perfil.id is null or not v_perfil.activo then
    raise exception 'Tu usuario no existe o está desactivado en el sistema de ventas: pedile al administrador que lo active'
      using errcode = '42501';
  end if;
  if v_perfil.rol <> 'admin' and not v_perfil.puede_facturar then
    raise exception 'Tu usuario no está habilitado para facturar: pedile al administrador que lo habilite en Usuarios'
      using errcode = '42501';
  end if;
  return query
    select v_perfil.id, v_perfil.email, v_perfil.nombre_completo, v_perfil.rol, v_perfil.activo, true;
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- 4. Vendedores: con ventas facturables o facturadas
-- -----------------------------------------------------------------------------------------------------
create or replace function public._facturacion_vendedores()
returns table (id uuid, nombre text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, p.nombre_completo
  from public.perfiles p
  where exists (select 1 from public.ventas v
                where v.usuario_id = p.id
                  and (v.factura_cae is not null
                       or (v.factura_cae is null and not v.anulada and v.turno_id is not null
                           and v.precio > 0)))
  order by p.nombre_completo, p.id
$$;

-- -----------------------------------------------------------------------------------------------------
-- 5. Logo sin SVG
-- -----------------------------------------------------------------------------------------------------
update public.facturacion_configuracion set logo = null
where id and logo is not null and logo !~ '^data:image/(png|jpeg|gif|webp);base64,';

alter table public.facturacion_configuracion
  drop constraint facturacion_configuracion_logo_check,
  add constraint facturacion_configuracion_logo_check check (
    char_length(logo) <= 300000 and logo ~ '^data:image/(png|jpeg|gif|webp);base64,');

-- Configuración: logo sin SVG (el resto, igual que en la 61).
create or replace function public._facturacion_guardar_config(p_datos jsonb, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_c        public.facturacion_configuracion;
  v_antes    public.facturacion_configuracion;
  v_clave    text;
  v_texto    text;
  v_numero   numeric;
  v_en_curso bigint;
begin
  perform public._facturacion_exigir_admin(p_usuario_id);
  if p_datos is null or jsonb_typeof(p_datos) <> 'object' then
    raise exception 'Faltan los datos de la configuración' using errcode = '22023';
  end if;
  if p_datos ? 'ambiente' then
    raise exception 'El ambiente no se cambia desde acá: usá «Pasar a producción» o «Volver a homologación»'
      using errcode = '22023';
  end if;
  select k into v_clave from jsonb_object_keys(p_datos) k
  where k not in ('cuit', 'razon_social', 'domicilio', 'iibb', 'inicio_actividades', 'condicion_iva',
                  'punto_venta', 'papel_mm', 'logo', 'impresora_modo', 'agente_url',
                  'impresora_nombre', 'tope_identificacion')
  limit 1;
  if v_clave is not null then
    raise exception 'Dato de configuración desconocido: %', v_clave using errcode = '22023';
  end if;

  -- Orden de bloqueo: primero la configuración, después las emisiones.
  select * into v_c from public.facturacion_configuracion where id for update;
  v_antes := v_c;

  if p_datos ? 'cuit' then
    v_c.cuit := nullif(regexp_replace(coalesce(p_datos ->> 'cuit', ''), '\D', '', 'g'), '');
    if v_c.cuit is not null and not public.cuit_valido(v_c.cuit) then
      raise exception 'El CUIT del emisor no es válido: revisá los 11 números' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'razon_social' then
    v_c.razon_social := public._facturacion_texto(p_datos ->> 'razon_social');
    if char_length(v_c.razon_social) > 200 then
      raise exception 'La razón social no puede superar los 200 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'domicilio' then
    v_c.domicilio := public._facturacion_texto(p_datos ->> 'domicilio');
    if char_length(v_c.domicilio) > 300 then
      raise exception 'El domicilio no puede superar los 300 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'iibb' then
    v_c.iibb := public._facturacion_texto(p_datos ->> 'iibb');
    if char_length(v_c.iibb) > 50 then
      raise exception 'Ingresos Brutos no puede superar los 50 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'inicio_actividades' then
    v_c.inicio_actividades := public._facturacion_fecha(p_datos ->> 'inicio_actividades',
      'La fecha de inicio de actividades no es válida');
    if v_c.inicio_actividades > public.fecha_local(now()) then
      raise exception 'La fecha de inicio de actividades no puede ser futura' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'condicion_iva' then
    v_c.condicion_iva := public._facturacion_texto(p_datos ->> 'condicion_iva');
    if v_c.condicion_iva is null then
      raise exception 'Ingresá la condición frente al IVA del emisor' using errcode = '22023';
    end if;
    if char_length(v_c.condicion_iva) > 100 then
      raise exception 'La condición frente al IVA no puede superar los 100 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'punto_venta' then
    v_numero := public._facturacion_entero(p_datos ->> 'punto_venta',
      'El punto de venta tiene que ser un número entre 1 y 99998');
    if v_numero is not null and v_numero not between 1 and 99998 then
      raise exception 'El punto de venta tiene que ser un número entre 1 y 99998' using errcode = '22023';
    end if;
    v_c.punto_venta := v_numero;
  end if;
  if p_datos ? 'papel_mm' then
    v_numero := public._facturacion_entero(p_datos ->> 'papel_mm', 'El papel tiene que ser de 58 u 80 mm');
    if v_numero is null or v_numero not in (58, 80) then
      raise exception 'El papel tiene que ser de 58 u 80 mm' using errcode = '22023';
    end if;
    v_c.papel_mm := v_numero;
  end if;
  if p_datos ? 'logo' then
    v_texto := nullif(btrim(coalesce(p_datos ->> 'logo', '')), '');
    if v_texto is not null then
      if char_length(v_texto) > 300000 then
        raise exception 'El logo es demasiado grande: usá una imagen más chica (hasta unos 200 KB)'
          using errcode = '22023';
      end if;
      -- Sin SVG: puede llevar scripts y el logo se imprime dentro del ticket.
      if v_texto !~ '^data:image/(png|jpeg|gif|webp);base64,[A-Za-z0-9+/=]+$' then
        raise exception 'El logo tiene que ser una imagen PNG, JPG, GIF o WEBP' using errcode = '22023';
      end if;
    end if;
    v_c.logo := v_texto;
  end if;
  if p_datos ? 'impresora_modo' then
    v_texto := p_datos ->> 'impresora_modo';
    if v_texto is null or v_texto not in ('navegador', 'agente') then
      raise exception 'Elegí cómo se imprime: desde el navegador o con el agente de impresión'
        using errcode = '22023';
    end if;
    v_c.impresora_modo := v_texto;
  end if;
  if p_datos ? 'agente_url' then
    -- Solo el agente de esta misma PC (nunca una dirección de la red ni de internet).
    v_texto := lower(nullif(btrim(coalesce(p_datos ->> 'agente_url', '')), ''));
    if v_texto is not null then
      if v_texto !~ '^http://(localhost|127\.0\.0\.1):[1-9][0-9]{0,4}/?$'
         or substring(v_texto from ':([0-9]+)/?$')::numeric > 65535 then
        raise exception 'La dirección del agente de impresión tiene que ser http://localhost:<puerto> o http://127.0.0.1:<puerto> (por ejemplo http://localhost:9100)'
          using errcode = '22023';
      end if;
      v_texto := rtrim(v_texto, '/');
    end if;
    v_c.agente_url := v_texto;
  end if;
  if p_datos ? 'impresora_nombre' then
    v_c.impresora_nombre := public._facturacion_texto(p_datos ->> 'impresora_nombre');
    if char_length(v_c.impresora_nombre) > 200 then
      raise exception 'El nombre de la impresora no puede superar los 200 caracteres' using errcode = '22023';
    end if;
  end if;
  if p_datos ? 'tope_identificacion' then
    begin
      v_numero := (p_datos ->> 'tope_identificacion')::numeric;
    exception when others then
      raise exception 'El tope para identificar al consumidor final no es válido' using errcode = '22023';
    end;
    perform public._validar_monto(v_numero, 'El tope para identificar al consumidor final');
    v_c.tope_identificacion := v_numero;
  end if;

  -- CUIT y punto de venta fijan la numeración: no cambian con una emisión en curso, y lo preparado
  -- con los datos viejos se cancela (se prepara de nuevo).
  if (v_c.cuit, v_c.punto_venta) is distinct from (v_antes.cuit, v_antes.punto_venta) then
    select e.id into v_en_curso from public.facturacion_emisiones e
    where e.estado in ('enviando', 'a_confirmar') order by e.id limit 1 for update;
    if v_en_curso is not null then
      raise exception 'No se puede cambiar el CUIT ni el punto de venta mientras la emisión N° % está en curso: terminala o reconciliala primero',
        v_en_curso using errcode = 'P0001';
    end if;
    update public.facturacion_emisiones
    set estado = 'cancelada', mensaje = 'Se canceló porque cambió el CUIT o el punto de venta',
        actualizado_en = now(), actualizado_por = p_usuario_id
    where estado = 'preparada';
  end if;

  update public.facturacion_configuracion set
    cuit = v_c.cuit, razon_social = v_c.razon_social, domicilio = v_c.domicilio, iibb = v_c.iibb,
    inicio_actividades = v_c.inicio_actividades, condicion_iva = v_c.condicion_iva,
    punto_venta = v_c.punto_venta, papel_mm = v_c.papel_mm, logo = v_c.logo,
    impresora_modo = v_c.impresora_modo, agente_url = v_c.agente_url,
    impresora_nombre = v_c.impresora_nombre, tope_identificacion = v_c.tope_identificacion,
    actualizado_en = now(), actualizado_por = p_usuario_id
  where id;
  return public._facturacion_config();
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- 3. Orden de bloqueo: configuración → ventas → emisiones
-- -----------------------------------------------------------------------------------------------------
create or replace function public._facturacion_cambiar_ambiente(p_ambiente text, p_confirmacion text, p_usuario_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_c        public.facturacion_configuracion;
  v_en_curso bigint;
begin
  perform public._facturacion_exigir_admin(p_usuario_id);
  if p_ambiente is null or p_ambiente not in ('homologacion', 'produccion') then
    raise exception 'Elegí el ambiente: homologación (pruebas) o producción' using errcode = '22023';
  end if;
  -- Orden de bloqueo: 1) configuración, 2) ventas por id, 3) emisiones (el de _facturacion_tomar).
  select * into v_c from public.facturacion_configuracion where id for update;
  if v_c.ambiente = p_ambiente then
    return public._facturacion_config();
  end if;

  if p_ambiente = 'produccion' then
    if p_confirmacion is distinct from 'Las facturas tendrán validez fiscal' then
      raise exception 'Para pasar a producción confirmá escribiendo exactamente: Las facturas tendrán validez fiscal'
        using errcode = 'P0001';
    end if;
    if cardinality(public._facturacion_config_faltan(v_c)) > 0 then
      raise exception 'Completá la configuración del emisor antes de pasar a producción: falta %',
        array_to_string(public._facturacion_config_faltan(v_c), ', ') using errcode = 'P0001';
    end if;
    -- Las ventas facturadas en homologación (se limpian abajo), antes que las emisiones.
    perform 1 from public.ventas v
    where v.factura_emision_id in (
      select e.id from public.facturacion_emisiones e where e.ambiente = 'homologacion')
    order by v.id
    for update of v;
  end if;

  select e.id into v_en_curso from public.facturacion_emisiones e
  where e.estado in ('enviando', 'a_confirmar') order by e.id limit 1 for update;
  if v_en_curso is not null then
    raise exception 'La emisión N° % está en curso: terminala o reconciliala antes de cambiar de ambiente',
      v_en_curso using errcode = 'P0001';
  end if;

  -- Lo preparado se arma de nuevo en el ambiente nuevo.
  update public.facturacion_emisiones
  set estado = 'cancelada', mensaje = 'Se cambió el ambiente de facturación: prepará la factura de nuevo',
      actualizado_en = now(), actualizado_por = p_usuario_id
  where estado = 'preparada';

  -- Al pasar a producción, lo facturado en homologación (sin validez fiscal) vuelve a quedar sin
  -- facturar. Las emisiones de homologación quedan en el historial.
  if p_ambiente = 'produccion' then
    update public.ventas v set
      factura_tipo = null, factura_pto_vta = null, factura_numero = null, factura_cae = null,
      factura_cae_vto = null, factura_fecha = null, factura_cliente_id = null, factura_neto = null,
      factura_iva = null, facturado_at = null, factura_emision_id = null,
      nc_tipo = null, nc_pto_vta = null, nc_numero = null, nc_cae = null, nc_cae_vto = null,
      nc_fecha = null, nc_neto = null, nc_iva = null, nc_at = null, nc_emision_id = null
    where v.factura_emision_id in (
      select e.id from public.facturacion_emisiones e where e.ambiente = 'homologacion');
  end if;

  update public.facturacion_configuracion
  set ambiente = p_ambiente, actualizado_en = now(), actualizado_por = p_usuario_id
  where id;

  insert into public.facturacion_auditoria (usuario_id, accion, ambiente)
  values (p_usuario_id, 'cambiar_ambiente', p_ambiente);
  return public._facturacion_config();
end;
$$;

create or replace function public._facturacion_autorizar(
  p_id bigint, p_numero bigint, p_fecha date, p_cae text, p_cae_vto date,
  p_observaciones jsonb default '[]'
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e           public.facturacion_emisiones;
  v_venta_ids bigint[];
  v_venta     public.ventas;
  v_n         integer;
  v_i         integer := 0;
  v_acum      numeric(12,2) := 0;
  v_neto      numeric(12,2);
begin
  -- Orden de bloqueo (el de _facturacion_tomar): 2) ventas por id, 3) la emisión. Las ventas de una
  -- emisión no cambian después de prepararla, así que se pueden leer antes de bloquearla.
  select x.venta_ids into v_venta_ids from public.facturacion_emisiones x where x.id = p_id;
  perform 1 from public.ventas where id = any (coalesce(v_venta_ids, '{}')) order by id for update;
  e := public._facturacion_enviando(p_id);

  if e.numero is null then
    raise exception 'Registrá el número de la emisión N° % antes de autorizarla', e.id using errcode = 'P0001';
  end if;
  if p_numero is distinct from e.numero then
    raise exception 'El número autorizado (%) no es el registrado (%) para la emisión N° %',
      p_numero, e.numero, e.id using errcode = 'P0001';
  end if;
  if p_fecha is null then
    raise exception 'Falta la fecha del comprobante' using errcode = '22023';
  end if;
  if p_cae is null or p_cae !~ '^\d{14}$' then
    raise exception 'El CAE tiene que tener 14 números' using errcode = '22023';
  end if;
  if p_cae_vto is null then
    raise exception 'Falta el vencimiento del CAE' using errcode = '22023';
  end if;
  if p_observaciones is not null and jsonb_typeof(p_observaciones) <> 'array' then
    raise exception 'Las observaciones de ARCA tienen que ser una lista' using errcode = '22023';
  end if;

  if e.tipo = 'factura' and not e.prueba then
    -- Cada venta guarda su parte; la última (mayor precio, a igual precio mayor número) absorbe el
    -- redondeo: las partes suman exacto el neto y el IVA de la factura. Una venta anulada mientras
    -- se enviaba queda facturada igual (ARCA ya la autorizó) y pasa a "NC pendiente".
    v_n := cardinality(e.venta_ids);
    for v_venta in
      select * from public.ventas where id = any (e.venta_ids) order by precio, id for update
    loop
      v_i := v_i + 1;
      if v_venta.factura_cae is not null then
        raise exception 'La venta N° % ya tiene otra factura (CAE %)', v_venta.id, v_venta.factura_cae
          using errcode = 'P0001';
      end if;
      v_neto := case when v_i = v_n then e.neto - v_acum else round(v_venta.precio / 1.21, 2) end;
      v_acum := v_acum + v_neto;
      update public.ventas set
        factura_tipo = e.cbte_tipo, factura_pto_vta = e.pto_vta, factura_numero = p_numero,
        factura_cae = p_cae, factura_cae_vto = p_cae_vto, factura_fecha = p_fecha,
        factura_cliente_id = e.cliente_id, factura_neto = v_neto, factura_iva = v_venta.precio - v_neto,
        facturado_at = now(), factura_emision_id = e.id
      where id = v_venta.id;
    end loop;
    if v_i <> v_n then
      raise exception 'Faltan ventas de la emisión N° %', e.id using errcode = 'P0001';
    end if;
  elsif e.tipo = 'nota_credito' then
    select * into v_venta from public.ventas where id = e.venta_ids[1] for update;
    if v_venta.nc_cae is not null then
      raise exception 'La venta N° % ya tiene otra nota de crédito (CAE %)', v_venta.id, v_venta.nc_cae
        using errcode = 'P0001';
    end if;
    update public.ventas set
      nc_tipo = e.cbte_tipo, nc_pto_vta = e.pto_vta, nc_numero = p_numero, nc_cae = p_cae,
      nc_cae_vto = p_cae_vto, nc_fecha = p_fecha, nc_neto = e.neto, nc_iva = e.iva, nc_at = now(),
      nc_emision_id = e.id
    where id = v_venta.id;
  end if;

  update public.facturacion_emisiones set
    estado = 'autorizada', fecha = p_fecha, cae = p_cae, cae_vto = p_cae_vto,
    observaciones = coalesce(p_observaciones, '[]'), errores = '[]', mensaje = null,
    enviando_desde = null, actualizado_en = now()
  where id = e.id;
  return public._facturacion_emision(e.id);
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- 6. Ambiente visible en la app principal
-- -----------------------------------------------------------------------------------------------------
create function public.facturacion_en_homologacion()
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_usuario();
  return coalesce(
    (select c.ambiente = 'homologacion' from public.facturacion_configuracion c where c.id), true);
end;
$$;

-- -----------------------------------------------------------------------------------------------------
-- Privilegios
-- -----------------------------------------------------------------------------------------------------
revoke all on function public.facturacion_en_homologacion() from public, anon;
grant execute on function public.facturacion_en_homologacion() to authenticated;

revoke all on function public._facturacion_usuario(uuid) from public, anon, authenticated, service_role;

-- Las 25 RPC del contrato: solo el rol de la app (la service_role ya no).
revoke execute on function
  public._facturacion_exigir_admin(uuid),
  public._facturacion_auditar(uuid, text, text),
  public._facturacion_config(),
  public._facturacion_guardar_config(jsonb, uuid),
  public._facturacion_cambiar_ambiente(text, text, uuid),
  public._facturacion_vendedores(),
  public._facturacion_ventas(text, date, date, uuid, bigint, integer),
  public._facturacion_total_seleccion(bigint[]),
  public._facturacion_clientes(text, bigint, integer),
  public._facturacion_guardar_cliente(bigint, jsonb, uuid),
  public._facturacion_emision(bigint),
  public._facturacion_emisiones(text, bigint, integer),
  public._facturacion_preparar(bigint[], bigint, text, uuid),
  public._facturacion_preparar_nc(bigint, uuid),
  public._facturacion_preparar_prueba(text, jsonb, uuid),
  public._facturacion_tomar(bigint, uuid),
  public._facturacion_registrar_numero(bigint, bigint, date),
  public._facturacion_autorizar(bigint, bigint, date, text, date, jsonb),
  public._facturacion_rechazar(bigint, jsonb, jsonb, text),
  public._facturacion_sin_respuesta(bigint, text),
  public._facturacion_descartar_numero(bigint),
  public._facturacion_tutorial_leer(uuid),
  public._facturacion_tutorial_guardar(uuid, integer, jsonb, boolean),
  public._facturacion_estado_base()
from service_role;

grant execute on function
  public._facturacion_usuario(uuid),
  public._facturacion_exigir_admin(uuid),
  public._facturacion_auditar(uuid, text, text),
  public._facturacion_config(),
  public._facturacion_guardar_config(jsonb, uuid),
  public._facturacion_cambiar_ambiente(text, text, uuid),
  public._facturacion_vendedores(),
  public._facturacion_ventas(text, date, date, uuid, bigint, integer),
  public._facturacion_total_seleccion(bigint[]),
  public._facturacion_clientes(text, bigint, integer),
  public._facturacion_guardar_cliente(bigint, jsonb, uuid),
  public._facturacion_emision(bigint),
  public._facturacion_emisiones(text, bigint, integer),
  public._facturacion_preparar(bigint[], bigint, text, uuid),
  public._facturacion_preparar_nc(bigint, uuid),
  public._facturacion_preparar_prueba(text, jsonb, uuid),
  public._facturacion_tomar(bigint, uuid),
  public._facturacion_registrar_numero(bigint, bigint, date),
  public._facturacion_autorizar(bigint, bigint, date, text, date, jsonb),
  public._facturacion_rechazar(bigint, jsonb, jsonb, text),
  public._facturacion_sin_respuesta(bigint, text),
  public._facturacion_descartar_numero(bigint),
  public._facturacion_tutorial_leer(uuid),
  public._facturacion_tutorial_guardar(uuid, integer, jsonb, boolean),
  public._facturacion_estado_base()
to facturacion_app;

-- ---------------------------------------------------------------------
-- 20261214000063_facturacion_rol_tiempo_maximo.sql
-- ---------------------------------------------------------------------
-- Migración 63: tope de tiempo de las consultas del rol facturacion_app (auditoría 2026-12-13).
--
-- El servidor de Facturacion/ corta la espera a los 30 s, pero eso no frena la consulta en la base:
-- seguiría corriendo (y con sus bloqueos tomados) aunque nadie espere la respuesta. Con el tope en el
-- rol, Postgres cancela la consulta (57014) y suelta los bloqueos. Ninguna _facturacion_* llama a ARCA
-- desde la base: todas terminan en milisegundos, así que 30 s solo corta algo trabado.
-- lock_timeout: esperar un bloqueo (ej. la fila de configuración durante un cierre) hasta 10 s.
-- idle_in_transaction_session_timeout: una conexión que quedó con una transacción abierta se corta.
-- Rige para las sesiones que se abren después (el pool del servidor las renueva solo).

alter role facturacion_app set statement_timeout = '30s';
alter role facturacion_app set lock_timeout = '10s';
alter role facturacion_app set idle_in_transaction_session_timeout = '60s';

-- ---------------------------------------------------------------------
-- 20261215000064_qr_transferencia_empresas.sql
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- 20261215000065_facturas_a_fondos.sql
-- ---------------------------------------------------------------------
-- =====================================================================
-- Migración 65: empresas, facturas A, Storage, detalle de Fondos y transferencias del turno —
-- decisiones del negocio, 2026-12-15 (el esquema está en la 64).
--
-- * Empresas (todos): `buscar_empresas(texto)` y `empresa_de_patente(patente)` (la empresa de la última
--   venta por transferencia de esa patente, para proponerla en la caja). La tabla es solo del admin.
-- * Facturas A (solo admin; documento que sube el admin, no es ARCA): una factura junta varias ventas
--   por transferencia de la misma empresa (sin anular, sin otra factura; cobradas o pendientes).
--   `crear_factura_a`, `fijar_ventas_factura_a` (mientras no esté depositada), `actualizar_factura_a`,
--   `adjuntar_archivo_factura_a`, `marcar_factura_a_depositada` (cobra todas sus ventas pendientes sin
--   anular; si ya estaban todas cobradas se marca igual, sin movimiento de dinero),
--   `adjuntar_comprobante_factura_a` y `eliminar_factura_a` (solo sin depositar; libera sus ventas).
--   Vistas `v_facturas_a` (con total, cobrado, pendiente y estado) y `v_ventas_empresas`;
--   `resumen_empresas()` (primero las que deben, de mayor deuda).
-- * Alerta de cobro: venta de empresa pendiente, sin anular, con 7 días o más desde la venta (día de
--   negocio): `ventas_empresa_vencidas()` y `cantidad_ventas_empresa_vencidas()` (badge del menú). Se
--   calcula al consultar: no hay cron que escriba en `alertas`.
-- * Storage: bucket privado `facturas-a` (10 MB; PDF, JPEG, PNG, WEBP). Solo un admin activo lee, sube,
--   reemplaza y borra. Las RPC que guardan un path exigen que el archivo exista en el bucket.
-- * Fondos: `detalle_movimiento_fondos(clave)` (de qué es una fila del libro).
-- * Turno: `transferencias_de_turno(turno)` (consumidor final / cada empresa, cobradas y pendientes;
--   el cajero ve solo cantidades, como en "Certificados y servicios").
-- =====================================================================

-- 1. Storage -----------------------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('facturas-a', 'facturas-a', false, 10485760,
        array['application/pdf', 'image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy "facturas-a: el admin lee" on storage.objects
  for select to authenticated
  using (bucket_id = 'facturas-a' and (select public.es_admin()));
create policy "facturas-a: el admin sube" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'facturas-a' and (select public.es_admin()));
create policy "facturas-a: el admin reemplaza" on storage.objects
  for update to authenticated
  using (bucket_id = 'facturas-a' and (select public.es_admin()))
  with check (bucket_id = 'facturas-a' and (select public.es_admin()));
create policy "facturas-a: el admin borra" on storage.objects
  for delete to authenticated
  using (bucket_id = 'facturas-a' and (select public.es_admin()));

-- Path de un archivo del bucket: NULL = sin archivo; si viene, tiene que estar subido. Uso interno.
create function public._archivo_factura_a(p_path text)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_path text := nullif(btrim(p_path), '');
begin
  if v_path is null then
    return null;
  end if;
  if char_length(v_path) > 500 then
    raise exception 'El nombre del archivo es demasiado largo' using errcode = '22023';
  end if;
  if not exists (select 1 from storage.objects o where o.bucket_id = 'facturas-a' and o.name = v_path) then
    raise exception 'El archivo no está subido: volvé a subirlo' using errcode = '22023';
  end if;
  return v_path;
end;
$$;

revoke execute on function public._archivo_factura_a(text) from public, anon, authenticated;

-- 2. Empresas para la caja -------------------------------------------------------------------------
-- Minúsculas y sin acentos, para buscar.
create function public._texto_busqueda(p_texto text)
returns text
language sql
immutable
set search_path = ''
as $$
  select translate(lower(coalesce(p_texto, '')), 'áàäâãéèëêíìïîóòöôõúùüûñç', 'aaaaaeeeeiiiiooooouuuunc')
$$;

revoke execute on function public._texto_busqueda(text) from public, anon, authenticated;

create function public.buscar_empresas(p_texto text)
returns table (id bigint, razon_social text, cuit text)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_texto  text := public._texto_busqueda(btrim(p_texto));
  v_digitos text := regexp_replace(coalesce(p_texto, ''), '[^0-9]', '', 'g');
begin
  perform public._exigir_usuario();
  if char_length(v_texto) < 2 then
    raise exception 'Escribí al menos 2 letras o números de la razón social o el CUIT' using errcode = '22023';
  end if;
  return query
    select e.id, e.razon_social, e.cuit
    from public.empresas e
    where e.activa
      and (strpos(public._texto_busqueda(e.razon_social), v_texto) > 0
           or (char_length(v_digitos) >= 2 and strpos(e.cuit, v_digitos) > 0))
    order by lower(e.razon_social), e.id
    limit 20;
end;
$$;

grant execute on function public.buscar_empresas(text) to authenticated;

create function public.empresa_de_patente(p_patente text)
returns table (id bigint, razon_social text, cuit text)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_patente text := public._normalizar_patente(p_patente);
begin
  perform public._exigir_usuario();
  if v_patente is null then
    raise exception 'Ingresá la patente del vehículo' using errcode = '22023';
  end if;
  return query
    select e.id, e.razon_social, e.cuit
    from public.ventas v
    join public.empresas e on e.id = v.empresa_id
    where v.patente = v_patente and v.cliente_transferencia = 'empresa' and not v.anulada and e.activa
    order by v.creado_en desc, v.id desc
    limit 1;
end;
$$;

grant execute on function public.empresa_de_patente(text) to authenticated;

-- 3. Facturas A ----------------------------------------------------------------------------------------
-- Ventas que puede llevar una factura (bloqueadas, en orden de id). Uso interno.
create function public._ventas_para_factura_a(p_empresa_id bigint, p_venta_ids bigint[], p_factura_id bigint)
returns bigint[]
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ids   bigint[];
  v_venta public.ventas;
  v_empresa text;
begin
  if p_venta_ids is null or cardinality(p_venta_ids) = 0 then
    raise exception 'Elegí al menos una venta para la factura' using errcode = '22023';
  end if;
  if array_position(p_venta_ids, null) is not null then
    raise exception 'Hay una venta inválida en la lista' using errcode = '22023';
  end if;
  select array_agg(distinct x order by x) into v_ids from unnest(p_venta_ids) x;
  select razon_social into v_empresa from public.empresas where id = p_empresa_id;

  if (select count(*) from public.ventas v where v.id = any (v_ids)) <> cardinality(v_ids) then
    raise exception 'Hay una venta que no existe en la lista' using errcode = '22023';
  end if;

  for v_venta in
    select v.* from public.ventas v where v.id = any (v_ids) order by v.id for update
  loop
    if v_venta.cliente_transferencia is distinct from 'empresa' or v_venta.empresa_id <> p_empresa_id then
      raise exception 'La venta #% no es una transferencia de %', v_venta.id, v_empresa using errcode = '22023';
    end if;
    if v_venta.factura_a_id is not null and v_venta.factura_a_id is distinct from p_factura_id then
      raise exception 'La venta #% ya está en otra factura', v_venta.id using errcode = 'P0001';
    end if;
    -- Una anulada solo puede seguir en la factura que ya la tenía (nunca entra a una nueva).
    if v_venta.anulada and (p_factura_id is null or v_venta.factura_a_id is distinct from p_factura_id) then
      raise exception 'La venta #% está anulada: no se puede facturar', v_venta.id using errcode = 'P0001';
    end if;
  end loop;

  return v_ids;
end;
$$;

revoke execute on function public._ventas_para_factura_a(bigint, bigint[], bigint) from public, anon, authenticated;

-- Fecha de una factura: obligatoria, desde 2000 y no futura. Uso interno.
create function public._fecha_factura_a(p_fecha date)
returns date
language plpgsql
stable
set search_path = ''
as $$
begin
  if p_fecha is null then
    raise exception 'Ingresá la fecha de la factura' using errcode = '22023';
  end if;
  if p_fecha < date '2000-01-01' or p_fecha > public.fecha_local(now()) then
    raise exception 'La fecha de la factura tiene que estar entre el 01/01/2000 y hoy' using errcode = '22023';
  end if;
  return p_fecha;
end;
$$;

revoke execute on function public._fecha_factura_a(date) from public, anon, authenticated;

-- Texto opcional con largo máximo: vacío = NULL. Uso interno.
create function public._texto_opcional(p_texto text, p_maximo int, p_nombre text)
returns text
language plpgsql
immutable
set search_path = ''
as $$
declare
  v text := nullif(btrim(p_texto), '');
begin
  if char_length(v) > p_maximo then
    raise exception '% no puede superar los % caracteres', p_nombre, p_maximo using errcode = '22023';
  end if;
  return v;
end;
$$;

revoke execute on function public._texto_opcional(text, int, text) from public, anon, authenticated;

-- Factura bloqueada para cambiarla. Uso interno.
create function public._factura_a_para_cambiar(p_factura_id bigint, p_sin_depositar boolean)
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_factura public.facturas_a;
begin
  select * into v_factura from public.facturas_a where id = p_factura_id for update;
  if v_factura.id is null then
    raise exception 'La factura no existe' using errcode = '22023';
  end if;
  if p_sin_depositar and v_factura.depositada_en is not null then
    raise exception 'La factura ya está depositada: no se pueden cambiar sus ventas ni quitarla'
      using errcode = 'P0001';
  end if;
  return v_factura;
end;
$$;

revoke execute on function public._factura_a_para_cambiar(bigint, boolean) from public, anon, authenticated;

create function public.crear_factura_a(
  p_empresa_id   bigint,
  p_venta_ids    bigint[],
  p_fecha        date,
  p_numero       text default null,
  p_nota         text default null,
  p_archivo_path text default null
)
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_empresa public.empresas;
  v_factura public.facturas_a;
  v_ids     bigint[];
  v_numero  text := public._texto_opcional(p_numero, 50, 'El número de la factura');
  v_nota    text := public._texto_opcional(p_nota, 500, 'La nota');
  v_fecha   date;
  v_archivo text;
begin
  perform public._exigir_admin();
  v_fecha := public._fecha_factura_a(p_fecha);

  select * into v_empresa from public.empresas where id = p_empresa_id for share;
  if v_empresa.id is null then
    raise exception 'Elegí la empresa de la factura' using errcode = '22023';
  end if;
  v_archivo := public._archivo_factura_a(p_archivo_path);

  v_ids := public._ventas_para_factura_a(v_empresa.id, p_venta_ids, null);

  insert into public.facturas_a (empresa_id, numero, fecha, nota, archivo_path, creada_por)
  values (v_empresa.id, v_numero, v_fecha, v_nota, v_archivo, auth.uid())
  returning * into v_factura;

  update public.ventas set factura_a_id = v_factura.id where id = any (v_ids);

  return v_factura;
end;
$$;

grant execute on function public.crear_factura_a(bigint, bigint[], date, text, text, text) to authenticated;

-- Reemplaza de una vez las ventas de la factura (agregar y quitar), mientras no esté depositada.
create function public.fijar_ventas_factura_a(p_factura_id bigint, p_venta_ids bigint[])
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_factura public.facturas_a;
  v_ids     bigint[];
begin
  perform public._exigir_admin();
  v_factura := public._factura_a_para_cambiar(p_factura_id, true);
  v_ids := public._ventas_para_factura_a(v_factura.empresa_id, p_venta_ids, v_factura.id);

  update public.ventas set factura_a_id = null
  where factura_a_id = v_factura.id and id <> all (v_ids);
  update public.ventas set factura_a_id = v_factura.id
  where id = any (v_ids) and factura_a_id is null;

  return v_factura;
end;
$$;

grant execute on function public.fijar_ventas_factura_a(bigint, bigint[]) to authenticated;

-- Número, fecha y nota (también de una depositada: no mueve dinero).
create function public.actualizar_factura_a(p_factura_id bigint, p_fecha date, p_numero text default null,
                                            p_nota text default null)
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_factura public.facturas_a;
  v_numero  text := public._texto_opcional(p_numero, 50, 'El número de la factura');
  v_nota    text := public._texto_opcional(p_nota, 500, 'La nota');
  v_fecha   date;
begin
  perform public._exigir_admin();
  v_fecha := public._fecha_factura_a(p_fecha);
  v_factura := public._factura_a_para_cambiar(p_factura_id, false);

  update public.facturas_a set numero = v_numero, fecha = v_fecha, nota = v_nota
  where id = v_factura.id
  returning * into v_factura;
  return v_factura;
end;
$$;

grant execute on function public.actualizar_factura_a(bigint, date, text, text) to authenticated;

-- Adjunta o reemplaza el archivo de la factura (NULL lo quita). El archivo viejo lo borra la UI.
create function public.adjuntar_archivo_factura_a(p_factura_id bigint, p_archivo_path text)
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_factura public.facturas_a;
  v_archivo text;
begin
  perform public._exigir_admin();
  v_archivo := public._archivo_factura_a(p_archivo_path);
  v_factura := public._factura_a_para_cambiar(p_factura_id, false);

  update public.facturas_a set archivo_path = v_archivo
  where id = v_factura.id
  returning * into v_factura;
  return v_factura;
end;
$$;

grant execute on function public.adjuntar_archivo_factura_a(bigint, text) to authenticated;

-- La empresa depositó: cobra todas las ventas pendientes sin anular de la factura (una fila en el libro
-- de transferencia por el total que cobró). Si ya estaban todas cobradas, se marca igual (sin dinero).
create function public.marcar_factura_a_depositada(p_factura_id bigint, p_comprobante_path text default null,
                                                   p_nota text default null)
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_factura     public.facturas_a;
  v_comprobante text;
  v_nota        text := public._texto_opcional(p_nota, 500, 'La nota del depósito');
begin
  perform public._exigir_admin();
  v_comprobante := public._archivo_factura_a(p_comprobante_path);

  select * into v_factura from public.facturas_a where id = p_factura_id for update;
  if v_factura.id is null then
    raise exception 'La factura no existe' using errcode = '22023';
  end if;
  if v_factura.depositada_en is not null then
    raise exception 'La factura ya estaba marcada como depositada' using errcode = 'P0001';
  end if;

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
$$;

grant execute on function public.marcar_factura_a_depositada(bigint, text, text) to authenticated;

-- Adjunta o reemplaza el comprobante del depósito (NULL lo quita). Solo de una factura depositada.
create function public.adjuntar_comprobante_factura_a(p_factura_id bigint, p_comprobante_path text)
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_factura     public.facturas_a;
  v_comprobante text;
begin
  perform public._exigir_admin();
  v_comprobante := public._archivo_factura_a(p_comprobante_path);
  v_factura := public._factura_a_para_cambiar(p_factura_id, false);
  if v_factura.depositada_en is null then
    raise exception 'El comprobante es del depósito: primero marcá la factura como depositada'
      using errcode = 'P0001';
  end if;

  update public.facturas_a set comprobante_path = v_comprobante
  where id = v_factura.id
  returning * into v_factura;
  return v_factura;
end;
$$;

grant execute on function public.adjuntar_comprobante_factura_a(bigint, text) to authenticated;

-- Quita una factura sin depositar: sus ventas quedan sin factura. Devuelve la fila borrada (la UI borra
-- su archivo del bucket con archivo_path).
create function public.eliminar_factura_a(p_factura_id bigint)
returns public.facturas_a
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_factura public.facturas_a;
begin
  perform public._exigir_admin();
  v_factura := public._factura_a_para_cambiar(p_factura_id, true);

  update public.ventas set factura_a_id = null where factura_a_id = v_factura.id;
  delete from public.facturas_a where id = v_factura.id;
  return v_factura;
end;
$$;

grant execute on function public.eliminar_factura_a(bigint) to authenticated;

-- 4. Vistas y reportes de la pantalla de empresas (solo admin) ---------------------------------------
create view public.v_ventas_empresas
with (security_invoker = true) as
select
  v.id,
  v.creado_en,
  public.fecha_local(v.creado_en)                                   as fecha_local,
  v.empresa_id,
  e.razon_social                                                    as empresa_razon_social,
  e.cuit                                                            as empresa_cuit,
  v.patente,
  v.servicio_id,
  v.servicio_nombre,
  cs.nombre                                                         as categoria_nombre,
  cert.nombre                                                       as certificado_nombre,
  (v.condicional_servicio_id is not null)                           as condicional,
  v.precio,
  v.turno_id,
  v.caja_id,
  cj.nombre                                                         as caja_nombre,
  v.usuario_id,
  u.nombre_completo                                                 as usuario_nombre,
  v.anulada,
  v.anulada_en,
  v.cobrada_en,
  v.cobrada_por,
  cp.nombre_completo                                                as cobrada_por_nombre,
  (v.cobrada_en is null and not v.anulada)                          as pendiente,
  (v.cobrada_en is not null and v.cobro_factura_a_id is null)       as cobrada_al_vender,
  v.factura_a_id,
  f.numero                                                          as factura_numero,
  v.cobro_factura_a_id,
  case when v.cobrada_en is null and not v.anulada
       then public.fecha_local(now()) - public.fecha_local(v.creado_en) end as dias_sin_cobrar,
  coalesce(v.cobrada_en is null and not v.anulada
           and public.fecha_local(now()) - public.fecha_local(v.creado_en) >= 7, false) as vencida
from public.ventas v
join public.empresas e on e.id = v.empresa_id
left join public.categorias_servicio cs on cs.id = v.categoria_id
left join public.certificados cert on cert.id = v.certificado_id
left join public.cajas cj on cj.id = v.caja_id
left join public.perfiles u on u.id = v.usuario_id
left join public.perfiles cp on cp.id = v.cobrada_por
left join public.facturas_a f on f.id = v.factura_a_id
where v.cliente_transferencia = 'empresa' and (select public.es_admin());

comment on view public.v_ventas_empresas is
  'Ventas por transferencia de empresas (solo admin, migración 65): cobradas/pendientes, factura A y días sin cobrar (vencida = 7 días o más). Paginar por id.';

grant select on public.v_ventas_empresas to authenticated;

create view public.v_facturas_a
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
  case when coalesce(t.pendientes, 0) > 0 then 'pendiente' else 'pagada' end as estado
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
) t on true;

comment on view public.v_facturas_a is
  'Facturas A con total (ventas sin anular), cobrado, pendiente y estado (pendiente si alguna venta sin anular no está cobrada; pagada si no). Solo admin.';

grant select on public.v_facturas_a to authenticated;

create function public.resumen_empresas()
returns table (empresa_id bigint, razon_social text, cuit text, activa boolean,
               pendientes_cantidad integer, pendientes_total numeric,
               cobradas_cantidad integer, cobradas_total numeric,
               sin_factura_cantidad integer, vencidas_cantidad integer, ultima_venta timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  return query
  select e.id, e.razon_social, e.cuit, e.activa,
         coalesce(r.pend_cant, 0)::integer, coalesce(r.pend_total, 0)::numeric(14,2),
         coalesce(r.cob_cant, 0)::integer, coalesce(r.cob_total, 0)::numeric(14,2),
         coalesce(r.sin_factura, 0)::integer, coalesce(r.vencidas, 0)::integer,
         r.ultima
  from public.empresas e
  left join lateral (
    select count(*) filter (where v.cobrada_en is null)                     as pend_cant,
           sum(v.precio) filter (where v.cobrada_en is null)                as pend_total,
           count(*) filter (where v.cobrada_en is not null)                 as cob_cant,
           sum(v.precio) filter (where v.cobrada_en is not null)            as cob_total,
           count(*) filter (where v.factura_a_id is null)                   as sin_factura,
           count(*) filter (where v.cobrada_en is null
                              and public.fecha_local(now()) - public.fecha_local(v.creado_en) >= 7) as vencidas,
           max(v.creado_en)                                                 as ultima
    from public.ventas v
    where v.empresa_id = e.id and not v.anulada
  ) r on true
  order by (coalesce(r.pend_total, 0) > 0) desc, coalesce(r.pend_total, 0) desc, lower(e.razon_social), e.id;
end;
$$;

grant execute on function public.resumen_empresas() to authenticated;

-- 5. Alerta de cobro: 7 días o más desde la venta ----------------------------------------------------
create function public.ventas_empresa_vencidas()
returns table (venta_id bigint, creado_en timestamptz, fecha date, dias integer, empresa_id bigint,
               empresa_razon_social text, patente text, servicio_nombre text, precio numeric,
               factura_a_id bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  return query
  select v.id, v.creado_en, public.fecha_local(v.creado_en),
         (public.fecha_local(now()) - public.fecha_local(v.creado_en))::integer,
         v.empresa_id, e.razon_social, v.patente, v.servicio_nombre, v.precio, v.factura_a_id
  from public.ventas v
  join public.empresas e on e.id = v.empresa_id
  where v.cliente_transferencia = 'empresa' and v.cobrada_en is null and not v.anulada
    and public.fecha_local(now()) - public.fecha_local(v.creado_en) >= 7
  order by v.creado_en, v.id;
end;
$$;

grant execute on function public.ventas_empresa_vencidas() to authenticated;

create function public.cantidad_ventas_empresa_vencidas()
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  return (select count(*)::integer
          from public.ventas v
          where v.cliente_transferencia = 'empresa' and v.cobrada_en is null and not v.anulada
            and public.fecha_local(now()) - public.fecha_local(v.creado_en) >= 7);
end;
$$;

grant execute on function public.cantidad_ventas_empresa_vencidas() to authenticated;

-- 6. Transferencias del turno (resumen del cierre) ---------------------------------------------------
-- Una fila para consumidor final y una por empresa, con cobradas y pendientes (sin anuladas). El cajero
-- (turno abierto) ve las cantidades; los montos, solo el admin (NULL para el cajero). volatile:
-- _turno_para_trabajar bloquea el turno.
create function public.transferencias_de_turno(p_turno_id bigint)
returns table (cliente public.cliente_transferencia, empresa_id bigint, empresa_razon_social text,
               cobradas_cantidad integer, cobradas_total numeric,
               pendientes_cantidad integer, pendientes_total numeric)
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
  select v.cliente_transferencia, v.empresa_id, e.razon_social,
         (count(*) filter (where v.cobrada_en is not null))::integer,
         case when v_admin then coalesce(sum(v.precio) filter (where v.cobrada_en is not null), 0) end::numeric(14,2),
         (count(*) filter (where v.cobrada_en is null))::integer,
         case when v_admin then coalesce(sum(v.precio) filter (where v.cobrada_en is null), 0) end::numeric(14,2)
  from public.ventas v
  left join public.empresas e on e.id = v.empresa_id
  where v.turno_id = v_turno.id and v.medio_pago = 'transferencia' and not v.anulada
  group by v.cliente_transferencia, v.empresa_id, e.razon_social
  order by v.cliente_transferencia, lower(e.razon_social) nulls first, v.empresa_id;
end;
$$;

grant execute on function public.transferencias_de_turno(bigint) to authenticated;

-- 7. Detalle de una fila del libro de Fondos (solo admin) -------------------------------------------
-- jsonb: { clave, cuenta, origen, tipo, sentido, fecha, descripcion, nota, monto, usuario_nombre,
--          turno: {id, caja_id, caja_nombre, abierto_en, cerrado_en, total_qr} | null,
--          factura: {id, empresa_id, empresa_razon_social, empresa_cuit, numero, fecha, nota,
--                    archivo_path, depositada_en, depositada_por_nombre, comprobante_path,
--                    deposito_nota} | null,
--          ventas: [{id, creado_en, patente, servicio_nombre, categoria_nombre, certificado_nombre,
--                    condicional, precio, monto, medio, anulada, anulada_en, caja_nombre,
--                    usuario_nombre, cliente_transferencia, empresa_razon_social, cobrada_en,
--                    cobrada_en_este_deposito}] }
-- Cierre de QR: las ventas QR del turno que contó el cierre (monto = la parte en QR; las anuladas después
-- del cierre vienen con anulada = true). Depósito: todas las ventas de la factura
-- (cobrada_en_este_deposito = las que cobró ese depósito). Venta o su reverso: esa venta. Resto: [].
create function public.detalle_movimiento_fondos(p_clave text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_fila    public.v_movimientos_fondos;
  v_turno   jsonb;
  v_factura jsonb;
  v_ventas  jsonb := '[]';
  v_cierre  timestamptz;
begin
  perform public._exigir_admin();
  if nullif(btrim(p_clave), '') is null then
    raise exception 'Elegí el movimiento' using errcode = '22023';
  end if;

  select * into v_fila from public.v_movimientos_fondos f where f.clave = p_clave;
  if v_fila.clave is null then
    raise exception 'El movimiento no existe' using errcode = '22023';
  end if;

  if v_fila.turno_id is not null then
    select jsonb_build_object('id', t.id, 'caja_id', t.caja_id, 'caja_nombre', c.nombre,
                              'abierto_en', t.abierto_en, 'cerrado_en', t.cerrado_en, 'total_qr', t.total_qr),
           t.cerrado_en
      into v_turno, v_cierre
    from public.turnos t join public.cajas c on c.id = t.caja_id
    where t.id = v_fila.turno_id;
  end if;

  if v_fila.factura_a_id is not null then
    select jsonb_build_object('id', f.id, 'empresa_id', f.empresa_id, 'empresa_razon_social', e.razon_social,
                              'empresa_cuit', e.cuit, 'numero', f.numero, 'fecha', f.fecha, 'nota', f.nota,
                              'archivo_path', f.archivo_path, 'depositada_en', f.depositada_en,
                              'depositada_por_nombre', dp.nombre_completo,
                              'comprobante_path', f.comprobante_path, 'deposito_nota', f.deposito_nota)
      into v_factura
    from public.facturas_a f
    join public.empresas e on e.id = f.empresa_id
    left join public.perfiles dp on dp.id = f.depositada_por
    where f.id = v_fila.factura_a_id;
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', x.id, 'creado_en', x.creado_en, 'patente', x.patente, 'servicio_nombre', x.servicio_nombre,
           'categoria_nombre', x.categoria_nombre, 'certificado_nombre', x.certificado_nombre,
           'condicional', x.condicional, 'precio', x.precio, 'monto', x.monto, 'medio', x.medio,
           'anulada', x.anulada, 'anulada_en', x.anulada_en, 'caja_nombre', x.caja_nombre,
           'usuario_nombre', x.usuario_nombre, 'cliente_transferencia', x.cliente_transferencia,
           'empresa_razon_social', x.empresa_razon_social, 'cobrada_en', x.cobrada_en,
           'cobrada_en_este_deposito', x.de_este_deposito) order by x.creado_en, x.id), '[]')
    into v_ventas
  from (
    select v.id, v.creado_en, v.patente, v.servicio_nombre, cs.nombre as categoria_nombre,
           cert.nombre as certificado_nombre, (v.condicional_servicio_id is not null) as condicional,
           v.precio,
           case when p_clave like 'cierre_qr:%' or p_clave like '%:qr'
                then (select p.monto from public.venta_pagos p where p.venta_id = v.id and p.medio = 'qr')
                else v.precio end as monto,
           coalesce(v.medio_pago::text, 'mixto') as medio,
           v.anulada, v.anulada_en, cj.nombre as caja_nombre, u.nombre_completo as usuario_nombre,
           v.cliente_transferencia::text as cliente_transferencia, e.razon_social as empresa_razon_social,
           v.cobrada_en,
           coalesce(v_fila.origen = 'deposito' and v.cobro_factura_a_id = v_fila.factura_a_id, false) as de_este_deposito
    from public.ventas v
    left join public.categorias_servicio cs on cs.id = v.categoria_id
    left join public.certificados cert on cert.id = v.certificado_id
    left join public.cajas cj on cj.id = v.caja_id
    left join public.perfiles u on u.id = v.usuario_id
    left join public.empresas e on e.id = v.empresa_id
    where case
            when p_clave like 'cierre_qr:%' then
              v.turno_id = v_fila.turno_id
              and exists (select 1 from public.venta_pagos p where p.venta_id = v.id and p.medio = 'qr')
              and (not v.anulada or v.anulada_en > v_cierre)
            when v_fila.origen = 'deposito' then v.factura_a_id = v_fila.factura_a_id
            else v.id = v_fila.venta_id
          end
  ) x;

  return jsonb_build_object(
    'clave', v_fila.clave, 'cuenta', v_fila.cuenta, 'origen', v_fila.origen, 'tipo', v_fila.tipo,
    'sentido', v_fila.sentido, 'fecha', v_fila.fecha, 'descripcion', v_fila.descripcion,
    'nota', v_fila.nota, 'monto', v_fila.monto, 'usuario_nombre', v_fila.usuario_nombre,
    'turno', v_turno, 'factura', v_factura, 'ventas', v_ventas);
end;
$$;

grant execute on function public.detalle_movimiento_fondos(text) to authenticated;

-- ---------------------------------------------------------------------
-- 20261216000066_nombre_empresa.sql
-- ---------------------------------------------------------------------
-- =====================================================================
-- 66 · nombre_empresa(): razón social de la empresa de una venta para quien no lee `empresas`
-- (decisión 2026-12-16). La tabla `empresas` es solo del admin (RLS), así que el cajero veía "Empresa"
-- a secas en las listas de ventas, también en su propio historial. Como `nombre_usuario`:
--   · el admin, de cualquier empresa;
--   · los demás, solo de una empresa que figura en una venta de un turno ABIERTO (las ventas que ya
--     leen por RLS). De un turno cerrado, NULL: el cajero no ve nada de los turnos cerrados.
-- Devuelve solo la razón social (ni CUIT, ni contacto, ni nota).
-- `v_movimientos_caja` la suma al final como `empresa_razon_social`.
-- =====================================================================

create function public.nombre_empresa(p_empresa_id bigint)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_usuario();

  return (
    select e.razon_social
    from public.empresas e
    where e.id = p_empresa_id
      and (public.es_admin()
           or exists (select 1 from public.ventas v join public.turnos t on t.id = v.turno_id
                      where v.empresa_id = e.id and t.cerrado_en is null))
  -- security definer: lee `empresas` y `turnos` sin su RLS (solo admin); devuelve un nombre, nunca
  -- datos de la empresa ni del turno.
  );
end;
$$;

revoke all on function public.nombre_empresa(bigint) from public;
grant execute on function public.nombre_empresa(bigint) to authenticated;

-- v_movimientos_caja: la misma de la 64 con `empresa_razon_social` al final (NULL en gastos y en ventas
-- sin empresa). Para el admin sale del join; para los demás, de nombre_empresa.
create or replace view public.v_movimientos_caja
with (security_invoker = true) as
 select 'venta'::text as tipo,
    v.id,
    v.creado_en as fecha,
    public.fecha_local(v.creado_en) as fecha_local,
    v.turno_id,
    v.caja_id,
    c.nombre as caja_nombre,
    v.usuario_id,
    coalesce(p.nombre_completo, public.nombre_usuario(v.usuario_id)) as usuario_nombre,
    v.servicio_nombre as concepto,
    cs.nombre as detalle,
    coalesce(v.medio_pago::text, 'mixto'::text) as medio,
    v.precio as monto,
    v.patente,
    v.sin_stock,
    v.anulada,
    v.anulada_motivo as motivo_anulacion,
    null::text as nota,
    v.servicio_id,
    null::bigint as categoria_gasto_id,
    (select jsonb_agg(jsonb_build_object('medio', vp.medio, 'monto', vp.monto) order by vp.medio)
       from public.venta_pagos vp
      where vp.venta_id = v.id) as pagos,
    v.descuento_nombre,
    v.monto_descuento,
    v.precio_lista,
    null::bigint as reemplazado_por,
    null::bigint as corrige_a,
    v.cliente_transferencia::text as cliente_transferencia,
    v.empresa_id,
    v.cobrada_en,
    case when v.empresa_id is not null
         then coalesce(e.razon_social, public.nombre_empresa(v.empresa_id)) end as empresa_razon_social
   from public.ventas v
     join public.cajas c on c.id = v.caja_id
     left join public.perfiles p on p.id = v.usuario_id
     left join public.categorias_servicio cs on cs.id = v.categoria_id
     left join public.empresas e on e.id = v.empresa_id
union all
 select 'gasto'::text as tipo,
    g.id,
    g.creado_en as fecha,
    public.fecha_local(g.creado_en) as fecha_local,
    g.turno_id,
    g.caja_id,
    c.nombre as caja_nombre,
    g.usuario_id,
    coalesce(p.nombre_completo, public.nombre_usuario(g.usuario_id)) as usuario_nombre,
    sub.nombre as concepto,
    rubro.nombre as detalle,
    g.fuente::text as medio,
    - g.monto as monto,
    null::text as patente,
    false as sin_stock,
    g.anulado as anulada,
    g.anulado_motivo as motivo_anulacion,
    g.nota,
    null::bigint as servicio_id,
    g.categoria_id as categoria_gasto_id,
    null::jsonb as pagos,
    null::text as descuento_nombre,
    null::numeric(12,2) as monto_descuento,
    null::numeric(12,2) as precio_lista,
    g.reemplazado_por,
    g.corrige_a,
    null::text as cliente_transferencia,
    null::bigint as empresa_id,
    null::timestamp with time zone as cobrada_en,
    null::text as empresa_razon_social
   from public.gastos g
     left join public.cajas c on c.id = g.caja_id
     left join public.perfiles p on p.id = g.usuario_id
     join public.categorias_gasto sub on sub.id = g.categoria_id
     left join public.categorias_gasto rubro on rubro.id = sub.padre_id;

grant select on public.v_movimientos_caja to authenticated;

-- ---------------------------------------------------------------------
-- 20261216000067_correcciones_revision.sql
-- ---------------------------------------------------------------------
-- =====================================================================
-- 67 · Correcciones de la revisión de código de las migraciones 64 a 66 (2026-12-16)
--
-- 1. Anulada después del cierre, por marca y no por horas. `anular_venta`/`anular_gasto` guardaban
--    `now()` (inicio de la transacción) y `cerrar_turno` `clock_timestamp()`: si la anulación esperaba
--    el `for update` del cierre, quedaba dentro de la foto (total_qr, total_gastos) con una hora ANTERIOR
--    al cierre y Fondos no hacía el reverso del QR. Ahora un trigger (después del bloqueo del turno, que
--    toman las RPC antes de anular) guarda `ventas.anulada_tras_cierre` / `gastos.anulado_tras_cierre`
--    y la hora real (`clock_timestamp()`). `v_movimientos_fondos` y `detalle_movimiento_fondos` usan la
--    marca. Relleno de las existentes con la regla de antes (hora de anulación > hora de cierre).
-- 2. Las transferencias de empresa PENDIENTES no suman a "Transferencia" ni al neto (decisión del
--    usuario): `v_turnos` (en vivo y foto: `turnos.total_transferencia` = cobrado al cerrar y
--    `total_transferencia_pendiente` aparte), `resumen_turnos`, `resumen_diario` y
--    `certificados_servicios_de_turno` (columnas de pendientes al final). `ventas_total`/`total_ventas`
--    siguen siendo lo vendido (incluye lo pendiente): efectivo + qr + transferencia + pendiente = total.
-- 3. Los impuestos con `qr` (la transferencia de antes) alcanzan también la transferencia bancaria. Rige
--    para las ventas nuevas: las fotos de `venta_impuestos` no cambian.
-- 4. Relleno de `turnos.cerrado_por` también desde `faltante_cierre`/`sobrante_cierre`.
-- 5. `_archivo_factura_a(path, empresa, factura, es_comprobante)`: carpeta de la empresa, sin repetir
--    el archivo de otra factura ni usar el mismo como factura y comprobante.
-- 6. `archivos_facturas_a_sin_uso()`: archivos sueltos del bucket (más de 1 día) para borrarlos.
-- 7. `detalle_movimiento_fondos`: en una fila de efectivo, el monto de cada venta es su parte en efectivo.
-- =====================================================================

-- 1. Anulada después del cierre ------------------------------------------------------------------------
alter table public.ventas
  add column anulada_tras_cierre boolean not null default false,
  add constraint ventas_anulada_tras_cierre check (not anulada_tras_cierre or (anulada and turno_id is not null));
alter table public.gastos
  add column anulado_tras_cierre boolean not null default false,
  add constraint gastos_anulado_tras_cierre check (not anulado_tras_cierre or (anulado and turno_id is not null));

comment on column public.ventas.anulada_tras_cierre is
  'Se anuló con el turno ya cerrado: sigue en la foto del cierre y Fondos hace el reverso (migración 67).';
comment on column public.gastos.anulado_tras_cierre is
  'Se anuló con el turno ya cerrado: sigue en la foto del cierre (migración 67).';

-- Relleno con la regla de antes (la única información que hay).
update public.ventas v set anulada_tras_cierre = true
from public.turnos t
where t.id = v.turno_id and v.anulada and t.cerrado_en is not null and v.anulada_en > t.cerrado_en;
update public.gastos g set anulado_tras_cierre = true
from public.turnos t
where t.id = g.turno_id and g.anulado and t.cerrado_en is not null and g.anulado_en > t.cerrado_en;

grant select (anulada_tras_cierre) on public.ventas to authenticated;

-- Al anular: el turno se lee bloqueado (las RPC ya lo tomaron `for update` antes; si no, espera al cierre
-- en curso) y se guarda la hora real.
create function public._ventas_anulada_tras_cierre()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.anulada_en := clock_timestamp();
  new.anulada_tras_cierre := new.turno_id is not null
    and (select t.cerrado_en is not null from public.turnos t where t.id = new.turno_id for share);
  return new;
end;
$$;

create function public._gastos_anulado_tras_cierre()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.anulado_en := clock_timestamp();
  new.anulado_tras_cierre := new.turno_id is not null
    and (select t.cerrado_en is not null from public.turnos t where t.id = new.turno_id for share);
  return new;
end;
$$;

revoke all on function public._ventas_anulada_tras_cierre() from public, anon, authenticated;
revoke all on function public._gastos_anulado_tras_cierre() from public, anon, authenticated;

create trigger ventas_anulada_tras_cierre
  before update of anulada on public.ventas
  for each row when (new.anulada and not old.anulada)
  execute function public._ventas_anulada_tras_cierre();
create trigger gastos_anulado_tras_cierre
  before update of anulado on public.gastos
  for each row when (new.anulado and not old.anulado)
  execute function public._gastos_anulado_tras_cierre();

-- 2. Pendiente de cobro aparte -----------------------------------------------------------------------
alter table public.turnos
  add column total_transferencia_pendiente numeric(12,2),
  add constraint turnos_total_transferencia_pendiente_no_nan check (total_transferencia_pendiente <> 'NaN'::numeric);

comment on column public.turnos.total_transferencia is
  'Foto del cierre: transferencias bancarias COBRADAS al cerrar (migración 67; las pendientes van en total_transferencia_pendiente).';
comment on column public.turnos.total_transferencia_pendiente is
  'Foto del cierre: transferencias de empresas pendientes de cobro al cerrar (migración 67).';

-- Cierres hechos con la 64: lo que no estaba cobrado al cerrar sale de total_transferencia.
update public.turnos t
set total_transferencia_pendiente = r.pendiente,
    total_transferencia = t.total_transferencia - r.pendiente
from (
  select t2.id,
         coalesce(sum(v.precio) filter (
           where v.medio_pago = 'transferencia'
             and (not v.anulada or v.anulada_tras_cierre)
             and (v.cobrada_en is null or v.cobrada_en > t2.cerrado_en)), 0) as pendiente
  from public.turnos t2
  left join public.ventas v on v.turno_id = t2.id
  where t2.cerrado_en is not null
  group by t2.id
) r
where r.id = t.id;

-- 4. cerrado_por de los cierres sin `cierre_turno` (esperado $ 0): del faltante o sobrante. Un cierre sin
--    ningún movimiento (esperado $ 0 y contado $ 0) queda en NULL.
update public.turnos t
set cerrado_por = m.usuario_id
from (
  select distinct on (me.turno_id) me.turno_id, me.usuario_id
  from public.movimientos_efectivo me
  where me.tipo::text in ('cierre_turno', 'faltante_cierre', 'sobrante_cierre') and me.turno_id is not null
  order by me.turno_id, me.id
) m
where m.turno_id = t.id and t.cerrado_en is not null and t.cerrado_por is null;


-- v_turnos: "Transferencia" y "Neto" solo con lo cobrado; la foto del pendiente al final.
create or replace view public.v_turnos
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
  -- Solo lo cobrado (migración 67): lo pendiente va en ventas_transferencia_pendiente.
  coalesce(vp.transferencia, 0)::numeric(14,2)               as ventas_transferencia,
  coalesce(v.transferencia_pendiente, 0)::numeric(14,2)      as ventas_transferencia_pendiente,
  coalesce(v.total, 0)::numeric(14,2)                        as ventas_total,
  coalesce(g.total, 0)::numeric(14,2)                        as gastos_total,
  -- Neto = lo cobrado − gastos (las transferencias pendientes no suman, migración 67).
  (coalesce(v.total, 0) - coalesce(v.transferencia_pendiente, 0) - coalesce(g.total, 0))::numeric(14,2) as neto,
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
  cp.nombre_completo                                         as cerrado_por_nombre,
  t.total_transferencia_pendiente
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
         sum(pg.monto) filter (where pg.medio = 'transferencia' and ventas.cobrada_en is not null) as transferencia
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

-- v_movimientos_fondos (la de la 64): el reverso del QR usa la marca, no la comparación de horas.
create or replace view public.v_movimientos_fondos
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
    and (v.turno_id is null or v.anulada_tras_cierre)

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

grant select on public.v_movimientos_fondos to authenticated;

-- resumen_diario (misma firma): transferencia cobrada y flujo neto sin lo pendiente.
create or replace function public.resumen_diario(p_desde date default null, p_hasta date default null)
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
           -- Solo lo cobrado (migración 67): lo pendiente va en total_transferencia_pendiente.
           sum(p.monto) filter (where p.medio = 'transferencia' and v.cobrada_en is not null) as transferencia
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
    -- Flujo neto = lo cobrado − gastos (las transferencias pendientes no suman, migración 67).
    (coalesce(vd.monto, 0) - coalesce(vd.pendiente, 0) - coalesce(gd.monto, 0))::numeric(14,2),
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

-- certificados_servicios_de_turno: transferencia solo cobradas y las pendientes aparte (columnas al final).
drop function public.certificados_servicios_de_turno(bigint);
create function public.certificados_servicios_de_turno(p_turno_id bigint)
returns table (agrupacion text, id bigint, nombre text, categoria_nombre text, condicional boolean,
               precio numeric, cantidad integer, anuladas integer, efectivo_cantidad integer,
               qr_cantidad integer, transferencia_cantidad integer, efectivo_total numeric,
               qr_total numeric, transferencia_total numeric,
               transferencia_pendiente_cantidad integer, transferencia_pendiente_total numeric)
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
    select v.id, v.servicio_id, v.certificado_id, v.sin_stock, v.anulada, v.medio_pago, v.precio,
           (v.medio_pago = 'transferencia' and v.cobrada_en is null) as pendiente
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
           0 as transferencia_pendiente_cantidad, null::numeric(14,2) as transferencia_pendiente_total,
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
           (count(d.id) filter (where not d.anulada and d.medio_pago = 'transferencia' and not d.pendiente))::integer,
           case when v_admin then coalesce(sum(d.precio) filter (
             where not d.anulada and d.medio_pago = 'efectivo'), 0) end::numeric(14,2),
           case when v_admin then coalesce(sum(d.precio) filter (
             where not d.anulada and d.medio_pago = 'qr'), 0) end::numeric(14,2),
           case when v_admin then coalesce(sum(d.precio) filter (
             where not d.anulada and d.medio_pago = 'transferencia' and not d.pendiente), 0) end::numeric(14,2),
           (count(d.id) filter (where not d.anulada and d.pendiente))::integer,
           case when v_admin then coalesce(sum(d.precio) filter (
             where not d.anulada and d.pendiente), 0) end::numeric(14,2),
           2, cs.nombre
    from public.servicios s
    join public.categorias_servicio cs on cs.id = s.categoria_id
    left join del_turno d on d.servicio_id = s.id
    group by s.id, s.nombre, s.precio, s.activo, cs.nombre, cs.activa
    having (s.activo and cs.activa) or count(d.id) > 0
  )
  select x.agrupacion, x.id, x.nombre, x.categoria_nombre, x.condicional, x.precio, x.cantidad,
         x.anuladas, x.efectivo_cantidad, x.qr_cantidad, x.transferencia_cantidad, x.efectivo_total,
         x.qr_total, x.transferencia_total, x.transferencia_pendiente_cantidad, x.transferencia_pendiente_total
  from (select * from certificados union all select * from servicios) x
  order by x.grupo, x.orden_categoria nulls first, x.nombre, x.id;
end;
$$;

grant execute on function public.certificados_servicios_de_turno(bigint) to authenticated;


-- cerrar_turno (misma firma): foto con la transferencia cobrada y la pendiente aparte; cerrado_por siempre.
create or replace function public.cerrar_turno(p_turno_id bigint, p_efectivo_contado numeric, p_observaciones text DEFAULT NULL::text)
 RETURNS turnos
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
      total_transferencia_pendiente = r.transferencia_pendiente,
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
      -- Transferencia: lo cobrado al cerrar; lo pendiente de empresas, aparte (migración 67).
      coalesce(sum(p.monto) filter (where p.medio = 'transferencia' and v.cobrada_en is not null), 0)
                                                                                  as transferencia,
      coalesce(sum(p.monto) filter (where p.medio = 'transferencia' and v.cobrada_en is null), 0)
                                                                                  as transferencia_pendiente,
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
$function$;

-- 3. Impuestos: los que alcanzaban a `qr` (la transferencia de antes) alcanzan también la bancaria.
--    Solo las ventas nuevas: `venta_impuestos` es foto y no se recalcula.
update public.impuestos i
set medios = (select array_agg(m order by m) from unnest(i.medios || 'transferencia'::public.medio_pago) as u(m))
where 'qr' = any (i.medios) and not 'transferencia' = any (i.medios);

-- 5. Archivos de facturas A ---------------------------------------------------------------------------
-- Un archivo es de una sola factura y de un solo uso (factura o comprobante).
create unique index facturas_a_archivo_unico on public.facturas_a (archivo_path) where archivo_path is not null;
create unique index facturas_a_comprobante_unico on public.facturas_a (comprobante_path) where comprobante_path is not null;

drop function public._archivo_factura_a(text);

-- NULL o el path, validado: subido al bucket, en la carpeta de la empresa (`empresa/<id>/…`, la que usa
-- la pantalla), sin ser de otra factura y sin ser a la vez archivo y comprobante de la misma.
create function public._archivo_factura_a(p_path text, p_empresa_id bigint, p_factura_id bigint,
                                          p_es_comprobante boolean)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_path    text := nullif(btrim(p_path), '');
  v_carpeta text := format('empresa/%s/', p_empresa_id);
begin
  if v_path is null then
    return null;
  end if;
  if char_length(v_path) > 500 then
    raise exception 'El nombre del archivo es demasiado largo' using errcode = '22023';
  end if;
  if left(v_path, char_length(v_carpeta)) <> v_carpeta or char_length(v_path) = char_length(v_carpeta)
     or strpos(v_path, '..') > 0 then
    raise exception 'El archivo no es de la carpeta de esta empresa: subilo de nuevo desde la factura'
      using errcode = '22023';
  end if;
  if not exists (select 1 from storage.objects o where o.bucket_id = 'facturas-a' and o.name = v_path) then
    raise exception 'El archivo no está subido: volvé a subirlo' using errcode = '22023';
  end if;
  if exists (select 1 from public.facturas_a f
             where f.id is distinct from p_factura_id
               and (f.archivo_path = v_path or f.comprobante_path = v_path)) then
    raise exception 'Ese archivo ya está en otra factura: subí uno nuevo' using errcode = '22023';
  end if;
  if p_factura_id is not null and exists (
       select 1 from public.facturas_a f
       where f.id = p_factura_id
         and (case when p_es_comprobante then f.archivo_path else f.comprobante_path end) = v_path) then
    raise exception 'La factura y el comprobante del depósito tienen que ser archivos distintos'
      using errcode = '22023';
  end if;
  return v_path;
end;
$$;

revoke all on function public._archivo_factura_a(text, bigint, bigint, boolean) from public, anon, authenticated;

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
  v_numero  text := public._texto_opcional(p_numero, 50, 'El número de la factura');
  v_nota    text := public._texto_opcional(p_nota, 500, 'La nota');
  v_fecha   date;
  v_archivo text;
begin
  perform public._exigir_admin();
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

create or replace function public.adjuntar_archivo_factura_a(p_factura_id bigint, p_archivo_path text)
 RETURNS facturas_a
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_factura public.facturas_a;
  v_archivo text;
begin
  perform public._exigir_admin();
  v_factura := public._factura_a_para_cambiar(p_factura_id, false);
  v_archivo := public._archivo_factura_a(p_archivo_path, v_factura.empresa_id, v_factura.id, false);

  update public.facturas_a set archivo_path = v_archivo
  where id = v_factura.id
  returning * into v_factura;
  return v_factura;
end;
$function$;

create or replace function public.adjuntar_comprobante_factura_a(p_factura_id bigint, p_comprobante_path text)
 RETURNS facturas_a
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_factura     public.facturas_a;
  v_comprobante text;
begin
  perform public._exigir_admin();
  v_factura := public._factura_a_para_cambiar(p_factura_id, false);
  v_comprobante := public._archivo_factura_a(p_comprobante_path, v_factura.empresa_id, v_factura.id, true);
  if v_factura.depositada_en is null then
    raise exception 'El comprobante es del depósito: primero marcá la factura como depositada'
      using errcode = 'P0001';
  end if;

  update public.facturas_a set comprobante_path = v_comprobante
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
  v_nota        text := public._texto_opcional(p_nota, 500, 'La nota del depósito');
begin
  perform public._exigir_admin();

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

-- 6. Archivos sueltos del bucket (subidos y nunca guardados en una factura, o reemplazados): la pantalla
--    de Facturas A los borra por la API de Storage. Más de 1 día, así nunca toca una subida en curso.
create function public.archivos_facturas_a_sin_uso()
returns table (path text, subido_en timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public._exigir_admin();
  return query
  select o.name, o.created_at
  from storage.objects o
  where o.bucket_id = 'facturas-a'
    and o.name is not null
    and o.created_at < now() - interval '1 day'
    and not exists (select 1 from public.facturas_a f
                    where f.archivo_path = o.name or f.comprobante_path = o.name)
  order by o.created_at, o.name
  limit 1000;
end;
$$;

revoke all on function public.archivos_facturas_a_sin_uso() from public, anon;
grant execute on function public.archivos_facturas_a_sin_uso() to authenticated;

-- 7. detalle_movimiento_fondos (misma firma): monto por medio y la marca de anulada tras el cierre.
create or replace function public.detalle_movimiento_fondos(p_clave text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_fila    public.v_movimientos_fondos;
  v_turno   jsonb;
  v_factura jsonb;
  v_ventas  jsonb := '[]';
  v_cierre  timestamptz;
begin
  perform public._exigir_admin();
  if nullif(btrim(p_clave), '') is null then
    raise exception 'Elegí el movimiento' using errcode = '22023';
  end if;

  select * into v_fila from public.v_movimientos_fondos f where f.clave = p_clave;
  if v_fila.clave is null then
    raise exception 'El movimiento no existe' using errcode = '22023';
  end if;

  if v_fila.turno_id is not null then
    select jsonb_build_object('id', t.id, 'caja_id', t.caja_id, 'caja_nombre', c.nombre,
                              'abierto_en', t.abierto_en, 'cerrado_en', t.cerrado_en, 'total_qr', t.total_qr),
           t.cerrado_en
      into v_turno, v_cierre  -- v_cierre ya no decide nada (migración 67: anulada_tras_cierre)
    from public.turnos t join public.cajas c on c.id = t.caja_id
    where t.id = v_fila.turno_id;
  end if;

  if v_fila.factura_a_id is not null then
    select jsonb_build_object('id', f.id, 'empresa_id', f.empresa_id, 'empresa_razon_social', e.razon_social,
                              'empresa_cuit', e.cuit, 'numero', f.numero, 'fecha', f.fecha, 'nota', f.nota,
                              'archivo_path', f.archivo_path, 'depositada_en', f.depositada_en,
                              'depositada_por_nombre', dp.nombre_completo,
                              'comprobante_path', f.comprobante_path, 'deposito_nota', f.deposito_nota)
      into v_factura
    from public.facturas_a f
    join public.empresas e on e.id = f.empresa_id
    left join public.perfiles dp on dp.id = f.depositada_por
    where f.id = v_fila.factura_a_id;
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', x.id, 'creado_en', x.creado_en, 'patente', x.patente, 'servicio_nombre', x.servicio_nombre,
           'categoria_nombre', x.categoria_nombre, 'certificado_nombre', x.certificado_nombre,
           'condicional', x.condicional, 'precio', x.precio, 'monto', x.monto, 'medio', x.medio,
           'anulada', x.anulada, 'anulada_en', x.anulada_en, 'caja_nombre', x.caja_nombre,
           'usuario_nombre', x.usuario_nombre, 'cliente_transferencia', x.cliente_transferencia,
           'empresa_razon_social', x.empresa_razon_social, 'cobrada_en', x.cobrada_en,
           'cobrada_en_este_deposito', x.de_este_deposito) order by x.creado_en, x.id), '[]')
    into v_ventas
  from (
    select v.id, v.creado_en, v.patente, v.servicio_nombre, cs.nombre as categoria_nombre,
           cert.nombre as certificado_nombre, (v.condicional_servicio_id is not null) as condicional,
           v.precio,
           -- La parte de la venta en el medio de esta fila (en una mixta, no el precio entero).
           coalesce((select p.monto from public.venta_pagos p
                     where p.venta_id = v.id
                       and p.medio = case when p_clave like 'cierre_qr:%' or p_clave like '%:qr' then 'qr'
                                          when v_fila.cuenta = 'efectivo' then 'efectivo'
                                          else 'transferencia' end::public.medio_pago),
                    v.precio) as monto,
           coalesce(v.medio_pago::text, 'mixto') as medio,
           v.anulada, v.anulada_en, cj.nombre as caja_nombre, u.nombre_completo as usuario_nombre,
           v.cliente_transferencia::text as cliente_transferencia, e.razon_social as empresa_razon_social,
           v.cobrada_en,
           coalesce(v_fila.origen = 'deposito' and v.cobro_factura_a_id = v_fila.factura_a_id, false) as de_este_deposito
    from public.ventas v
    left join public.categorias_servicio cs on cs.id = v.categoria_id
    left join public.certificados cert on cert.id = v.certificado_id
    left join public.cajas cj on cj.id = v.caja_id
    left join public.perfiles u on u.id = v.usuario_id
    left join public.empresas e on e.id = v.empresa_id
    where case
            when p_clave like 'cierre_qr:%' then
              v.turno_id = v_fila.turno_id
              and exists (select 1 from public.venta_pagos p where p.venta_id = v.id and p.medio = 'qr')
              and (not v.anulada or v.anulada_tras_cierre)
            when v_fila.origen = 'deposito' then v.factura_a_id = v_fila.factura_a_id
            else v.id = v_fila.venta_id
          end
  ) x;

  return jsonb_build_object(
    'clave', v_fila.clave, 'cuenta', v_fila.cuenta, 'origen', v_fila.origen, 'tipo', v_fila.tipo,
    'sentido', v_fila.sentido, 'fecha', v_fila.fecha, 'descripcion', v_fila.descripcion,
    'nota', v_fila.nota, 'monto', v_fila.monto, 'usuario_nombre', v_fila.usuario_nombre,
    'turno', v_turno, 'factura', v_factura, 'ventas', v_ventas);
end;
$function$;

-- ---------------------------------------------------------------------
-- 20261216000068_auditoria_seguridad.sql
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- 20261216000069_auditoria_seguridad_2.sql
-- ---------------------------------------------------------------------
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

commit;
