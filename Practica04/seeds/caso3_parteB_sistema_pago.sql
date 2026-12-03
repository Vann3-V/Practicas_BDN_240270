-- =====================================================================
-- Práctica 04 - CASO DE PRUEBA 3
-- PARTE B: el SISTEMA confirma el pago y marca la orden como ATENDIDA
-- Ejecutar en Workbench con la conexión root, JUSTO DESPUÉS de la Parte A
-- =====================================================================

USE db_test_7b;
SET SQL_SAFE_UPDATES = 0;

SELECT MAX(ID) INTO @v_order FROM tb_buyer_orders;
SELECT buyer_ID INTO @v_user FROM tb_buyer_orders WHERE ID = @v_order;
SELECT ID INTO @v_payment FROM tb_payments WHERE order_ID = @v_order LIMIT 1;

SELECT @v_order AS orden, @v_user AS usuario, @v_payment AS pago;

-- ---------------------------------------------------------------------
-- 8) Se recibe el depósito en efectivo en OXXO a la tarjeta Spin
-- ---------------------------------------------------------------------
INSERT INTO tb_payment_transaction
    (payment_ID, transaction_ref, amount, status,
     response_code, response_message, creation_date, created_by)
SELECT ID,
       CONCAT('OXXO-', DATE_FORMAT(NOW(), '%Y%m%d'), '-', LPAD(ID, 6, '0')),
       amount, 1, '00',
       'Depósito en efectivo en OXXO acreditado a tarjeta Spin',
       NOW(), CURRENT_USER()
FROM tb_payments
WHERE ID = @v_payment;

UPDATE tb_payments SET status = 1, last_update = NOW()
WHERE ID = @v_payment;

-- ---------------------------------------------------------------------
-- 9) Procesar la orden: verificar y descontar inventario, marcar ATENDIDA
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS productos_sin_stock_suficiente
FROM tbd_order_items oi
JOIN tb_products p ON p.product_id = oi.product_ID
WHERE oi.seller_order_ID = @v_order
  AND oi.quantity > p.current_stock;

UPDATE tb_products p
JOIN tbd_order_items oi ON oi.product_ID = p.product_id
SET p.current_stock = p.current_stock - oi.quantity
WHERE oi.seller_order_ID = @v_order;

UPDATE tb_buyer_orders
SET fulfillment_status = 'Accepted', last_update = NOW()
WHERE ID = @v_order;

UPDATE tb_carts SET status = 0, last_update = NOW()
WHERE user_ID = @v_user;

-- Evidencia: orden atendida con sus 3 productos
SELECT o.ID AS orden, o.fulfillment_status, o.subtotal, o.shipping_cost,
       oi.product_ID, oi.product_name, oi.quantity, oi.unit_price, oi.subtotal AS importe
FROM tb_buyer_orders o
JOIN tbd_order_items oi ON oi.seller_order_ID = o.ID
WHERE o.ID = @v_order;

SELECT p.amount, p.status + 0 AS pagado,
       t.transaction_ref, t.response_message
FROM tb_payments p
JOIN tb_payment_transaction t ON t.payment_ID = p.ID
WHERE p.ID = @v_payment;
