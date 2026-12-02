# Informe técnico — respaldo 011226

## Fuentes y alcance

- **Esquema y objetos:** `backups/respaldo011226_01.sql` (db_test_7b, MySQL 8.0.42).
- **Roles, privilegios y cuentas:** `scripts/remote_users_privileges_creation.sql`.
- **Resultados medidos:** `queries/resultados_verificacion_011226.txt`, salida de `queries/consultas_verificacion.sql`, ejecutada el 01/12/2026 como `vanessa.vergara` con rol `superadmin` (contexto de ejecución proporcionado).

## Arquitectura relacional

El esquema tiene **25 tablas: 24 operativas y `tb_logs`**, 200 columnas y 22 FK declaradas en el respaldo. Incluye usuarios/personas, catálogo, categorías, carritos/pedidos, pagos, envíos y devoluciones. El [HTML interactivo](modelo_eer_respaldo011226.html) y el [JSON de inventario](procedimientos_respaldo011226.json) documentan el detalle. **Fuente:** respaldo SQL.

## Roles, cuentas remotas y privilegios

El script define siete roles y nueve cuentas remotas (host `%`):

| Rol | Cuenta(s) | Alcance de privilegios definido |
|---|---|---|
| `superadmin` | vanessa.vergara | `ALL PRIVILEGES ON *.* WITH GRANT OPTION` |
| `admin` | marco.ramirez | `ALL PRIVILEGES ON db_test_7b.*` |
| `support` | mario.banda | Privilegios por tabla; consultas generales, actualizaciones y algunas altas, sin DELETE según comentarios del script; EXECUTE de registro de usuario |
| `seller` | alfonso.garcia, pablo.martinez, harold.peralta | Catálogo, productos y flujo de pedidos por tabla; EXECUTE de procedimientos de productos |
| `buyer` | buyer.demo | Lectura del catálogo y permisos de compra/datos propios por tabla |
| `common_user` | common.demo | Lectura de catálogo, datos propios, carrito y wishlist |
| `user_not_registered` | guest.demo | Lectura de catálogo, INSERT de registro y EXECUTE del registro |

Los siete roles se asignan como rol predeterminado a sus cuentas correspondientes (seller a las tres cuentas vendedoras). La lista exacta de privilegios tabla por tabla se encuentra en la sección de seguridad del HTML y en `access_control.roles` del JSON. **Fuente para roles, asignaciones, defaults y privilegios:** `scripts/remote_users_privileges_creation.sql`.

## Resultados de simulación y verificación

**Validados por la salida real del 01/12/2026** (fuente: `queries/resultados_verificacion_011226.txt`):

- Se procesaron **7,500 usuarios** en los tres escenarios: Test 1 = 500, Test 2 = 2,000 y Test 3 = 5,000. Las verificaciones de criterios para Test 1 y Test 2 retornaron cero.
- En la tabla de proporción de estado: 3,941 activos de 5,000 (**78.82%**) y 1,059 inactivos (**21.18%**). Este denominador es el conjunto reportado en esa consulta, no el total de `tb_users`.
- Los vendedores tienen **7,000 productos** en conjunto: alfonso.garcia 5,000 (4,230 activos; 770 descontinuados) y pablo.martinez 2,000 (1,718 activos; 282 descontinuados). La tabla global del dump de resultados registra 12,009 filas en `tb_products`; la cifra 7,000 corresponde al conteo de productos de vendedores probado por la consulta específica.
- La consulta de categoría muestra 100 filas, todas con regla **Cumple** (mínimo cinco productos); la consulta de categorías debajo del mínimo devuelve `Empty set`.
- Estado global de productos: 10,099 disponibles, 1,621 descontinuados y 289 agotados. La vista reportó también 1,621 descontinuados.

## Trazabilidad e integridad

La salida agrupa operaciones por cuentas y rol. Entre los resultados: alta de 7,502 usuarios y 7,500 personas por `vanessa.vergara@Vanne` con rol `superadmin`; altas de relaciones producto-categoría/proveedor por los vendedores (5,000 Alfonso y 2,000 Pablo). También muestra las cuentas root y victor sin rol asociado en esas trazas y las operaciones de soporte. El detalle íntegro resumido está en `verification.traceability` del JSON y en HTML. **Fuente:** salida de verificación.

Las comprobaciones retornaron **cero** para personas sin usuario, usuarios simulados sin persona, productos de vendedores sin categoría, referencias a categoría/producto inexistentes, subcategorías con padre inexistente, correos duplicados, SKU duplicados, correos inválidos y productos sin categoría. **Estado: VALIDADO según las consultas ejecutadas**; no es una inferencia basada únicamente en que existan FK. **Fuente:** salida de verificación del 01/12/2026.

## Automatización y bitácora

El respaldo SQL declara 72 triggers, 25 vistas, 6 funciones, 7 procedimientos y 4 eventos. `tb_logs` guarda tabla, operación, usuario, fecha, descripción y estado. El evento de prueba `ev_test_inventory_summary_once` está deshabilitado según su definición en el dump. **Fuente:** respaldo SQL; la salida de verificación confirma los conteos de objetos.

## Matriz de cumplimiento

| Requisito | Evidencia | Estado |
|---|---|---|
| Modelo relacional y diccionario | DDL y metadatos del respaldo | Documentado |
| Auditoría | 72 triggers y `tb_logs` | Confirmado por dump y salida de verificación |
| Siete roles, cuentas y privilegios | Script de creación y asignación | Documentado; privilegios expandidos en HTML/JSON |
| Usuarios por escenario | Test 1/2/3 = 500/2,000/5,000 | **VALIDADO: total 7,500** |
| Proporción de activos | 3,941/5,000 | **VALIDADO: 78.82%** |
| Productos vendedor | 5,000 + 2,000 | **VALIDADO: 7,000** |
| Categorías con mínimo | 100 cumplen; consulta de incumplimiento vacía | **VALIDADO** |
| Integridad | Comprobaciones de huérfanos y duplicidad en cero | **VALIDADO** |

## Archivos

- [Modelo EER, diccionario, seguridad y resultados](modelo_eer_respaldo011226.html)
- [Inventario y resultados estructurados](procedimientos_respaldo011226.json)
