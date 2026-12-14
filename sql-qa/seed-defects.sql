-- =============================================================================
-- Dataset con defectos intencionales (seed-defects.sql)
-- Se carga sobre el dataset limpio para realizar mutation testing de las
-- 12 reglas SQL-QA (0 falsos negativos: cada regla debe detectar sus anomalías).
-- =============================================================================

-- [SQL-QA-01] Stock negativo en producto (overselling por falta de lock)
INSERT INTO products (id, sku, name, category, unit_price, stock, active, created_at) VALUES
(901, 'SKU-DEF-01', 'Webcam 4K Streaming', 'Periféricos', 89.90, -5, 1, '2026-02-10 08:00:00');

-- [SQL-QA-02] Ítems de pedido huérfanos:
--   9021: apunta a un order_id inexistente (9999)
--   9022: pertenece al pedido válido 902 pero apunta a un product_id inexistente (9999)
INSERT INTO orders (id, customer_id, status, subtotal, tax, total, currency, created_at) VALUES
(902, 1, 'pending', 50.00, 10.50, 60.50, 'USD', '2026-02-10 09:00:00');
INSERT INTO order_items (id, order_id, product_id, quantity, unit_price) VALUES
(9021, 9999, 1,    1, 120.00),
(9022, 902,  9999, 1,  50.00);

-- [SQL-QA-03] Discrepancia de totales: subtotal (100) + tax (21) = 121 != total (115)
INSERT INTO orders (id, customer_id, status, subtotal, tax, total, currency, created_at) VALUES
(903, 2, 'pending', 100.00, 21.00, 115.00, 'USD', '2026-02-10 10:00:00');
INSERT INTO order_items (id, order_id, product_id, quantity, unit_price) VALUES
(9031, 903, 1, 1, 100.00);

-- [SQL-QA-04] Subtotal del pedido (250) distinto a SUM(quantity * unit_price) de ítems (200)
INSERT INTO orders (id, customer_id, status, subtotal, tax, total, currency, created_at) VALUES
(904, 3, 'pending', 250.00, 52.50, 302.50, 'USD', '2026-02-10 11:00:00');
INSERT INTO order_items (id, order_id, product_id, quantity, unit_price) VALUES
(9041, 904, 1, 2, 100.00);

-- [SQL-QA-05] Pedido en estado 'paid' sin ningún pago 'approved' (solo uno 'declined')
INSERT INTO orders (id, customer_id, status, subtotal, tax, total, currency, created_at) VALUES
(905, 4, 'paid', 80.00, 16.80, 96.80, 'USD', '2026-02-10 12:00:00');
INSERT INTO order_items (id, order_id, product_id, quantity, unit_price) VALUES
(9051, 905, 2, 1, 80.00);
INSERT INTO payments (id, order_id, provider, status, amount, paid_at, created_at) VALUES
(9051, 905, 'stripe', 'declined', 96.80, NULL, '2026-02-10 12:02:00');

-- [SQL-QA-06] Pagos aprobados duplicados (doble cobro) para el mismo pedido 906
INSERT INTO orders (id, customer_id, status, subtotal, tax, total, currency, created_at) VALUES
(906, 5, 'paid', 150.00, 31.50, 181.50, 'USD', '2026-02-10 13:00:00');
INSERT INTO order_items (id, order_id, product_id, quantity, unit_price) VALUES
(9061, 906, 4, 1, 150.00);
INSERT INTO payments (id, order_id, provider, status, amount, paid_at, created_at) VALUES
(9061, 906, 'mercadopago', 'approved', 181.50, '2026-02-10 13:03:00', '2026-02-10 13:01:00'),
(9062, 906, 'mercadopago', 'approved', 181.50, '2026-02-10 13:04:00', '2026-02-10 13:03:30');

