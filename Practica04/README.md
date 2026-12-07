# Práctica 04: Simulación del Proceso de Compras en BD de E-Commerce

**Alumna:** Vanessa Vergara Domínguez · **Base de datos:** `db_test_7b` · **Servidor:** MySQL 8 local (puerto 40270) · **Cliente:** MySQL Workbench

Este directorio contiene los scripts SQL y las vistas de auditoría que se usaron para simular el ciclo completo de compra en una plataforma de comercio electrónico. La simulación comprueba la integridad referencial entre las tablas del esquema, el control de inventario, los pagos y sus transacciones bancarias, las devoluciones, cancelaciones y reembolsos, y el cambio de privilegios con **Control de Acceso Basado en Roles (RBAC: `user_not_registered` → `buyer`)** desde los usuarios de conexión `AppWeb` / `AppMobile.`.

---

## Estructura del directorio

```
Practica04/
├── README.md
├── index.html            -> Explorador de la base (diccionario de datos + EERD)
├── backups/              -> Respaldo de db_test_7b al terminar la práctica
├── scripts/              -> Estructura, usuarios y vistas (se ejecutan una vez)
│   ├── practica04_paso4_correcciones.sql
│   ├── practica04_usuarios_appweb.sql
│   └── practica04_vistas_casos.sql
├── seeds/                -> Simulación de los 5 casos de prueba
│   ├── caso1_*.sql ... caso5_*.sql
│   └── caso2_reparacion.sql
└── queries/              -> Consultas de verificación y evidencias
    ├── consultas_verificacion.sql
    ├── caso1_evidencias_workbench.sql
    └── exportar_esquema_json.sql
```

---

## Ajustes al esquema (`scripts/practica04_paso4_correcciones.sql`)

Antes de simular, se revisó la estructura existente y se corrigió lo necesario. **No se borró información**; solo se agregaron columnas y llaves foráneas (las tablas de compras estaban vacías). Con esto las llaves foráneas pasaron de **22 a 36**.

| Tabla | Cambio | Motivo |
|---|---|---|
| `tb_buyer_orders` | Se agregó `buyer_ID` (FK a `tb_users`); `seller_ID` pasó a opcional | La orden no registraba quién compraba |
| `tb_refunds` | Se eliminó una FK mal definida (`id_refund` → `tbd_cancellation_items`); se agregaron FK a la orden y a la cancelación | Impedía registrar reembolsos |
| `tb_payments` | `installment_number`, `total_installments`, `due_date` + FK a orden y método de pago | Pagos a meses (Caso 2) |
| `tb_payment_transaction` | `response_code`, `response_message` + FK al pago | Guardar el motivo de un rechazo bancario |
| `tb_shipments` | `shipment_type` (Original / Reshipment), `return_ID`, `delivery_status`, `pickup_point` + FK | Reenvío (Caso 2) y punto de recolección (Caso 4) |
| `tb_returns`, `tbd_return_items`, `tb_order_cancellations`, `tbd_cancellation_items` | FK a la orden y a los productos | Integridad referencial |
| `tbc_payment_methods_types` | Catálogo: débito, crédito, tarjeta digital, SPEI, efectivo, cupón de regalo | Estaba vacío |

---

## Roles y usuarios de conexión (RBAC)

| Actor | Usuario de BD | Rol activo | Qué hace |
|---|---|---|---|
| Cliente en la app (no registrado) | `AppWeb@%` | `user_not_registered` | Consulta productos y se registra con `sp_register_new_user` |
| Cliente en la app (registrado) | `AppWeb@%` | `buyer` (`SET ROLE 'buyer'`) | Carrito, orden, domicilio, método de pago, pagos, reclamos y cancelaciones |
| Sistema (banco, almacén, paquetería) | `root@localhost` | — | Autoriza transacciones, procesa órdenes, inventario, envíos y reembolsos |

