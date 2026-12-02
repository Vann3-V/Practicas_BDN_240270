/* ==============================================================================
   PRACTICA 03 - CONSULTAS SQL DE VERIFICACION Y VALIDACION (Actividad 8)
   Base de datos: db_test_7b
   Ejecutar con: vanessa.vergara (superadmin) o marco.ramirez (admin)
   Guarda una captura del resultado de cada bloque como evidencia.
   ============================================================================== */

USE db_test_7b;

/* ------------------------------------------------------------------------------
   8.1 Cantidad de tablas, triggers, vistas, rutinas y eventos
       Esperado: 25 tablas | 72 triggers | 25 vistas | funciones y procedimientos
   ------------------------------------------------------------------------------ */
SELECT
    (SELECT COUNT(*) FROM information_schema.TABLES
      WHERE TABLE_SCHEMA = 'db_test_7b' AND TABLE_TYPE = 'BASE TABLE')       AS tablas,
    (SELECT COUNT(*) FROM information_schema.TRIGGERS
      WHERE TRIGGER_SCHEMA = 'db_test_7b')                                   AS triggers,
    (SELECT COUNT(*) FROM information_schema.VIEWS
      WHERE TABLE_SCHEMA = 'db_test_7b')                                     AS vistas,
    (SELECT COUNT(*) FROM information_schema.ROUTINES
      WHERE ROUTINE_SCHEMA = 'db_test_7b' AND ROUTINE_TYPE = 'PROCEDURE')    AS procedimientos,
    (SELECT COUNT(*) FROM information_schema.ROUTINES
      WHERE ROUTINE_SCHEMA = 'db_test_7b' AND ROUTINE_TYPE = 'FUNCTION')     AS funciones,
    (SELECT COUNT(*) FROM information_schema.EVENTS
      WHERE EVENT_SCHEMA = 'db_test_7b')                                     AS eventos;

/* Triggers por tabla: cada una de las 24 tablas operativas debe tener 3 */
SELECT EVENT_OBJECT_TABLE AS tabla,
       COUNT(*)           AS triggers,
       GROUP_CONCAT(CONCAT(ACTION_TIMING, ' ', EVENT_MANIPULATION)
                    ORDER BY EVENT_MANIPULATION SEPARATOR ', ') AS eventos
FROM information_schema.TRIGGERS
WHERE TRIGGER_SCHEMA = 'db_test_7b'
GROUP BY EVENT_OBJECT_TABLE
ORDER BY tabla;

/* Registros por tabla */
SELECT 'tb_users' AS tabla, COUNT(*) AS registros FROM tb_users
UNION ALL SELECT 'tb_people',                    COUNT(*) FROM tb_people
UNION ALL SELECT 'tb_products',                  COUNT(*) FROM tb_products
UNION ALL SELECT 'tb_categories',                COUNT(*) FROM tb_categories
UNION ALL SELECT 'tbd_products_categories',      COUNT(*) FROM tbd_products_categories
UNION ALL SELECT 'tbd_products_users_providers', COUNT(*) FROM tbd_products_users_providers
UNION ALL SELECT 'tb_logs',                      COUNT(*) FROM tb_logs;


/* ------------------------------------------------------------------------------
   8.2 Distribucion de los 7,500 usuarios por escenario
       Test 1: 500 hombres de US | Test 2: 2,000 de 19 a 35 anios |
       Test 3: 5,000 con 80 % activos
       sp_simular_usuarios_masivo crea correos @ecommerce-test.com. Como los
       tests se ejecutaron una vez y en orden, el escenario se reconoce por la
       posicion: primeros 500 = Test 1, siguientes 2,000 = Test 2, resto = Test 3.
       Se arma una tabla temporal (solo vive en esta conexion) para reutilizarla.
   ------------------------------------------------------------------------------ */
DROP TEMPORARY TABLE IF EXISTS tmp_simulados;
CREATE TEMPORARY TABLE tmp_simulados AS
SELECT u.ID AS user_id, u.email, u.status AS user_status,
       p.id_people, p.gender, p.country_code, p.birth_date, p.status AS people_status,
       CASE WHEN ROW_NUMBER() OVER (ORDER BY u.ID) <= 500  THEN 'Test 1'
            WHEN ROW_NUMBER() OVER (ORDER BY u.ID) <= 2500 THEN 'Test 2'
            ELSE 'Test 3' END AS escenario
