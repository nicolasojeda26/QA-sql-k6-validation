-- =============================================================================
-- Regla: SQL-QA-11
-- Nombre: Pedidos completados sin ítems asociados
-- Severidad: Alta
-- Descripción: Detecta pedidos en estado avanzado ('paid', 'shipped', 'completed')
--              que no poseen ninguna fila en order_items (pedidos "fantasma").
-- =============================================================================
SELECT
    'SQL-QA-11' AS rule_id,
    o.id        AS order_id,
    o.customer_id,
    o.status,
    o.total
FROM orders o
WHERE o.status IN ('paid', 'shipped', 'completed')
  AND NOT EXISTS (
      SELECT 1
      FROM order_items oi
      WHERE oi.order_id = o.id
  )
ORDER BY o.id;
