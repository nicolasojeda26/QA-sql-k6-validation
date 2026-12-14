-- =============================================================================
-- Dataset limpio (seed-clean.sql)
-- Todos los registros cumplen las 12 reglas de integridad de datos (0 violaciones).
-- IVA aplicado: 21% redondeado a 2 decimales.
-- =============================================================================

-- Clientes (6 clientes con emails únicos y válidos)
INSERT INTO customers (id, full_name, email, country, created_at) VALUES
(1, 'Lucía Méndez',     'lucia.mendez@email.com',       'AR', '2026-01-10 09:15:00'),
(2, 'Martín Pereyra',   'martin.pereyra@empresa.com.ar','AR', '2026-01-12 11:30:00'),
(3, 'Sofía Herrera',    'sofia.herrera@shopmail.io',    'UY', '2026-01-15 14:20:00'),
(4, 'Diego Morales',    'diego.morales@techcorp.com',   'CL', '2026-01-18 16:45:00'),
(5, 'Valentina Rojas',  'valen.rojas+qa@gmail.com',     'AR', '2026-01-20 10:05:00'),
(6, 'Federico Castro',  'f.castro@consultora.net',      'MX', '2026-01-22 18:00:00');

-- Productos (6 productos con precios > 0 y stock >= 0)
INSERT INTO products (id, sku, name, category, unit_price, stock, active, created_at) VALUES
(1, 'SKU-KB-001',  'Teclado Mecánico TKL',       'Periféricos',  120.00, 35, 1, '2026-01-05 08:00:00'),
(2, 'SKU-MS-002',  'Mouse Inalámbrico Pro',      'Periféricos',   65.50, 50, 1, '2026-01-05 08:05:00'),
(3, 'SKU-MN-003',  'Monitor 27" IPS QHD',        'Monitores',    340.00, 12, 1, '2026-01-05 08:10:00'),
(4, 'SKU-HD-004',  'Auriculares Noise Cancel',   'Audio',        180.00, 20, 1, '2026-01-05 08:15:00'),
(5, 'SKU-HB-005',  'Hub USB-C 8 en 1',           'Accesorios',    45.00, 80, 1, '2026-01-05 08:20:00'),
(6, 'SKU-ST-006',  'Soporte Ergonómico Laptop',  'Accesorios',    35.00,  0, 1, '2026-01-05 08:25:00');

-- Pedidos (6 pedidos en distintos estados válidos, con totales consistentes)
-- Pedido 1: paid       -> 1*120.00 + 2*65.50 = 251.00 | tax = 52.71 | total = 303.71
-- Pedido 2: completed  -> 1*340.00           = 340.00 | tax = 71.40 | total = 411.40
-- Pedido 3: shipped    -> 1*180.00 + 1*45.00 = 225.00 | tax = 47.25 | total = 272.25
-- Pedido 4: pending    -> 2*45.00            =  90.00 | tax = 18.90 | total = 108.90
-- Pedido 5: cancelled  -> 1*120.00           = 120.00 | tax = 25.20 | total = 145.20
-- Pedido 6: paid       -> 3*35.00            = 105.00 | tax = 22.05 | total = 127.05
INSERT INTO orders (id, customer_id, status, subtotal, tax, total, currency, created_at) VALUES
(1, 1, 'paid',      251.00, 52.71, 303.71, 'USD', '2026-02-01 10:00:00'),
(2, 2, 'completed', 340.00, 71.40, 411.40, 'USD', '2026-02-02 12:30:00'),
(3, 3, 'shipped',   225.00, 47.25, 272.25, 'USD', '2026-02-03 15:10:00'),
(4, 4, 'pending',    90.00, 18.90, 108.90, 'USD', '2026-02-04 09:45:00'),
(5, 5, 'cancelled', 120.00, 25.20, 145.20, 'USD', '2026-02-05 11:20:00'),
(6, 6, 'paid',      105.00, 22.05, 127.05, 'USD', '2026-02-06 17:00:00');

-- Ítems de pedido
INSERT INTO order_items (id, order_id, product_id, quantity, unit_price) VALUES
(1, 1, 1, 1, 120.00),
(2, 1, 2, 2,  65.50),
(3, 2, 3, 1, 340.00),
(4, 3, 4, 1, 180.00),
(5, 3, 5, 1,  45.00),
(6, 4, 5, 2,  45.00),
(7, 5, 1, 1, 120.00),
(8, 6, 6, 3,  35.00);

-- Pagos (aprobados con monto exacto y fechas posteriores a orders.created_at)
-- Pedido 1 tuvo un intento rechazado y luego un pago aprobado válido.
INSERT INTO payments (id, order_id, provider, status, amount, paid_at, created_at) VALUES
(1, 1, 'mercadopago',   'declined', 303.71, NULL,                  '2026-02-01 10:02:00'),
(2, 1, 'mercadopago',   'approved', 303.71, '2026-02-01 10:05:00', '2026-02-01 10:04:00'),
(3, 2, 'stripe',        'approved', 411.40, '2026-02-02 12:35:00', '2026-02-02 12:31:00'),
(4, 3, 'stripe',        'approved', 272.25, '2026-02-03 15:18:00', '2026-02-03 15:12:00'),
(5, 4, 'bank_transfer', 'pending',  108.90, NULL,                  '2026-02-04 09:50:00'),
(6, 5, 'mercadopago',   'refunded', 145.20, NULL,                  '2026-02-05 11:25:00'),
(7, 6, 'mercadopago',   'approved', 127.05, '2026-02-06 17:04:00', '2026-02-06 17:01:00');

-- Facturas (números únicos, solo para pedidos válidos, fechas >= created_at)
INSERT INTO invoices (id, order_id, invoice_number, amount, status, invoiced_at) VALUES
(1, 1, 'FAC-A-000101', 303.71, 'issued', '2026-02-01 10:10:00'),
(2, 2, 'FAC-A-000102', 411.40, 'issued', '2026-02-02 12:40:00'),
(3, 3, 'FAC-A-000103', 272.25, 'issued', '2026-02-03 15:25:00'),
(4, 6, 'FAC-A-000104', 127.05, 'issued', '2026-02-06 17:10:00');
