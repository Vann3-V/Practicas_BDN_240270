-- =====================================================================
-- Práctica 04 - CASO 1: consultas de EVIDENCIA para capturas en Workbench
-- Ejecutar como root (solo consulta, no modifica nada)
-- =====================================================================

USE db_test_7b;

SET @email = 'mariana.lopez.caso1@correo.com';

SELECT ID INTO @v_user FROM tb_users WHERE email = @email;
SELECT ID INTO @v_order FROM tb_buyer_orders
WHERE buyer_ID = @v_user ORDER BY ID DESC LIMIT 1;

-- 1) Usuario registrado (cuenta + datos personales)
SELECT u.ID, u.email, u.nick, u.creation_date,
       pe.courtesy_title, pe.given_names, pe.family_names,
       pe.birth_date, pe.gender, pe.phone
FROM tb_users u
JOIN tb_people pe ON pe.id_user = u.ID
WHERE u.ID = @v_user;

-- 2) Carrito y sus 5 productos
SELECT c.ID AS carrito, c.status + 0 AS activo,
       ci.product_ID, p.name, ci.quantity
FROM tb_carts c
JOIN tbd_carts_items ci ON ci.cart_ID = c.ID
JOIN tb_products p      ON p.product_id = ci.product_ID
WHERE c.user_ID = @v_user;

-- 3) Productos de la orden y stock actual
SELECT oi.product_ID, oi.product_name, oi.quantity, oi.unit_price,
       oi.subtotal, p.current_stock AS stock_actual
FROM tbd_order_items oi
JOIN tb_products p ON p.product_id = oi.product_ID
WHERE oi.seller_order_ID = @v_order;

-- 4) Domicilio de entrega
SELECT a.address_label, a.recipient_name, ac.component_type, ac.value
FROM tb_user_addresses a
JOIN tbd_address_components ac ON ac.address_ID = a.ID
WHERE a.user_ID = @v_user
ORDER BY ac.ID;

-- 5) Resumen: orden, pago, transacción y envío
SELECT o.ID AS orden, u.email,
       o.subtotal, o.shipping_cost, o.subtotal + o.shipping_cost AS total,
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

-- 6) Auditoría: quién hizo cada paso (AppWeb = usuario, root = sistema)
SELECT ID, table_name, table_operation, db_user, operation_date
FROM tb_logs
WHERE operation_date >= '2026-12-02 21:19:00'
  AND operation_date <  '2026-12-02 21:30:00'
ORDER BY ID;
