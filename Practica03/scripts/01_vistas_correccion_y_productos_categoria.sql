SET NAMES utf8mb4;
USE db_test_7b;

/* ------------------------------------------------------------------------------
   0. TRIGGERS DE tb_people, tb_products, tb_categories Y tb_refunds (nombres nuevos)
   ------------------------------------------------------------------------------ */
DROP TRIGGER IF EXISTS trg_people_after_insert;
DROP TRIGGER IF EXISTS trg_people_after_update;
DROP TRIGGER IF EXISTS trg_people_after_delete;
DROP TRIGGER IF EXISTS trg_product_after_insert;
DROP TRIGGER IF EXISTS trg_product_after_update;
DROP TRIGGER IF EXISTS trg_product_after_delete;
DROP TRIGGER IF EXISTS trg_categories_after_insert;
DROP TRIGGER IF EXISTS trg_categories_after_update;
DROP TRIGGER IF EXISTS trg_categories_after_delete;
DROP TRIGGER IF EXISTS trg_refunds_after_insert;
DROP TRIGGER IF EXISTS trg_refunds_after_update;
DROP TRIGGER IF EXISTS trg_refunds_after_delete;

DELIMITER $$

/* ---------- tb_people ---------- */
CREATE TRIGGER trg_people_after_insert AFTER INSERT ON tb_people FOR EACH ROW
BEGIN
    INSERT INTO tb_logs (table_name, table_operation, db_user, operation_date, operation_description, operation_status)
    VALUES ('tb_people', 'Create', USER(), CURRENT_TIMESTAMP,
        CONCAT('Persona creado. id_people=', NEW.id_people,
            '; id_user=', COALESCE(CAST(NEW.id_user AS CHAR),'NULL'),
            '; given_names=', COALESCE(CAST(NEW.given_names AS CHAR),'NULL'),
            '; family_names=', COALESCE(CAST(NEW.family_names AS CHAR),'NULL'),
            '; status=', COALESCE(CAST(NEW.status AS UNSIGNED),'NULL')),
        b'1');
END$$

CREATE TRIGGER trg_people_after_update AFTER UPDATE ON tb_people FOR EACH ROW
BEGIN
    INSERT INTO tb_logs (table_name, table_operation, db_user, operation_date, operation_description, operation_status)
    VALUES ('tb_people', IF(OLD.status = 1 AND NEW.status = 0, 'Soft Delete', 'Update'), USER(), CURRENT_TIMESTAMP,
        CONCAT('Persona actualizado. id_people=', NEW.id_people,
            '; id_user_anterior=', COALESCE(CAST(OLD.id_user AS CHAR),'NULL'), ' -> nuevo=', COALESCE(CAST(NEW.id_user AS CHAR),'NULL'),
            '; given_names_anterior=', COALESCE(CAST(OLD.given_names AS CHAR),'NULL'), ' -> nuevo=', COALESCE(CAST(NEW.given_names AS CHAR),'NULL'),
            '; family_names_anterior=', COALESCE(CAST(OLD.family_names AS CHAR),'NULL'), ' -> nuevo=', COALESCE(CAST(NEW.family_names AS CHAR),'NULL'),
            '; status_anterior=', COALESCE(CAST(OLD.status AS UNSIGNED),'NULL'), ' -> nuevo=', COALESCE(CAST(NEW.status AS UNSIGNED),'NULL')),
        b'1');
END$$

CREATE TRIGGER trg_people_after_delete AFTER DELETE ON tb_people FOR EACH ROW
BEGIN
    INSERT INTO tb_logs (table_name, table_operation, db_user, operation_date, operation_description, operation_status)
    VALUES ('tb_people', 'Delete', USER(), CURRENT_TIMESTAMP,
        CONCAT('Persona eliminado. id_people=', OLD.id_people,
            '; id_user=', COALESCE(CAST(OLD.id_user AS CHAR),'NULL'),
            '; given_names=', COALESCE(CAST(OLD.given_names AS CHAR),'NULL'),
            '; family_names=', COALESCE(CAST(OLD.family_names AS CHAR),'NULL'),
            '; status=', COALESCE(CAST(OLD.status AS UNSIGNED),'NULL')),
        b'1');
END$$

