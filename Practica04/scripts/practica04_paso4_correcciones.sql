-- =====================================================================
-- Práctica 04 - Paso 4: Correcciones de estructura
-- Base: db_test_7b (MySQL local, puerto 40270)
-- Ejecutar como root
-- =====================================================================

USE db_test_7b;

-- ---------------------------------------------------------------------
-- 1) ÓRDENES: agregar quién compra
--    Cada producto de la orden ya guarda su proveedor (tbd_order_items.provider_ID),
--    así que seller_ID deja de ser obligatorio.
-- ---------------------------------------------------------------------
ALTER TABLE tb_buyer_orders
    ADD COLUMN buyer_ID INT NOT NULL AFTER ID,
    MODIFY COLUMN seller_ID INT NULL,
    ADD CONSTRAINT fk_buyer_orders_buyer
        FOREIGN KEY (buyer_ID) REFERENCES tb_users(ID);

-- ---------------------------------------------------------------------
-- 2) REEMBOLSOS: quitar la llave foránea mal puesta
--    (id_refund apuntaba a tbd_cancellation_items)
-- ---------------------------------------------------------------------
ALTER TABLE tb_refunds DROP FOREIGN KEY order_id;

ALTER TABLE tb_refunds
    MODIFY COLUMN id_refund INT UNSIGNED NOT NULL AUTO_INCREMENT,
    ADD COLUMN cancellation_ID INT UNSIGNED NULL AFTER order_ID,
    ADD CONSTRAINT fk_refunds_order
        FOREIGN KEY (order_ID) REFERENCES tb_buyer_orders(ID),
    ADD CONSTRAINT fk_refunds_cancellation
        FOREIGN KEY (cancellation_ID) REFERENCES tb_order_cancellations(ID);

-- ---------------------------------------------------------------------
-- 3) PAGOS: ligar a la orden y al método de pago del usuario,
--    y agregar número de mensualidad (Caso 2: 6 pagos)
-- ---------------------------------------------------------------------
ALTER TABLE tb_payments
    ADD COLUMN installment_number TINYINT UNSIGNED NOT NULL DEFAULT 1 AFTER amount,
    ADD COLUMN total_installments TINYINT UNSIGNED NOT NULL DEFAULT 1 AFTER installment_number,
    ADD COLUMN due_date DATE NULL AFTER total_installments,
    ADD CONSTRAINT fk_payments_order
        FOREIGN KEY (order_ID) REFERENCES tb_buyer_orders(ID),
    ADD CONSTRAINT fk_payments_user_method
        FOREIGN KEY (user_payment_method_ID) REFERENCES tbd_user_payment_methods(ID);

-- ---------------------------------------------------------------------
-- 4) TRANSACCIONES BANCARIAS: ligar al pago y guardar la respuesta del banco
--    status = 1 autorizada / 0 rechazada
-- ---------------------------------------------------------------------
ALTER TABLE tb_payment_transaction
    ADD COLUMN response_code VARCHAR(20) NULL AFTER status,
    ADD COLUMN response_message VARCHAR(255) NULL AFTER response_code,
    ADD CONSTRAINT fk_transaction_payment
        FOREIGN KEY (payment_ID) REFERENCES tb_payments(ID);

-- ---------------------------------------------------------------------
-- 5) DEVOLUCIONES: ligar a la orden y sus productos
-- ---------------------------------------------------------------------
ALTER TABLE tb_returns
    ADD CONSTRAINT fk_returns_order
        FOREIGN KEY (order_ID) REFERENCES tb_buyer_orders(ID);

ALTER TABLE tbd_return_items
    ADD CONSTRAINT fk_return_items_return
        FOREIGN KEY (return_ID) REFERENCES tb_returns(ID),
    ADD CONSTRAINT fk_return_items_product
        FOREIGN KEY (product_ID) REFERENCES tb_products(product_id);

-- ---------------------------------------------------------------------
-- 6) ENVÍOS: ligar a orden y domicilio; distinguir reenvío y punto de recolección
-- ---------------------------------------------------------------------
ALTER TABLE tb_shipments
    ADD COLUMN shipment_type ENUM('Original','Reshipment') NOT NULL DEFAULT 'Original' AFTER address_ID,
    ADD COLUMN return_ID INT UNSIGNED NULL AFTER shipment_type,
    ADD COLUMN delivery_status ENUM('Preparing','In transit','Delivered','Failed attempt',
                                    'At pickup point','Picked up')
        NOT NULL DEFAULT 'Preparing' AFTER tracking_number,
    ADD COLUMN pickup_point VARCHAR(255) NULL AFTER delivery_status,
    ADD CONSTRAINT fk_shipments_order
        FOREIGN KEY (order_ID) REFERENCES tb_buyer_orders(ID),
    ADD CONSTRAINT fk_shipments_address
        FOREIGN KEY (address_ID) REFERENCES tb_user_addresses(ID),
    ADD CONSTRAINT fk_shipments_return
        FOREIGN KEY (return_ID) REFERENCES tb_returns(ID);

-- ---------------------------------------------------------------------
-- 7) CANCELACIONES: ligar a la orden y sus productos
-- ---------------------------------------------------------------------
ALTER TABLE tb_order_cancellations
    ADD CONSTRAINT fk_cancellations_order
        FOREIGN KEY (order_ID) REFERENCES tb_buyer_orders(ID);

ALTER TABLE tbd_cancellation_items
    ADD CONSTRAINT fk_cancellation_items_cancellation
        FOREIGN KEY (cancellation_ID) REFERENCES tb_order_cancellations(ID),
    ADD CONSTRAINT fk_cancellation_items_product
        FOREIGN KEY (product_ID) REFERENCES tb_products(product_id);

-- ---------------------------------------------------------------------
-- 8) CATÁLOGO DE TIPOS DE PAGO (estaba vacío)
-- ---------------------------------------------------------------------
INSERT INTO tbc_payment_methods_types (name, description) VALUES
    ('Tarjeta de débito',      'Tarjeta bancaria de débito (16 dígitos)'),
    ('Tarjeta de crédito',     'Tarjeta bancaria de crédito, permite meses'),
    ('Tarjeta digital',        'Tarjeta digital, ej. Spin by OXXO'),
    ('Transferencia SPEI',     'Transferencia electrónica interbancaria'),
    ('Efectivo',               'Pago en efectivo en tienda de conveniencia'),
    ('Cupón de regalo',        'Cupón o tarjeta de regalo de la plataforma');

-- =====================================================================
-- VERIFICACIÓN
-- =====================================================================

-- a) Ahora deben salir muchas más llaves foráneas (antes eran 22)
SELECT COUNT(*) AS total_llaves_foraneas
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'db_test_7b'
  AND REFERENCED_TABLE_NAME IS NOT NULL;

-- b) Catálogo de tipos de pago
SELECT ID, name FROM tbc_payment_methods_types;

-- c) ¿Qué llaves primarias tienen AUTO_INCREMENT? (para los INSERT de los casos)
SELECT TABLE_NAME, COLUMN_NAME, EXTRA
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'db_test_7b'
  AND COLUMN_KEY = 'PRI'
  AND TABLE_NAME NOT LIKE 'vw_%'
ORDER BY TABLE_NAME;
