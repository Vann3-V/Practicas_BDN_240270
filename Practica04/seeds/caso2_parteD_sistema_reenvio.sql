-- =====================================================================
-- Práctica 04 - CASO DE PRUEBA 2
-- PARTE D: el SISTEMA reenvía el producto en buenas condiciones
-- Ejecutar como root, DESPUÉS de la Parte C
-- =====================================================================

USE db_test_7b;

SET SQL_SAFE_UPDATES = 0;

-- Reclamación más reciente (la de la Parte C) y su orden
SELECT MAX(ID) INTO @v_return FROM tb_returns;
SELECT order_ID INTO @v_order FROM tb_returns WHERE ID = @v_return;
SELECT product_ID, quantity INTO @v_product, @v_qty
FROM tbd_return_items WHERE return_ID = @v_return LIMIT 1;

-- Se reenvía al mismo domicilio del envío original
SELECT address_ID INTO @v_address
FROM tb_shipments
WHERE order_ID = @v_order AND shipment_type = 'Original'
LIMIT 1;

SELECT @v_return AS reclamo, @v_order AS orden,
       @v_product AS producto, @v_qty AS cantidad, @v_address AS domicilio;

-- ---------------------------------------------------------------------
-- 11) Verificar que hay stock para la reposición y descontarla
-- ---------------------------------------------------------------------
SELECT product_id, name, current_stock
FROM tb_products WHERE product_id = @v_product;

UPDATE tb_products
SET current_stock = current_stock - @v_qty
WHERE product_id = @v_product
  AND current_stock >= @v_qty;

-- ---------------------------------------------------------------------
-- 12) Crear el REENVÍO ligado a la reclamación
-- ---------------------------------------------------------------------
INSERT INTO tb_shipments
    (order_ID, address_ID, shipment_type, return_ID, carrier, tracking_number,
     delivery_status, status, creation_date, created_by)
VALUES
    (@v_order, @v_address, 'Reshipment', @v_return, 'DHL',
     CONCAT('DHL-R', LPAD(@v_return, 9, '0')),
     'In transit', 1, NOW(), CURRENT_USER());
SET @v_reship = LAST_INSERT_ID();

-- Entregado en buenas condiciones
UPDATE tb_shipments
SET delivery_status = 'Delivered', last_update = NOW()
WHERE ID = @v_reship;

UPDATE tb_returns
SET last_update = NOW()
WHERE ID = @v_return;

-- =====================================================================
-- EVIDENCIAS (Parte D)
-- =====================================================================

-- a) Los dos envíos de la orden: el original y el reenvío
SELECT s.ID, s.shipment_type, s.return_ID, s.carrier, s.tracking_number,
       s.delivery_status, a.address_label
FROM tb_shipments s
JOIN tb_user_addresses a ON a.ID = s.address_ID
WHERE s.order_ID = @v_order
ORDER BY s.ID;

-- b) La reclamación y el producto repuesto
SELECT r.ID AS reclamo, r.reason, ri.product_ID, p.name,
       ri.quantity, p.current_stock AS stock_actual
FROM tb_returns r
JOIN tbd_return_items ri ON ri.return_ID = r.ID
JOIN tb_products p       ON p.product_id = ri.product_ID
WHERE r.ID = @v_return;

-- c) Cerrar el intervalo del Caso 2 y ver su bitácora completa
UPDATE tb_practica04_casos SET fin = NOW() WHERE ID = 2;

SELECT * FROM vw_practica04_caso_2;
