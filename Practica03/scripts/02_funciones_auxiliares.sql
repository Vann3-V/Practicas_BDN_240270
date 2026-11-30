SET NAMES utf8mb4;
USE db_test_7b;

DROP FUNCTION IF EXISTS fn_entero_aleatorio;
DROP FUNCTION IF EXISTS fn_elemento_aleatorio;
DROP FUNCTION IF EXISTS fn_generar_fecha_nacimiento;
DROP FUNCTION IF EXISTS fn_estatus_probabilistico;
DROP FUNCTION IF EXISTS fn_age;
DROP FUNCTION IF EXISTS fn_is_valid_email;

DELIMITER $$

/* ------------------------------------------------------------------------------ */
CREATE FUNCTION fn_entero_aleatorio(p_min INT, p_max INT)
RETURNS INT
NOT DETERMINISTIC NO SQL
COMMENT 'Entero aleatorio entre p_min y p_max (ambos incluidos)'
BEGIN
    IF p_min IS NULL OR p_max IS NULL OR p_min > p_max THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'fn_entero_aleatorio: rango invalido (min debe ser <= max)';
    END IF;
    RETURN FLOOR(p_min + RAND() * (p_max - p_min + 1));
END$$

/* ------------------------------------------------------------------------------ */
CREATE FUNCTION fn_elemento_aleatorio(p_lista TEXT, p_total INT)
RETURNS VARCHAR(150)
NOT DETERMINISTIC NO SQL
COMMENT 'Devuelve un elemento al azar de una lista separada por comas'
BEGIN
    DECLARE v_posicion INT;

    IF p_lista IS NULL OR p_lista = '' OR p_total IS NULL OR p_total < 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'fn_elemento_aleatorio: lista vacia o total invalido';
    END IF;

    SET v_posicion = fn_entero_aleatorio(1, p_total);

    /* 'Ana,Luis,Eva' con posicion 2:
       SUBSTRING_INDEX(lista, ',', 2)  -> 'Ana,Luis'
       SUBSTRING_INDEX(..., ',', -1)   -> 'Luis'                              */
    RETURN TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(p_lista, ',', v_posicion), ',', -1));
END$$

/* ------------------------------------------------------------------------------ */
CREATE FUNCTION fn_generar_fecha_nacimiento(p_edad_min INT, p_edad_max INT)
RETURNS DATE
NOT DETERMINISTIC NO SQL
COMMENT 'Fecha de nacimiento aleatoria para una edad entre p_edad_min y p_edad_max'
BEGIN
    DECLARE v_mas_antigua DATE;   -- quien cumple p_edad_max hoy mismo o antes
    DECLARE v_mas_reciente DATE;  -- quien apenas cumplio p_edad_min

    IF p_edad_min < 0 OR p_edad_min > p_edad_max THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'fn_generar_fecha_nacimiento: rango de edades invalido';
    END IF;

    /* Tener p_edad_max anios cumplidos = haber nacido despues de
       hoy - (p_edad_max + 1) anios                                           */
    SET v_mas_antigua  = DATE_ADD(DATE_SUB(CURDATE(), INTERVAL (p_edad_max + 1) YEAR), INTERVAL 1 DAY);
    SET v_mas_reciente = DATE_SUB(CURDATE(), INTERVAL p_edad_min YEAR);

    RETURN DATE_ADD(v_mas_antigua,
                    INTERVAL fn_entero_aleatorio(0, DATEDIFF(v_mas_reciente, v_mas_antigua)) DAY);
END$$

/* ------------------------------------------------------------------------------ */
CREATE FUNCTION fn_estatus_probabilistico(p_porcentaje_activo INT)
RETURNS BIT(1)
NOT DETERMINISTIC NO SQL
COMMENT 'b''1'' con probabilidad p_porcentaje_activo (0 a 100), en otro caso b''0'''
BEGIN
    IF p_porcentaje_activo IS NULL OR p_porcentaje_activo < 0 OR p_porcentaje_activo > 100 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'fn_estatus_probabilistico: el porcentaje debe estar entre 0 y 100';
    END IF;
    RETURN IF(fn_entero_aleatorio(1, 100) <= p_porcentaje_activo, b'1', b'0');
END$$

/* ------------------------------------------------------------------------------ */
CREATE FUNCTION fn_age(p_birth_date DATE)
RETURNS INT
NOT DETERMINISTIC NO SQL
COMMENT 'Edad en anios cumplidos a la fecha actual'
BEGIN
    RETURN TIMESTAMPDIFF(YEAR, p_birth_date, CURDATE());
END$$

/* ------------------------------------------------------------------------------ */
CREATE FUNCTION fn_is_valid_email(p_email VARCHAR(100))
RETURNS TINYINT
DETERMINISTIC NO SQL
COMMENT '1 si el correo tiene formato usuario@dominio.ext'
BEGIN
    RETURN p_email IS NOT NULL
       AND p_email REGEXP '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$';
END$$

DELIMITER ;


/* ------------------------------------------------------------------------------
   PRUEBAS RAPIDAS
   ------------------------------------------------------------------------------ */
SELECT fn_entero_aleatorio(1, 10)                     AS entero_1_10,
       fn_elemento_aleatorio('Ana,Luis,Eva,Raul', 4)  AS elemento,
       fn_generar_fecha_nacimiento(19, 35)            AS nacimiento,
       fn_age(fn_generar_fecha_nacimiento(19, 35))    AS edad,
       fn_estatus_probabilistico(80) + 0              AS estatus_80,
       fn_is_valid_email('a.b@test.com')              AS email_ok;

/* La proporcion de fn_estatus_probabilistico(80) debe salir cerca de 80 % */
WITH RECURSIVE n AS (SELECT 1 AS i UNION ALL SELECT i + 1 FROM n WHERE i < 1000)
SELECT ROUND(100 * AVG(fn_estatus_probabilistico(80) = b'1'), 1) AS pct_activos_en_1000
FROM n;

SHOW FUNCTION STATUS WHERE Db = 'db_test_7b';
