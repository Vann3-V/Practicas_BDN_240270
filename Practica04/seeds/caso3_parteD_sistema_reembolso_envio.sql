-- =====================================================================
-- Práctica 04 - CASO DE PRUEBA 3
-- PARTE D: el SISTEMA actualiza la orden, reembolsa y envía
-- Ejecutar en Workbench con la conexión root, DESPUÉS de la Parte C
-- =====================================================================

USE db_test_7b;
SET SQL_SAFE_UPDATES = 0;

SELECT MAX(ID) INTO @v_cancel FROM tb_order_cancellations;
SELECT order_ID INTO @v_order FROM tb_order_cancellations WHERE ID = @v_cancel;
SELECT product_ID, quantity INTO @v_product, @v_qty
FROM tbd_cancellation_items WHERE cancellation_ID = @v_cancel LIMIT 1;
SELECT buyer_ID INTO @v_user FROM tb_buyer_orders WHERE ID = @v_order;

SELECT unit_price INTO @v_price
FROM tbd_order_items
WHERE seller_order_ID = @v_order AND product_ID = @v_product;

SET @v_refund = @v_qty * @v_price;

SELECT @v_cancel AS cancelacion, @v_order AS orden, @v_product AS producto,
       @v_qty AS cantidad, @v_price AS precio, @v_refund AS monto_a_reembolsar;

-- Evidencia ANTES del ajuste
SELECT 'ANTES' AS momento, subtotal, shipping_cost, subtotal + shipping_cost AS total
FROM tb_buyer_orders WHERE ID = @v_order;

-- ---------------------------------------------------------------------
-- 11) Actualizar la orden de compra
--     tbd_order_items no permite cantidad 0 (check constraint),
--     así que el producto cancelado se quita de la orden.
--     El historial queda en tbd_cancellation_items y en tb_logs.
-- ---------------------------------------------------------------------
DELETE FROM tbd_order_items
WHERE seller_order_ID = @v_order AND product_ID = @v_product;

UPDATE tb_buyer_orders
SET subtotal = (SELECT SUM(subtotal) FROM tbd_order_items WHERE seller_order_ID = @v_order),
    last_update = NOW()
WHERE ID = @v_order;

-- El producto cancelado regresa al inventario
UPDATE tb_products
SET current_stock = current_stock + @v_qty
WHERE product_id = @v_product;

-- ---------------------------------------------------------------------
-- 12) Reembolso del monto del producto cancelado (a la tarjeta Spin)
-- ---------------------------------------------------------------------
INSERT INTO tb_refunds (order_ID, cancellation_ID, reason, amount, status, creation_date, created_by)
VALUES (@v_order, @v_cancel,
        'Reembolso por cancelación parcial, abonado a la tarjeta Spin',
        @v_refund, 1, NOW(), CURRENT_USER());
SET @v_refund_id = LAST_INSERT_ID();

-- ---------------------------------------------------------------------
-- 13) Envío a "Casa Papas" y entrega
-- ---------------------------------------------------------------------
SELECT ID INTO @v_address
FROM tb_user_addresses
WHERE user_ID = @v_user AND address_label = 'Casa Papas'
ORDER BY ID DESC LIMIT 1;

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

UPDATE tb_shipments SET delivery_status = 'Delivered', last_update = NOW()
WHERE ID = @v_shipment;

UPDATE tb_buyer_orders SET fulfillment_status = 'Delivered', last_update = NOW()
WHERE ID = @v_order;

-- =====================================================================
-- EVIDENCIAS
-- =====================================================================

-- a) Total DESPUÉS del ajuste
SELECT 'DESPUÉS' AS momento, subtotal, shipping_cost, subtotal + shipping_cost AS total,
       fulfillment_status
FROM tb_buyer_orders WHERE ID = @v_order;

-- b) Productos que quedan en la orden + el producto cancelado
SELECT 'En la orden' AS estado, product_ID, product_name, quantity, unit_price, subtotal
FROM tbd_order_items WHERE seller_order_ID = @v_order
UNION ALL
SELECT 'Cancelado', ci.product_ID, p.name, ci.quantity, @v_price, ci.quantity * @v_price
FROM tbd_cancellation_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cancellation_ID = @v_cancel;

-- c) Pagado vs. reembolsado
SELECT p.amount AS pagado, r.amount AS reembolsado,
       p.amount - r.amount AS cobro_final, r.reason
FROM tb_payments p
JOIN tb_refunds r ON r.order_ID = p.order_ID
WHERE p.order_ID = @v_order;

-- d) Envío
SELECT s.carrier, s.tracking_number, s.delivery_status, a.address_label
FROM tb_shipments s
JOIN tb_user_addresses a ON a.ID = s.address_ID
WHERE s.ID = @v_shipment;

-- e) Cerrar el intervalo del Caso 3 y ver su bitácora
UPDATE tb_practica04_casos SET fin = NOW() WHERE ID = 3;
SELECT * FROM vw_practica04_caso_3;
