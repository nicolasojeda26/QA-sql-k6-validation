import http from 'k6/http';
import { check, sleep } from 'k6';
import { Trend } from 'k6/metrics';

// =============================================================================
// k6 Smoke Test — Validación rápida de disponibilidad, contrato JSON y SLA base
// Ejecución local / CI:
//   k6 run --summary-export=k6-summary.json k6/smoke.js
//   BASE_URL=https://staging.example.com k6 run k6/smoke.js
// =============================================================================

const BASE_URL = __ENV.BASE_URL || 'http://127.0.0.1:4010';
const checkoutDuration = new Trend('checkout_duration', true);

export const options = {
  vus: 5,
  duration: '12s',
  thresholds: {
    http_req_failed: ['rate<0.01'],
    http_req_duration: ['p(95)<500'],
    checks: ['rate>0.99'],
    'http_req_duration{endpoint:checkout}': ['p(95)<500'],
  },
};

export default function () {
  // 1. Healthcheck del servicio
  const healthRes = http.get(`${BASE_URL}/health`, {
    tags: { endpoint: 'health' },
  });
  check(healthRes, {
    'GET /health retorna 200': (r) => r.status === 200,
    'GET /health reporta status ok': (r) => r.json('status') === 'ok',
  });

  // 2. Listado de catálogo de productos
  const listRes = http.get(`${BASE_URL}/api/products`, {
    tags: { endpoint: 'products_list' },
  });
  const listOk = check(listRes, {
    'GET /api/products retorna 200': (r) => r.status === 200,
    'GET /api/products incluye array items no vacío': (r) => {
      const items = r.json('items');
      return Array.isArray(items) && items.length > 0;
    },
  });

  // 3. Detalle de un producto específico
  const productId = listOk ? listRes.json('items.0.id') : 1;
  const detailRes = http.get(`${BASE_URL}/api/products/${productId}`, {
    tags: { endpoint: 'product_detail' },
  });
  check(detailRes, {
    'GET /api/products/:id retorna 200': (r) => r.status === 200,
    'GET /api/products/:id contiene id, sku y unitPrice > 0': (r) =>
      r.json('id') === productId &&
      typeof r.json('sku') === 'string' &&
      r.json('unitPrice') > 0,
  });

  // 4. Checkout transaccional (POST) + validación matemática de totales
  const payload = JSON.stringify({
    customerId: (__VU % 6) + 1,
    items: [
      { productId: 1, quantity: 1 },
      { productId: 2, quantity: 2 },
    ],
  });

  const checkoutRes = http.post(`${BASE_URL}/api/checkout`, payload, {
    headers: { 'Content-Type': 'application/json' },
    tags: { endpoint: 'checkout' },
  });
  checkoutDuration.add(checkoutRes.timings.duration);

  check(checkoutRes, {
    'POST /api/checkout retorna 201': (r) => r.status === 201,
    'POST /api/checkout devuelve orderId y status paid': (r) =>
      typeof r.json('orderId') === 'string' && r.json('status') === 'paid',
    'POST /api/checkout mantiene integridad subtotal + tax == total': (r) => {
      const subtotal = r.json('subtotal');
      const tax = r.json('tax');
      const total = r.json('total');
      return Math.abs(subtotal + tax - total) <= 0.01;
    },
  });

  sleep(0.3);
}
