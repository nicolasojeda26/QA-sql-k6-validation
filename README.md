# QA-sql-k6-validation

[![SQL Data Integrity & k6 Performance CI](https://github.com/nicolasojeda26/QA-sql-k6-validation/actions/workflows/sql-k6-qa.yml/badge.svg)](https://github.com/nicolasojeda26/QA-sql-k6-validation/actions/workflows/sql-k6-qa.yml)

Suite automatizada de **Validación de Integridad de Datos en SQL** y **Pruebas de Rendimiento/Carga con k6**, diseñada con mentalidad **Dev-to-QA** para detectar defectos críticos de negocio en base de datos y validar SLAs de API dentro de un pipeline de CI/CD real en GitHub Actions.

**Autor:** Nicolás Ojeda — *QA Tester Manual & QA Automation Jr* (con 2 años de experiencia previa en SQL Server, PostgreSQL y sistemas productivos).

---

## ¿Por qué este proyecto? (Enfoque Dev-to-QA)

En sistemas productivos de e-commerce y facturación, los bugs más costosos rara vez rompen un botón en la UI: ocurren **silenciosamente en la base de datos o bajo concurrencia** (dobles cobros por falta de idempotencia, stock negativo por condiciones de carrera, subtotales desfasados de los ítems, facturas emitidas para pedidos cancelados o degradación de latencia en checkout).

Este repositorio demuestra cómo automatizar ambos frentes de forma portable, rápida y 100% verificable en CI:

1. **SQL Data Integrity QA (`sql-qa/` + `tests/`):**
   - Modelo relacional de e-commerce (`customers`, `products`, `orders`, `order_items`, `payments`, `invoices`) ejecutado en memoria con **`sql.js`** (SQLite WASM, cero compilación nativa, funciona igual en Windows y Linux).
   - **12 reglas de auditoría SQL reutilizables** (`SQL-QA-01` a `SQL-QA-12`) en SQL ANSI legible y portable a PostgreSQL / SQL Server.
   - **24 pruebas automatizadas (Mutation Testing de reglas SQL):**
     - 12 tests sobre `seed-clean.sql` → garantizan **0 falsos positivos**.
     - 12 tests sobre `seed-defects.sql` → garantizan **0 falsos negativos** verificando que cada regla atrapa exactamente las anomalías inyectadas.
2. **Performance & Load Testing con k6 (`k6/` + `mock-server/`):**
   - **Smoke (`k6/smoke.js`)**, **Load (`k6/load.js`)** y **Stress (`k6/stress.js`)** con thresholds SLA claros (`http_req_failed`, `p(95)`, `checks`) y validación de contrato + integridad matemática en `/api/checkout`.
   - Servidor mock nativo en Node.js (`mock-server/server.mjs`, sin dependencias externas) para ejecutar el smoke test en CI de forma 100% determinística, además de soportar cualquier `BASE_URL` de staging.
3. **Documentación QA en español (`docs/`):** plan de pruebas, catálogo de reglas SQL con impacto de negocio/remediación y reporte real de k6.

---

## Estructura del Repositorio

```text
QA-sql-k6-validation/
├── .github/workflows/
│   └── sql-k6-qa.yml                # CI: Job 1 (24 tests SQL) + Job 2 (k6 smoke + artifact)
├── docs/
│   ├── test-plan-data-perf.md       # Plan de pruebas de integridad de datos y performance
│   ├── sql-qa-catalog.md            # Catálogo de las 12 reglas SQL (severidad, impacto, remediación)
│   └── k6-report-example.md         # Reporte con resultados reales del smoke test en CI
├── k6/
│   ├── smoke.js                     # 5 VUs / 12s — gate rápido en CI con thresholds SLA
│   ├── load.js                      # Ramp-up gradual (15 → 30 VUs) listo para staging
│   └── stress.js                    # Escalado agresivo (hasta 120 VUs) para detectar saturación
├── mock-server/
│   └── server.mjs                   # API HTTP nativa Node (/health, /api/products, /api/checkout)
├── sql-qa/
│   ├── schema.sql                   # Esquema relacional e-commerce (6 tablas)
│   ├── seed-clean.sql               # Dataset consistente (0 violaciones)
│   ├── seed-defects.sql             # Dataset con defectos realistas de producción
│   ├── runner.mjs                   # Motor ejecutor con sql.js + CLI de auditoría
│   └── queries/                     # 12 consultas SQL-QA-01..12 independientes y comentadas
└── tests/
    └── sql-integrity.test.mjs       # 24 tests automatizados con node:test
```

---

## Inicio Rápido (2 minutos)

### Requisitos
- **Node.js 20+** (probado en Node 22 y 24)
- **[k6](https://k6.io/docs/get-started/installation/)** *(opcional localmente; se instala automáticamente en GitHub Actions)*

### 1. Instalar dependencias y correr la suite SQL (24 tests)

```bash
npm ci
npm run test:sql
```

También podés correr el auditor CLI para inspeccionar el resumen por consola:

```bash
npm run audit:sql               # Dataset limpio (0 violaciones)
npm run audit:sql -- --defects  # Dataset con defectos inyectados (20 violaciones en 12 reglas)
```

### 2. Correr el Mock API y las pruebas de rendimiento con k6

```bash
# Terminal 1: levantar el servidor local en http://127.0.0.1:4010
npm run start:mock

# Terminal 2: ejecutar smoke / load / stress
npm run test:k6:smoke
npm run test:k6:load
npm run test:k6:stress

# O apuntar a cualquier entorno (ej. staging):
BASE_URL=https://staging.tu-api.com k6 run k6/load.js
```

---

## Cobertura de las 12 Reglas SQL (`SQL-QA-01` a `SQL-QA-12`)

| ID | Validación | Severidad |
| :--- | :--- | :--- |
| `SQL-QA-01` | Stock negativo en productos (`stock < 0`) | Alta |
| `SQL-QA-02` | Ítems de pedido huérfanos (sin pedido o sin producto) | Crítica |
| `SQL-QA-03` | Discrepancia de totales (`ABS((subtotal + tax) - total) > 0.01`) | Crítica |
| `SQL-QA-04` | Subtotal de pedido distinto a suma de `quantity * unit_price` | Crítica |
| `SQL-QA-05` | Pedidos `paid` sin registro de pago `approved` | Crítica |
| `SQL-QA-06` | Pagos aprobados duplicados para un mismo pedido | Crítica |
| `SQL-QA-07` | Facturas con número duplicado o emitidas en pedidos cancelados | Alta |
| `SQL-QA-08` | Clientes con emails duplicados (case-insensitive) o formato inválido | Media |
| `SQL-QA-09` | Fechas ilógicas (`paid_at < created_at` o `invoiced_at < created_at`) | Media |
| `SQL-QA-10` | Precios o cantidades inválidas (`unit_price <= 0` o `quantity <= 0`) | Alta |
| `SQL-QA-11` | Pedidos completados (`paid`/`shipped`/`completed`) sin ítems | Alta |
| `SQL-QA-12` | Monto del pago aprobado distinto al `total` del pedido | Crítica |

Ver detalle completo de impacto de negocio y remediaciones en [`docs/sql-qa-catalog.md`](docs/sql-qa-catalog.md).

---

## CI/CD en GitHub Actions

El workflow [`.github/workflows/sql-k6-qa.yml`](.github/workflows/sql-k6-qa.yml) ejecuta dos jobs independientes en cada `push` a `main`, `pull_request` y `workflow_dispatch`:

- **`sql-integrity`:** instala dependencias con `npm ci` y ejecuta `npm run test:sql` (24/24 tests).
- **`k6-smoke`:** levanta `mock-server/server.mjs`, verifica `/health`, ejecuta `k6 run --summary-export=k6-summary.json k6/smoke.js` y publica `k6-summary.json` como artifact descargable.

---

## Autor

**Nicolás Ojeda**  
QA Tester Manual & QA Automation Jr — SQL · API Testing · Performance (k6) · CI/CD  
GitHub: [@nicolasojeda26](https://github.com/nicolasojeda26)
