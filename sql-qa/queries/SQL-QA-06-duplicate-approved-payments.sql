-- =============================================================================
-- Regla: SQL-QA-06
-- Nombre: Pagos aprobados duplicados para un mismo pedido
-- Severidad: Crítica
-- Descripción: Identifica pedidos con más de un pago en estado 'approved',
--              indicador directo de doble cobro por reintentos sin idempotencia.
-- =============================================================================
SELECT
    'SQL-QA-06'     AS rule_id,
    p.order_id,
    COUNT(*)        AS approved_payment_count,
    ROUND(SUM(p.amount), 2) AS total_charged
FROM payments p
WHERE p.status = 'approved'
GROUP BY p.order_id
HAVING COUNT(*) > 1
ORDER BY p.order_id;
