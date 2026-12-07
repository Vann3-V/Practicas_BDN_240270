-- =====================================================================
-- Práctica 04 - CASO DE PRUEBA 2:
-- "Compra con detalles en el último pago, con reclamación y reenvío"
-- PARTE A: el USUARIO hace su compra
-- Ejecutar conectada como AppWeb:
--   mysql -u AppWeb -p -h 127.0.0.1 -P 40270
-- =====================================================================

USE db_test_7b;

SET @envio   = 149.00;                   -- costo de envío
SET @tarjeta = '5204165234567890';       -- tarjeta de CRÉDITO simulada (16 dígitos)

-- ¡OJO! conexion debe decir AppWeb@%
SELECT CURRENT_USER() AS conexion, CURRENT_ROLE() AS rol_activo;

-- El usuario ya está registrado: la app activa el rol de comprador
SET ROLE 'buyer';
SELECT CURRENT_ROLE() AS rol_activo;

-- ---------------------------------------------------------------------
-- 1) Un usuario YA REGISTRADO (al azar) inicia sesión
--    Condiciones: activo, sin carrito previo y que no sea proveedor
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
-- 2) Crea 1 carrito con 10 productos al azar, de 1 a 5 unidades
-- ---------------------------------------------------------------------
INSERT INTO tb_carts (user_ID) VALUES (@v_user);
SET @v_cart = LAST_INSERT_ID();

INSERT INTO tbd_carts_items (cart_ID, provider_ID, product_ID, quantity)
SELECT @v_cart,
       pp.user_id,
       p.product_id,
       LEAST(p.current_stock, FLOOR(1 + RAND() * 5))
FROM tb_products p
JOIN tbd_products_users_providers pp ON pp.product_id = p.product_id
WHERE p.status = 1
  AND pp.status = 1
  AND p.current_stock > 0
ORDER BY RAND()
LIMIT 10;

SELECT ci.product_ID, p.name, p.status, p.current_stock,
       ci.quantity, p.current_price,
       ci.quantity * p.current_price AS importe
FROM tbd_carts_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cart_ID = @v_cart;

-- ---------------------------------------------------------------------
-- 3) Realiza la orden de compra
-- ---------------------------------------------------------------------
SELECT SUM(ci.quantity * p.current_price) INTO @v_subtotal
FROM tbd_carts_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cart_ID = @v_cart;

INSERT INTO tb_buyer_orders (buyer_ID, subtotal, shipping_cost, fulfillment_status)
VALUES (@v_user, @v_subtotal, @envio, 'Pending');
SET @v_order = LAST_INSERT_ID();

-- subtotal NO se inserta: es columna calculada
INSERT INTO tbd_order_items
    (seller_order_ID, product_ID, provider_ID, product_name, quantity, unit_price)
SELECT @v_order, ci.product_ID, ci.provider_ID, p.name,
       ci.quantity, p.current_price
FROM tbd_carts_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cart_ID = @v_cart;

-- ---------------------------------------------------------------------
-- 4) Registra un domicilio que NO es su hogar: su TRABAJO
-- ---------------------------------------------------------------------
INSERT INTO tb_user_addresses
    (user_ID, address_label, recipient_name, recipient_phone,
     delivery_instructions, latitude, longitude, is_default)
VALUES
    (@v_user, 'Trabajo', 'Recepción - Oficinas Centrales', '7761234500',
     'Entregar en recepción, horario 9:00 a 18:00', 20.1755000, -98.0520000, 0);
SET @v_address = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, 'México', 'País', NULL);
SET @c_pais = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, 'Puebla', 'Estado', @c_pais);
SET @c_estado = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, 'Huauchinango', 'Municipio', @c_estado);
SET @c_mpio = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, 'Centro', 'Colonia', @c_mpio);
SET @c_col = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, '73160', 'Código Postal', @c_col);

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, 'Av. Benito Juárez', 'Calle', @c_col);
SET @c_calle = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, '120', 'Número exterior', @c_calle),
       (@v_address, 'Piso 2', 'Número interior', @c_calle);

-- ---------------------------------------------------------------------
-- 5) Registra su método de pago: tarjeta de CRÉDITO
-- ---------------------------------------------------------------------
INSERT INTO tbd_user_payment_methods
    (user_ID, payment_method_type_ID, provider, provider_method_ref,
     label, last_four, is_default)
SELECT @v_user, t.ID, 'Banamex', SHA2(@tarjeta, 256),
       'Crédito Banamex', RIGHT(@tarjeta, 4), 1
FROM tbc_payment_methods_types t
WHERE t.ID = 2;   -- 2 = Tarjeta de crédito (por ID, para no depender de los acentos)
SET @v_method = LAST_INSERT_ID();

-- Debe mostrar 1 renglón; si sale vacío, DETENTE
SELECT ID, label, last_four FROM tbd_user_payment_methods WHERE ID = @v_method AND user_ID = @v_user;

-- ---------------------------------------------------------------------
-- 6) Registra 6 PAGOS MENSUALES
--    Las 5 primeras mensualidades iguales; la 6a ajusta los centavos
--    status = 0 -> pendiente de autorización del banco
-- ---------------------------------------------------------------------
SET @v_total  = @v_subtotal + @envio;
SET @v_cuota  = ROUND(@v_total / 6, 2);
SET @v_ultima = @v_total - (@v_cuota * 5);

INSERT INTO tb_payments
    (order_ID, user_payment_method_ID, amount,
     installment_number, total_installments, due_date,
     status, creation_date, created_by)
VALUES
    (@v_order, @v_method, @v_cuota,  1, 6, CURDATE(),                              0, NOW(), CURRENT_USER()),
    (@v_order, @v_method, @v_cuota,  2, 6, DATE_ADD(CURDATE(), INTERVAL 1 MONTH),  0, NOW(), CURRENT_USER()),
    (@v_order, @v_method, @v_cuota,  3, 6, DATE_ADD(CURDATE(), INTERVAL 2 MONTH),  0, NOW(), CURRENT_USER()),
    (@v_order, @v_method, @v_cuota,  4, 6, DATE_ADD(CURDATE(), INTERVAL 3 MONTH),  0, NOW(), CURRENT_USER()),
    (@v_order, @v_method, @v_cuota,  5, 6, DATE_ADD(CURDATE(), INTERVAL 4 MONTH),  0, NOW(), CURRENT_USER()),
    (@v_order, @v_method, @v_ultima, 6, 6, DATE_ADD(CURDATE(), INTERVAL 5 MONTH),  0, NOW(), CURRENT_USER());

-- Resumen de lo que hizo el usuario
SELECT @v_user AS usuario, @v_cart AS carrito, @v_order AS orden,
       @v_address AS domicilio_trabajo, @v_method AS metodo_pago,
       @v_subtotal AS subtotal, @envio AS envio, @v_total AS total,
       @v_cuota AS mensualidad, @v_ultima AS ultima_mensualidad;

SELECT installment_number AS mensualidad, amount, due_date
FROM tb_payments
WHERE order_ID = @v_order
ORDER BY installment_number;
