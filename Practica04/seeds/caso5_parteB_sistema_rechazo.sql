-- =====================================================================
-- Práctica 04 - CASO DE PRUEBA 5
-- PARTE B: el SISTEMA detecta falta de inventario, NO atiende la orden,
--          la cancela y reasigna el cupón al usuario
-- Ejecutar en Workbench con la conexión root, JUSTO DESPUÉS de la Parte A
-- =====================================================================

USE db_test_7b;
SET SQL_SAFE_UPDATES = 0;

SELECT MAX(ID) INTO @v_order FROM tb_buyer_orders;
SELECT buyer_ID INTO @v_user FROM tb_buyer_orders WHERE ID = @v_order;
SELECT ID, user_payment_method_ID INTO @v_payment, @v_method
FROM tb_payments WHERE order_ID = @v_order LIMIT 1;

SELECT @v_order AS orden, @v_user AS usuario, @v_payment AS pago, @v_method AS cupon;

-- ---------------------------------------------------------------------
-- 7) Verificación de inventario
-- ---------------------------------------------------------------------
SELECT oi.product_ID, oi.product_name,
       oi.quantity AS pedido, p.current_stock AS disponible,
       oi.quantity - p.current_stock AS faltante
FROM tbd_order_items oi
JOIN tb_products p ON p.product_id = oi.product_ID
WHERE oi.seller_order_ID = @v_order;

SELECT COUNT(*) INTO @v_faltantes
FROM tbd_order_items oi
JOIN tb_products p ON p.product_id = oi.product_ID
WHERE oi.seller_order_ID = @v_order
  AND oi.quantity > p.current_stock;

SELECT @v_faltantes AS productos_sin_stock_suficiente;   -- debe ser 1

-- ---------------------------------------------------------------------
-- 8) Orden NO ATENDIDA por falta de inventario -> se cancela
--    (el inventario NO se toca)
-- ---------------------------------------------------------------------
UPDATE tb_buyer_orders
SET fulfillment_status = 'Canceled', status = 0, last_update = NOW()
WHERE ID = @v_order AND @v_faltantes > 0;

INSERT INTO tb_order_cancellations (order_ID, reason, status, creation_date, created_by)
VALUES (@v_order, 'Orden no atendida por falta de inventario. Cancelada por el sistema.',
        1, NOW(), CURRENT_USER());
SET @v_cancel = LAST_INSERT_ID();

INSERT INTO tbd_cancellation_items (cancellation_ID, product_ID, quantity, creation_date, created_by)
SELECT @v_cancel, product_ID, quantity, NOW(), CURRENT_USER()
FROM tbd_order_items
WHERE seller_order_ID = @v_order;

-- El cobro con el cupón se revierte (no se aplica)
INSERT INTO tb_payment_transaction
    (payment_ID, transaction_ref, amount, status,
     response_code, response_message, creation_date, created_by)
SELECT ID,
       CONCAT('CUP-REV-', DATE_FORMAT(NOW(), '%Y%m%d'), '-', LPAD(ID, 6, '0')),
       amount, 0, 'INV',
       'Cobro revertido: orden cancelada por falta de inventario',
       NOW(), CURRENT_USER()
FROM tb_payments
WHERE ID = @v_payment;

-- ---------------------------------------------------------------------
-- 9) Se REASIGNA el cupón: vuelve a quedar activo para el usuario
-- ---------------------------------------------------------------------
UPDATE tbd_user_payment_methods
SET status = 1, last_update = NOW()
WHERE ID = @v_method;

UPDATE tb_carts SET status = 0, last_update = NOW()
WHERE user_ID = @v_user;

-- =====================================================================
-- EVIDENCIAS
-- =====================================================================

-- a) Orden cancelada y motivo
SELECT o.ID AS orden, o.fulfillment_status, o.status + 0 AS activa,
       o.subtotal + o.shipping_cost AS total,
       c.reason AS motivo_cancelacion, c.created_by
FROM tb_buyer_orders o
JOIN tb_order_cancellations c ON c.order_ID = o.ID
WHERE o.ID = @v_order;

-- b) Pago no aplicado
SELECT p.amount, p.status + 0 AS pagado,
       t.transaction_ref, t.status + 0 AS aplicado,
       t.response_code, t.response_message
FROM tb_payments p
JOIN tb_payment_transaction t ON t.payment_ID = p.ID
WHERE p.ID = @v_payment;

-- c) Cupón reasignado (activo otra vez)
SELECT ID, label, last_four, status + 0 AS cupon_activo, last_update
FROM tbd_user_payment_methods
WHERE ID = @v_method;

-- d) El inventario NO cambió y no hubo envío
SELECT p.product_id, p.name, p.current_stock,
       (SELECT COUNT(*) FROM tb_shipments s WHERE s.order_ID = @v_order) AS envios
FROM tbd_order_items oi
JOIN tb_products p ON p.product_id = oi.product_ID
WHERE oi.seller_order_ID = @v_order;

-- e) Cerrar el intervalo del Caso 5 y ver su bitácora
UPDATE tb_practica04_casos SET fin = NOW() WHERE ID = 5;
SELECT * FROM vw_practica04_caso_5;
