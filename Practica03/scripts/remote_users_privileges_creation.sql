SET NAMES utf8mb4;
USE db_test_7b;

/* ==============================================================================
   0. VALIDACION DE CREDENCIALES (antes de borrar nada)
      Si falta alguna contrasena el script se detiene aqui y no elimina cuentas.
   ============================================================================== */
DROP PROCEDURE IF EXISTS sp_tmp_check_credentials;
DELIMITER $$
CREATE PROCEDURE sp_tmp_check_credentials()
BEGIN
    IF COALESCE(@pwd_marco,   'CAMBIAR') IN ('', 'CAMBIAR')
    OR COALESCE(@pwd_vanessa, 'CAMBIAR') IN ('', 'CAMBIAR')
    OR COALESCE(@pwd_mario,   'CAMBIAR') IN ('', 'CAMBIAR')
    OR COALESCE(@pwd_alfonso, 'CAMBIAR') IN ('', 'CAMBIAR')
    OR COALESCE(@pwd_pablo,   'CAMBIAR') IN ('', 'CAMBIAR')
    OR COALESCE(@pwd_harold,  'CAMBIAR') IN ('', 'CAMBIAR')
    OR COALESCE(@pwd_buyer,   'CAMBIAR') IN ('', 'CAMBIAR')
    OR COALESCE(@pwd_common,  'CAMBIAR') IN ('', 'CAMBIAR')
    OR COALESCE(@pwd_guest,   'CAMBIAR') IN ('', 'CAMBIAR') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Faltan contrasenas: ejecuta antes 00_credenciales.local.sql en esta misma conexion';
    END IF;
END$$
DELIMITER ;
CALL sp_tmp_check_credentials();
DROP PROCEDURE sp_tmp_check_credentials;


/* ==============================================================================
   1. ELIMINACION PREVIA (el script se puede volver a ejecutar)
   ============================================================================== */
DROP USER IF EXISTS 'marco.ramirez'@'%',  'vanessa.vergara'@'%', 'mario.banda'@'%',
                    'alfonso.garcia'@'%', 'pablo.martinez'@'%',  'harold.peralta'@'%',
                    'buyer.demo'@'%',     'common.demo'@'%',     'guest.demo'@'%';

DROP ROLE IF EXISTS 'superadmin', 'admin', 'support', 'seller', 'buyer',
                    'common_user', 'user_not_registered',
                    'common', 'user_not_registred';   -- nombres viejos con typo


/* ==============================================================================
   2. CREACION DE USUARIOS REMOTOS (contrasena tomada de variables)
   ============================================================================== */
DROP PROCEDURE IF EXISTS sp_tmp_create_account;
DELIMITER $$
CREATE PROCEDURE sp_tmp_create_account(IN p_user VARCHAR(80), IN p_pwd VARCHAR(100))
BEGIN
    IF p_pwd IS NULL OR p_pwd = '' OR p_pwd = 'CAMBIAR' THEN
        SET @msg = CONCAT('Falta la contrasena de ', p_user,
                          ': ejecuta antes 00_credenciales.local.sql');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = @msg;
    END IF;
    SET @sql = CONCAT('CREATE USER ', QUOTE(p_user), '@''%'' IDENTIFIED BY ', QUOTE(p_pwd));
    PREPARE stmt FROM @sql;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
END$$
DELIMITER ;

CALL sp_tmp_create_account('marco.ramirez',   @pwd_marco);
CALL sp_tmp_create_account('vanessa.vergara', @pwd_vanessa);
CALL sp_tmp_create_account('mario.banda',     @pwd_mario);
CALL sp_tmp_create_account('alfonso.garcia',  @pwd_alfonso);
CALL sp_tmp_create_account('pablo.martinez',  @pwd_pablo);
CALL sp_tmp_create_account('harold.peralta',  @pwd_harold);
CALL sp_tmp_create_account('buyer.demo',      @pwd_buyer);
CALL sp_tmp_create_account('common.demo',     @pwd_common);
CALL sp_tmp_create_account('guest.demo',      @pwd_guest);

DROP PROCEDURE sp_tmp_create_account;


/* ==============================================================================
   3. CREACION DE ROLES
   ============================================================================== */
CREATE ROLE 'superadmin', 'admin', 'support', 'seller', 'buyer',
            'common_user', 'user_not_registered';




/* ---------- SUPERADMIN: todo el servidor, puede crear usuarios y dar permisos */
GRANT ALL PRIVILEGES ON *.* TO 'superadmin' WITH GRANT OPTION;

/* ---------- ADMIN: todo dentro de la base del e-commerce ---------- */
GRANT ALL PRIVILEGES ON db_test_7b.* TO 'admin';

