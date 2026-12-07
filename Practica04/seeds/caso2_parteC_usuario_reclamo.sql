-- =====================================================================
-- Práctica 04 - CASO DE PRUEBA 2
-- PARTE C: el USUARIO reclama un producto que llegó dañado
-- Ejecutar conectada como AppWeb, DESPUÉS de la Parte B
-- =====================================================================

USE db_test_7b;

SELECT CURRENT_USER() AS conexion;   -- debe decir AppWeb@%

SET ROLE 'buyer';

-- La orden del Caso 2 (la más reciente)
SELECT MAX(ID) INTO @v_order FROM tb_buyer_orders;

-- El usuario elige el producto que llegó dañado (uno al azar de su orden)
SELECT product_ID, product_name INTO @v_product, @v_product_name
FROM tbd_order_items
WHERE seller_order_ID = @v_order
ORDER BY RAND()
LIMIT 1;

-- ---------------------------------------------------------------------
-- 10) Registra la reclamación / devolución
-- ---------------------------------------------------------------------
INSERT INTO tb_returns (order_ID, reason, status, creation_date, created_by)
VALUES (@v_order,
        CONCAT('Producto llegó dañado: ', @v_product_name,
               '. Se solicita reenvío en buenas condiciones.'),
        1, NOW(), CURRENT_USER());
SET @v_return = LAST_INSERT_ID();

INSERT INTO tbd_return_items (return_ID, product_ID, quantity, creation_date, created_by)
VALUES (@v_return, @v_product, 1, NOW(), CURRENT_USER());

-- Evidencia
SELECT r.ID AS reclamo, r.order_ID AS orden, r.reason,
       ri.product_ID, ri.quantity, r.created_by
FROM tb_returns r
JOIN tbd_return_items ri ON ri.return_ID = r.ID
WHERE r.ID = @v_return;
