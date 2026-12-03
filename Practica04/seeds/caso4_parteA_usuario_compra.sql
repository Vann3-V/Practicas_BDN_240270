-- =====================================================================
-- Práctica 04 - CASO DE PRUEBA 4:
-- "Compra exitosa del mismo proveedor con entrega en punto de recolección"
-- PARTE A: el USUARIO hace su compra
-- Ejecutar en Workbench con la conexión AppWeb
-- =====================================================================

USE db_test_7b;

SET @envio  = 99.00;
SET @cuenta = '1234567890123456';   -- cuenta SPEI simulada (16 dígitos, según la práctica)

SELECT CURRENT_USER() AS conexion;   -- debe decir AppWeb@%

SET ROLE 'buyer';
SELECT CURRENT_ROLE() AS rol_activo;

-- ---------------------------------------------------------------------
-- 1) Un usuario YA REGISTRADO (al azar) inicia sesión
-- ---------------------------------------------------------------------
SELECT u.ID INTO @v_user
FROM tb_users u
WHERE u.status = 1
  AND u.ID NOT IN (SELECT user_ID FROM tb_carts)
  AND u.ID NOT IN (SELECT user_id FROM tbd_products_users_providers)
ORDER BY RAND()
LIMIT 1;

UPDATE tb_users SET last_login = NOW() WHERE ID = @v_user;

SELECT ID, email, nick FROM tb_users WHERE ID = @v_user;

-- ---------------------------------------------------------------------
-- 2) Elegir UN proveedor con al menos 3 productos disponibles
-- ---------------------------------------------------------------------
SELECT pp.user_id INTO @v_provider
FROM tbd_products_users_providers pp
JOIN tb_products p ON p.product_id = pp.product_id
WHERE pp.status = 1 AND p.status = 1 AND p.current_stock > 0
GROUP BY pp.user_id
HAVING COUNT(*) >= 3
ORDER BY RAND()
LIMIT 1;

SELECT ID AS proveedor, nick, email FROM tb_users WHERE ID = @v_provider;

-- ---------------------------------------------------------------------
-- 3) Carrito con 3 productos DEL MISMO PROVEEDOR, de 1 a 3 unidades
-- ---------------------------------------------------------------------
INSERT INTO tb_carts (user_ID) VALUES (@v_user);
SET @v_cart = LAST_INSERT_ID();

INSERT INTO tbd_carts_items (cart_ID, provider_ID, product_ID, quantity)
SELECT @v_cart,
       pp.user_id,
       p.product_id,
       LEAST(p.current_stock, FLOOR(1 + RAND() * 3))
FROM tb_products p
JOIN tbd_products_users_providers pp ON pp.product_id = p.product_id
WHERE pp.user_id = @v_provider
  AND pp.status = 1 AND p.status = 1
  AND p.current_stock > 0
ORDER BY RAND()
LIMIT 3;

SELECT ci.product_ID, p.name, ci.provider_ID AS proveedor, p.current_stock,
       ci.quantity, p.current_price, ci.quantity * p.current_price AS importe
FROM tbd_carts_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cart_ID = @v_cart;

-- ---------------------------------------------------------------------
-- 4) Orden de compra (toda de un solo vendedor: se llena seller_ID)
-- ---------------------------------------------------------------------
SELECT SUM(ci.quantity * p.current_price) INTO @v_subtotal
FROM tbd_carts_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cart_ID = @v_cart;

INSERT INTO tb_buyer_orders (buyer_ID, seller_ID, subtotal, shipping_cost, fulfillment_status)
VALUES (@v_user, @v_provider, @v_subtotal, @envio, 'Pending');
SET @v_order = LAST_INSERT_ID();

INSERT INTO tbd_order_items
    (seller_order_ID, product_ID, provider_ID, product_name, quantity, unit_price)
SELECT @v_order, ci.product_ID, ci.provider_ID, p.name,
       ci.quantity, p.current_price
FROM tbd_carts_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cart_ID = @v_cart;

-- ---------------------------------------------------------------------
-- 5) Domicilio de envío: su HOGAR
-- ---------------------------------------------------------------------
INSERT INTO tb_user_addresses
    (user_ID, address_label, recipient_name, recipient_phone,
     delivery_instructions, latitude, longitude, is_default)
VALUES
    (@v_user, 'Casa', 'Titular de la cuenta', '7643456789',
     'Si no hay nadie, dejar aviso en la puerta', 20.2701000, -97.9555000, 1);
SET @v_address = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, 'México', 'País', NULL);
SET @c_pais = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, 'Puebla', 'Estado', @c_pais);
SET @c_estado = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, 'Xicotepec', 'Municipio', @c_estado);
SET @c_mpio = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, 'La Ceiba', 'Colonia', @c_mpio);
SET @c_col = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, '73085', 'Código Postal', @c_col);

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, 'Calle Morelos', 'Calle', @c_col);
SET @c_calle = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, '310', 'Número exterior', @c_calle);

-- ---------------------------------------------------------------------
-- 6) Método de pago: transferencia SPEI (ID 4 del catálogo)
-- ---------------------------------------------------------------------
INSERT INTO tbd_user_payment_methods
    (user_ID, payment_method_type_ID, provider, provider_method_ref,
     label, last_four, is_default)
VALUES
    (@v_user, 4, 'Santander', SHA2(@cuenta, 256),
     'SPEI Santander', RIGHT(@cuenta, 4), 1);
SET @v_method = LAST_INSERT_ID();

-- Debe mostrar 1 renglón; si sale vacío, DETENTE
SELECT ID, label, last_four FROM tbd_user_payment_methods
WHERE ID = @v_method AND user_ID = @v_user;

-- ---------------------------------------------------------------------
-- 7) Un solo pago por el total
-- ---------------------------------------------------------------------
INSERT INTO tb_payments
    (order_ID, user_payment_method_ID, amount,
     installment_number, total_installments, due_date,
     status, creation_date, created_by)
VALUES
    (@v_order, @v_method, @v_subtotal + @envio,
     1, 1, CURDATE(), 0, NOW(), CURRENT_USER());

SELECT @v_user AS usuario, @v_provider AS proveedor, @v_order AS orden,
       @v_subtotal AS subtotal, @envio AS envio, @v_subtotal + @envio AS total;