/* ---------- tb_products ---------- */
CREATE TRIGGER trg_product_after_insert AFTER INSERT ON tb_products FOR EACH ROW
BEGIN
    INSERT INTO tb_logs (table_name, table_operation, db_user, operation_description, operation_date, operation_status)
    VALUES ('tb_products', 'Create', USER(),
        CONCAT('Producto creado, ID=', NEW.product_id, ', SKU=', NEW.SKU, ', name=', NEW.name,
               ', price=', NEW.current_price, ', stock=', NEW.current_stock, ', status=', NEW.status),
        CURRENT_TIMESTAMP, b'1');
END$$

CREATE TRIGGER trg_product_after_update AFTER UPDATE ON tb_products FOR EACH ROW
BEGIN
    INSERT INTO tb_logs (table_name, table_operation, db_user, operation_description, operation_date, operation_status)
    VALUES ('tb_products',
        IF(OLD.status = 1 AND NEW.status = 0, 'Soft Delete', 'Update'),
        USER(),
        CONCAT('Producto actualizado, ID=', OLD.product_id,
               ', name_anterior=', OLD.name, ' -> nuevo=', NEW.name,
               ', price_anterior=', OLD.current_price, ' -> nuevo=', NEW.current_price,
               ', stock_anterior=', OLD.current_stock, ' -> nuevo=', NEW.current_stock,
               ', status_anterior=', OLD.status, ' -> nuevo=', NEW.status),
        CURRENT_TIMESTAMP, b'1');
END$$

CREATE TRIGGER trg_product_after_delete AFTER DELETE ON tb_products FOR EACH ROW
BEGIN
    INSERT INTO tb_logs (table_name, table_operation, db_user, operation_description, operation_date, operation_status)
    VALUES ('tb_products', 'Delete', USER(),
        CONCAT('Producto eliminado, ID=', OLD.product_id, ', SKU=', OLD.SKU, ', name=', OLD.name),
        CURRENT_TIMESTAMP, b'1');
END$$

/* ---------- tb_categories ---------- */
CREATE TRIGGER trg_categories_after_insert AFTER INSERT ON tb_categories FOR EACH ROW
BEGIN
    INSERT INTO tb_logs (table_name, table_operation, db_user, operation_date, operation_description, operation_status)
    VALUES ('tb_categories', 'Create', USER(), CURRENT_TIMESTAMP,
        CONCAT('Categoria creado. ID=', NEW.category_id,
            '; name=', COALESCE(CAST(NEW.name AS CHAR),'NULL'),
            '; sup_id_category=', COALESCE(CAST(NEW.sup_id_category AS CHAR),'NULL'),
            '; status=', COALESCE(CAST(NEW.status AS UNSIGNED),'NULL')),
        b'1');
END$$

CREATE TRIGGER trg_categories_after_update AFTER UPDATE ON tb_categories FOR EACH ROW
BEGIN
    INSERT INTO tb_logs (table_name, table_operation, db_user, operation_date, operation_description, operation_status)
    VALUES ('tb_categories', IF(OLD.status = 1 AND NEW.status = 0, 'Soft Delete', 'Update'), USER(), CURRENT_TIMESTAMP,
        CONCAT('Categoria actualizado. ID=', NEW.category_id,
            '; name_anterior=', COALESCE(CAST(OLD.name AS CHAR),'NULL'), ' -> nuevo=', COALESCE(CAST(NEW.name AS CHAR),'NULL'),
            '; sup_id_category_anterior=', COALESCE(CAST(OLD.sup_id_category AS CHAR),'NULL'), ' -> nuevo=', COALESCE(CAST(NEW.sup_id_category AS CHAR),'NULL'),
            '; status_anterior=', COALESCE(CAST(OLD.status AS UNSIGNED),'NULL'), ' -> nuevo=', COALESCE(CAST(NEW.status AS UNSIGNED),'NULL')),
        b'1');
END$$

CREATE TRIGGER trg_categories_after_delete AFTER DELETE ON tb_categories FOR EACH ROW
BEGIN
    INSERT INTO tb_logs (table_name, table_operation, db_user, operation_date, operation_description, operation_status)
    VALUES ('tb_categories', 'Delete', USER(), CURRENT_TIMESTAMP,
        CONCAT('Categoria eliminado. ID=', OLD.category_id,
            '; name=', COALESCE(CAST(OLD.name AS CHAR),'NULL'),
            '; sup_id_category=', COALESCE(CAST(OLD.sup_id_category AS CHAR),'NULL'),
            '; status=', COALESCE(CAST(OLD.status AS UNSIGNED),'NULL')),
        b'1');
END$$