/* ---------- SUPPORT: consulta todo, corrige datos, atiende cancelaciones,
              devoluciones y reembolsos. Nunca borra. ---------- */
GRANT SELECT, UPDATE         ON db_test_7b.tb_users                     TO 'support';
GRANT SELECT, UPDATE         ON db_test_7b.tb_people                    TO 'support';
GRANT SELECT, UPDATE         ON db_test_7b.tb_user_addresses            TO 'support';
GRANT SELECT, UPDATE         ON db_test_7b.tbd_address_components       TO 'support';
GRANT SELECT, INSERT, UPDATE ON db_test_7b.tb_categories                TO 'support';
GRANT SELECT, UPDATE         ON db_test_7b.tb_products                  TO 'support';
GRANT SELECT, UPDATE         ON db_test_7b.tbd_products_categories      TO 'support';
GRANT SELECT, UPDATE         ON db_test_7b.tbd_products_users_providers TO 'support';
GRANT SELECT                 ON db_test_7b.tb_carts                     TO 'support';
GRANT SELECT                 ON db_test_7b.tbd_carts_items              TO 'support';
GRANT SELECT                 ON db_test_7b.tbd_users_wishlist_products  TO 'support';
GRANT SELECT                 ON db_test_7b.tbc_payment_methods_types    TO 'support';
GRANT SELECT                 ON db_test_7b.tb_payment_methods           TO 'support';
GRANT SELECT                 ON db_test_7b.tbd_user_payment_methods     TO 'support';
GRANT SELECT, UPDATE         ON db_test_7b.tb_buyer_orders              TO 'support';
GRANT SELECT                 ON db_test_7b.tbd_order_items              TO 'support';
GRANT SELECT                 ON db_test_7b.tb_payments                  TO 'support';
GRANT SELECT                 ON db_test_7b.tb_payment_transaction       TO 'support';
GRANT SELECT, UPDATE         ON db_test_7b.tb_shipments                 TO 'support';
GRANT SELECT, INSERT, UPDATE ON db_test_7b.tb_order_cancellations       TO 'support';
GRANT SELECT, INSERT, UPDATE ON db_test_7b.tbd_cancellation_items       TO 'support';
GRANT SELECT, INSERT, UPDATE ON db_test_7b.tb_returns                   TO 'support';
GRANT SELECT, INSERT, UPDATE ON db_test_7b.tbd_return_items             TO 'support';
GRANT SELECT, INSERT, UPDATE ON db_test_7b.tb_refunds                   TO 'support';
-- support puede revisar la bitacora y todas las vistas de trazabilidad
GRANT SELECT ON db_test_7b.tb_logs TO 'support';
GRANT SELECT ON db_test_7b.vw_products_by_category                  TO 'support';
GRANT SELECT ON db_test_7b.vw_trazabilidad_usuarios                 TO 'support';
GRANT SELECT ON db_test_7b.vw_trazabilidad_people                   TO 'support';
GRANT SELECT ON db_test_7b.vw_trazabilidad_productos                TO 'support';
GRANT SELECT ON db_test_7b.vw_trazabilidad_productos_categorias     TO 'support';
GRANT SELECT ON db_test_7b.vw_trazabilidad_products_users_providers TO 'support';
-- support puede dar de alta clientes con el procedimiento de clase
GRANT EXECUTE ON PROCEDURE db_test_7b.sp_register_new_user TO 'support';

/* ---------- SELLER: publica y mantiene su catalogo, atiende sus pedidos ---------- */
GRANT SELECT                 ON db_test_7b.tb_categories                TO 'seller';
GRANT SELECT, INSERT, UPDATE ON db_test_7b.tb_products                  TO 'seller';
GRANT SELECT, INSERT, UPDATE ON db_test_7b.tbd_products_categories      TO 'seller';
GRANT SELECT, INSERT, UPDATE ON db_test_7b.tbd_products_users_providers TO 'seller';
GRANT SELECT, UPDATE         ON db_test_7b.tb_buyer_orders              TO 'seller';
GRANT SELECT                 ON db_test_7b.tbd_order_items              TO 'seller';
GRANT SELECT, INSERT, UPDATE ON db_test_7b.tb_shipments                 TO 'seller';
GRANT SELECT, UPDATE         ON db_test_7b.tb_order_cancellations       TO 'seller';
GRANT SELECT                 ON db_test_7b.tbd_cancellation_items       TO 'seller';
GRANT SELECT, UPDATE         ON db_test_7b.tb_returns                   TO 'seller';
GRANT SELECT                 ON db_test_7b.tbd_return_items             TO 'seller';
GRANT SELECT                 ON db_test_7b.tb_refunds                   TO 'seller';
GRANT SELECT  ON db_test_7b.vw_products_by_category                     TO 'seller';
GRANT SELECT  ON db_test_7b.vw_trazabilidad_productos                   TO 'seller';
GRANT EXECUTE ON PROCEDURE db_test_7b.sp_populate_products              TO 'seller';
GRANT EXECUTE ON PROCEDURE db_test_7b.sp_soft_delete_product            TO 'seller';
GRANT EXECUTE ON PROCEDURE db_test_7b.sp_restore_product                TO 'seller';
GRANT EXECUTE ON PROCEDURE db_test_7b.sp_registrar_producto_categoria   TO 'seller';

