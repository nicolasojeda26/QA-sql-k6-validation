-- =============================================================================
-- Regla: SQL-QA-09
-- Nombre: Fechas ilógicas (paid_at < created_at o invoiced_at < created_at)
-- Severidad: Media
-- Descripción: Detecta inconsistencias temporales donde un pago fue confirmado
--              o una factura fue emitida antes de la fecha de creación del pedido
--              (errores de timezone, reloj desincronizado o backfills corruptos).
-- =============================================================================
SELECT
    'SQL-QA-09'            AS rule_id,
    'payment'              AS entity_type,
    p.id                   AS entity_id,
    o.id                   AS order_id,
    o.created_at           AS order_created_at,
    p.paid_at              AS event_at,
    'paid_before_order'    AS issue_type
FROM payments p
INNER JOIN orders o ON o.id = p.order_id
WHERE p.paid_at IS NOT NULL
  AND p.paid_at < o.created_at

UNION ALL

SELECT
    'SQL-QA-09'              AS rule_id,
    'invoice'                AS entity_type,
    i.id                     AS entity_id,
    o.id                     AS order_id,
    o.created_at             AS order_created_at,
    i.invoiced_at            AS event_at,
    'invoiced_before_order'  AS issue_type
FROM invoices i
INNER JOIN orders o ON o.id = i.order_id
WHERE i.invoiced_at < o.created_at

ORDER BY entity_type, entity_id;
