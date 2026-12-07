-- =====================================================================
-- Práctica 04 - CASO DE PRUEBA 1: "Compra exitosa, sin modificaciones"
-- PARTE A: lo que hace el USUARIO desde la aplicación
-- Ejecutar conectada como AppWeb:
--   mysql -u AppWeb -p -h 127.0.0.1 -P 40270
-- =====================================================================

USE db_test_7b;

-- Datos del cliente nuevo (puedes cambiarlos)
SET @email   = 'mariana.lopez.caso1@correo.com';
SET @nick    = 'mariana_caso1';
SET @envio   = 99.00;                    -- costo de envío
SET @tarjeta = '4152313712345678';       -- tarjeta de débito simulada (16 dígitos)

-- ¡OJO! conexion debe decir AppWeb@%  y rol_activo `user_not_registered`@`%`
-- Si dice root@localhost, sal (exit) y vuelve a entrar como AppWeb.
SELECT CURRENT_USER() AS conexion, CURRENT_ROLE() AS rol_activo;

-- ---------------------------------------------------------------------
-- 1) El usuario nuevo se registra (datos de cuenta + datos personales)
-- ---------------------------------------------------------------------
CALL sp_register_new_user(
    @email, @nick, 'Caso1_Segura!',
    'Srita.', 'Mariana', 'López Hernández',
    '2001-04-15', 'Mujer', 'MX', '7641234567'
);

-- Ya registrado, la app cambia al rol de comprador
SET ROLE 'buyer';
SELECT CURRENT_ROLE() AS rol_activo;

SELECT ID INTO @v_user FROM tb_users WHERE email = @email;
SELECT @v_user AS id_usuario_nuevo;

-- ---------------------------------------------------------------------
-- 2) El usuario crea 1 carrito
-- ---------------------------------------------------------------------
INSERT INTO tb_carts (user_ID) VALUES (@v_user);
SET @v_cart = LAST_INSERT_ID();

-- ---------------------------------------------------------------------
-- 3) Selecciona 5 productos disponibles (activos, con stock y proveedor)
--    y los agrega con cantidades diferentes (1 a 5)
-- ---------------------------------------------------------------------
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
LIMIT 5;

-- Verificar estatus de lo que quedó en el carrito
SELECT ci.product_ID, p.name, p.status, p.current_stock,
       ci.quantity, p.current_price,
       ci.quantity * p.current_price AS importe
FROM tbd_carts_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cart_ID = @v_cart;

-- ---------------------------------------------------------------------
-- 4) El usuario realiza la orden de compra
-- ---------------------------------------------------------------------
SELECT SUM(ci.quantity * p.current_price) INTO @v_subtotal
FROM tbd_carts_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cart_ID = @v_cart;

INSERT INTO tb_buyer_orders (buyer_ID, subtotal, shipping_cost, fulfillment_status)
VALUES (@v_user, @v_subtotal, @envio, 'Pending');
SET @v_order = LAST_INSERT_ID();

-- subtotal NO se inserta: es una columna calculada (generated) que MySQL llena solo
INSERT INTO tbd_order_items
    (seller_order_ID, product_ID, provider_ID, product_name, quantity, unit_price)
SELECT @v_order, ci.product_ID, ci.provider_ID, p.name,
       ci.quantity, p.current_price
FROM tbd_carts_items ci
JOIN tb_products p ON p.product_id = ci.product_ID
WHERE ci.cart_ID = @v_cart;

-- ---------------------------------------------------------------------
-- 5) El usuario registra su domicilio de envío (su casa)
-- ---------------------------------------------------------------------
INSERT INTO tb_user_addresses
    (user_ID, address_label, recipient_name, recipient_phone,
     delivery_instructions, latitude, longitude, is_default)
VALUES
    (@v_user, 'Casa', 'Mariana López Hernández', '7641234567',
     'Portón negro, tocar el timbre', 20.2768000, -97.9580000, 1);
SET @v_address = LAST_INSERT_ID();

-- Componentes del domicilio, del más general al más particular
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
VALUES (@v_address, 'Centro', 'Colonia', @c_mpio);
SET @c_col = LAST_INSERT_ID();

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, '73080', 'Código Postal', @c_col),
       (@v_address, 'Calle Reforma', 'Calle', @c_col);
SET @c_calle = LAST_INSERT_ID() + 1;   -- en un INSERT múltiple, LAST_INSERT_ID() es el 1er renglón

INSERT INTO tbd_address_components (address_ID, value, component_type, address_sup_ID)
VALUES (@v_address, '25', 'Número exterior', @c_calle);

-- ---------------------------------------------------------------------
-- 6) El usuario registra su método de pago: tarjeta de DÉBITO
--    Buena práctica: NO se guarda el número completo; se guarda un
--    "token" (hash) y los últimos 4 dígitos.
-- ---------------------------------------------------------------------
INSERT INTO tbd_user_payment_methods
    (user_ID, payment_method_type_ID, provider, provider_method_ref,
     label, last_four, is_default)
SELECT @v_user, t.ID, 'BBVA', SHA2(@tarjeta, 256),
       'Débito BBVA', RIGHT(@tarjeta, 4), 1
FROM tbc_payment_methods_types t
WHERE t.name = 'Tarjeta de débito';
SET @v_method = LAST_INSERT_ID();

-- ---------------------------------------------------------------------
-- 7) El usuario registra un PAGO ÚNICO por el total
--    status = 0 -> pendiente de autorización del banco
-- ---------------------------------------------------------------------
INSERT INTO tb_payments
    (order_ID, user_payment_method_ID, amount,
     installment_number, total_installments, due_date,
     status, creation_date, created_by)
VALUES
    (@v_order, @v_method, @v_subtotal + @envio,
     1, 1, CURDATE(),
     0, NOW(), CURRENT_USER());

-- Resumen de lo que hizo el usuario
SELECT @v_user AS usuario, @v_cart AS carrito, @v_order AS orden,
       @v_address AS domicilio, @v_method AS metodo_pago,
       @v_subtotal AS subtotal, @envio AS envio,
       @v_subtotal + @envio AS total;
