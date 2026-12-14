# Reporte de Performance — k6 Smoke Test (`k6/smoke.js`)

Este documento registra la plantilla y los resultados reales de ejecución de `k6/smoke.js` contra la API de e-commerce (`mock-server/server.mjs`) en el pipeline de GitHub Actions CI.

> **Nota:** Los valores exactos se actualizan directamente desde el artifact `k6-summary.json` generado por el job `k6-smoke` en CI.

---

## 1. Configuración de la Ejecución

- **Script:** [`k6/smoke.js`](../k6/smoke.js)
- **Target (`BASE_URL`):** `http://127.0.0.1:4010`
- **Entorno:** GitHub Actions (`ubuntu-latest`)
- **Perfil de carga:** `5 VUs` durante `12s`
- **Flujo por iteración:**
  1. `GET /health`
  2. `GET /api/products`
  3. `GET /api/products/:id`
  4. `POST /api/checkout` (incluye validación de integridad `subtotal + tax == total`)

---

## 2. Resumen de Métricas Clave

| Métrica | SLA / Threshold | Resultado Real (CI) | Estado |
| :--- | :--- | :--- | :--- |
| **Tasa de error (`http_req_failed`)** | `< 1.00%` | `Pendiente de actualizar con CI` | — |
| **Latencia `p(50)` / mediana (`http_req_duration`)** | Referencia | `Pendiente de actualizar con CI` | — |
| **Latencia `p(95)` (`http_req_duration`)** | `< 500 ms` | `Pendiente de actualizar con CI` | — |
| **Latencia `p(95)` en Checkout (`endpoint:checkout`)** | `< 500 ms` | `Pendiente de actualizar con CI` | — |
| **Throughput (`http_reqs` / RPS)** | Referencia | `Pendiente de actualizar con CI` | — |
| **Tasa de checks funcionales (`checks`)** | `> 99.00%` | `Pendiente de actualizar con CI` | — |

---

## 3. Interpretación QA

- **Disponibilidad y estabilidad:** se valida que no existan respuestas 5xx ni timeouts bajo concurrencia básica.
- **Integridad funcional bajo carga:** además de latencia, cada `POST /api/checkout` verifica que el contrato JSON sea válido y que los importes calculados cumplan `ABS((subtotal + tax) - total) <= 0.01`, uniendo el criterio de QA de datos con las pruebas de rendimiento.
- **Evidencia exportable:** cada ejecución en CI genera y adjunta `k6-summary.json` como artifact para trazabilidad histórica y comparación de regresiones entre commits.

---

## 4. Cómo Reproducir Localmente

```bash
# Terminal 1: levantar el servidor local determinístico
npm run start:mock

# Terminal 2: ejecutar smoke test con exportación de resumen
npm run test:k6:smoke

# O contra un entorno externo (ej. staging):
BASE_URL=https://staging.mi-api.com k6 run k6/smoke.js
```
