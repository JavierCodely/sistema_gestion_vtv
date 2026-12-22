-- Migración 63: topes de tiempo del rol facturacion_app.
begin;
\ir _helpers.psql
select plan(1);

select set_eq(
  $$select unnest(setconfig) from pg_db_role_setting s join pg_roles r on r.oid = s.setrole
    where r.rolname = 'facturacion_app' and s.setdatabase = 0$$,
  array['statement_timeout=30s', 'lock_timeout=10s', 'idle_in_transaction_session_timeout=60s'],
  'facturacion_app: la base corta consultas de más de 30 s, esperas de bloqueo de más de 10 s y transacciones colgadas');

select * from finish();
rollback;
