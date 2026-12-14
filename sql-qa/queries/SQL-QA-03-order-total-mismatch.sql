-- =============================================================================
-- Regla: SQL-QA-03
-- Nombre: Discrepancia de totales en pedidos
-- Severidad: Crítica
-- Descripción: Detecta pedidos donde (subtotal + tax) difiere de total por más
--              de $0.01 (tolerancia de redondeo de punto flotante).
-- =============================================================================
SELECT
    'SQL-QA-03'                            AS rule_id,
    o.id                                   AS order_id,
    o.subtotal,
    o.tax,
    ROUND(o.subtotal + o.tax, 2)           AS expected_total,
    o.total                                AS recorded_total,
    ROUND(o.total - (o.subtotal + o.tax), 2) AS diff
FROM orders o
WHERE ABS((o.subtotal + o.tax) - o.total) > 0.01
ORDER BY o.id;
