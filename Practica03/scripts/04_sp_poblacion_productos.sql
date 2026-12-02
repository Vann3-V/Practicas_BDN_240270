SET NAMES utf8mb4;
USE db_test_7b;

DROP PROCEDURE IF EXISTS sp_populate_products;
DROP PROCEDURE IF EXISTS sp_soft_delete_product;

DELIMITER $$

CREATE PROCEDURE sp_populate_products(
    IN p_quantity                 INT,
    IN p_sku_prefix               VARCHAR(10),
    IN p_discontinued_probability DECIMAL(5,4)
)
SQL SECURITY DEFINER
COMMENT 'Insercion masiva de productos ligados al vendedor que hace el CALL'
BEGIN
    DECLARE v_i            INT DEFAULT 0;
    DECLARE v_inserted     INT DEFAULT 0;
    DECLARE v_duplicates   INT DEFAULT 0;
    DECLARE v_dup_flag     TINYINT DEFAULT 0;
    DECLARE v_account      VARCHAR(80) DEFAULT SUBSTRING_INDEX(USER(), '@', 1);
    DECLARE v_seller_id    INT;
    DECLARE v_cat_total    INT;
    DECLARE v_cat_id       INT UNSIGNED;
    DECLARE v_cat_name     VARCHAR(120);
    DECLARE v_product_id   INT UNSIGNED;
    DECLARE v_base         INT;
    DECLARE v_brand        VARCHAR(30);
    DECLARE v_status       TINYINT;
    DECLARE v_stock        INT;
    DECLARE v_prob         DECIMAL(5,4) DEFAULT COALESCE(p_discontinued_probability, 0.10);
    DECLARE v_prefix       VARCHAR(10)  DEFAULT UPPER(COALESCE(NULLIF(TRIM(p_sku_prefix), ''), 'SP'));
    DECLARE v_start        DATETIME(6)  DEFAULT NOW(6);

    DECLARE CONTINUE HANDLER FOR 1062
        SET v_dup_flag = 1, v_duplicates = v_duplicates + 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        DROP TEMPORARY TABLE IF EXISTS tmp_categories;
        RESIGNAL;
    END;

    /* ---------- validaciones ---------- */
    IF p_quantity IS NULL OR p_quantity <= 0 OR p_quantity > 50000 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'p_quantity es obligatorio y debe estar entre 1 y 50000';
    END IF;

    IF v_prob < 0 OR v_prob > 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'p_discontinued_probability debe estar entre 0 y 1';
    END IF;

    SELECT ID INTO v_seller_id FROM tb_users WHERE nick = v_account LIMIT 1;
    IF v_seller_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'La cuenta que ejecuta no esta registrada en tb_users (nick = usuario MySQL)';
    END IF;

    /* ---------- categorias activas numeradas ---------- */
    DROP TEMPORARY TABLE IF EXISTS tmp_categories;
    CREATE TEMPORARY TABLE tmp_categories (
        rn   INT PRIMARY KEY,
        id   INT UNSIGNED,
        name VARCHAR(120)
    );
    INSERT INTO tmp_categories (rn, id, name)
    SELECT ROW_NUMBER() OVER (ORDER BY category_id), category_id, name
    FROM tb_categories
    WHERE status = b'1';

    SELECT COUNT(*) INTO v_cat_total FROM tmp_categories;
    IF v_cat_total = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No hay categorias activas';
    END IF;

    SELECT COUNT(*) INTO v_base FROM tb_products WHERE SKU LIKE CONCAT(v_prefix, '-%');

    /* ---------- insercion ---------- */
    START TRANSACTION;

    WHILE v_i < p_quantity DO
        SET v_i        = v_i + 1;
        SET v_dup_flag = 0;

        SELECT id, name INTO v_cat_id, v_cat_name
        FROM tmp_categories
        WHERE rn = ((v_base + v_i - 1) MOD v_cat_total) + 1;

        SET v_brand  = fn_elemento_aleatorio(
                           'Samsung,Sony,LG,Xiaomi,Philips,Nike,Adidas,Mabe,Lenovo,HP,Bosch,Genérica', 12);
        -- activo con probabilidad (1 - p_discontinued_probability); 0 = descontinuado
        SET v_status = fn_estatus_probabilistico(ROUND((1 - v_prob) * 100)) + 0;
        SET v_stock  = IF(fn_entero_aleatorio(1, 100) <= 5, 0, fn_entero_aleatorio(1, 500));  -- 5 % agotados

        INSERT INTO tb_products (SKU, name, description, current_price, current_stock, status)
        VALUES (
            CONCAT(v_prefix, '-', LPAD(v_cat_id, 3, '0'), '-', LPAD(v_base + v_i, 5, '0')),
            CONCAT(v_cat_name, ' ', v_brand, ' ',
                   fn_elemento_aleatorio('Básico,Plus,Pro,Max,Lite,Premium', 6),
                   ' - ',
                   fn_elemento_aleatorio('Negro,Blanco,Gris,Azul,Rojo,Verde,Plateado,Dorado', 8)),
            CONCAT('Artículo de la categoría ', v_cat_name, ' marca ', v_brand,
                   '. Publicado por ', v_account, '.'),
            ROUND(49.90 + RAND() * 14950, 2),
            v_stock,
            v_status
        );

        IF v_dup_flag = 0 THEN
            SET v_product_id = LAST_INSERT_ID();

            INSERT INTO tbd_products_categories (product_id, category_id, status)
            VALUES (v_product_id, v_cat_id, b'1');

            INSERT INTO tbd_products_users_providers
                   (user_id, product_id, type_ownership, status, available_date)
            VALUES (v_seller_id, v_product_id, 'Owner',
                    IF(v_status = 1, b'1', b'0'), NOW());

            SET v_inserted = v_inserted + 1;
        END IF;
    END WHILE;

    COMMIT;
    DROP TEMPORARY TABLE IF EXISTS tmp_categories;

    SELECT v_account                AS vendedor,
           v_seller_id              AS seller_user_ID,
           v_prefix                 AS prefijo_sku,
           p_quantity               AS solicitados,
           v_inserted               AS insertados,
           v_duplicates             AS duplicados_omitidos,
           v_cat_total              AS categorias_usadas,
           USER()                   AS ejecutado_por,
           ROUND(TIMESTAMPDIFF(MICROSECOND, v_start, NOW(6)) / 1000000, 2) AS segundos;
END$$

/* ------------------------------------------------------------------------------
   sp_soft_delete_product (Practica 02) recreado con el nombre nuevo product_id
   ------------------------------------------------------------------------------ */
CREATE PROCEDURE sp_soft_delete_product(IN p_id INT)
COMMENT 'Baja logica de un producto (status = 0); el trigger de UPDATE lo audita'
BEGIN
    DECLARE v_sku VARCHAR(50);

    SELECT SKU INTO v_sku
    FROM tb_products
    WHERE product_id = p_id AND status = 1;

    IF v_sku IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Producto no existe o ya está inactivo';
    END IF;

    UPDATE tb_products
    SET status = 0
    WHERE product_id = p_id;
END$$

DELIMITER ;


SHOW PROCEDURE STATUS WHERE Db = 'db_test_7b';
