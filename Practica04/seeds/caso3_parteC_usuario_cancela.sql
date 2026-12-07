-- =====================================================================
-- Práctica 04 - CASO DE PRUEBA 3
-- PARTE C: el USUARIO cancela un producto de su pedido
-- Ejecutar en Workbench con la conexión AppWeb, DESPUÉS de la Parte B
-- =====================================================================

USE db_test_7b;

SELECT CURRENT_USER() AS conexion;   -- debe decir AppWeb@%

SET ROLE 'buyer';

SELECT MAX(ID) INTO @v_order FROM tb_buyer_orders;

-- El usuario elige uno de los 3 productos para cancelarlo
SELECT product_ID, product_name, quantity
INTO @v_product, @v_product_name, @v_qty
FROM tbd_order_items
WHERE seller_order_ID = @v_order
ORDER BY RAND()
LIMIT 1;

-- ---------------------------------------------------------------------
-- 10) Registrar la cancelación parcial
-- ---------------------------------------------------------------------
INSERT INTO tb_order_cancellations (order_ID, reason, status, creation_date, created_by)
VALUES (@v_order,
        CONCAT('Cancelación parcial solicitada por el cliente: ', @v_product_name),
        1, NOW(), CURRENT_USER());
SET @v_cancel = LAST_INSERT_ID();

INSERT INTO tbd_cancellation_items (cancellation_ID, product_ID, quantity, creation_date, created_by)
VALUES (@v_cancel, @v_product, @v_qty, NOW(), CURRENT_USER());

-- Evidencia
SELECT c.ID AS cancelacion, c.order_ID AS orden, c.reason,
       ci.product_ID, ci.quantity, c.created_by
FROM tb_order_cancellations c
JOIN tbd_cancellation_items ci ON ci.cancellation_ID = c.ID
WHERE c.ID = @v_cancel;
