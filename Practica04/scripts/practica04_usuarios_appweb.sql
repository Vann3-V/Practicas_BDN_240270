-- =====================================================================
-- Práctica 04 - Usuarios de conexión de la aplicación
-- AppWeb y AppMobile reciben los roles user_not_registered y buyer.
-- Al conectarse inician con user_not_registered; la aplicación activa
-- buyer con SET ROLE cuando el cliente ya está registrado.
-- Ejecutar como root
-- NOTA: cambia las contraseñas antes de ejecutar; no subas contraseñas reales al repositorio.
-- =====================================================================

CREATE USER IF NOT EXISTS 'AppWeb'@'%'    IDENTIFIED BY 'CAMBIAR_PASSWORD';
CREATE USER IF NOT EXISTS 'AppMobile'@'%' IDENTIFIED BY 'CAMBIAR_PASSWORD';

GRANT 'user_not_registered', 'buyer' TO 'AppWeb'@'%', 'AppMobile'@'%';

SET DEFAULT ROLE 'user_not_registered' TO 'AppWeb'@'%', 'AppMobile'@'%';

SHOW GRANTS FOR 'AppWeb'@'%';
SHOW GRANTS FOR 'AppMobile'@'%';
