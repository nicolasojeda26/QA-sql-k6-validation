import http from 'k6/http';
import { check, sleep } from 'k6';
import { Trend } from 'k6/metrics';

// =============================================================================
// k6 Stress Test — Escalado agresivo para detectar punto de degradación y
// capacidad límite (breaking point) + verificación de recuperación.
//
// Ejecución:
//   BASE_URL=http://127.0.0.1:4010 k6 run k6/stress.js
// =============================================================================

const BASE_URL = __ENV.BASE_URL || 'http://127.0.0.1:4010';
const checkoutDuration = new Trend('checkout_duration', true);

export const options = {
  stages: [
    { duration: '30s', target: 20 },  // Carga base
    { duration: '45s', target: 50 },  // Carga alta
    { duration: '45s', target: 80 },  // Zona de estrés
    { duration: '45s', target: 120 }, // Pico extremo (identificar saturación)
    { duration: '30s', target: 0 },   // Recuperación (cool-down)
  ],
  thresholds: {
    http_req_failed: ['rate<0.05'],            // Tolerancia de estrés: < 5% errores
    http_req_duration: ['p(95)<1200'],         // Degradación controlada bajo estrés
    checks: ['rate>0.95'],
    checkout_duration: ['p(95)<1500'],
  },
};

export default function () {
  const productId = ((__VU + __ITER) % 6) + 1;

  const listRes = http.get(`${BASE_URL}/api/products`, {
    tags: { endpoint: 'products_list' },
  });
  check(listRes, {
    'GET /api/products -> 200': (r) => r.status === 200,
  });

  const detailRes = http.get(`${BASE_URL}/api/products/${productId}`, {
    tags: { endpoint: 'product_detail' },
  });
  check(detailRes, {
    'GET /api/products/:id -> 200': (r) => r.status === 200,
  });

  const payload = JSON.stringify({
    customerId: (__VU % 6) + 1,
    items: [
      { productId, quantity: 1 },
      { productId: ((productId % 6) + 1), quantity: 1 },
    ],
  });

  const checkoutRes = http.post(`${BASE_URL}/api/checkout`, payload, {
    headers: { 'Content-Type': 'application/json' },
    tags: { endpoint: 'checkout' },
  });
  checkoutDuration.add(checkoutRes.timings.duration);

  check(checkoutRes, {
    'POST /api/checkout -> 201': (r) => r.status === 201,
    'POST /api/checkout retorna orderId': (r) => typeof r.json('orderId') === 'string',
  });

  sleep(0.2);
}
