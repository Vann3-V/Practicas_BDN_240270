SET NAMES utf8mb4;
USE db_test_7b;

DROP PROCEDURE IF EXISTS sp_simulate_users;   -- version alternativa que ya no se usa
DROP PROCEDURE IF EXISTS sp_simular_usuarios_masivo;
DROP PROCEDURE IF EXISTS sp_register_new_user;
DROP PROCEDURE IF EXISTS sp_restore_product;
DROP PROCEDURE IF EXISTS sp_registrar_producto_categoria;

DELIMITER $$

/* ------------------------------------------------------------------------------ */
CREATE PROCEDURE `sp_simular_usuarios_masivo`(
    IN p_cantidad INT,             -- Obligatorio: cantidad de registros a generar
    IN p_genero VARCHAR(25),       -- Comodín: NULL o '*' aleatorio; o 'Hombre', 'Mujer', 'Prefiero no decirlo'
    IN p_pais VARCHAR(50),         -- Comodín: NULL o '*' aleatorio; o código ISO 'US', 'MX', etc.
    IN p_edad_min INT,             -- Opcional: NULL o 0 toma 18 por defecto
    IN p_edad_max INT,             -- Opcional: NULL o 0 toma 65 por defecto
    IN p_prob_activo INT           -- Opcional: NULL o < 0 toma 100% activos (ej. 80 = 80% activos)
)
    MODIFIES SQL DATA
