/* ==============================================================================
   PRACTICA 03 - SIMULACION MASIVA DE USUARIOS (3 ESCENARIOS)
   Procedimiento general (de clase): sp_simular_usuarios_masivo
   Ejecutar con: vanessa.vergara  (conexion REMOTA, rol superadmin activo)
   Total esperado: 500 + 2,000 + 5,000 = 7,500 usuarios simulados
   IMPORTANTE: ejecuta los 3 tests UNA sola vez y en este orden. Las consultas
   de verificacion identifican cada escenario por el orden en que se insertaron
   (los primeros 500 = Test 1, los siguientes 2,000 = Test 2, el resto = Test 3).
   ============================================================================== */

USE db_test_7b;

/* 0. Evidencia de la sesion: cuenta y rol activo (debe decir `superadmin`@`%`) */
SELECT USER() AS cuenta_conectada, CURRENT_USER() AS cuenta_autenticada,
       CURRENT_ROLE() AS rol_activo, NOW() AS fecha;

/* ------------------------------------------------------------------------------
   TEST 1: 500 usuarios de genero masculino, originarios de Estados Unidos
   ------------------------------------------------------------------------------ */
CALL sp_simular_usuarios_masivo(500, 'Hombre', 'US', NULL, NULL, NULL);

/* ------------------------------------------------------------------------------
   TEST 2: 2,000 usuarios de diferentes paises, de 19 a 35 anios
   ------------------------------------------------------------------------------ */
CALL sp_simular_usuarios_masivo(2000, '*', '*', 19, 35, NULL);

/* ------------------------------------------------------------------------------
   TEST 3: 5,000 usuarios con 80 % de cuentas activas y 20 % inactivas
   ------------------------------------------------------------------------------ */
CALL sp_simular_usuarios_masivo(5000, NULL, NULL, NULL, NULL, 80);


/* ------------------------------------------------------------------------------
   PRUEBAS DEL MANEJO DE ERRORES (cada una debe marcar error 1644)
   Descomenta una por una para la evidencia.
   ------------------------------------------------------------------------------ */
-- CALL sp_simular_usuarios_masivo(NULL, NULL, NULL, NULL, NULL, NULL);   -- cantidad obligatoria
-- CALL sp_simular_usuarios_masivo(0,    NULL, NULL, NULL, NULL, NULL);   -- cantidad > 0
-- CALL sp_simular_usuarios_masivo(10,   NULL, NULL, 40,   20,   NULL);   -- edades invertidas


/* ------------------------------------------------------------------------------
   COMPROBACION RAPIDA POR ESCENARIO
   (las consultas completas estan en consultas_verificacion.sql)
   ------------------------------------------------------------------------------ */
WITH sim AS (
    SELECT u.ID, u.status, p.gender, p.country_code, p.birth_date,
           ROW_NUMBER() OVER (ORDER BY u.ID) AS n
    FROM tb_users u
    JOIN tb_people p ON p.id_user = u.ID
    WHERE u.email LIKE '%@ecommerce-test.com'
)
SELECT CASE WHEN n <= 500 THEN 'Test 1' WHEN n <= 2500 THEN 'Test 2' ELSE 'Test 3' END AS escenario,
       COUNT(*)                         AS usuarios,
       SUM(gender = 'Hombre')           AS hombres,
       SUM(country_code = 'US')         AS de_us,
       MIN(fn_age(birth_date))          AS edad_min,
       MAX(fn_age(birth_date))          AS edad_max,
       SUM(status = b'1')               AS activos,
       ROUND(100 * AVG(status = b'1'), 2) AS pct_activos
FROM sim
GROUP BY escenario
ORDER BY escenario;
