-- =====================================================================
-- Práctica 04 - CASO DE PRUEBA 2
-- PARTE B: el SISTEMA cobra las 6 mensualidades, procesa, envía y entrega
-- Ejecutar como root, JUSTO DESPUÉS de la Parte A
-- =====================================================================

USE db_test_7b;

-- Workbench bloquea algunos UPDATE con "Safe Updates"; lo apagamos en esta sesión
SET SQL_SAFE_UPDATES = 0;

-- La orden más reciente es la del Caso 2
SELECT MAX(ID) INTO @v_order FROM tb_buyer_orders;
SELECT buyer_ID INTO @v_user FROM tb_buyer_orders WHERE ID = @v_order;

SELECT ID INTO @v_address
FROM tb_user_addresses
WHERE user_ID = @v_user AND address_label = 'Trabajo'
ORDER BY ID DESC LIMIT 1;

SELECT @v_order AS orden, @v_user AS usuario, @v_address AS domicilio_trabajo;

-- ---------------------------------------------------------------------
-- 7) El banco procesa las 6 mensualidades:
--    autoriza las 5 primeras y RECHAZA la 6a por límite de crédito
-- ---------------------------------------------------------------------
INSERT INTO tb_payment_transaction
    (payment_ID, transaction_ref, amount, status,
     response_code, response_message, creation_date, created_by)
SELECT ID,
       CONCAT(IF(installment_number < 6, 'AUT-', 'REJ-'),
              DATE_FORMAT(NOW(), '%Y%m%d'), '-', LPAD(ID, 6, '0')),
       amount,
       IF(installment_number < 6, 1, 0),
       IF(installment_number < 6, '00', '51'),
       IF(installment_number < 6,
          CONCAT('Mensualidad ', installment_number, '/6 aprobada'),
          'Rechazada: límite de crédito excedido'),
       NOW(), CURRENT_USER()
FROM tb_payments
WHERE order_ID = @v_order
ORDER BY installment_number;

-- Solo las 5 autorizadas pasan a pagadas; la 6a se queda en 0 (no cobrada)
UPDATE tb_payments
SET status = 1, last_update = NOW()
WHERE order_ID = @v_order
  AND installment_number < 6;

-- ---------------------------------------------------------------------
-- 8) El sistema procesa la orden y la marca como ATENDIDA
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

-- ---------------------------------------------------------------------
-- 9) Envío al domicilio del trabajo y entrega
-- ---------------------------------------------------------------------
UPDATE tb_buyer_orders
SET fulfillment_status = 'Preparing', last_update = NOW()
WHERE ID = @v_order;

INSERT INTO tb_shipments
    (order_ID, address_ID, shipment_type, carrier, tracking_number,
     delivery_status, status, creation_date, created_by)
VALUES
    (@v_order, @v_address, 'Original', 'DHL',
     CONCAT('DHL', LPAD(@v_order, 10, '0')),
     'In transit', 1, NOW(), CURRENT_USER());
SET @v_shipment = LAST_INSERT_ID();

UPDATE tb_buyer_orders
SET fulfillment_status = 'Sent', last_update = NOW()
WHERE ID = @v_order;

UPDATE tb_shipments
SET delivery_status = 'Delivered', last_update = NOW()
WHERE ID = @v_shipment;

UPDATE tb_buyer_orders
SET fulfillment_status = 'Delivered', last_update = NOW()
WHERE ID = @v_order;

-- =====================================================================
-- EVIDENCIAS (Parte B)
-- =====================================================================

-- a) Las 6 mensualidades y la respuesta del banco
SELECT p.installment_number AS mensualidad, p.amount, p.due_date,
       p.status + 0 AS pagada,
       t.transaction_ref, t.status + 0 AS autorizada,
       t.response_code, t.response_message
FROM tb_payments p
JOIN tb_payment_transaction t ON t.payment_ID = p.ID
WHERE p.order_ID = @v_order
ORDER BY p.installment_number;

-- b) Total cobrado vs. total pendiente
SELECT SUM(IF(status = 1, amount, 0)) AS cobrado,
       SUM(IF(status = 0, amount, 0)) AS pendiente_rechazado,
       SUM(amount)                    AS total_orden
FROM tb_payments
WHERE order_ID = @v_order;

-- c) Orden y envío
SELECT o.ID AS orden, o.subtotal + o.shipping_cost AS total,
       o.fulfillment_status, a.address_label,
       s.carrier, s.tracking_number, s.delivery_status
FROM tb_buyer_orders o
JOIN tb_shipments s      ON s.order_ID = o.ID
JOIN tb_user_addresses a ON a.ID = s.address_ID
WHERE o.ID = @v_order;