BEGIN
    DECLARE v_contador INT DEFAULT 1;
    DECLARE v_edad_ini INT;
    DECLARE v_edad_fin INT;
    DECLARE v_prob INT;
    
    DECLARE v_titulo VARCHAR(20);
    DECLARE v_nombre VARCHAR(150);
    DECLARE v_apellido VARCHAR(150);
    DECLARE v_genero_final VARCHAR(25);
    DECLARE v_pais_final CHAR(2);
    DECLARE v_fecha_nac DATE;
    DECLARE v_telefono VARCHAR(25);
    DECLARE v_estatus BIT(1);
    DECLARE v_nick VARCHAR(50);
    DECLARE v_email VARCHAR(100);
    DECLARE v_user_id INT UNSIGNED;
    DECLARE v_sufijo_unico VARCHAR(12);

    DECLARE v_nombres_m TEXT DEFAULT 'Carlos,Luis,Miguel,Juan,Jorge,Andres,Diego,Fernando,Ricardo,Alejandro,David,Daniel,Jose,Eduardo,Roberto';
    DECLARE v_nombres_f TEXT DEFAULT 'Ana,Maria,Sofia,Laura,Valeria,Camila,Fernanda,Daniela,Paula,Andrea,Gabriela,Lucia,Elena,Mariana,Isabel';
    DECLARE v_apellidos TEXT DEFAULT 'Garcia,Hernandez,Martinez,Lopez,Gonzalez,Perez,Rodriguez,Sanchez,Ramirez,Cruz,Flores,Gomez,Morales,Vazquez,Reyes';
    DECLARE v_paises_iso TEXT DEFAULT 'MX,US,CO,AR,ES,CL,PE,BR,CA,DE';

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_cantidad IS NULL OR p_cantidad <= 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Error: El parámetro p_cantidad debe ser mayor a 0.';
    END IF;

    SET v_edad_ini = IF(p_edad_min IS NULL OR p_edad_min <= 0, 18, p_edad_min);
    SET v_edad_fin = IF(p_edad_max IS NULL OR p_edad_max <= 0, 65, p_edad_max);
    SET v_prob     = IF(p_prob_activo IS NULL OR p_prob_activo < 0 OR p_prob_activo > 100, 100, p_prob_activo);

    IF v_edad_ini > v_edad_fin THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Error: p_edad_min no puede ser mayor que p_edad_max.';
    END IF;

    START TRANSACTION;

    WHILE v_contador <= p_cantidad DO
        -- Normalizar género al ENUM('Hombre','Mujer','Prefiero no decirlo')
        IF p_genero IS NULL OR TRIM(p_genero) = '' OR p_genero = '*' THEN
            SET v_genero_final = CASE fn_entero_aleatorio(1, 10)
                WHEN 1 THEN 'Prefiero no decirlo'
                WHEN 2 THEN 'Hombre'
                WHEN 3 THEN 'Hombre'
                WHEN 4 THEN 'Hombre'
                WHEN 5 THEN 'Hombre'
                ELSE 'Mujer'
            END;
        ELSEIF p_genero IN ('Hombre', 'Masculino', 'M', 'Male') THEN
            SET v_genero_final = 'Hombre';
        ELSEIF p_genero IN ('Mujer', 'Femenino', 'F', 'Female') THEN
            SET v_genero_final = 'Mujer';
        ELSE
            SET v_genero_final = 'Prefiero no decirlo';
        END IF;

        -- Título de cortesía, nombre y apellido
        IF v_genero_final = 'Hombre' THEN
            SET v_titulo = 'Sr.';
            SET v_nombre = fn_elemento_aleatorio(v_nombres_m, 15);
        ELSEIF v_genero_final = 'Mujer' THEN
            SET v_titulo = 'Sra.';
            SET v_nombre = fn_elemento_aleatorio(v_nombres_f, 15);
        ELSE
            SET v_titulo = 'Mx.';
            SET v_nombre = IF(fn_entero_aleatorio(0, 1) = 1, fn_elemento_aleatorio(v_nombres_m, 15), fn_elemento_aleatorio(v_nombres_f, 15));
        END IF;
        SET v_apellido = fn_elemento_aleatorio(v_apellidos, 15);

        -- Normalizar país a CHAR(2)
        IF p_pais IS NULL OR TRIM(p_pais) = '' OR p_pais = '*' THEN
            SET v_pais_final = fn_elemento_aleatorio(v_paises_iso, 10);
        ELSEIF p_pais IN ('Estados Unidos', 'USA', 'US') THEN
            SET v_pais_final = 'US';
        ELSEIF p_pais IN ('Mexico', 'México', 'MX') THEN
            SET v_pais_final = 'MX';
        ELSE
            SET v_pais_final = UPPER(LEFT(TRIM(p_pais), 2));
        END IF;

        -- Fecha de nacimiento, teléfono y estatus probabilístico
        SET v_fecha_nac = fn_generar_fecha_nacimiento(v_edad_ini, v_edad_fin);
        SET v_telefono  = CONCAT('+', fn_entero_aleatorio(1, 59), ' ', fn_entero_aleatorio(200, 999), '-', fn_entero_aleatorio(100, 999), '-', fn_entero_aleatorio(1000, 9999));
        SET v_estatus   = fn_estatus_probabilistico(v_prob);

        -- Nick (<= 50 chars) y Email (<= 100 chars) únicos
        SET v_sufijo_unico = RIGHT(UUID_SHORT(), 8);
        SET v_nick  = LOWER(CONCAT(LEFT(v_nombre, 10), '.', LEFT(v_apellido, 10), '_', v_sufijo_unico));
        SET v_email = CONCAT(v_nick, '@ecommerce-test.com');

        -- Insertar primero en tb_users
        INSERT INTO `tb_users` (
            `email`, `nick`, `password`, `creation_date`, `status`
        ) VALUES (
            v_email, v_nick, SHA2('Pass1234!', 256), NOW(), v_estatus
        );

        SET v_user_id = LAST_INSERT_ID();

        -- Insertar después en tb_people ligando id_user (CORREGIDO: antes user_ID)
        INSERT INTO `tb_people` (
            `id_user`, `courtesy_title`, `given_names`, `family_names`, `birth_date`, `gender`, `country_code`, `phone`, `status`, `creation_date`
        ) VALUES (
            v_user_id, v_titulo, v_nombre, v_apellido, v_fecha_nac, v_genero_final, v_pais_final, v_telefono, v_estatus, NOW()
        );

        SET v_contador = v_contador + 1;
    END WHILE;

    COMMIT;

    SELECT 
        CONCAT('Se generaron ', p_cantidad, ' usuarios simulados correctamente') AS mensaje,
        p_cantidad AS total_insertados;
END$$

/* ------------------------------------------------------------------------------ */
CREATE PROCEDURE `sp_register_new_user`(
    IN p_email          VARCHAR(100),
    IN p_nick           VARCHAR(50),
    IN p_password       VARCHAR(255), -- Ampliado para soportar hashes seguros (bcrypt/Argon2)
    IN p_courtesy_title VARCHAR(20),
    IN p_given_names    VARCHAR(150),
    IN p_family_names   VARCHAR(150),
    IN p_birth_date     DATE,
    IN p_gender         VARCHAR(30),
    IN p_country_code   VARCHAR(50),
    IN p_phone          VARCHAR(25)
)
    MODIFIES SQL DATA
