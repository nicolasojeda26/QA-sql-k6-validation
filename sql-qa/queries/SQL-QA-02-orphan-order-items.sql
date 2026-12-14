-- =============================================================================
-- Regla: SQL-QA-02
-- Nombre: Ítems de pedido huérfanos
-- Severidad: Crítica
-- Descripción: Detecta registros en order_items cuyo order_id no existe en
--              orders o cuyo product_id no existe en products (integridad
--              referencial rota tras migraciones o borrados físicos).
-- =============================================================================
SELECT
    'SQL-QA-02' AS rule_id,
    oi.id       AS order_item_id,
    oi.order_id,
    oi.product_id,
    CASE
        WHEN o.id IS NULL AND p.id IS NULL THEN 'missing_order_and_product'
        WHEN o.id IS NULL THEN 'missing_order'
        ELSE 'missing_product'
    END AS issue_type
FROM order_items oi
LEFT JOIN orders o   ON o.id = oi.order_id
LEFT JOIN products p ON p.id = oi.product_id
WHERE o.id IS NULL
   OR p.id IS NULL
ORDER BY oi.id;