/* ---------- tb_refunds ---------- */
CREATE TRIGGER trg_refunds_after_insert AFTER INSERT ON tb_refunds FOR EACH ROW
BEGIN
    INSERT INTO tb_logs (table_name, table_operation, db_user, operation_date, operation_description, operation_status)
    VALUES ('tb_refunds', 'Create', USER(), CURRENT_TIMESTAMP,
        CONCAT('Reembolso creado. ID=', NEW.id_refund,
            '; order_ID=', COALESCE(CAST(NEW.order_ID AS CHAR),'NULL'),
            '; reason=', COALESCE(CAST(NEW.reason AS CHAR),'NULL'),
            '; amount=', COALESCE(CAST(NEW.amount AS CHAR),'NULL'),
            '; status=', COALESCE(CAST(NEW.status AS UNSIGNED),'NULL')),
        b'1');
END$$

CREATE TRIGGER trg_refunds_after_update AFTER UPDATE ON tb_refunds FOR EACH ROW
BEGIN
    INSERT INTO tb_logs (table_name, table_operation, db_user, operation_date, operation_description, operation_status)
    VALUES ('tb_refunds', IF(OLD.status = 1 AND NEW.status = 0, 'Soft Delete', 'Update'), USER(), CURRENT_TIMESTAMP,
        CONCAT('Reembolso actualizado. ID=', NEW.id_refund,
            '; order_ID_anterior=', COALESCE(CAST(OLD.order_ID AS CHAR),'NULL'), ' -> nuevo=', COALESCE(CAST(NEW.order_ID AS CHAR),'NULL'),
            '; reason_anterior=', COALESCE(CAST(OLD.reason AS CHAR),'NULL'), ' -> nuevo=', COALESCE(CAST(NEW.reason AS CHAR),'NULL'),
            '; amount_anterior=', COALESCE(CAST(OLD.amount AS CHAR),'NULL'), ' -> nuevo=', COALESCE(CAST(NEW.amount AS CHAR),'NULL'),
            '; status_anterior=', COALESCE(CAST(OLD.status AS UNSIGNED),'NULL'), ' -> nuevo=', COALESCE(CAST(NEW.status AS UNSIGNED),'NULL')),
        b'1');
END$$

CREATE TRIGGER trg_refunds_after_delete AFTER DELETE ON tb_refunds FOR EACH ROW
BEGIN
    INSERT INTO tb_logs (table_name, table_operation, db_user, operation_date, operation_description, operation_status)
    VALUES ('tb_refunds', 'Delete', USER(), CURRENT_TIMESTAMP,
        CONCAT('Reembolso eliminado. ID=', OLD.id_refund,
            '; order_ID=', COALESCE(CAST(OLD.order_ID AS CHAR),'NULL'),
            '; reason=', COALESCE(CAST(OLD.reason AS CHAR),'NULL'),
            '; amount=', COALESCE(CAST(OLD.amount AS CHAR),'NULL'),
            '; status=', COALESCE(CAST(OLD.status AS UNSIGNED),'NULL')),
        b'1');
END$$

DELIMITER ;


/* ------------------------------------------------------------------------------
   0b. vw_trazabilidad_productos (usaba p.ID)
   ------------------------------------------------------------------------------ */
CREATE OR REPLACE
    SQL SECURITY DEFINER
VIEW vw_trazabilidad_productos AS
SELECT
    p.product_id,
    p.SKU,
    p.name,
    p.current_price,
    p.current_stock,
    p.status,
    l.db_user                                   AS inserted_by,
    COALESCE(GROUP_CONCAT(DISTINCT re.FROM_USER
             ORDER BY re.FROM_USER SEPARATOR ', '), 'Sin rol') AS roles,
    l.table_operation,
    l.operation_date
FROM tb_products p
JOIN tb_logs l
      ON l.table_name      = 'tb_products'
     AND l.table_operation = 'Create'
     /* el trigger escribe: 'Producto creado, ID=X, SKU=...' */
     AND CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(l.operation_description, 'creado, ID=', -1), ',', 1)
              AS UNSIGNED) = p.product_id
LEFT JOIN mysql.role_edges re
      ON re.TO_USER = SUBSTRING_INDEX(l.db_user, '@', 1)
GROUP BY p.product_id, p.SKU, p.name, p.current_price, p.current_stock, p.status,
         l.db_user, l.table_operation, l.operation_date;


