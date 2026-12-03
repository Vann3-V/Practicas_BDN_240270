-- =====================================================================
-- Práctica 04 - CONSULTAS DE VERIFICACIÓN
-- Solo consultan, no modifican datos. Ejecutar como root.
-- Órdenes generadas en la simulación:
--   Caso 1 -> orden 1 | Caso 2 -> orden 3 | Caso 3 -> orden 4
--   Caso 4 -> orden 5 | Caso 5 -> orden 6
--   (la orden 2 fue un intento fallido del Caso 2 que se deshizo)
-- =====================================================================

USE db_test_7b;

-- ---------------------------------------------------------------------
-- 1) Trazabilidad por caso y consolidada
-- ---------------------------------------------------------------------
SELECT * FROM vw_practica04_caso_1;
SELECT * FROM vw_practica04_caso_2;
SELECT * FROM vw_practica04_caso_3;
SELECT * FROM vw_practica04_caso_4;
SELECT * FROM vw_practica04_caso_5;

SELECT * FROM vw_practica04_bitacora;

-- Resumen: una línea por paso de cada caso
SELECT caso, fase, tabla_modificada, operacion, rol, usuario_ejecutor,
       COUNT(*) AS registros, MIN(fecha_evento) AS desde, MAX(fecha_evento) AS hasta
FROM vw_practica04_bitacora
GROUP BY caso_id, caso, fase, tabla_modificada, operacion, rol, usuario_ejecutor
ORDER BY caso_id, MIN(id_log);

-- Intervalos de tiempo de cada caso
SELECT * FROM tb_practica04_casos;

-- ---------------------------------------------------------------------
-- 2) Resumen general de las 5 órdenes
-- ---------------------------------------------------------------------
SELECT o.ID AS orden, u.email AS comprador, o.seller_ID AS vendedor,
       o.subtotal, o.shipping_cost, o.subtotal + o.shipping_cost AS total,
       o.fulfillment_status, o.status + 0 AS activa
FROM tb_buyer_orders o
JOIN tb_users u ON u.ID = o.buyer_ID
ORDER BY o.ID;

-- ---------------------------------------------------------------------
-- 3) Caso 1: compra exitosa con débito
-- ---------------------------------------------------------------------
SELECT pm.label, pm.last_four, p.amount, p.status + 0 AS pagado,
       t.transaction_ref, t.response_message
FROM tb_payments p
JOIN tbd_user_payment_methods pm ON pm.ID = p.user_payment_method_ID
JOIN tb_payment_transaction t    ON t.payment_ID = p.ID
WHERE p.order_ID = 1;

-- ---------------------------------------------------------------------
-- 4) Caso 2: 6 mensualidades (5 aprobadas, la 6a rechazada) y reenvío
-- ---------------------------------------------------------------------
SELECT p.installment_number AS mensualidad, p.amount, p.due_date,
       p.status + 0 AS pagada, t.status + 0 AS autorizada,
       t.transaction_ref, t.response_code, t.response_message
FROM tb_payments p
JOIN tb_payment_transaction t ON t.payment_ID = p.ID
WHERE p.order_ID = 3
ORDER BY p.installment_number;

SELECT r.ID AS reclamo, r.reason, ri.product_ID, ri.quantity
FROM tb_returns r
JOIN tbd_return_items ri ON ri.return_ID = r.ID
WHERE r.order_ID = 3;

SELECT ID, shipment_type, return_ID, carrier, tracking_number, delivery_status
FROM tb_shipments
WHERE order_ID = 3
ORDER BY ID;

-- ---------------------------------------------------------------------
-- 5) Caso 3: cancelación parcial, ajuste y reembolso
-- ---------------------------------------------------------------------
SELECT c.ID AS cancelacion, c.reason, ci.product_ID, ci.quantity
FROM tb_order_cancellations c
JOIN tbd_cancellation_items ci ON ci.cancellation_ID = c.ID
WHERE c.order_ID = 4;

SELECT p.amount AS pagado, r.amount AS reembolsado,
       p.amount - r.amount AS cobro_final,
       o.subtotal + o.shipping_cost AS total_actual_orden,
       o.fulfillment_status
FROM tb_payments p
JOIN tb_refunds r      ON r.order_ID = p.order_ID
JOIN tb_buyer_orders o ON o.ID = p.order_ID
WHERE p.order_ID = 4;

-- ---------------------------------------------------------------------
-- 6) Caso 4: mismo proveedor, SPEI y punto de recolección
-- ---------------------------------------------------------------------
SELECT product_ID, product_name, provider_ID AS proveedor, quantity, subtotal
FROM tbd_order_items
WHERE seller_order_ID = 5;

SELECT o.fulfillment_status, s.carrier, s.tracking_number,
       s.delivery_status, s.pickup_point
FROM tb_shipments s
JOIN tb_buyer_orders o ON o.ID = s.order_ID
WHERE s.order_ID = 5;

-- ---------------------------------------------------------------------
-- 7) Caso 5: falta de inventario, cancelación y cupón reasignado
-- ---------------------------------------------------------------------
SELECT o.fulfillment_status, c.reason AS motivo,
       t.response_code, t.response_message,
       pm.label AS cupon, pm.status + 0 AS cupon_activo
FROM tb_buyer_orders o
JOIN tb_order_cancellations c    ON c.order_ID = o.ID
JOIN tb_payments p               ON p.order_ID = o.ID
JOIN tb_payment_transaction t    ON t.payment_ID = p.ID
JOIN tbd_user_payment_methods pm ON pm.ID = p.user_payment_method_ID
WHERE o.ID = 6;

SELECT COUNT(*) AS envios_caso5 FROM tb_shipments WHERE order_ID = 6;
