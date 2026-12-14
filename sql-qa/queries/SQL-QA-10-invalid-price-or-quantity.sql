-- =============================================================================
-- Regla: SQL-QA-10
-- Nombre: Precios o cantidades inválidas (unit_price <= 0 o quantity <= 0)
-- Severidad: Alta
-- Descripción: Detecta productos con precio unitario cero/negativo e ítems de
--              pedido con cantidad o precio unitario inválido (riesgo de ventas
--              gratuitas o distorsión de ingresos).
-- =============================================================================
SELECT
    'SQL-QA-10'           AS rule_id,
    'product'             AS entity_type,
    p.id                  AS entity_id,
    p.unit_price,
    NULL                  AS quantity,
    'invalid_product_price' AS issue_type
FROM products p
WHERE p.unit_price <= 0

UNION ALL

SELECT
    'SQL-QA-10' AS rule_id,
    'order_item' AS entity_type,
    oi.id        AS entity_id,
    oi.unit_price,
    oi.quantity,
    CASE
        WHEN oi.unit_price <= 0 AND oi.quantity <= 0 THEN 'invalid_price_and_quantity'
        WHEN oi.unit_price <= 0 THEN 'invalid_item_price'
        ELSE 'invalid_item_quantity'
    END AS issue_type
FROM order_items oi
WHERE oi.unit_price <= 0
   OR oi.quantity <= 0

ORDER BY entity_type, entity_id;
