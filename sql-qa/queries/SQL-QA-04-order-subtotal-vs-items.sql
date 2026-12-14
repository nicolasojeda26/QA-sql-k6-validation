-- =============================================================================
-- Regla: SQL-QA-04
-- Nombre: Subtotal de pedido distinto a la suma de sus ítems
-- Severidad: Crítica
-- Descripción: Compara orders.subtotal contra SUM(quantity * unit_price) de
--              order_items para detectar desfasajes entre cabecera y detalle.
-- =============================================================================
SELECT
    'SQL-QA-04'                                                          AS rule_id,
    o.id                                                                 AS order_id,
    o.subtotal                                                           AS recorded_subtotal,
    ROUND(COALESCE(SUM(oi.quantity * oi.unit_price), 0), 2)              AS items_subtotal,
    ROUND(o.subtotal - COALESCE(SUM(oi.quantity * oi.unit_price), 0), 2) AS diff
FROM orders o
LEFT JOIN order_items oi ON oi.order_id = o.id
GROUP BY o.id, o.subtotal
HAVING ABS(o.subtotal - COALESCE(SUM(oi.quantity * oi.unit_price), 0)) > 0.01
ORDER BY o.id;
