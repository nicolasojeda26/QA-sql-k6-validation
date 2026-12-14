-- =============================================================================
-- Schema: E-Commerce Relational Model for SQL Data Integrity QA
-- Autor: Nicolás Ojeda
-- Motor: SQLite (sql.js / WASM) — sintaxis ANSI compatible con PostgreSQL / SQL Server
--
-- Nota de diseño QA:
-- Este esquema modela un snapshot de base de datos de producción / staging
-- (por ejemplo, luego de una migración, carga ETL o sincronización entre
-- microservicios), donde las restricciones de integridad referencial o CHECKs
-- pueden no estar aplicadas a nivel DDL. Las 12 reglas en sql-qa/queries/
-- actúan como capa automatizada de auditoría de calidad de datos.
-- =============================================================================

PRAGMA foreign_keys = OFF;

DROP TABLE IF EXISTS invoices;
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
    id          INTEGER PRIMARY KEY,
    full_name   TEXT    NOT NULL,
    email       TEXT    NOT NULL,
    country     TEXT    NOT NULL DEFAULT 'AR',
    created_at  TEXT    NOT NULL -- ISO-8601: YYYY-MM-DD HH:MM:SS
);

CREATE TABLE products (
    id          INTEGER PRIMARY KEY,
    sku         TEXT    NOT NULL,
    name        TEXT    NOT NULL,
    category    TEXT    NOT NULL,
    unit_price  REAL    NOT NULL,
    stock       INTEGER NOT NULL,
    active      INTEGER NOT NULL DEFAULT 1,
    created_at  TEXT    NOT NULL
);

CREATE TABLE orders (
    id          INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL,
    status      TEXT    NOT NULL, -- pending | paid | shipped | completed | cancelled
    subtotal    REAL    NOT NULL,
    tax         REAL    NOT NULL,
    total       REAL    NOT NULL,
    currency    TEXT    NOT NULL DEFAULT 'USD',
    created_at  TEXT    NOT NULL
);

CREATE TABLE order_items (
    id          INTEGER PRIMARY KEY,
    order_id    INTEGER NOT NULL,
    product_id  INTEGER NOT NULL,
    quantity    INTEGER NOT NULL,
    unit_price  REAL    NOT NULL
);

CREATE TABLE payments (
    id          INTEGER PRIMARY KEY,
    order_id    INTEGER NOT NULL,
    provider    TEXT    NOT NULL, -- mercadopago | stripe | bank_transfer
    status      TEXT    NOT NULL, -- approved | pending | declined | refunded
    amount      REAL    NOT NULL,
    paid_at     TEXT,             -- NULL si aún no fue aprobado
    created_at  TEXT    NOT NULL
);

CREATE TABLE invoices (
    id              INTEGER PRIMARY KEY,
    order_id        INTEGER NOT NULL,
    invoice_number  TEXT    NOT NULL,
    amount          REAL    NOT NULL,
    status          TEXT    NOT NULL DEFAULT 'issued', -- issued | voided
    invoiced_at     TEXT    NOT NULL
);

CREATE INDEX idx_orders_customer_id     ON orders(customer_id);
CREATE INDEX idx_orders_status          ON orders(status);
CREATE INDEX idx_order_items_order_id   ON order_items(order_id);
CREATE INDEX idx_order_items_product_id ON order_items(product_id);
CREATE INDEX idx_payments_order_id      ON payments(order_id);
CREATE INDEX idx_invoices_order_id      ON invoices(order_id);