FROM tb_users u
JOIN tb_people p ON p.id_user = u.ID
WHERE u.email LIKE '%@ecommerce-test.com';

SELECT escenario,
       COUNT(*)                       AS usuarios,
       SUM(gender = 'Hombre')         AS hombres,
       SUM(country_code = 'US')       AS de_us,
       COUNT(DISTINCT country_code)   AS paises_distintos,
       MIN(fn_age(birth_date))        AS edad_min,
       MAX(fn_age(birth_date))        AS edad_max
FROM tmp_simulados
GROUP BY escenario
WITH ROLLUP;                          -- la ultima fila (NULL) es el total: 7,500

/* Validaciones puntuales: cada consulta debe devolver 0 */
SELECT COUNT(*) AS test1_no_hombre_o_no_us
FROM tmp_simulados
WHERE escenario = 'Test 1' AND (gender <> 'Hombre' OR country_code <> 'US');

SELECT COUNT(*) AS test2_fuera_de_19_a_35
FROM tmp_simulados
WHERE escenario = 'Test 2' AND fn_age(birth_date) NOT BETWEEN 19 AND 35;

/* Paises del escenario 2 */
SELECT country_code, COUNT(*) AS usuarios
FROM tmp_simulados
WHERE escenario = 'Test 2'
GROUP BY country_code
ORDER BY usuarios DESC;


/* ------------------------------------------------------------------------------
   8.3 Proporcion de activos / inactivos (Test 3, esperado ~80 / ~20)
   ------------------------------------------------------------------------------ */
SELECT IF(user_status = b'1', 'Activa (b''1'')', 'Inactiva (b''0'')') AS estado,
       COUNT(*)                                                      AS usuarios,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)              AS porcentaje
FROM tmp_simulados
WHERE escenario = 'Test 3'
GROUP BY user_status;

/* El status de la persona debe coincidir con el de su cuenta (esperado 0) */
SELECT COUNT(*) AS status_distinto_users_people
FROM tb_users u JOIN tb_people p ON p.id_user = u.ID
WHERE u.status <> p.status;


/* ------------------------------------------------------------------------------
   8.4 Al menos 7,000 productos y su distribucion entre vendedores
   ------------------------------------------------------------------------------ */
SELECT u.nick                           AS vendedor,
       COUNT(*)                         AS productos,
       SUM(p.status = 1)                AS activos,
       SUM(p.status = 0)                AS descontinuados
FROM tbd_products_users_providers pup
JOIN tb_users    u ON u.ID = pup.user_id
JOIN tb_products p ON p.product_id = pup.product_id
GROUP BY u.nick
WITH ROLLUP;

SELECT COUNT(*) AS total_productos_vendedores,
       IF(COUNT(*) >= 7000, 'Cumple', 'NO cumple') AS minimo_7000
FROM tbd_products_users_providers pup
JOIN tb_users u ON u.ID = pup.user_id
WHERE u.nick IN ('alfonso.garcia', 'pablo.martinez');


/* ------------------------------------------------------------------------------
   8.5 Categorias o subcategorias con menos de 5 productos (esperado: 0 filas)
   ------------------------------------------------------------------------------ */
SELECT * FROM vw_products_by_category
WHERE total_products < 5;

/* Distribucion completa (vista 25) */
SELECT * FROM vw_products_by_category
ORDER BY main_category, level, subcategory;


/* ------------------------------------------------------------------------------
   8.6 Productos descontinuados (status = 0)
   ------------------------------------------------------------------------------ */
SELECT CASE
           WHEN status = 0            THEN 'Descontinuado'
           WHEN current_stock = 0     THEN 'Agotado'
           ELSE 'Disponible'
       END       AS estado,
       COUNT(*)  AS productos
FROM tb_products
GROUP BY estado;

SELECT SUM(discontinued) AS descontinuados_segun_vista
FROM vw_products_by_category;

SELECT product_id, SKU, name, current_stock, status
FROM tb_products
WHERE status = 0
LIMIT 10;


/* ------------------------------------------------------------------------------
   8.7 Trazabilidad: operaciones de las cuentas superadmin y seller
   ------------------------------------------------------------------------------ */
/* Resumen de la bitacora por cuenta, tabla y operacion */
SELECT l.db_user, l.table_name, l.table_operation, COUNT(*) AS operaciones,
       MIN(l.operation_date) AS primera, MAX(l.operation_date) AS ultima