/* ------------------------------------------------------------------------------
   0c. vw_trazabilidad_refunds (usaba t.ID)
   ------------------------------------------------------------------------------ */
CREATE OR REPLACE
    SQL SECURITY DEFINER
VIEW vw_trazabilidad_refunds AS
SELECT
    t.id_refund,
    t.order_ID,
    t.reason,
    t.amount,
    t.status,
    t.created_by,
    l.db_user                                   AS inserted_by,
    COALESCE(GROUP_CONCAT(DISTINCT re.FROM_USER
             ORDER BY re.FROM_USER SEPARATOR ', '), 'Sin rol') AS roles,
    l.table_operation,
    l.operation_date
FROM tb_refunds t
JOIN tb_logs l
      ON l.table_name      = 'tb_refunds'
     AND l.table_operation = 'Create'
     /* el trigger escribe: 'Reembolso creado. ID=X; order_ID=...' */
     AND CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(l.operation_description, 'creado. ID=', -1), ';', 1)
              AS UNSIGNED) = t.id_refund
LEFT JOIN mysql.role_edges re
      ON re.TO_USER = SUBSTRING_INDEX(l.db_user, '@', 1)
GROUP BY t.id_refund, t.order_ID, t.reason, t.amount, t.status, t.created_by,
         l.db_user, l.table_operation, l.operation_date;


/* ------------------------------------------------------------------------------
   1. vw_trazabilidad_people
   ------------------------------------------------------------------------------ */
CREATE OR REPLACE
    SQL SECURITY DEFINER
VIEW vw_trazabilidad_people AS
SELECT
    t.id_people,
    t.id_user,
    t.given_names,
    t.family_names,
    t.gender,
    t.country_code,
    t.status,
    l.db_user                                   AS inserted_by,
    COALESCE(GROUP_CONCAT(DISTINCT re.FROM_USER
             ORDER BY re.FROM_USER SEPARATOR ', '), 'Sin rol') AS roles,
    l.table_operation,
    l.operation_date
FROM tb_people t
JOIN tb_logs l
      ON l.table_name      = 'tb_people'
     AND l.table_operation = 'Create'
     /* el trigger escribe: 'Persona creado. id_people=X; id_user=...' */
     AND CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(l.operation_description, 'id_people=', -1), ';', 1)
              AS UNSIGNED) = t.id_people
LEFT JOIN mysql.role_edges re
      ON re.TO_USER = SUBSTRING_INDEX(l.db_user, '@', 1)
GROUP BY t.id_people, t.id_user, t.given_names, t.family_names, t.gender,
         t.country_code, t.status, l.db_user, l.table_operation, l.operation_date;


/* ------------------------------------------------------------------------------
   2. vw_trazabilidad_productos_categorias (correccion del LIKE + rendimiento)
   ------------------------------------------------------------------------------ */
CREATE OR REPLACE
    SQL SECURITY DEFINER
VIEW vw_trazabilidad_productos_categorias AS
SELECT
    t.product_id,
    t.category_id,
    t.status,
    b.db_user                                   AS inserted_by,
    COALESCE(GROUP_CONCAT(DISTINCT re.FROM_USER
             ORDER BY re.FROM_USER SEPARATOR ', '), 'Sin rol') AS roles,
    b.operation_description,
    b.operation_date
FROM tbd_products_categories t
JOIN tb_logs b
      ON b.table_name      = 'tbd_products_categories'
     AND b.table_operation = 'Create'
     /* el trigger escribe: 'product_id=X; category_id=Y; status=Z' */
     AND CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(b.operation_description, 'product_id=', -1), ';', 1)
              AS UNSIGNED) = t.product_id
     AND CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(b.operation_description, 'category_id=', -1), ';', 1)
              AS UNSIGNED) = t.category_id
LEFT JOIN mysql.role_edges re
      ON re.TO_USER = SUBSTRING_INDEX(b.db_user, '@', 1)
GROUP BY t.product_id, t.category_id, t.status, b.db_user,
         b.operation_description, b.operation_date;


/* ------------------------------------------------------------------------------
   3. vw_trazabilidad_products_users_providers (rendimiento)
   ------------------------------------------------------------------------------ */
CREATE OR REPLACE
    SQL SECURITY DEFINER
VIEW vw_trazabilidad_products_users_providers AS
SELECT
    t.user_id,
    t.product_id,
    t.type_ownership,
    t.status,
    l.db_user                                   AS inserted_by,
    COALESCE(GROUP_CONCAT(DISTINCT re.FROM_USER
             ORDER BY re.FROM_USER SEPARATOR ', '), 'Sin rol') AS roles,
    l.table_operation,
    l.operation_date
