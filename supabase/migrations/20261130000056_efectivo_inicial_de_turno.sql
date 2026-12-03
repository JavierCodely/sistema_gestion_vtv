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