> **Nota de diseño:** el enunciado indica que el rol `buyer` se activa *al pagar*. Como el rol `user_not_registered` no tiene permisos para crear carritos ni órdenes, la aplicación activa `buyer` en cuanto el cliente queda registrado o inicia sesión.

El procedimiento `sp_register_new_user` valida el rol del usuario de conexión. Una ejecución desde `root` fue rechazada con *"Acceso denegado: rol no autorizado"*, lo que comprueba el control de acceso.

---

## Arquitectura de trazabilidad y vistas

Todos los triggers de la base registran cada `INSERT`, `UPDATE` y `DELETE` en `tb_logs`. Para auditar cada caso se creó:

- **`tb_practica04_casos`**: tabla de control con el inicio y el fin de cada caso de prueba.
- **`vw_practica04_bitacora`**: vista maestra que toma de `tb_logs` los eventos dentro del intervalo de cada caso y los clasifica por fase y rol.
- **`vw_practica04_caso_1` … `vw_practica04_caso_5`**: una vista por caso, con las mismas 9 columnas:

| Columna | Descripción |
|---|---|
| `caso` | Número y nombre del escenario de prueba |
| `fase` | Etapa del proceso (Registro, Carrito, Orden de compra, Domicilio, Método de pago, Pago, Transacción bancaria, Inventario, Procesamiento de orden, Envío, Reclamación, Cancelación, Reembolso) |
| `rol` | Rol que ejecutó la operación (`user_not_registered`, `buyer` o `sistema`) |
| `usuario_ejecutor` | Usuario de base de datos (`AppWeb` o `root`) |
| `conexion_bd` | Usuario y host de la conexión (`AppWeb@localhost`, `root@localhost`) |
| `fecha_evento` | Fecha y hora en que el trigger registró el evento |
| `tabla_modificada` | Tabla afectada |
| `operacion` | Tipo de operación (`Create`, `Update`, `Delete`, `Soft Delete`) |
| `detalle_evento` | Descripción generada por el trigger (IDs, montos, valores) |

---

## Escenarios de prueba implementados

Cada caso se ejecuta en partes, alternando la conexión del **usuario** (`AppWeb`) y la del **sistema** (`root`). Antes de cada caso se registra su inicio:

```sql
UPDATE tb_practica04_casos SET inicio = NOW() WHERE ID = <n>;
```

El último script de cada caso registra el fin y muestra su vista.

### Caso de Prueba 1: "Compra exitosa, sin modificaciones"
**Vista:** `vw_practica04_caso_1` · **Orden:** 1

1. Un usuario nuevo se registra con `sp_register_new_user` (cuenta + datos personales) desde `AppWeb` con el rol `user_not_registered`.
2. La aplicación activa el rol `buyer`.
3. El usuario crea 1 carrito y agrega **5 productos** al azar, activos, con existencias y con proveedor, en cantidades diferentes.
4. El usuario realiza la orden de compra.
5. El usuario registra su domicilio ("Casa") con sus componentes jerárquicos (país → estado → municipio → colonia → calle → número).
6. El usuario registra una **tarjeta de débito** simulada de 16 dígitos. Solo se guardan un token (`SHA2`) y los últimos 4 dígitos.
7. El usuario registra un **pago único**.
8. El sistema registra la transacción bancaria y la **autoriza**.
9. El sistema verifica y descuenta el inventario y marca la orden como **atendida** (`Accepted`).
10. El sistema envía el pedido y el usuario lo recibe en casa (`Delivered`).

**Scripts:** `caso1_parteA_usuario.sql` (AppWeb) → `caso1_parteB_sistema.sql` (root). `caso1_correccion_items.sql` completó los productos de la orden; ver *Incidencias*.

### Caso de Prueba 2: "Compra con detalles en el último pago, con reclamación y reenvío"
**Vista:** `vw_practica04_caso_2` · **Orden:** 3

