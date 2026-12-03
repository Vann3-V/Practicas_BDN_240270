-- =====================================================================
-- Exporta la estructura de db_test_7b en formato JSON
-- (sirve para generar el index.html: diccionario de datos + diagrama)
-- Ejecutar en Workbench con la conexión root
-- =====================================================================

-- Para que los conteos de registros estén actualizados
SET SESSION information_schema_stats_expiry = 0;

SELECT JSON_OBJECT(
    'tables', (
        SELECT JSON_ARRAYAGG(JSON_OBJECT(
            'name',      t.TABLE_NAME,
            'row_count', t.TABLE_ROWS,
            'columns', (
                SELECT JSON_ARRAYAGG(JSON_OBJECT(
                    'name',     c.COLUMN_NAME,
                    'type',     c.COLUMN_TYPE,
                    'nullable', c.IS_NULLABLE = 'YES',
                    'default',  c.COLUMN_DEFAULT,
                    'key',      c.COLUMN_KEY,
                    'extra',    c.EXTRA,
                    'pos',      c.ORDINAL_POSITION
                ))
                FROM information_schema.COLUMNS c
                WHERE c.TABLE_SCHEMA = t.TABLE_SCHEMA
                  AND c.TABLE_NAME   = t.TABLE_NAME
            ),
            'fks', (
                SELECT JSON_ARRAYAGG(JSON_OBJECT(
                    'name',      k.CONSTRAINT_NAME,
                    'col',       k.COLUMN_NAME,
                    'ref_table', k.REFERENCED_TABLE_NAME,
                    'ref_col',   k.REFERENCED_COLUMN_NAME
                ))
                FROM information_schema.KEY_COLUMN_USAGE k
                WHERE k.TABLE_SCHEMA = t.TABLE_SCHEMA
                  AND k.TABLE_NAME   = t.TABLE_NAME
                  AND k.REFERENCED_TABLE_NAME IS NOT NULL
            ),
            'checks', (
                SELECT JSON_ARRAYAGG(JSON_OBJECT(
                    'name', cc.CONSTRAINT_NAME,
                    'expr', cc.CHECK_CLAUSE
                ))
                FROM information_schema.TABLE_CONSTRAINTS tc
                JOIN information_schema.CHECK_CONSTRAINTS cc
                  ON cc.CONSTRAINT_SCHEMA = tc.CONSTRAINT_SCHEMA
                 AND cc.CONSTRAINT_NAME   = tc.CONSTRAINT_NAME
                WHERE tc.TABLE_SCHEMA    = t.TABLE_SCHEMA
                  AND tc.TABLE_NAME      = t.TABLE_NAME
                  AND tc.CONSTRAINT_TYPE = 'CHECK'
            )
        ))
        FROM information_schema.TABLES t
        WHERE t.TABLE_SCHEMA = 'db_test_7b'
          AND t.TABLE_TYPE   = 'BASE TABLE'
    ),
    'views', (
        SELECT JSON_ARRAYAGG(TABLE_NAME)
        FROM information_schema.VIEWS
        WHERE TABLE_SCHEMA = 'db_test_7b'
    ),
    'procedures', (
        SELECT JSON_ARRAYAGG(ROUTINE_NAME)
        FROM information_schema.ROUTINES
        WHERE ROUTINE_SCHEMA = 'db_test_7b' AND ROUTINE_TYPE = 'PROCEDURE'
    ),
    'functions', (
        SELECT JSON_ARRAYAGG(ROUTINE_NAME)
        FROM information_schema.ROUTINES
        WHERE ROUTINE_SCHEMA = 'db_test_7b' AND ROUTINE_TYPE = 'FUNCTION'
    ),
    'triggers', (
        SELECT JSON_ARRAYAGG(JSON_OBJECT(
            'name',   TRIGGER_NAME,
            'event',  EVENT_MANIPULATION,
            'timing', ACTION_TIMING,
            'table',  EVENT_OBJECT_TABLE
        ))
        FROM information_schema.TRIGGERS
        WHERE TRIGGER_SCHEMA = 'db_test_7b'
    )
) AS esquema;
