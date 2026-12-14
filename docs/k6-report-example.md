# Reporte de Performance — k6 Smoke Test (`k6/smoke.js`)

Este documento presenta los resultados reales obtenidos al ejecutar `k6/smoke.js` contra la API de e-commerce (`mock-server/server.mjs`) dentro del pipeline de **GitHub Actions CI** (exportados automáticamente en el artifact `k6-summary.json`).

---

## 1. Configuración de la Ejecución

- **Script:** [`k6/smoke.js`](../k6/smoke.js)
- **Target (`BASE_URL`):** `http://127.0.0.1:4010`
- **Entorno:** GitHub Actions (`ubuntu-latest`, Node.js 22, k6 via `grafana/setup-k6-action@v1`)
- **Run de referencia CI:** [`#49339235211`](https://github.com/nicolasojeda26/QA-sql-k6-validation/actions/runs/49339235211)
- **Perfil de carga:** `5 VUs` constantes durante `12s`
- **Flujo por iteración:**
  1. `GET /health`
  2. `GET /api/products`
  3. `GET /api/products/:id`
  4. `POST /api/checkout` (incluye validación de contrato JSON e integridad `subtotal + tax == total`)

---

## 2. Resumen de Métricas Reales (CI)

| Métrica | SLA / Threshold | Resultado Real (CI) | Estado |
| :--- | :--- | :--- | :--- |
| **Tasa de error (`http_req_failed`)** | `< 1.00%` | **0.00%** (`0 / 680`) | PASS |
| **Latencia `p(50)` / mediana (`http_req_duration`)** | Referencia | **15.25 ms** (`avg: 14.61 ms`) | PASS |
| **Latencia `p(90)` (`http_req_duration`)** | Referencia | **27.94 ms** | PASS |
| **Latencia `p(95)` (`http_req_duration`)** | `< 500 ms` | **29.08 ms** (`max: 32.96 ms`) | PASS |
| **Latencia `p(95)` en Checkout (`endpoint:checkout`)** | `< 500 ms` | **29.67 ms** (`p(50): 18.94 ms`) | PASS |
| **Throughput (`http_reqs`)** | Referencia | **55.30 req/s** (`680` requests / `170` iteraciones) | PASS |
| **Tasa de checks funcionales (`checks`)** | `> 99.00%` | **100.00%** (`1,530 / 1,530` checks) | PASS |

---

## 3. Desglose de Checks Funcionales (1,530 / 1,530 PASS)

| Check | Exitosos | Fallidos |
| :--- | :---: | :---: |
| `GET /health retorna 200` | 170 | 0 |
| `GET /health reporta status ok` | 170 | 0 |
| `GET /api/products retorna 200` | 170 | 0 |
| `GET /api/products incluye array items no vacío` | 170 | 0 |
| `GET /api/products/:id retorna 200` | 170 | 0 |
| `GET /api/products/:id contiene id, sku y unitPrice > 0` | 170 | 0 |
| `POST /api/checkout retorna 201` | 170 | 0 |
| `POST /api/checkout devuelve orderId y status paid` | 170 | 0 |
| `POST /api/checkout mantiene integridad subtotal + tax == total` | 170 | 0 |

---

## 4. Conclusión QA

- **Cumplimiento de SLA:** todos los thresholds definidos en `k6/smoke.js` pasaron con amplio margen (`p(95)` global de `29.08 ms` frente a un límite de `500 ms`, y `0.00%` de tasa de error).
- **Integridad funcional bajo carga:** el 100% de las 170 transacciones de checkout devolvieron contratos JSON válidos y montos consistentes (`ABS((subtotal + tax) - total) <= 0.01`).
- **Trazabilidad en CI:** cada ejecución del workflow publica el archivo `k6-summary.json` como artifact (`k6-smoke-summary`) por 14 días para comparar regresiones entre commits.

---

## 5. Cómo Reproducir Localmente

```bash
# Terminal 1: levantar el servidor local determinístico
npm run start:mock

# Terminal 2: ejecutar smoke test con exportación de resumen
npm run test:k6:smoke

# O contra un entorno externo (ej. staging):
BASE_URL=https://staging.mi-api.com k6 run k6/smoke.js
```
