import http from 'k6/http';
import { check, sleep } from 'k6';
import { Trend } from 'k6/metrics';

// =============================================================================
// k6 Load Test — Perfil de carga gradual (ramp-up / steady / ramp-down)
// Diseñado para entornos de staging / pre-producción para validar estabilidad
// bajo tráfico sostenido esperado.
//
// Ejecución:
//   BASE_URL=http://127.0.0.1:4010 k6 run k6/load.js
// =============================================================================

const BASE_URL = __ENV.BASE_URL || 'http://127.0.0.1:4010';
const checkoutDuration = new Trend('checkout_duration', true);

export const options = {
  stages: [
    { duration: '30s', target: 15 }, // Ramp-up inicial hacia carga normal
    { duration: '1m', target: 15 },  // Meseta sostenida (steady state)
    { duration: '30s', target: 30 }, // Escalado a hora pico habitual
    { duration: '1m', target: 30 },  // Meseta en tráfico pico
    { duration: '30s', target: 0 },  // Ramp-down controlado
  ],
  thresholds: {
    http_req_failed: ['rate<0.01'],           // < 1% de errores HTTP
    http_req_duration: ['p(95)<500', 'p(99)<900'],
    checks: ['rate>0.99'],
    checkout_duration: ['p(95)<600'],
  },
};

export default function () {
  const listRes = http.get(`${BASE_URL}/api/products`, {
    tags: { endpoint: 'products_list' },
  });
  check(listRes, {
    'GET /api/products -> 200': (r) => r.status === 200,
    'GET /api/products retorna catálogo': (r) => Array.isArray(r.json('items')),
  });

  const productId = ((__VU + __ITER) % 6) + 1;
  const detailRes = http.get(`${BASE_URL}/api/products/${productId}`, {
    tags: { endpoint: 'product_detail' },
  });
  check(detailRes, {
    'GET /api/products/:id -> 200': (r) => r.status === 200,
    'producto coincide con ID solicitado': (r) => r.json('id') === productId,
  });

  // Simula que ~40% de los usuarios que navegan completan una compra
  if (__ITER % 5 < 2) {
    const payload = JSON.stringify({
      customerId: (__VU % 6) + 1,
      items: [{ productId, quantity: ((__ITER % 3) + 1) }],
    });

    const checkoutRes = http.post(`${BASE_URL}/api/checkout`, payload, {
      headers: { 'Content-Type': 'application/json' },
      tags: { endpoint: 'checkout' },
    });
    checkoutDuration.add(checkoutRes.timings.duration);

    check(checkoutRes, {
      'POST /api/checkout -> 201': (r) => r.status === 201,
      'checkout total consistente': (r) =>
        Math.abs(r.json('subtotal') + r.json('tax') - r.json('total')) <= 0.01,
    });
  }

  sleep(0.5);
}
