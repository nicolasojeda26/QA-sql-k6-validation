-- =============================================================================
-- Regla: SQL-QA-12
-- Nombre: Monto del pago distinto al total del pedido
-- Severidad: Crítica
-- Descripción: Compara el monto de cada pago aprobado contra orders.total para
--              detectar cobros parciales o excedentes (por ejemplo, omisión de
--              impuestos o desactualización de carrito durante el checkout).
-- =============================================================================
SELECT
    'SQL-QA-12'                         AS rule_id,
    p.id                                AS payment_id,
    p.order_id,
    p.amount                            AS payment_amount,
    o.total                             AS order_total,
    ROUND(p.amount - o.total, 2)        AS diff
FROM payments p
INNER JOIN orders o ON o.id = p.order_id
WHERE p.status = 'approved'
  AND ABS(p.amount - o.total) > 0.01
ORDER BY p.id;
