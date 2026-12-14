-- =============================================================================
-- Regla: SQL-QA-07
-- Nombre: Facturas con número duplicado o emitidas para pedidos cancelados
-- Severidad: Alta
-- Descripción: Detecta infracciones fiscales/contables: dos o más facturas con
--              el mismo invoice_number, o facturas activas ('issued') asociadas
--              a pedidos en estado 'cancelled'.
-- =============================================================================
WITH duplicate_numbers AS (
    SELECT invoice_number
    FROM invoices
    GROUP BY invoice_number
    HAVING COUNT(*) > 1
)
SELECT
    'SQL-QA-07' AS rule_id,
    i.id        AS invoice_id,
    i.invoice_number,
    i.order_id,
    o.status    AS order_status,
    CASE
        WHEN dn.invoice_number IS NOT NULL AND o.status = 'cancelled' AND i.status = 'issued'
            THEN 'duplicate_number_and_cancelled_order'
        WHEN dn.invoice_number IS NOT NULL
            THEN 'duplicate_invoice_number'
        ELSE 'invoice_on_cancelled_order'
    END AS issue_type
FROM invoices i
LEFT JOIN duplicate_numbers dn ON dn.invoice_number = i.invoice_number
LEFT JOIN orders o             ON o.id = i.order_id
WHERE dn.invoice_number IS NOT NULL
   OR (o.status = 'cancelled' AND i.status = 'issued')
ORDER BY i.id;
