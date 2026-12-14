-- =============================================================================
-- Regla: SQL-QA-08
-- Nombre: Clientes con emails duplicados (case-insensitive) o formato inválido
-- Severidad: Media
-- Descripción: Detecta cuentas duplicadas normalizando a minúsculas/trim y
--              correos malformados que rompen notificaciones, login o facturación.
-- =============================================================================
WITH duplicate_emails AS (
    SELECT LOWER(TRIM(email)) AS normalized_email
    FROM customers
    GROUP BY LOWER(TRIM(email))
    HAVING COUNT(*) > 1
)
SELECT
    'SQL-QA-08' AS rule_id,
    c.id        AS customer_id,
    c.full_name,
    c.email,
    CASE
        WHEN de.normalized_email IS NOT NULL
             AND (
                 TRIM(c.email) NOT LIKE '_%@_%._%'
                 OR TRIM(c.email) LIKE '% %'
                 OR TRIM(c.email) LIKE '%@%@%'
                 OR TRIM(c.email) LIKE '.%'
                 OR TRIM(c.email) LIKE '%.'
                 OR TRIM(c.email) LIKE '%..%'
                 OR TRIM(c.email) LIKE '%@.%'
             )
            THEN 'duplicate_and_invalid_email'
        WHEN de.normalized_email IS NOT NULL
            THEN 'duplicate_email'
        ELSE 'invalid_email_format'
    END AS issue_type
FROM customers c
LEFT JOIN duplicate_emails de ON de.normalized_email = LOWER(TRIM(c.email))
WHERE de.normalized_email IS NOT NULL
   OR TRIM(c.email) NOT LIKE '_%@_%._%'
   OR TRIM(c.email) LIKE '% %'
   OR TRIM(c.email) LIKE '%@%@%'
   OR TRIM(c.email) LIKE '.%'
   OR TRIM(c.email) LIKE '%.'
   OR TRIM(c.email) LIKE '%..%'
   OR TRIM(c.email) LIKE '%@.%'
ORDER BY c.id;