BEGIN
    -- 1. DECLARACIÓN DE VARIABLES LOCALES
    DECLARE v_db_user   VARCHAR(32);
    DECLARE v_db_host   VARCHAR(255);
    DECLARE v_has_role  INT DEFAULT 0;
    DECLARE v_count     INT DEFAULT 0;
    DECLARE v_user_id   INT UNSIGNED;
    DECLARE v_person_id BIGINT UNSIGNED;

    -- 2. DECLARACIÓN DE MANEJADORES DE EXCEPCIONES (HANDLERS)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El correo o el nick ya se encuentran registrados';
    END;

    -- 3. OBTENER USUARIO Y HOST ACTUAL DE LA SESIÓN
    SET v_db_user = SUBSTRING_INDEX(USER(), '@', 1);
    SET v_db_host = SUBSTRING_INDEX(USER(), '@', -1);

    -- 4. VALIDACIÓN DE ROL (Incluyendo Host para evitar colisiones)
    SELECT COUNT(*)
    INTO v_has_role
    FROM mysql.role_edges re
    WHERE re.TO_USER = v_db_user
      AND (re.TO_HOST = v_db_host OR re.TO_HOST = '%')
      AND re.FROM_USER IN (
          'superadmin',
          'admin',
          'support',
          'user_not_registered'
      );

    IF v_has_role = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Acceso denegado: rol no autorizado';
    END IF;

    -- 5. LIMPIEZA Y FORMATO DE DATOS
    SET p_email          = LOWER(TRIM(p_email));
    SET p_nick           = TRIM(p_nick);
    SET p_given_names    = TRIM(p_given_names);
    SET p_family_names   = NULLIF(TRIM(p_family_names), '');
    SET p_courtesy_title = NULLIF(TRIM(p_courtesy_title), '');
    SET p_gender         = COALESCE(NULLIF(TRIM(p_gender), ''), 'Prefiero no decirlo');
    SET p_country_code   = NULLIF(UPPER(TRIM(p_country_code)), '');
    SET p_phone          = NULLIF(TRIM(p_phone), '');

    -- 6. VALIDACIONES DE REGLAS DE NEGOCIO
    IF p_email IS NULL OR p_email NOT REGEXP '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El correo electrónico es inválido';
    END IF;

    IF p_nick IS NULL OR CHAR_LENGTH(p_nick) < 3 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El nick debe tener al menos 3 caracteres';
    END IF;

    IF p_password IS NULL OR CHAR_LENGTH(p_password) < 8 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'La contraseña debe tener al menos 8 caracteres';
    END IF;

    IF p_given_names IS NULL OR p_given_names = '' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El nombre es obligatorio';
    END IF;

    IF p_birth_date IS NOT NULL
       AND (p_birth_date > CURRENT_DATE OR p_birth_date < '1900-01-01') THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'La fecha de nacimiento es inválida';
    END IF;

    IF p_gender NOT IN ('Hombre', 'Mujer', 'Prefiero no decirlo') THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El género debe ser Hombre, Mujer o Prefiero no decirlo';
    END IF;

    IF p_country_code IS NOT NULL AND p_country_code NOT REGEXP '^[A-Z]{2}$' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El código de país debe tener 2 letras (ISO)';
    END IF;

    IF p_phone IS NOT NULL AND p_phone NOT REGEXP '^[0-9+() -]{7,25}$' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El teléfono es inválido';
    END IF;

    -- 7. VERIFICACIÓN DE DUPLICADOS EN TABLA
    SELECT COUNT(*) INTO v_count FROM tb_users WHERE email = p_email;
    IF v_count > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El correo electrónico ya se encuentra registrado';
    END IF;

    SELECT COUNT(*) INTO v_count FROM tb_users WHERE nick = p_nick;
    IF v_count > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El nick ya se encuentra en uso';
    END IF;

    -- 8. INSERCIÓN TRANSACCIONAL
    START TRANSACTION;

    -- Nota: Se recomienda enviar p_password ya hasheado desde el backend.
    -- Si se hashea en BD, usar SHA2 en lugar de MD5:
    INSERT INTO tb_users (email, nick, password)
    VALUES (p_email, p_nick, SHA2(p_password, 256));

    SET v_user_id = LAST_INSERT_ID();

    INSERT INTO tb_people (
        -- CORREGIDO: antes user_ID
        id_user, courtesy_title, given_names, family_names,
        birth_date, gender, country_code, phone
    )
    VALUES (
        v_user_id, p_courtesy_title, p_given_names, p_family_names,
        p_birth_date, p_gender, p_country_code, p_phone
    );

    SET v_person_id = LAST_INSERT_ID();

    COMMIT;

    -- 9. SALIDA DE CONFIRMACIÓN
    SELECT
        'Usuario y persona registrados correctamente' AS mensaje,
        v_user_id AS user_id,
        v_person_id AS person_id,
        p_email AS email,
        p_nick AS nick,
        v_db_user AS ejecutado_por,
        CURRENT_TIMESTAMP AS fecha_operacion;
