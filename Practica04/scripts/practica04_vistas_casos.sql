-- =====================================================================
-- Práctica 04 - VISTAS DE TRAZABILIDAD POR CASO DE PRUEBA
-- Ejecutar como root (una sola vez)
-- =====================================================================

USE db_test_7b;

-- ---------------------------------------------------------------------
-- 1) Tabla de control: cuándo empezó y terminó cada caso
--    La vista toma de tb_logs todo lo que pasó en ese intervalo
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS tb_practica04_casos (
    ID      TINYINT UNSIGNED NOT NULL PRIMARY KEY,
    nombre  VARCHAR(150)     NOT NULL,
    inicio  DATETIME         NULL,
    fin     DATETIME         NULL
);

INSERT INTO tb_practica04_casos (ID, nombre, inicio, fin) VALUES
    (1, 'Caso 1 - Compra exitosa',                                   '2026-12-02 21:19:00', '2026-12-02 21:26:00'),
    (2, 'Caso 2 - Ultimo pago rechazado, reclamacion y reenvio',     NULL, NULL),
    (3, 'Caso 3 - Cancelacion parcial y reembolso',                  NULL, NULL),
    (4, 'Caso 4 - Mismo proveedor, entrega en punto de recoleccion', NULL, NULL),
    (5, 'Caso 5 - Compra fallida por falta de inventario',           NULL, NULL);

-- ---------------------------------------------------------------------
-- 2) Vista base: bitácora de TODOS los casos, ya clasificada
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_practica04_bitacora AS
SELECT
    c.ID     AS caso_id,
    c.nombre AS caso,
    CASE
        WHEN l.table_name IN ('tb_users', 'tb_people')                   THEN 'Registro / Inicio de sesion'
        WHEN l.table_name IN ('tb_carts', 'tbd_carts_items')             THEN 'Carrito'
        WHEN l.table_name = 'tb_buyer_orders' AND l.table_operation = 'Create' THEN 'Orden de compra'
        WHEN l.table_name = 'tbd_order_items'                            THEN 'Orden de compra'
        WHEN l.table_name IN ('tb_user_addresses', 'tbd_address_components') THEN 'Domicilio de envio'
        WHEN l.table_name = 'tbd_user_payment_methods'                   THEN 'Metodo de pago'
        WHEN l.table_name = 'tb_payments'                                THEN 'Pago'
        WHEN l.table_name = 'tb_payment_transaction'                     THEN 'Transaccion bancaria'
        WHEN l.table_name = 'tb_products'                                THEN 'Inventario'
        WHEN l.table_name = 'tb_buyer_orders'                            THEN 'Procesamiento de orden'
        WHEN l.table_name = 'tb_shipments'                               THEN 'Envio'
        WHEN l.table_name IN ('tb_returns', 'tbd_return_items')          THEN 'Reclamacion'
        WHEN l.table_name IN ('tb_order_cancellations', 'tbd_cancellation_items') THEN 'Cancelacion'
        WHEN l.table_name = 'tb_refunds'                                 THEN 'Reembolso'
        ELSE 'Otro'
    END AS fase,
    CASE
        WHEN l.db_user LIKE 'root@%' THEN 'sistema'
        WHEN l.table_name IN ('tb_users', 'tb_people')
             AND l.table_operation = 'Create' THEN 'user_not_registered'
        ELSE 'buyer'
    END AS rol,
    SUBSTRING_INDEX(l.db_user, '@', 1) AS usuario_ejecutor,
    l.db_user                          AS conexion_bd,
    l.operation_date                   AS fecha_evento,
    l.table_name                       AS tabla_modificada,
    l.table_operation                  AS operacion,
    l.operation_description            AS detalle_evento,
    l.ID                               AS id_log
FROM tb_logs l
JOIN tb_practica04_casos c
  ON c.inicio IS NOT NULL
 AND l.operation_date >= c.inicio
 AND l.operation_date <= COALESCE(c.fin, NOW());

-- ---------------------------------------------------------------------
-- 3) Una vista por caso (mismas columnas que las de tus compañeros)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_practica04_caso_1 AS
SELECT caso, fase, rol, usuario_ejecutor, conexion_bd, fecha_evento,
       tabla_modificada, operacion, detalle_evento
FROM vw_practica04_bitacora WHERE caso_id = 1 ORDER BY id_log;

CREATE OR REPLACE VIEW vw_practica04_caso_2 AS
SELECT caso, fase, rol, usuario_ejecutor, conexion_bd, fecha_evento,
       tabla_modificada, operacion, detalle_evento
FROM vw_practica04_bitacora WHERE caso_id = 2 ORDER BY id_log;

CREATE OR REPLACE VIEW vw_practica04_caso_3 AS
SELECT caso, fase, rol, usuario_ejecutor, conexion_bd, fecha_evento,
       tabla_modificada, operacion, detalle_evento
FROM vw_practica04_bitacora WHERE caso_id = 3 ORDER BY id_log;

CREATE OR REPLACE VIEW vw_practica04_caso_4 AS
SELECT caso, fase, rol, usuario_ejecutor, conexion_bd, fecha_evento,
       tabla_modificada, operacion, detalle_evento
FROM vw_practica04_bitacora WHERE caso_id = 4 ORDER BY id_log;

CREATE OR REPLACE VIEW vw_practica04_caso_5 AS
SELECT caso, fase, rol, usuario_ejecutor, conexion_bd, fecha_evento,
       tabla_modificada, operacion, detalle_evento
FROM vw_practica04_bitacora WHERE caso_id = 5 ORDER BY id_log;

-- ---------------------------------------------------------------------
-- 4) Probar con el Caso 1
-- ---------------------------------------------------------------------
SELECT * FROM vw_practica04_caso_1;
