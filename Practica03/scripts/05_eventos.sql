SET NAMES utf8mb4;
USE db_test_7b;

/* El programador de eventos debe estar encendido (requiere privilegio de root).
   Para que siga encendido al reiniciar el servidor agrega en my.cnf / my.ini:
       event_scheduler = ON                                                    */
SET GLOBAL event_scheduler = ON;

DROP EVENT IF EXISTS ev_daily_inventory_summary;
DROP EVENT IF EXISTS ev_discontinue_stale_products;
DROP EVENT IF EXISTS ev_deactivate_inactive_users;
DROP EVENT IF EXISTS ev_test_inventory_summary_once;
DROP PROCEDURE IF EXISTS sp_log_inventory_summary;

DELIMITER $$

/* ------------------------------------------------------------------------------ */
CREATE PROCEDURE sp_log_inventory_summary(IN p_origin VARCHAR(60))
COMMENT 'Registra en tb_logs un resumen del inventario de productos'
BEGIN
    INSERT INTO tb_logs (table_name, table_operation, db_user,
                         operation_description, operation_status)
    SELECT 'tb_products', 'Read', USER(),
           CONCAT('Resumen de inventario (', COALESCE(p_origin, 'manual'), '): ',
                  'total=',          COUNT(*),
                  '; disponibles=',  SUM(status = 1 AND current_stock > 0),
                  '; agotados=',     SUM(status = 1 AND current_stock = 0),
                  '; descontinuados=', SUM(status = 0)),
           b'1'
    FROM tb_products;
END$$

/* ------------------------------------------------------------------------------ */
CREATE EVENT ev_daily_inventory_summary
    ON SCHEDULE EVERY 1 DAY
    STARTS (CURRENT_DATE + INTERVAL 23 HOUR + INTERVAL 55 MINUTE)
    ON COMPLETION PRESERVE
    ENABLE
    COMMENT 'Resumen diario del inventario en la bitacora'
DO
    CALL sp_log_inventory_summary('ev_daily_inventory_summary')$$

/* ------------------------------------------------------------------------------ */
CREATE EVENT ev_discontinue_stale_products
    ON SCHEDULE EVERY 1 DAY
    STARTS (CURRENT_DATE + INTERVAL 1 DAY + INTERVAL 10 MINUTE)
    ON COMPLETION PRESERVE
    ENABLE
    COMMENT 'Descontinua productos agotados sin movimiento en 30 dias'
DO
BEGIN
    UPDATE tb_products
    SET    status = 0
    WHERE  status = 1
      AND  current_stock = 0
      AND  last_update < NOW() - INTERVAL 30 DAY;

    UPDATE tbd_products_users_providers pup
    JOIN   tb_products p ON p.product_id = pup.product_id
    SET    pup.status = b'0'
    WHERE  p.status = 0 AND pup.status = b'1';
END$$

/* ------------------------------------------------------------------------------ */
CREATE EVENT ev_deactivate_inactive_users
    ON SCHEDULE EVERY 1 WEEK
    STARTS (CURRENT_DATE + INTERVAL 1 DAY + INTERVAL 2 HOUR)
    ON COMPLETION PRESERVE
    ENABLE
    COMMENT 'Desactiva cuentas sin inicio de sesion en el ultimo anio'
DO
BEGIN
    UPDATE tb_users
    SET    status = b'0'
    WHERE  status = b'1'
      AND  last_login IS NOT NULL
      AND  last_login < NOW() - INTERVAL 1 YEAR;

    UPDATE tb_people pe
    JOIN   tb_users u ON u.ID = pe.id_user
    SET    pe.status = b'0'
    WHERE  u.status = b'0' AND pe.status = b'1';
END$$

/* ------------------------------------------------------------------------------ */
CREATE EVENT ev_test_inventory_summary_once
    ON SCHEDULE AT CURRENT_TIMESTAMP + INTERVAL 1 MINUTE
    ON COMPLETION PRESERVE      -- se conserva (deshabilitado) como evidencia
    ENABLE
    COMMENT 'Evento diferido de prueba: se ejecuta una sola vez'
DO
    CALL sp_log_inventory_summary('ev_test_inventory_summary_once')$$

DELIMITER ;


/* ------------------------------------------------------------------------------
   VERIFICACION (espera 1 minuto y vuelve a ejecutar este bloque)
   ------------------------------------------------------------------------------ */
SELECT @@event_scheduler AS event_scheduler;

SELECT EVENT_NAME, EVENT_TYPE, INTERVAL_VALUE, INTERVAL_FIELD,
       STARTS, EXECUTE_AT, LAST_EXECUTED, STATUS
FROM information_schema.EVENTS
WHERE EVENT_SCHEMA = 'db_test_7b';

SELECT * FROM tb_logs
WHERE operation_description LIKE 'Resumen de inventario%'
ORDER BY ID DESC LIMIT 5;