-- [SQL-QA-07] Facturas con número duplicado ('FAC-A-000907') + factura emitida para pedido cancelado (9073)
INSERT INTO orders (id, customer_id, status, subtotal, tax, total, currency, created_at) VALUES
(9071, 1, 'paid',      45.00,  9.45, 54.45, 'USD', '2026-02-10 14:00:00'),
(9072, 2, 'paid',      45.00,  9.45, 54.45, 'USD', '2026-02-10 14:10:00'),
(9073, 3, 'cancelled', 60.00, 12.60, 72.60, 'USD', '2026-02-10 14:20:00');
INSERT INTO order_items (id, order_id, product_id, quantity, unit_price) VALUES
(9071, 9071, 5, 1, 45.00),
(9072, 9072, 5, 1, 45.00),
(9073, 9073, 2, 1, 60.00);
INSERT INTO payments (id, order_id, provider, status, amount, paid_at, created_at) VALUES
(9071, 9071, 'stripe', 'approved', 54.45, '2026-02-10 14:02:00', '2026-02-10 14:01:00'),
(9072, 9072, 'stripe', 'approved', 54.45, '2026-02-10 14:12:00', '2026-02-10 14:11:00');
INSERT INTO invoices (id, order_id, invoice_number, amount, status, invoiced_at) VALUES
(9071, 9071, 'FAC-A-000907', 54.45, 'issued', '2026-02-10 14:05:00'),
(9072, 9072, 'FAC-A-000907', 54.45, 'issued', '2026-02-10 14:15:00'),
(9073, 9073, 'FAC-A-000908', 72.60, 'issued', '2026-02-10 14:25:00');

-- [SQL-QA-08] Clientes con email duplicado (case-insensitive) y formato inválido
INSERT INTO customers (id, full_name, email, country, created_at) VALUES
(9081, 'Lucía Méndez Duplicada', 'LUCIA.MENDEZ@EMAIL.COM', 'AR', '2026-02-10 15:00:00'),
(9082, 'Usuario Email Inválido', 'usuario-sin-arroba.com', 'AR', '2026-02-10 15:05:00');

-- [SQL-QA-09] Fechas ilógicas: paid_at < orders.created_at y invoiced_at < orders.created_at
INSERT INTO orders (id, customer_id, status, subtotal, tax, total, currency, created_at) VALUES
(909, 4, 'paid', 100.00, 21.00, 121.00, 'USD', '2026-02-10 16:00:00');
INSERT INTO order_items (id, order_id, product_id, quantity, unit_price) VALUES
(9091, 909, 1, 1, 100.00);
INSERT INTO payments (id, order_id, provider, status, amount, paid_at, created_at) VALUES
(9091, 909, 'mercadopago', 'approved', 121.00, '2026-02-09 10:00:00', '2026-02-10 16:01:00');
INSERT INTO invoices (id, order_id, invoice_number, amount, status, invoiced_at) VALUES
(9091, 909, 'FAC-A-000909', 121.00, 'issued', '2026-02-08 09:30:00');

-- [SQL-QA-10] Precios o cantidades inválidas (unit_price <= 0 o quantity <= 0)
INSERT INTO products (id, sku, name, category, unit_price, stock, active, created_at) VALUES
(910, 'SKU-DEF-10', 'Cable HDMI Sin Precio', 'Accesorios', 0.00, 15, 1, '2026-02-10 17:00:00');
INSERT INTO orders (id, customer_id, status, subtotal, tax, total, currency, created_at) VALUES
(910, 5, 'pending', 0.00, 0.00, 0.00, 'USD', '2026-02-10 17:05:00');
INSERT INTO order_items (id, order_id, product_id, quantity, unit_price) VALUES
(9101, 910, 1, 0, 120.00),
(9102, 910, 2, 1,   0.00);

-- [SQL-QA-11] Pedido completado sin ítems asociados
INSERT INTO orders (id, customer_id, status, subtotal, tax, total, currency, created_at) VALUES
(911, 6, 'completed', 0.00, 0.00, 0.00, 'USD', '2026-02-10 18:00:00');

-- [SQL-QA-12] Monto del pago aprobado distinto al total del pedido (200.00 != 242.00)
INSERT INTO orders (id, customer_id, status, subtotal, tax, total, currency, created_at) VALUES
(912, 1, 'paid', 200.00, 42.00, 242.00, 'USD', '2026-02-10 19:00:00');
INSERT INTO order_items (id, order_id, product_id, quantity, unit_price) VALUES
(9121, 912, 1, 2, 100.00);
INSERT INTO payments (id, order_id, provider, status, amount, paid_at, created_at) VALUES
(9121, 912, 'stripe', 'approved', 200.00, '2026-02-10 19:03:00', '2026-02-10 19:01:00');
