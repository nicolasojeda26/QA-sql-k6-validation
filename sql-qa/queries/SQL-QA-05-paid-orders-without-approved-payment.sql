-- =============================================================================
-- Regla: SQL-QA-05
-- Nombre: Pedidos en estado 'paid' sin pago aprobado
-- Severidad: Crítica
-- Descripción: Detecta pedidos marcados como pagados que no cuentan con ningún
--              registro en estado 'approved' en la tabla payments (riesgo de
--              despacho sin cobro real).
-- =============================================================================
SELECT
    'SQL-QA-05' AS rule_id,
    o.id        AS order_id,
    o.customer_id,
    o.status,
    o.total
FROM orders o
WHERE o.status = 'paid'
  AND NOT EXISTS (
      SELECT 1
      FROM payments p
      WHERE p.order_id = o.id
        AND p.status = 'approved'
  )
ORDER BY o.id;
