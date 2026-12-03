-- =====================================================================
-- Práctica 04 - CASO DE PRUEBA 3:
-- "Compra exitosa con cancelación parcial, ajuste y reembolso parcial"
-- PARTE A: el USUARIO hace su compra
-- Ejecutar en Workbench con la conexión AppWeb
-- =====================================================================

USE db_test_7b;

SET @envio   = 99.00;
SET @tarjeta = '4217470012345678';   -- tarjeta digital Spin simulada (16 dígitos)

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
-- 2) Elegir una categoría que tenga al menos 3 productos disponibles
-- ---------------------------------------------------------------------
SELECT pc.category_id INTO @v_category
FROM tbd_products_categories pc
JOIN tb_products p                   ON p.product_id = pc.product_id
JOIN tbd_products_users_providers pp ON pp.product_id = p.product_id
WHERE pc.status = 1 AND p.status = 1 AND pp.status = 1
  AND p.current_stock > 0
GROUP BY pc.category_id
HAVING COUNT(*) >= 3
ORDER BY RAND()
LIMIT 1;

SELECT category_id, name FROM tb_categories WHERE category_id = @v_category;

-- ---------------------------------------------------------------------
-- 3) Carrito con 3 productos DE LA MISMA CATEGORÍA, de 1 a 10 unidades
-- ---------------------------------------------------------------------
INSERT INTO tb_carts (user_ID) VALUES (@v_user);
SET @v_cart = LAST_INSERT_ID();

INSERT INTO tbd_carts_items (cart_ID, provider_ID, product_ID, quantity)
SELECT @v_cart,
       pp.user_id,
       p.product_id,
       LEAST(p.current_stock, FLOOR(1 + RAND() * 10))
FROM tb_products p
JOIN tbd_products_categories pc      ON pc.product_id = p.product_id
JOIN tbd_products_users_providers pp ON pp.product_id = p.product_id
WHERE pc.category_id = @v_category
  AND pc.status = 1 AND p.status = 1 AND pp.status = 1
  AND p.current_stock > 0
ORDER BY RAND()
LIMIT 3;

SELECT ci.product_ID, p.name, c.name AS categoria, p.current_stock,
       ci.quantity, p.current_price, ci.quantity * p.current_price AS importe
FROM tbd_carts_items ci
JOIN tb_products p              ON p.product_id = ci.product_ID
JOIN tbd_products_categories pc ON pc.product_id = p.product_id AND pc.category_id = @v_category
JOIN tb_categories c            ON c.category_id = pc.category_id
WHERE ci.cart_ID = @v_cart;

-- ---------------------------------------------------------------------
-- 4) Orden de compra
-- ---------------------------------------------------------------------
SELECT SUM(ci.quantity * p.current_price) INTO @v_subtotal
FROM tbd_carts_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cart_ID = @v_cart;

INSERT INTO tb_buyer_orders (buyer_ID, subtotal, shipping_cost, fulfillment_status)
VALUES (@v_user, @v_subtotal, @envio, 'Pending');
SET @v_order = LAST_INSERT_ID();

INSERT INTO tbd_order_items
    (seller_order_ID, product_ID, provider_ID, product_name, quantity, unit_price)
SELECT @v_order, ci.product_ID, ci.provider_ID, p.name,
       ci.quantity, p.current_price
FROM tbd_carts_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cart_ID = @v_cart;

-- ---------------------------------------------------------------------
-- 5) Domicilio que NO es su hogar: "Casa Papas"
-- ---------------------------------------------------------------------
INSERT INTO tb_user_addresses
    (user_ID, address_label, recipient_name, recipient_phone,
     delivery_instructions, latitude, longitude, is_default)
VALUES
    (@v_user, 'Casa Papas', 'Familia del cliente', '7642345678',
     'Casa de dos pisos, fachada amarilla', 20.2930000, -97.9610000, 0);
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
VALUES (@v_address, 'Tierra Negra', 'Colonia', @c_mpio);
SET @c_col = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, '73087', 'Código Postal', @c_col);

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, 'Calle Hidalgo', 'Calle', @c_col);
SET @c_calle = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, '48', 'Número exterior', @c_calle);

-- ---------------------------------------------------------------------
-- 6) Método de pago: tarjeta DIGITAL Spin (ID 3 del catálogo)
-- ---------------------------------------------------------------------
INSERT INTO tbd_user_payment_methods
    (user_ID, payment_method_type_ID, provider, provider_method_ref,
     label, last_four, is_default)
VALUES
    (@v_user, 3, 'Spin by OXXO', SHA2(@tarjeta, 256),
     'Spin by OXXO', RIGHT(@tarjeta, 4), 1);
SET @v_method = LAST_INSERT_ID();

-- Debe mostrar 1 renglón; si sale vacío, DETENTE
SELECT ID, label, last_four FROM tbd_user_payment_methods
WHERE ID = @v_method AND user_ID = @v_user;

-- ---------------------------------------------------------------------
-- 7) Un solo pago por el total (se cubrirá con depósito en efectivo en OXXO)
-- ---------------------------------------------------------------------
INSERT INTO tb_payments
    (order_ID, user_payment_method_ID, amount,
     installment_number, total_installments, due_date,
     status, creation_date, created_by)
VALUES
    (@v_order, @v_method, @v_subtotal + @envio,
     1, 1, CURDATE(), 0, NOW(), CURRENT_USER());

SELECT @v_user AS usuario, @v_order AS orden, @v_subtotal AS subtotal,
       @envio AS envio, @v_subtotal + @envio AS total;
