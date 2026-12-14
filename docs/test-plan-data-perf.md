# Plan de Pruebas — Integridad de Datos SQL & Performance API (k6)

**Proyecto:** `QA-sql-k6-validation`  
**Autor:** Nicolás Ojeda — QA Tester Manual & QA Automation Jr  
**Alcance:** Dominio relacional de E-Commerce (catálogo, pedidos, pagos, facturación) y endpoints críticos de API.

---

## 1. Objetivo

Establecer una estrategia automatizada y repetible de aseguramiento de calidad que cubra dos capas frecuentemente desatendidas en pruebas únicamente de UI:

1. **Integridad de Datos en Base de Datos (SQL QA):** detectar inconsistencias silenciosas de negocio, financieras, contables y referenciales que surgen por bugs en transacciones, condiciones de carrera, migraciones o cargas ETL.
2. **Rendimiento, Estabilidad y Capacidad de API (Performance QA con k6):** validar contratos JSON, consistencia matemática en respuestas y cumplimiento de SLAs bajo tráfico concurrente (smoke, load y stress).

---

## 2. Alcance de Pruebas

### En alcance (In-Scope)
- **Modelo de datos (`sql-qa/`):** tablas `customers`, `products`, `orders`, `order_items`, `payments` e `invoices`.
- **12 reglas de auditoría SQL (`SQL-QA-01` a `SQL-QA-12`):** inventario, integridad referencial, totales financieros, pagos duplicados o faltantes, facturación, calidad de clientes y coherencia temporal.
- **Mutation Testing de las reglas SQL:** verificación automatizada de **0 falsos positivos** (sobre `seed-clean.sql`) y **0 falsos negativos** (sobre `seed-defects.sql`).
- **Endpoints API (`mock-server/` y `k6/`):**
  - `GET /health`
  - `GET /api/products`
  - `GET /api/products/:id`
  - `POST /api/checkout`
- **Integración Continua (GitHub Actions):** ejecución obligatoria en cada `push` a `main`, `pull_request` y disparo manual (`workflow_dispatch`).

### Fuera de alcance (Out-of-Scope)
- Pruebas E2E de interfaz gráfica (UI/Playwright).
- Pruebas de seguridad / pentesting (OWASP).
- Pruebas de infraestructura productiva (failover de nodos de base de datos o balanceadores externos).

---

## 3. Estrategia de Pruebas

### 3.1 Estrategia SQL Data Integrity (Shift-Left & Mutation Testing)
- Las consultas se escriben en SQL ANSI estándar (portables a PostgreSQL, SQL Server y SQLite).
- Se ejecutan en memoria mediante `sql.js` (SQLite WASM), eliminando dependencias nativas y garantizando ejecuciones determinísticas en < 1 segundo tanto en Windows como en Linux CI.
- **Doble validación por regla (24 tests totales):**
  1. **Control positivo (`seed-clean.sql`):** cada regla debe devolver exactamente `0` violaciones.
  2. **Mutation check (`seed-defects.sql`):** cada regla debe identificar con exactitud los registros defectuosos inyectados, garantizando que una consulta mal escrita nunca pase "en verde por accidente".

### 3.2 Estrategia de Performance con k6

| Perfil | Archivo | Usuarios Virtuales (VUs) | Duración | Propósito |
| :--- | :--- | :--- | :--- | :--- |
| **Smoke** | `k6/smoke.js` | 5 VUs constantes | 12s | Gate rápido en CI: disponibilidad, contrato JSON y SLA base |
| **Load** | `k6/load.js` | Ramp-up 15 → 30 VUs → 0 | 3m 30s | Estabilidad en tráfico normal y pico esperado en staging |
| **Stress** | `k6/stress.js` | Ramp-up 20 → 50 → 80 → 120 → 0 | 3m 15s | Detección de punto de saturación y capacidad de recuperación |

Todos los scripts aceptan `BASE_URL` por variable de entorno (por defecto `http://127.0.0.1:4010` apuntando al mock server local determinístico).

---

## 4. Criterios de Aceptación y SLAs

### Criterios de Integridad de Datos (SQL)
- **Bloqueante en CI:** 100% de las 24 pruebas (12 clean + 12 defect detection) deben finalizar en estado `PASS`.
- **En auditorías de staging/producción:**
  - `0` violaciones permitidas en reglas de severidad **Crítica** (bloquea release).
  - Violaciones de severidad **Alta** requieren análisis de causa raíz y ticket de remediación antes de release.
  - Violaciones de severidad **Media** se documentan y planifican en sprint de saneamiento de datos.

### SLAs de Performance (k6)

| Métrica | Smoke (`k6/smoke.js`) | Load (`k6/load.js`) | Stress (`k6/stress.js`) |
| :--- | :--- | :--- | :--- |
| **Tasa de error (`http_req_failed`)** | `< 1%` | `< 1%` | `< 5%` |
| **Latencia `p(95)` global** | `< 500 ms` | `< 500 ms` | `< 1200 ms` |
| **Latencia `p(99)` global** | — | `< 900 ms` | — |
| **Latencia `p(95)` en `/api/checkout`** | `< 500 ms` | `< 600 ms` | `< 1500 ms` |
| **Tasa de checks funcionales (`checks`)** | `> 99%` | `> 99%` | `> 95%` |

---

## 5. Entregables y Evidencias

- Catálogo detallado de las 12 reglas SQL: [`docs/sql-qa-catalog.md`](./sql-qa-catalog.md)
- Reporte de ejecución real de k6 Smoke: [`docs/k6-report-example.md`](./k6-report-example.md)
- Pipeline automatizado en GitHub Actions: [`.github/workflows/sql-k6-qa.yml`](../.github/workflows/sql-k6-qa.yml) (incluye artifact descargable `k6-summary.json`).
