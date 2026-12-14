-- =============================================================================
-- Regla: SQL-QA-01
-- Nombre: Stock negativo en productos
-- Severidad: Alta
-- Descripción: Detecta productos cuyo stock disponible es menor a 0, síntoma
--              clásico de condiciones de carrera (overselling) o ajustes manuales
--              sin validación en el flujo de inventario.
-- =============================================================================
SELECT
    'SQL-QA-01' AS rule_id,
    p.id        AS product_id,
    p.sku,
    p.name,
    p.stock
FROM products p
WHERE p.stock < 0
ORDER BY p.id;