/* ---------- BUYER: cliente que compra ---------- */
GRANT SELECT, UPDATE                 ON db_test_7b.tb_users                     TO 'buyer';
GRANT SELECT, INSERT, UPDATE         ON db_test_7b.tb_people                    TO 'buyer';
GRANT SELECT, INSERT, UPDATE, DELETE ON db_test_7b.tb_user_addresses            TO 'buyer';
GRANT SELECT, INSERT, UPDATE, DELETE ON db_test_7b.tbd_address_components       TO 'buyer';
GRANT SELECT                         ON db_test_7b.tb_categories                TO 'buyer';
GRANT SELECT                         ON db_test_7b.tb_products                  TO 'buyer';
GRANT SELECT                         ON db_test_7b.tbd_products_categories      TO 'buyer';
GRANT SELECT                         ON db_test_7b.tbd_products_users_providers TO 'buyer';
GRANT SELECT, INSERT, UPDATE         ON db_test_7b.tb_carts                     TO 'buyer';
GRANT SELECT, INSERT, UPDATE, DELETE ON db_test_7b.tbd_carts_items              TO 'buyer';
GRANT SELECT, INSERT, DELETE         ON db_test_7b.tbd_users_wishlist_products  TO 'buyer';
GRANT SELECT                         ON db_test_7b.tbc_payment_methods_types    TO 'buyer';
GRANT SELECT                         ON db_test_7b.tb_payment_methods           TO 'buyer';
GRANT SELECT, INSERT, UPDATE, DELETE ON db_test_7b.tbd_user_payment_methods     TO 'buyer';
GRANT SELECT, INSERT                 ON db_test_7b.tb_buyer_orders              TO 'buyer';
GRANT SELECT, INSERT                 ON db_test_7b.tbd_order_items              TO 'buyer';
GRANT SELECT, INSERT                 ON db_test_7b.tb_payments                  TO 'buyer';
GRANT SELECT                         ON db_test_7b.tb_payment_transaction       TO 'buyer';
GRANT SELECT                         ON db_test_7b.tb_shipments                 TO 'buyer';
GRANT SELECT, INSERT                 ON db_test_7b.tb_order_cancellations       TO 'buyer';
GRANT SELECT, INSERT                 ON db_test_7b.tbd_cancellation_items       TO 'buyer';
GRANT SELECT, INSERT                 ON db_test_7b.tb_returns                   TO 'buyer';
GRANT SELECT, INSERT                 ON db_test_7b.tbd_return_items             TO 'buyer';
GRANT SELECT                         ON db_test_7b.tb_refunds                   TO 'buyer';
GRANT SELECT ON db_test_7b.vw_products_by_category TO 'buyer';

/* ---------- COMMON_USER: registrado, navega, arma carrito y wishlist,
              todavia no compra ---------- */
GRANT SELECT, UPDATE                 ON db_test_7b.tb_users                     TO 'common_user';
GRANT SELECT, INSERT, UPDATE         ON db_test_7b.tb_people                    TO 'common_user';
GRANT SELECT, INSERT, UPDATE, DELETE ON db_test_7b.tb_user_addresses            TO 'common_user';
GRANT SELECT, INSERT, UPDATE, DELETE ON db_test_7b.tbd_address_components       TO 'common_user';
GRANT SELECT                         ON db_test_7b.tb_categories                TO 'common_user';
GRANT SELECT                         ON db_test_7b.tb_products                  TO 'common_user';
GRANT SELECT                         ON db_test_7b.tbd_products_categories      TO 'common_user';
GRANT SELECT                         ON db_test_7b.tbd_products_users_providers TO 'common_user';
GRANT SELECT, INSERT, UPDATE         ON db_test_7b.tb_carts                     TO 'common_user';
GRANT SELECT, INSERT, UPDATE, DELETE ON db_test_7b.tbd_carts_items              TO 'common_user';
GRANT SELECT, INSERT, DELETE         ON db_test_7b.tbd_users_wishlist_products  TO 'common_user';
GRANT SELECT                         ON db_test_7b.tbc_payment_methods_types    TO 'common_user';
GRANT SELECT                         ON db_test_7b.tb_payment_methods           TO 'common_user';
GRANT SELECT ON db_test_7b.vw_products_by_category TO 'common_user';