FROM tb_logs l
GROUP BY l.db_user, l.table_name, l.table_operation
ORDER BY l.db_user, l.table_name;

/* Usuarios insertados (debe aparecer vanessa.vergara con rol superadmin) */
SELECT inserted_by, roles, COUNT(*) AS usuarios
FROM vw_trazabilidad_usuarios
GROUP BY inserted_by, roles;

SELECT inserted_by, roles, COUNT(*) AS personas
FROM vw_trazabilidad_people
GROUP BY inserted_by, roles;

/* Productos insertados (deben aparecer alfonso.garcia y pablo.martinez con rol seller) */
SELECT inserted_by, roles, COUNT(*) AS productos
FROM vw_trazabilidad_productos
GROUP BY inserted_by, roles;

SELECT inserted_by, roles, COUNT(*) AS relaciones_producto_categoria
FROM vw_trazabilidad_productos_categorias
GROUP BY inserted_by, roles;

SELECT inserted_by, roles, COUNT(*) AS relaciones_producto_vendedor
FROM vw_trazabilidad_products_users_providers
GROUP BY inserted_by, roles;


/* ------------------------------------------------------------------------------
   8.8 Integridad referencial y registros huerfanos (todas deben dar 0)
   ------------------------------------------------------------------------------ */
SELECT 'Personas sin usuario'            AS validacion, COUNT(*) AS registros
FROM tb_people p LEFT JOIN tb_users u ON u.ID = p.id_user
WHERE p.id_user IS NOT NULL AND u.ID IS NULL
UNION ALL
SELECT 'Usuarios simulados sin persona', COUNT(*)
FROM tb_users u LEFT JOIN tb_people p ON p.id_user = u.ID
WHERE u.email LIKE '%@ecommerce-test.com' AND p.id_people IS NULL
UNION ALL
SELECT 'Productos de vendedores sin categoria', COUNT(*)
FROM tbd_products_users_providers pup
LEFT JOIN tbd_products_categories pc ON pc.product_id = pup.product_id
WHERE pc.product_id IS NULL
UNION ALL
SELECT 'Relaciones con categoria inexistente', COUNT(*)
FROM tbd_products_categories pc LEFT JOIN tb_categories c ON c.category_id = pc.category_id
WHERE c.category_id IS NULL
UNION ALL
SELECT 'Relaciones con producto inexistente', COUNT(*)
FROM tbd_products_categories pc LEFT JOIN tb_products p ON p.product_id = pc.product_id
WHERE p.product_id IS NULL
UNION ALL
SELECT 'Subcategorias con padre inexistente', COUNT(*)
FROM tb_categories c LEFT JOIN tb_categories s ON s.category_id = c.sup_id_category
WHERE c.sup_id_category IS NOT NULL AND s.category_id IS NULL
UNION ALL
SELECT 'Correos duplicados', COUNT(*) - COUNT(DISTINCT email) FROM tb_users
UNION ALL
SELECT 'SKU duplicados', COUNT(*) - COUNT(DISTINCT SKU) FROM tb_products
UNION ALL
SELECT 'Correos con formato invalido', COUNT(*) FROM tb_users WHERE fn_is_valid_email(email) = 0;

/* Productos sin categoria (informativo: incluye los cargados en la Practica 02) */
SELECT COUNT(*) AS productos_sin_categoria
FROM tb_products p
LEFT JOIN tbd_products_categories pc ON pc.product_id = p.product_id
WHERE pc.product_id IS NULL;

/* Las restricciones si se aplican: cada sentencia debe FALLAR (descomentar una a una) */
-- INSERT INTO tb_people (id_user, given_names) VALUES (999999, 'Huerfano');           -- 1452 FK
-- INSERT INTO tbd_products_categories (product_id, category_id) VALUES (1, 99999);    -- 1452 FK
-- INSERT INTO tb_users (email, nick, password) SELECT email, 'otro', 'x' FROM tb_users LIMIT 1;  -- 1062 UNIQUE
-- INSERT INTO tb_people (id_user, given_names, gender) VALUES (NULL, 'X', 'Otro');    -- 1265 ENUM


/* ------------------------------------------------------------------------------
   8.9 Roles y privilegios activos en la sesion actual
   ------------------------------------------------------------------------------ */
SELECT USER() AS cuenta, CURRENT_ROLE() AS rol_activo;
SHOW GRANTS;
