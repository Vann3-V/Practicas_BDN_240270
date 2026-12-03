-- =====================================================================
-- Práctica 04 - REPARACIÓN antes de repetir el Caso 2
-- 1) Corrige los acentos del catálogo de pagos
-- 2) Corrige los acentos de los datos del Caso 1
-- 3) Deshace el intento fallido del Caso 2 (orden sin pagos)
-- Ejecutar en Workbench como root
-- =====================================================================

USE db_test_7b;
SET SQL_SAFE_UPDATES = 0;

-- ---------------------------------------------------------------------
-- 1) CATÁLOGO DE TIPOS DE PAGO (se reescribe con acentos correctos)
-- ---------------------------------------------------------------------
UPDATE tbc_payment_methods_types SET name = 'Tarjeta de débito',
       description = 'Tarjeta bancaria de débito (16 dígitos)'      WHERE ID = 1;
UPDATE tbc_payment_methods_types SET name = 'Tarjeta de crédito',
       description = 'Tarjeta bancaria de crédito, permite meses'   WHERE ID = 2;
UPDATE tbc_payment_methods_types SET name = 'Tarjeta digital',
       description = 'Tarjeta digital, ej. Spin by OXXO'            WHERE ID = 3;
UPDATE tbc_payment_methods_types SET name = 'Transferencia SPEI',
       description = 'Transferencia electrónica interbancaria'      WHERE ID = 4;
UPDATE tbc_payment_methods_types SET name = 'Efectivo',
       description = 'Pago en efectivo en tienda de conveniencia'   WHERE ID = 5;
UPDATE tbc_payment_methods_types SET name = 'Cupón de regalo',
       description = 'Cupón o tarjeta de regalo de la plataforma'   WHERE ID = 6;

-- ---------------------------------------------------------------------
-- 2) DATOS DEL CASO 1 que se capturaron desde la terminal
-- ---------------------------------------------------------------------
SELECT ID INTO @c1_user FROM tb_users WHERE email = 'mariana.lopez.caso1@correo.com';

UPDATE tb_people
SET family_names = 'López Hernández'
WHERE id_user = @c1_user;

UPDATE tb_user_addresses
SET recipient_name = 'Mariana López Hernández',
    delivery_instructions = 'Portón negro, tocar el timbre'
WHERE user_ID = @c1_user;

SELECT ID INTO @c1_address FROM tb_user_addresses WHERE user_ID = @c1_user LIMIT 1;

UPDATE tbd_address_components SET component_type = 'País', value = 'México'
WHERE address_ID = @c1_address AND value LIKE 'M%xico';
UPDATE tbd_address_components SET component_type = 'Código Postal'
WHERE address_ID = @c1_address AND component_type LIKE 'C%digo Postal';
UPDATE tbd_address_components SET component_type = 'Número exterior'
WHERE address_ID = @c1_address AND component_type LIKE 'N%mero exterior';

UPDATE tbd_user_payment_methods
SET label = 'Débito BBVA'
WHERE user_ID = @c1_user;

UPDATE tb_payment_transaction
SET response_message = 'Transacción aprobada'
WHERE payment_ID IN (SELECT ID FROM tb_payments
                     WHERE order_ID IN (SELECT ID FROM tb_buyer_orders
                                        WHERE buyer_ID = @c1_user));

-- ---------------------------------------------------------------------
-- 3) DESHACER EL INTENTO FALLIDO DEL CASO 2
--    (la orden más reciente: quedó entregada pero sin pagos)
-- ---------------------------------------------------------------------
SELECT MAX(ID) INTO @v_order FROM tb_buyer_orders;
SELECT buyer_ID INTO @v_user FROM tb_buyer_orders WHERE ID = @v_order;

SELECT @v_order AS orden_a_deshacer, @v_user AS usuario,
       (SELECT COUNT(*) FROM tb_payments WHERE order_ID = @v_order) AS pagos_que_tiene;

-- Regresar el inventario que se descontó
UPDATE tb_products p
JOIN tbd_order_items oi ON oi.product_ID = p.product_id
SET p.current_stock = p.current_stock + oi.quantity
WHERE oi.seller_order_ID = @v_order;

-- Borrar en orden: primero los hijos, luego los padres
DELETE FROM tb_shipments     WHERE order_ID = @v_order;
DELETE FROM tb_payments      WHERE order_ID = @v_order;
DELETE FROM tbd_order_items  WHERE seller_order_ID = @v_order;
DELETE FROM tb_buyer_orders  WHERE ID = @v_order;

DELETE FROM tbd_user_payment_methods WHERE user_ID = @v_user;

-- Componentes del domicilio del más particular al más general
DELETE FROM tbd_address_components
WHERE address_ID IN (SELECT ID FROM tb_user_addresses WHERE user_ID = @v_user)
ORDER BY ID DESC;
DELETE FROM tb_user_addresses WHERE user_ID = @v_user;

DELETE FROM tbd_carts_items
WHERE cart_ID IN (SELECT ID FROM tb_carts WHERE user_ID = @v_user);
DELETE FROM tb_carts WHERE user_ID = @v_user;

-- ---------------------------------------------------------------------
-- VERIFICACIÓN
-- ---------------------------------------------------------------------
-- a) Debe salir 1 renglón (antes salía vacío)
SELECT ID, name FROM tbc_payment_methods_types WHERE name = 'Tarjeta de crédito';

-- b) Catálogo completo con acentos correctos
SELECT ID, name, description FROM tbc_payment_methods_types;

-- c) Debe quedar solo la orden del Caso 1
SELECT ID, buyer_ID, fulfillment_status FROM tb_buyer_orders;

-- d) Domicilio del Caso 1 corregido
SELECT component_type, value FROM tbd_address_components
WHERE address_ID = @c1_address ORDER BY ID;