/* ---------- USER_NOT_REGISTERED: visitante; solo ve el catalogo y puede
              registrarse ---------- */
GRANT SELECT ON db_test_7b.tb_categories                TO 'user_not_registered';
GRANT SELECT ON db_test_7b.tb_products                  TO 'user_not_registered';
GRANT SELECT ON db_test_7b.tbd_products_categories      TO 'user_not_registered';
GRANT SELECT ON db_test_7b.tbd_products_users_providers TO 'user_not_registered';
GRANT INSERT ON db_test_7b.tb_users                     TO 'user_not_registered';
GRANT INSERT ON db_test_7b.tb_people                    TO 'user_not_registered';
GRANT SELECT ON db_test_7b.vw_products_by_category      TO 'user_not_registered';
-- el visitante se registra con el procedimiento de clase (valida datos y roles)
GRANT EXECUTE ON PROCEDURE db_test_7b.sp_register_new_user TO 'user_not_registered';


/* ==============================================================================
   5. ASIGNACION DE ROLES A LAS CUENTAS
   ============================================================================== */
GRANT 'superadmin'          TO 'vanessa.vergara'@'%';
GRANT 'admin'               TO 'marco.ramirez'@'%';     -- Prof. Marco
GRANT 'support'             TO 'mario.banda'@'%';
GRANT 'seller'              TO 'alfonso.garcia'@'%';    -- seller1 (5,000 productos)
GRANT 'seller'              TO 'pablo.martinez'@'%';    -- seller2 (2,000 productos)
GRANT 'seller'              TO 'harold.peralta'@'%';
GRANT 'buyer'               TO 'buyer.demo'@'%';
GRANT 'common_user'         TO 'common.demo'@'%';
GRANT 'user_not_registered' TO 'guest.demo'@'%';


/* ==============================================================================
   6. ROLES PREDETERMINADOS (se activan solos al iniciar sesion)
   ============================================================================== */
SET DEFAULT ROLE 'superadmin'          TO 'vanessa.vergara'@'%';
SET DEFAULT ROLE 'admin'               TO 'marco.ramirez'@'%';
SET DEFAULT ROLE 'support'             TO 'mario.banda'@'%';
SET DEFAULT ROLE 'seller'              TO 'alfonso.garcia'@'%', 'pablo.martinez'@'%',
                                          'harold.peralta'@'%';
SET DEFAULT ROLE 'buyer'               TO 'buyer.demo'@'%';
SET DEFAULT ROLE 'common_user'         TO 'common.demo'@'%';
SET DEFAULT ROLE 'user_not_registered' TO 'guest.demo'@'%';

FLUSH PRIVILEGES;


/* ==============================================================================
   7. VERIFICACION (como root)
   ============================================================================== */

/* 7.1 Cuentas remotas */
SELECT user, host, account_locked
FROM mysql.user
WHERE host = '%' AND user NOT IN (SELECT DISTINCT FROM_USER FROM mysql.role_edges)
ORDER BY user;

/* 7.2 Roles asignados a cada cuenta */
SELECT TO_USER AS cuenta, FROM_USER AS rol
FROM mysql.role_edges
ORDER BY TO_USER;

/* 7.3 Roles predeterminados */
SELECT USER AS cuenta, DEFAULT_ROLE_USER AS rol_por_defecto
FROM mysql.default_roles
ORDER BY USER;

/* 7.4 Privilegios por rol y tabla (deben aparecer las 24 tablas) */
SELECT GRANTEE, TABLE_NAME,
       GROUP_CONCAT(PRIVILEGE_TYPE ORDER BY PRIVILEGE_TYPE) AS privilegios
FROM information_schema.TABLE_PRIVILEGES
WHERE TABLE_SCHEMA = 'db_test_7b'
GROUP BY GRANTEE, TABLE_NAME
ORDER BY GRANTEE, TABLE_NAME;

/* 7.5 Privilegios completos de un rol / cuenta */
SHOW GRANTS FOR 'seller';
SHOW GRANTS FOR 'alfonso.garcia'@'%' USING 'seller';
SHOW GRANTS FOR 'vanessa.vergara'@'%' USING 'superadmin';