1. Un usuario ya registrado, elegido al azar, inicia sesión (`last_login`).
2. El usuario crea 1 carrito con **10 productos** al azar, de 1 a 5 unidades.
3. El usuario realiza la orden de compra.
4. El usuario registra un domicilio que no es su hogar: **"Trabajo"**.
5. El usuario registra una **tarjeta de crédito** simulada de 16 dígitos.
6. El usuario registra **6 pagos mensuales**: 5 iguales y la 6ª ajusta los centavos.
7. El sistema **autoriza las mensualidades 1 a 5** (código `00`) y **rechaza la 6ª** (código `51`, *"Rechazada: límite de crédito excedido"*).
8. El sistema procesa la orden como atendida, la envía y el usuario la recibe en el trabajo.
9. El usuario **reclama un producto que llegó dañado** (`tb_returns`, `tbd_return_items`).
10. El sistema **reenvía el producto** en buenas condiciones: un nuevo envío de tipo `Reshipment` ligado al reclamo, con su propia guía.

**Scripts:** `caso2_parteA_usuario_compra.sql` (AppWeb) → `caso2_parteB_sistema_pagos_envio.sql` (root) → `caso2_parteC_usuario_reclamo.sql` (AppWeb) → `caso2_parteD_sistema_reenvio.sql` (root).

### Caso de Prueba 3: "Compra exitosa con cancelación parcial, ajuste y reembolso parcial"
**Vista:** `vw_practica04_caso_3` · **Orden:** 4

1. Un usuario ya registrado inicia sesión.
2. Se elige una categoría con al menos 3 productos disponibles y el usuario crea 1 carrito con **3 productos de la misma categoría**, de 1 a 10 unidades.
3. El usuario realiza la orden de compra.
4. El usuario registra un domicilio que no es su hogar: **"Casa Papas"**.
5. El usuario registra una **tarjeta digital Spin by OXXO** simulada de 16 dígitos.
6. El usuario registra **un solo pago por el total**, que cubre con un **depósito en efectivo en OXXO** a su tarjeta Spin.
7. El sistema acredita el depósito, descuenta el inventario y marca la orden como atendida.
8. El usuario **cancela 1 producto** del pedido.
9. El sistema **actualiza la orden**: quita el producto, recalcula el subtotal y regresa las unidades al inventario.
10. El sistema **reembolsa** a la tarjeta Spin el monto exacto del producto cancelado.
11. El sistema envía el pedido ajustado y el cliente lo recibe en "Casa Papas".

**Resultado verificado:** pagado $77,027.39 − reembolsado $15,908.00 = cobro final **$61,119.39**, igual al total actualizado de la orden.

**Scripts:** `caso3_parteA_usuario_compra.sql` (AppWeb) → `caso3_parteB_sistema_pago.sql` (root) → `caso3_parteC_usuario_cancela.sql` (AppWeb) → `caso3_parteD_sistema_reembolso_envio.sql` (root).

### Caso de Prueba 4: "Compra exitosa del mismo proveedor con entrega en el punto de recolección"
**Vista:** `vw_practica04_caso_4` · **Orden:** 5

1. Un usuario ya registrado inicia sesión.
2. Se elige un proveedor con al menos 3 productos disponibles y el usuario crea 1 carrito con **3 productos de ese mismo proveedor**, de 1 a 3 unidades. Como la orden es de un solo vendedor, se registra `seller_ID`.
3. El usuario realiza la orden de compra.
4. El usuario registra su domicilio de envío en su **hogar** ("Casa").
5. El usuario registra una cuenta para **transferencia SPEI** simulada de 16 dígitos.
6. El usuario registra **un solo pago por el total**.
7. El sistema recibe el SPEI, descuenta el inventario y marca la orden como atendida.
8. El sistema envía el pedido: `In transit` → **`Failed attempt`** (no hubo quien recibiera) → **`At pickup point`** (sucursal Estafeta) → **`Picked up`** (el cliente lo recoge).

**Scripts:** `caso4_parteA_usuario_compra.sql` (AppWeb) → `caso4_parteB_sistema_entrega_recoleccion.sql` (root).

