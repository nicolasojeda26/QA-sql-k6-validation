# Catálogo de Reglas SQL Data Integrity QA (`SQL-QA-01` a `SQL-QA-12`)

Cada regla está implementada como una consulta SQL independiente y reutilizable en [`sql-qa/queries/`](../sql-qa/queries/) y verificada automáticamente por [`tests/sql-integrity.test.mjs`](../tests/sql-integrity.test.mjs) contra un dataset limpio y un dataset con defectos inyectados.

---

## Matriz Resumen de Reglas

| ID | Regla | Archivo SQL | Severidad | Impacto de Negocio | Remediación Recomendada |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **SQL-QA-01** | Stock negativo en productos (`stock < 0`) | [`SQL-QA-01-negative-stock.sql`](../sql-qa/queries/SQL-QA-01-negative-stock.sql) | **Alta** | Sobreventa (*overselling*), quiebre de stock, cancelaciones forzadas y reclamos de clientes. | Aplicar `CHECK (stock >= 0)`, bloqueo optimista/pesimista (`SELECT ... FOR UPDATE`) y reserva transaccional de stock en checkout. |
| **SQL-QA-02** | Ítems de pedido huérfanos (sin pedido o sin producto) | [`SQL-QA-02-orphan-order-items.sql`](../sql-qa/queries/SQL-QA-02-orphan-order-items.sql) | **Crítica** | Corrupción de reportes de ventas, fallos en pantallas de detalle de pedido y errores 500 en ERP/logística. | Habilitar claves foráneas (`FOREIGN KEY`), reemplazar borrados físicos por *soft deletes* (`deleted_at`) y limpiar registros huérfanos antes de migrar. |
| **SQL-QA-03** | Discrepancia de totales (`ABS((subtotal + tax) - total) > 0.01`) | [`SQL-QA-03-order-total-mismatch.sql`](../sql-qa/queries/SQL-QA-03-order-total-mismatch.sql) | **Crítica** | Descuadre financiero directo, diferencias en impuestos declarados y pérdida de ingresos o cobros indebidos. | Centralizar cálculo en backend con aritmética decimal fija (`NUMERIC(12,2)`), nunca confiar en totales enviados desde el frontend. |
| **SQL-QA-04** | Subtotal de pedido distinto a suma de `quantity * unit_price` | [`SQL-QA-04-order-subtotal-vs-items.sql`](../sql-qa/queries/SQL-QA-04-order-subtotal-vs-items.sql) | **Crítica** | Inconsistencia entre cabecera y detalle del pedido; distorsión en conciliación contable y márgenes. | Recalcular `orders.subtotal` dentro de la misma transacción que modifica `order_items` y bloquear ediciones en pedidos confirmados. |
| **SQL-QA-05** | Pedidos en estado `paid` sin pago `approved` | [`SQL-QA-05-paid-orders-without-approved-payment.sql`](../sql-qa/queries/SQL-QA-05-paid-orders-without-approved-payment.sql) | **Crítica** | Riesgo de despachar mercadería sin haber recibido el cobro real (fraude o bug de webhook). | Validar transición de estado de `orders` únicamente tras confirmar transacción aprobada del gateway dentro de una transacción atómica. |
| **SQL-QA-06** | Pagos aprobados duplicados para un mismo pedido | [`SQL-QA-06-duplicate-approved-payments.sql`](../sql-qa/queries/SQL-QA-06-duplicate-approved-payments.sql) | **Crítica** | Doble cobro al cliente, contracargos (*chargebacks*), penalizaciones del procesador de pagos y daño reputacional. | Implementar *idempotency keys* en checkout/webhooks y un índice único parcial (`UNIQUE (order_id) WHERE status = 'approved'`). |
| **SQL-QA-07** | Facturas con número duplicado o emitidas en pedidos cancelados | [`SQL-QA-07-invoice-anomalies.sql`](../sql-qa/queries/SQL-QA-07-invoice-anomalies.sql) | **Alta** | Incumplimiento fiscal/regulatorio, libros IVA inconsistentes y notas de crédito faltantes. | Restricción `UNIQUE (invoice_number)` en BD, validar estado del pedido antes de facturar y automatizar anulación/nota de crédito al cancelar. |
| **SQL-QA-08** | Clientes con emails duplicados (case-insensitive) o formato inválido | [`SQL-QA-08-customer-email-anomalies.sql`](../sql-qa/queries/SQL-QA-08-customer-email-anomalies.sql) | **Media** | Cuentas duplicadas, historial de compras fragmentado, rebote de emails transaccionales y fallos en recuperación de contraseña. | Normalizar emails (`LOWER(TRIM(email))`) antes de persistir, crear índice único sobre el valor normalizado y validar formato en API + esquema. |
| **SQL-QA-09** | Fechas ilógicas (`paid_at < created_at` o `invoiced_at < created_at`) | [`SQL-QA-09-illogical-dates.sql`](../sql-qa/queries/SQL-QA-09-illogical-dates.sql) | **Media** | Métricas de funnel y SLA corruptas (tiempos negativos de conversión), errores de timezone en auditorías contables. | Estandarizar todos los timestamps en UTC (ISO-8601), sincronizar NTP en servidores y validar orden cronológico al registrar eventos. |
| **SQL-QA-10** | Precios o cantidades inválidas (`unit_price <= 0` o `quantity <= 0`) | [`SQL-QA-10-invalid-price-or-quantity.sql`](../sql-qa/queries/SQL-QA-10-invalid-price-or-quantity.sql) | **Alta** | Ventas a precio $0 o negativo, manipulación de carrito y distorsión en facturación e inventario. | Restricciones `CHECK (unit_price > 0)` y `CHECK (quantity > 0)` en BD + validación estricta de payloads en endpoints de catálogo y checkout. |
| **SQL-QA-11** | Pedidos completados (`paid`/`shipped`/`completed`) sin ítems | [`SQL-QA-11-completed-orders-without-items.sql`](../sql-qa/queries/SQL-QA-11-completed-orders-without-items.sql) | **Alta** | Pedidos "fantasma" que bloquean logística/picking y generan cobros sin respaldo de productos entregados. | Impedir transición de estado si `COUNT(order_items) = 0` y envolver creación de `orders` + `order_items` en una única transacción. |
| **SQL-QA-12** | Monto del pago aprobado distinto al `total` del pedido | [`SQL-QA-12-payment-order-total-mismatch.sql`](../sql-qa/queries/SQL-QA-12-payment-order-total-mismatch.sql) | **Crítica** | Cobros parciales (ej. omisión de impuestos/envío) o cobros en exceso sin conciliación bancaria. | Validar `ABS(payment.amount - order.total) <= 0.01` al confirmar el webhook del proveedor antes de marcar el pedido como `paid`. |

---

## Ejecución Rápida de Auditoría

```bash
# Ejecutar los 24 tests automatizados (12 clean + 12 mutation tests)
npm run test:sql

# Ejecutar reporte CLI sobre dataset limpio
npm run audit:sql

# Ejecutar reporte CLI sobre dataset con defectos inyectados
npm run audit:sql -- --defects
```