END$$

/* ------------------------------------------------------------------------------ */
CREATE PROCEDURE `sp_restore_product`(
    IN p_product_id INT UNSIGNED
)
    MODIFIES SQL DATA
BEGIN
    DECLARE v_status BIT(1);

    -- Validar parámetro nulo
    IF p_product_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El ID del producto es obligatorio';
    END IF;

    -- Obtener el estado actual en una sola consulta
    SELECT status INTO v_status
    FROM tb_products
    WHERE product_id = p_product_id;   -- CORREGIDO: antes ID

    -- Si v_status es NULL, el registro no existe (asumiendo que status es NOT NULL)
    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El producto especificado no existe';
    END IF;

    IF v_status = b'1' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El producto ya se encuentra activo';
    END IF;

    -- Restaurar el producto
    UPDATE tb_products
    SET status = b'1'
    WHERE product_id = p_product_id;   -- CORREGIDO: antes ID

    SELECT 
        'Producto restaurado correctamente' AS mensaje,
        p_product_id AS product_id;
END$$

/* ------------------------------------------------------------------------------ */
CREATE PROCEDURE `sp_registrar_producto_categoria`(
    IN p_sku VARCHAR(50),
    IN p_nombre VARCHAR(150),
    IN p_descripcion TEXT,
    IN p_precio DECIMAL(12,2),
    IN p_stock INT UNSIGNED,
    IN p_estatus BIT(1),
    IN p_category_id INT UNSIGNED
)
BEGIN
    DECLARE v_product_id INT UNSIGNED;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Validaciones básicas de campos obligatorios
    IF p_sku IS NULL OR TRIM(p_sku) = '' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: El SKU del producto es obligatorio.';
    END IF;

    IF p_nombre IS NULL OR TRIM(p_nombre) = '' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: El nombre del producto es obligatorio.';
    END IF;

    IF p_precio IS NULL OR p_precio <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: El precio del producto debe ser mayor a 0.';
    END IF;

    -- CORREGIDO: antes tbc_categories.ID (esa tabla no existe)
    IF NOT EXISTS (SELECT 1 FROM `tb_categories` WHERE `category_id` = p_category_id) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: La categoría especificada no existe.';
    END IF;

    START TRANSACTION;

    INSERT INTO `tb_products` (
        `SKU`, `name`, `description`, `current_price`, `current_stock`, `status`, `creation_date`
    ) VALUES (
        -- CORREGIDO: tb_products.status es TINYINT; 'p_estatus + 0' convierte el BIT a numero
        TRIM(p_sku), TRIM(p_nombre), p_descripcion, p_precio, IFNULL(p_stock, 0), COALESCE(p_estatus + 0, 1), NOW()
    );

    SET v_product_id = LAST_INSERT_ID();

    -- CORREGIDO: antes tbd_products_categorias (esa tabla no existe)
    INSERT INTO `tbd_products_categories` (
        `product_id`, `category_id`, `status`, `creation_date`
    ) VALUES (
        v_product_id, p_category_id, b'1', NOW()
    );

    COMMIT;

    -- Devolver confirmación e ID generado
    SELECT 
        'Producto registrado y asignado a la categoría correctamente' AS mensaje,
        v_product_id AS product_id;
END$$

DELIMITER ;

SHOW PROCEDURE STATUS WHERE Db = 'db_test_7b';