### Caso de Prueba 5: "Compra fallida por falta de inventario"
**Vista:** `vw_practica04_caso_5` · **Orden:** 6

1. Un usuario ya registrado inicia sesión.
2. El usuario crea 1 carrito con **1 producto** con pocas existencias y pide más unidades de las disponibles (entre 1 y 5).
3. El usuario realiza la orden de compra.
4. El usuario registra su domicilio en su **hogar**.
5. El usuario registra un **cupón de regalo** como método de pago y paga con él; el cupón queda **usado** (`status = 0`).
6. El sistema verifica el inventario y detecta el faltante: la orden queda **no atendida**.
7. El sistema **cancela la orden** (`Canceled`), registra la cancelación con el motivo, **revierte el cobro** (código `INV`) y **reasigna el cupón** al usuario (`status = 1`). No se toca el inventario ni se genera envío.

**Scripts:** `caso5_parteA_usuario_compra.sql` (AppWeb) → `caso5_parteB_sistema_rechazo.sql` (root).

---

## Interpretaciones del enunciado

| Caso | Texto del enunciado | Interpretación aplicada |
|---|---|---|
| 1 | "al pagar … activará el rol de buyer" | `buyer` se activa al registrarse (ver nota de RBAC) |
| 3 | Tarjeta digital Spin + "pago en efectivo" | Un pago por el total cubierto con depósito en efectivo en OXXO a la tarjeta Spin |
| 4 | SPEI + "pago en efectivo" | Un pago por el total mediante transferencia SPEI |
| 4 | "un lugar que su hogar" | Domicilio del hogar (el caso trata de que no hubo nadie en casa) |
| 4 | Cuenta SPEI de 16 dígitos | Se respetaron los 16 dígitos del enunciado (una CLABE real tiene 18) |
| Todos | Números de tarjeta / cuenta | Se guarda un hash `SHA2` como token y los últimos 4 dígitos, no el número completo |

---

## Incidencias durante la ejecución

- **Columna calculada `tbd_order_items.subtotal`:** es una columna *generated* y no acepta valores en un `INSERT`. En el Caso 1 los productos de la orden se completaron después con `caso1_correccion_items.sql`; los demás scripts ya omiten esa columna.
- **Restricción `tbd_order_items_chk_1` (`quantity > 0`):** impide dejar un producto en cantidad 0. En el Caso 3 el producto cancelado se elimina de la orden y su historial queda en `tbd_cancellation_items` y `tb_logs`.
- **Codificación de acentos:** el catálogo de pagos y el Caso 1 se cargaron desde la terminal de Windows y los acentos se guardaron con otra codificación, por lo que el primer intento del Caso 2 no encontró "Tarjeta de crédito". `caso2_reparacion.sql` corrigió el catálogo y los datos del Caso 1 y deshizo ese intento (la orden 2). A partir de ahí todo se ejecutó en MySQL Workbench.
- **Modo *Safe Updates* de Workbench:** los scripts del sistema incluyen `SET SQL_SAFE_UPDATES = 0;` para permitir los `UPDATE` con `JOIN`.

---

## Orden de ejecución

1. `scripts/practica04_paso4_correcciones.sql` (root)
2. `scripts/practica04_usuarios_appweb.sql` (root)
3. `scripts/practica04_vistas_casos.sql` (root)
4. Casos 1 a 5 en `seeds/`, en el orden indicado en cada caso
5. `queries/consultas_verificacion.sql` (root)

---

## Consultas de verificación

```sql
-- Trazabilidad individual por escenario
SELECT * FROM vw_practica04_caso_1;
SELECT * FROM vw_practica04_caso_2;
SELECT * FROM vw_practica04_caso_3;
SELECT * FROM vw_practica04_caso_4;
SELECT * FROM vw_practica04_caso_5;

-- Bitácora consolidada de toda la práctica
SELECT * FROM vw_practica04_bitacora;
```

Las consultas de evidencia de cada caso (mensualidades, reembolso, envíos, cupón) están en `queries/consultas_verificacion.sql`.
