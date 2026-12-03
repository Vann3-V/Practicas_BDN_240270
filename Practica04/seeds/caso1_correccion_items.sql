-- =====================================================================
-- Práctica 04 - CASO 1: corrección
-- Agrega los productos a la orden (no se guardaron por la columna
-- calculada "subtotal") y descuenta el inventario.
-- Ejecutar como root
-- =====================================================================

USE db_test_7b;

SET @email = 'mariana.lopez.caso1@correo.com';

SELECT ID INTO @v_user FROM tb_users WHERE email = @email;
SELECT ID INTO @v_cart FROM tb_carts WHERE user_ID = @v_user;
SELECT ID INTO @v_order FROM tb_buyer_orders
WHERE buyer_ID = @v_user ORDER BY ID DESC LIMIT 1;

SELECT @v_user AS usuario, @v_cart AS carrito, @v_order AS orden;

-- 1) Pasar los productos del carrito a la orden (sin subtotal: MySQL lo calcula)
INSERT INTO tbd_order_items
    (seller_order_ID, product_ID, provider_ID, product_name, quantity, unit_price)
SELECT @v_order, ci.product_ID, ci.provider_ID, p.name,
       ci.quantity, p.current_price
FROM tbd_carts_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cart_ID = @v_cart;

-- 2) Descontar inventario
UPDATE tb_products p
JOIN tbd_order_items oi ON oi.product_ID = p.product_id
SET p.current_stock = p.current_stock - oi.quantity
WHERE oi.seller_order_ID = @v_order;

-- =====================================================================
-- EVIDENCIAS
-- =====================================================================

-- a) La suma de los productos debe ser igual al subtotal de la orden
SELECT o.subtotal AS subtotal_orden,
       SUM(oi.subtotal) AS suma_productos
FROM tb_buyer_orders o
JOIN tbd_order_items oi ON oi.seller_order_ID = o.ID
WHERE o.ID = @v_order
GROUP BY o.ID, o.subtotal;

-- b) Productos de la orden y su stock después de la compra
SELECT oi.product_ID, oi.product_name, oi.quantity, oi.unit_price,
       oi.subtotal, p.current_stock AS stock_actual
FROM tbd_order_items oi
JOIN tb_products p ON p.product_id = oi.product_ID
WHERE oi.seller_order_ID = @v_order;

-- c) Resumen de la compra (status + 0 para ver el BIT como número)
SELECT o.ID AS orden, u.email,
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
