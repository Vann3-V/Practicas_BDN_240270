-- =====================================================================
-- Práctica 04 - CASO DE PRUEBA 4
-- PARTE B: el SISTEMA recibe el SPEI, atiende, envía; no hay quien reciba,
--          el paquete va al punto de recolección y el cliente lo recoge
-- Ejecutar en Workbench con la conexión root, JUSTO DESPUÉS de la Parte A
-- =====================================================================

USE db_test_7b;
SET SQL_SAFE_UPDATES = 0;

SELECT MAX(ID) INTO @v_order FROM tb_buyer_orders;
SELECT buyer_ID INTO @v_user FROM tb_buyer_orders WHERE ID = @v_order;
SELECT ID INTO @v_payment FROM tb_payments WHERE order_ID = @v_order LIMIT 1;
SELECT ID INTO @v_address FROM tb_user_addresses
WHERE user_ID = @v_user AND address_label = 'Casa' ORDER BY ID DESC LIMIT 1;

SELECT @v_order AS orden, @v_user AS usuario, @v_payment AS pago, @v_address AS domicilio;

-- ---------------------------------------------------------------------
-- 8) Se recibe la transferencia SPEI
-- ---------------------------------------------------------------------
INSERT INTO tb_payment_transaction
    (payment_ID, transaction_ref, amount, status,
     response_code, response_message, creation_date, created_by)
SELECT ID,
       CONCAT('SPEI-', DATE_FORMAT(NOW(), '%Y%m%d%H%i%s'), '-', LPAD(ID, 6, '0')),
       amount, 1, '00',
       'Transferencia SPEI recibida y liquidada',
       NOW(), CURRENT_USER()
FROM tb_payments
WHERE ID = @v_payment;

UPDATE tb_payments SET status = 1, last_update = NOW()
WHERE ID = @v_payment;

-- ---------------------------------------------------------------------
-- 9) Procesar la orden: inventario y ATENDIDA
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

UPDATE tb_buyer_orders SET fulfillment_status = 'Accepted', last_update = NOW()
WHERE ID = @v_order;

UPDATE tb_carts SET status = 0, last_update = NOW()
WHERE user_ID = @v_user;

-- ---------------------------------------------------------------------
-- 10) Envío al hogar del cliente
-- ---------------------------------------------------------------------
UPDATE tb_buyer_orders SET fulfillment_status = 'Preparing', last_update = NOW()
WHERE ID = @v_order;

INSERT INTO tb_shipments
    (order_ID, address_ID, shipment_type, carrier, tracking_number,
     delivery_status, status, creation_date, created_by)
VALUES
    (@v_order, @v_address, 'Original', 'Estafeta',
     CONCAT('EST', LPAD(@v_order, 10, '0')),
     'In transit', 1, NOW(), CURRENT_USER());
SET @v_shipment = LAST_INSERT_ID();

UPDATE tb_buyer_orders SET fulfillment_status = 'Sent', last_update = NOW()
WHERE ID = @v_order;

-- ---------------------------------------------------------------------
-- 11) No hubo quien recibiera: intento fallido
-- ---------------------------------------------------------------------
UPDATE tb_shipments
SET delivery_status = 'Failed attempt', last_update = NOW()
WHERE ID = @v_shipment;

-- El paquete se deja en el punto de recolección
UPDATE tb_shipments
SET delivery_status = 'At pickup point',
    pickup_point = 'Estafeta Xicotepec - Av. 5 de Mayo s/n, Centro. Lun a Sáb 9:00 a 19:00',
    last_update = NOW()
WHERE ID = @v_shipment;

-- ---------------------------------------------------------------------
-- 12) El cliente recoge su pedido en el punto de recolección
-- ---------------------------------------------------------------------
UPDATE tb_shipments
SET delivery_status = 'Picked up', last_update = NOW()
WHERE ID = @v_shipment;

UPDATE tb_buyer_orders SET fulfillment_status = 'Delivered', last_update = NOW()
WHERE ID = @v_order;

-- =====================================================================
-- EVIDENCIAS
-- =====================================================================

-- a) Los 3 productos son del mismo proveedor
SELECT oi.product_ID, oi.product_name, oi.provider_ID AS proveedor,
       oi.quantity, oi.unit_price, oi.subtotal
FROM tbd_order_items oi
WHERE oi.seller_order_ID = @v_order;

-- b) Pago SPEI
SELECT pm.label AS metodo, pm.last_four, p.amount, p.status + 0 AS pagado,
       t.transaction_ref, t.response_message
FROM tb_payments p
JOIN tbd_user_payment_methods pm ON pm.ID = p.user_payment_method_ID
JOIN tb_payment_transaction t    ON t.payment_ID = p.ID
WHERE p.ID = @v_payment;

-- c) Envío: entregado en punto de recolección
SELECT o.ID AS orden, o.fulfillment_status, a.address_label AS domicilio_original,
       s.carrier, s.tracking_number, s.delivery_status, s.pickup_point
FROM tb_buyer_orders o
JOIN tb_shipments s      ON s.order_ID = o.ID
JOIN tb_user_addresses a ON a.ID = s.address_ID
WHERE o.ID = @v_order;

-- d) Recorrido del envío (cada cambio de estado quedó en la bitácora)
SELECT operation_date, table_operation, operation_description
FROM tb_logs
WHERE table_name = 'tb_shipments'
ORDER BY ID DESC
LIMIT 5;

-- e) Cerrar el intervalo del Caso 4 y ver su bitácora
UPDATE tb_practica04_casos SET fin = NOW() WHERE ID = 4;
SELECT * FROM vw_practica04_caso_4;
