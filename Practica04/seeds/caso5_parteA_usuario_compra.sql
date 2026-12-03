-- =====================================================================
-- Práctica 04 - CASO DE PRUEBA 5: "Compra fallida por falta de inventario"
-- PARTE A: el USUARIO intenta comprar y paga con cupón de regalo
-- Ejecutar en Workbench con la conexión AppWeb
-- =====================================================================

USE db_test_7b;

SET @envio  = 99.00;
SET @cupon  = 'REGALO-2026-XV7Q-4821';   -- código de cupón simulado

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
-- 2) Carrito con 1 producto, de 1 a 5 unidades
--    Se elige un producto activo con POCAS existencias (menos de 5) y se
--    piden más unidades de las que hay, para provocar la falta de inventario
-- ---------------------------------------------------------------------
INSERT INTO tb_carts (user_ID) VALUES (@v_user);
SET @v_cart = LAST_INSERT_ID();

INSERT INTO tbd_carts_items (cart_ID, provider_ID, product_ID, quantity)
SELECT @v_cart,
       pp.user_id,
       p.product_id,
       p.current_stock + 1 + FLOOR(RAND() * (5 - p.current_stock))
FROM tb_products p
JOIN tbd_products_users_providers pp ON pp.product_id = p.product_id
WHERE p.status = 1
  AND pp.status = 1
  AND p.current_stock < 5
ORDER BY RAND()
LIMIT 1;

-- Debe salir 1 renglón con quantity MAYOR que current_stock
SELECT ci.product_ID, p.name, ci.provider_ID AS proveedor,
       p.current_stock, ci.quantity AS cantidad_pedida, p.current_price
FROM tbd_carts_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cart_ID = @v_cart;

-- ---------------------------------------------------------------------
-- 3) Orden de compra
-- ---------------------------------------------------------------------
SELECT SUM(ci.quantity * p.current_price) INTO @v_subtotal
FROM tbd_carts_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cart_ID = @v_cart;

INSERT INTO tb_buyer_orders (buyer_ID, seller_ID, subtotal, shipping_cost, fulfillment_status)
SELECT @v_user, ci.provider_ID, @v_subtotal, @envio, 'Pending'
FROM tbd_carts_items ci WHERE ci.cart_ID = @v_cart;
SET @v_order = LAST_INSERT_ID();

INSERT INTO tbd_order_items
    (seller_order_ID, product_ID, provider_ID, product_name, quantity, unit_price)
SELECT @v_order, ci.product_ID, ci.provider_ID, p.name,
       ci.quantity, p.current_price
FROM tbd_carts_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cart_ID = @v_cart;

-- ---------------------------------------------------------------------
-- 4) Domicilio de envío: su hogar
-- ---------------------------------------------------------------------
INSERT INTO tb_user_addresses
    (user_ID, address_label, recipient_name, recipient_phone,
     delivery_instructions, latitude, longitude, is_default)
VALUES
    (@v_user, 'Casa', 'Titular de la cuenta', '7644567890',
     'Tocar el timbre dos veces', 20.2745000, -97.9570000, 1);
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
VALUES (@v_address, 'San Antonio', 'Colonia', @c_mpio);
SET @c_col = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, '73086', 'Código Postal', @c_col);

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, 'Calle Allende', 'Calle', @c_col);
SET @c_calle = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, '17', 'Número exterior', @c_calle);

-- ---------------------------------------------------------------------
-- 5) Método de pago: CUPÓN DE REGALO (ID 6 del catálogo)
-- ---------------------------------------------------------------------
INSERT INTO tbd_user_payment_methods
    (user_ID, payment_method_type_ID, provider, provider_method_ref,
     label, last_four, is_default)
VALUES
    (@v_user, 6, 'Plataforma', SHA2(@cupon, 256),
     'Cupón de regalo', RIGHT(@cupon, 4), 1);
SET @v_method = LAST_INSERT_ID();

SELECT ID, label, last_four, status + 0 AS cupon_activo
FROM tbd_user_payment_methods
WHERE ID = @v_method AND user_ID = @v_user;

-- ---------------------------------------------------------------------
-- 6) Pago con el cupón: el cupón queda USADO (status 0)
-- ---------------------------------------------------------------------
INSERT INTO tb_payments
    (order_ID, user_payment_method_ID, amount,
     installment_number, total_installments, due_date,
     status, creation_date, created_by)
VALUES
    (@v_order, @v_method, @v_subtotal + @envio,
     1, 1, CURDATE(), 0, NOW(), CURRENT_USER());

UPDATE tbd_user_payment_methods
SET status = 0, last_update = NOW()
WHERE ID = @v_method;

SELECT @v_user AS usuario, @v_order AS orden,
       @v_subtotal + @envio AS total, 'Cupón usado' AS estado_cupon;
