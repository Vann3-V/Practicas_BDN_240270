-- =====================================================================
-- Práctica 04 - CASO DE PRUEBA 1: "Compra exitosa, sin modificaciones"
-- PARTE B: lo que hace el SISTEMA (banco, almacén, paquetería)
-- Ejecutar conectada como root, DESPUÉS de la Parte A
-- =====================================================================

USE db_test_7b;

SET @email = 'mariana.lopez.caso1@correo.com';   -- el mismo de la Parte A

-- Recuperar los IDs de la compra de ese usuario
SELECT ID INTO @v_user FROM tb_users WHERE email = @email;

SELECT ID INTO @v_order
FROM tb_buyer_orders WHERE buyer_ID = @v_user
ORDER BY ID DESC LIMIT 1;

SELECT ID INTO @v_payment
FROM tb_payments WHERE order_ID = @v_order
ORDER BY ID DESC LIMIT 1;

SELECT ID INTO @v_address
FROM tb_user_addresses WHERE user_ID = @v_user AND is_default = 1
LIMIT 1;

SELECT @v_user AS usuario, @v_order AS orden,
       @v_payment AS pago, @v_address AS domicilio;

-- ---------------------------------------------------------------------
-- 8) El sistema registra la transacción bancaria y la AUTORIZA
-- ---------------------------------------------------------------------
INSERT INTO tb_payment_transaction
    (payment_ID, transaction_ref, amount, status,
     response_code, response_message, creation_date, created_by)
SELECT ID,
       CONCAT('AUT-', DATE_FORMAT(NOW(), '%Y%m%d'), '-', LPAD(ID, 6, '0')),
       amount, 1,
       '00', 'Transacción aprobada',
       NOW(), CURRENT_USER()
FROM tb_payments
WHERE ID = @v_payment;

UPDATE tb_payments SET status = 1, last_update = NOW()
WHERE ID = @v_payment;

-- ---------------------------------------------------------------------
-- 9) El sistema procesa la orden y la marca como ATENDIDA
-- ---------------------------------------------------------------------
-- Verificación de inventario: debe dar 0 productos sin stock suficiente
SELECT COUNT(*) AS productos_sin_stock_suficiente
FROM tbd_order_items oi
JOIN tb_products p ON p.product_id = oi.product_ID
WHERE oi.seller_order_ID = @v_order
  AND oi.quantity > p.current_stock;

-- Descontar inventario
UPDATE tb_products p
JOIN tbd_order_items oi ON oi.product_ID = p.product_id
SET p.current_stock = p.current_stock - oi.quantity
WHERE oi.seller_order_ID = @v_order;

UPDATE tb_buyer_orders
SET fulfillment_status = 'Accepted', last_update = NOW()
WHERE ID = @v_order;

-- El carrito ya se convirtió en orden: se cierra
UPDATE tb_carts SET status = 0, last_update = NOW()
WHERE user_ID = @v_user;

-- ---------------------------------------------------------------------
-- 10) El sistema prepara y envía el pedido
-- ---------------------------------------------------------------------
UPDATE tb_buyer_orders
SET fulfillment_status = 'Preparing', last_update = NOW()
WHERE ID = @v_order;

INSERT INTO tb_shipments
    (order_ID, address_ID, shipment_type, carrier, tracking_number,
     delivery_status, status, creation_date, created_by)
VALUES
    (@v_order, @v_address, 'Original', 'Estafeta',
     CONCAT('EST', LPAD(@v_order, 10, '0')),
     'In transit', 1, NOW(), CURRENT_USER());
SET @v_shipment = LAST_INSERT_ID();

UPDATE tb_buyer_orders
SET fulfillment_status = 'Sent', last_update = NOW()
WHERE ID = @v_order;

-- ---------------------------------------------------------------------
-- 11) El usuario recibe el producto en casa
-- ---------------------------------------------------------------------
UPDATE tb_shipments
SET delivery_status = 'Delivered', last_update = NOW()
WHERE ID = @v_shipment;

UPDATE tb_buyer_orders
SET fulfillment_status = 'Delivered', last_update = NOW()
WHERE ID = @v_order;

-- =====================================================================
-- EVIDENCIAS DEL CASO 1
-- =====================================================================

-- a) Resumen de la compra
SELECT o.ID AS orden, u.email, o.subtotal, o.shipping_cost,
       o.subtotal + o.shipping_cost AS total,
       o.fulfillment_status AS estado_orden,
       pm.label AS metodo_pago, pm.last_four,
       pay.amount AS monto_pagado, pay.status + 0 AS pago_autorizado,
       tr.transaction_ref, tr.response_message,
       s.carrier, s.tracking_number, s.delivery_status
FROM tb_buyer_orders o
JOIN tb_users u                  ON u.ID = o.buyer_ID
JOIN tb_payments pay             ON pay.order_ID = o.ID
JOIN tbd_user_payment_methods pm ON pm.ID = pay.user_payment_method_ID
JOIN tb_payment_transaction tr   ON tr.payment_ID = pay.ID
JOIN tb_shipments s              ON s.order_ID = o.ID
WHERE o.ID = @v_order;

-- b) Productos de la orden y su stock después de la compra
SELECT oi.product_ID, oi.product_name, oi.quantity, oi.unit_price,
       oi.subtotal, p.current_stock AS stock_actual
FROM tbd_order_items oi
JOIN tb_products p ON p.product_id = oi.product_ID
WHERE oi.seller_order_ID = @v_order;

-- c) Domicilio de entrega
SELECT a.address_label, ac.component_type, ac.value
FROM tb_user_addresses a
JOIN tbd_address_components ac ON ac.address_ID = a.ID
WHERE a.ID = @v_address
ORDER BY ac.ID;

-- d) Auditoría: lo que registraron tus triggers
SELECT ID, table_name, table_operation, db_user, operation_date
FROM tb_logs
ORDER BY ID DESC
LIMIT 40;