FROM tbd_products_users_providers t
JOIN tb_logs l
      ON l.table_name      = 'tbd_products_users_providers'
     AND l.table_operation = 'Create'
     /* el trigger escribe: 'Proveedor-producto creado. user_id=X; product_id=Y; ...' */
     AND CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(l.operation_description, 'user_id=', -1), ';', 1)
              AS UNSIGNED) = t.user_id
     AND CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(l.operation_description, 'product_id=', -1), ';', 1)
              AS UNSIGNED) = t.product_id
LEFT JOIN mysql.role_edges re
      ON re.TO_USER = SUBSTRING_INDEX(l.db_user, '@', 1)
GROUP BY t.user_id, t.product_id, t.type_ownership, t.status,
         l.db_user, l.table_operation, l.operation_date;


/* ------------------------------------------------------------------------------
   4. vw_trazabilidad_categorias (correccion del LIKE)
   ------------------------------------------------------------------------------ */
CREATE OR REPLACE
    SQL SECURITY DEFINER
VIEW vw_trazabilidad_categorias AS
SELECT
    c.category_id                               AS id,
    c.name,
    c.description,
    b.db_user                                   AS inserted_by,
    COALESCE(GROUP_CONCAT(DISTINCT re.FROM_USER
             ORDER BY re.FROM_USER SEPARATOR ', '), 'Sin rol') AS roles,
    b.operation_description,
    b.operation_date
FROM tb_categories c
JOIN tb_logs b
      ON b.table_name      = 'tb_categories'
     AND b.table_operation = 'Create'
     /* el trigger escribe: 'Categoria creado. ID=X; name=...' */
     AND CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(b.operation_description, '. ID=', -1), ';', 1)
              AS UNSIGNED) = c.category_id
LEFT JOIN mysql.role_edges re
      ON re.TO_USER = SUBSTRING_INDEX(b.db_user, '@', 1)
GROUP BY c.category_id, c.name, c.description, b.db_user, b.operation_description, b.operation_date;


/* ------------------------------------------------------------------------------
   5. VISTA 25: vw_products_by_category
      Una fila por categoria/subcategoria con la cantidad de productos y sus
      estados de disponibilidad. Incluye las categorias SIN productos (LEFT JOIN)
      para poder detectar las que no cumplen el minimo de 5.
      - Disponible    : status = 1 y stock > 0
      - Agotado       : status = 1 y stock = 0
      - Descontinuado : status = 0
   ------------------------------------------------------------------------------ */
CREATE OR REPLACE
    SQL SECURITY DEFINER
VIEW vw_products_by_category AS
SELECT
    c.category_id,
    COALESCE(parent.name, c.name)                          AS main_category,
    IF(c.sup_id_category IS NULL, '(Categoria principal)', c.name) AS subcategory,
    IF(c.sup_id_category IS NULL, 'Categoria', 'Subcategoria')     AS level,
    IF(c.status = b'1', 'Activa', 'Inactiva')              AS category_status,
    COUNT(p.product_id)                                    AS total_products,
    COALESCE(SUM(p.status = 1 AND p.current_stock > 0), 0) AS available,
    COALESCE(SUM(p.status = 1 AND p.current_stock = 0), 0) AS out_of_stock,
    COALESCE(SUM(p.status = 0), 0)                         AS discontinued,
    IF(COUNT(p.product_id) >= 5, 'Cumple', 'NO cumple (min. 5)')   AS minimum_rule
FROM tb_categories c
LEFT JOIN tb_categories parent       ON parent.category_id = c.sup_id_category
LEFT JOIN tbd_products_categories pc ON pc.category_id = c.category_id
LEFT JOIN tb_products p              ON p.product_id   = pc.product_id
GROUP BY c.category_id, parent.name, c.name, c.sup_id_category, c.status;


/* ------------------------------------------------------------------------------
   VERIFICACION
   ------------------------------------------------------------------------------ */
SELECT COUNT(*) AS total_vistas            -- Debe dar 25
FROM information_schema.VIEWS
WHERE TABLE_SCHEMA = 'db_test_7b';

SELECT * FROM vw_trazabilidad_people LIMIT 5;
SELECT * FROM vw_products_by_category ORDER BY main_category, level, subcategory;
