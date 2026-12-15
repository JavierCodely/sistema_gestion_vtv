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
