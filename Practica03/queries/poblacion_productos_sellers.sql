/* ==============================================================================
   PRACTICA 03 - POBLACION DE PRODUCTOS POR VENDEDORES REMOTOS
   seller1 = alfonso.garcia  -> 5,000 productos (SKU S1-...)
   seller2 = pablo.martinez  -> 2,000 productos (SKU S2-...)
   Cada bloque se ejecuta en una conexion DISTINTA de Workbench.
   ============================================================================== */


/* ==============================================================================
   PASO 0 - Conexion: vanessa.vergara (superadmin)
   Registra a los dos vendedores en tb_users. El nick debe ser exactamente el
   nombre de la cuenta MySQL, porque el procedimiento busca al vendedor asi.
   ============================================================================== */
USE db_test_7b;

INSERT INTO tb_users (email, nick, password, status)
SELECT '240904@utxicotepec.edu.mx', 'alfonso.garcia', SHA2('Seller#1', 256), b'1'
WHERE NOT EXISTS (SELECT 1 FROM tb_users WHERE nick = 'alfonso.garcia');

INSERT INTO tb_users (email, nick, password, status)
SELECT '240701@utxicotepec.edu.mx', 'pablo.martinez', SHA2('Seller#2', 256), b'1'
WHERE NOT EXISTS (SELECT 1 FROM tb_users WHERE nick = 'pablo.martinez');

SELECT ID, nick, email FROM tb_users WHERE nick IN ('alfonso.garcia', 'pablo.martinez');


/* ==============================================================================
   PASO 1 - Conexion: alfonso.garcia (seller1)
   ============================================================================== */
USE db_test_7b;

SELECT USER() AS cuenta, CURRENT_ROLE() AS rol_activo;        -- `seller`@`%`

-- 5,000 productos, 15 % descontinuados (status = 0)
CALL sp_populate_products(5000, 'S1', 0.15);

SELECT COUNT(*) AS productos_seller1 FROM tb_products WHERE SKU LIKE 'S1-%';

-- Prueba de restriccion: el rol seller NO puede borrar (error 1142 esperado)
-- DELETE FROM tb_products WHERE SKU = 'S1-001-00001';


/* ==============================================================================
   PASO 2 - Conexion: pablo.martinez (seller2)
   ============================================================================== */
USE db_test_7b;

SELECT USER() AS cuenta, CURRENT_ROLE() AS rol_activo;        -- `seller`@`%`

-- 2,000 productos, 15 % descontinuados
CALL sp_populate_products(2000, 'S2', 0.15);

SELECT COUNT(*) AS productos_seller2 FROM tb_products WHERE SKU LIKE 'S2-%';

-- Prueba de restriccion: el rol seller NO puede ver usuarios (error 1142 esperado)
-- SELECT * FROM tb_users;


/* ==============================================================================
   PASO 3 - Cualquier conexion con permiso sobre la vista
   ============================================================================== */
SELECT * FROM vw_products_by_category ORDER BY main_category, level, subcategory;
