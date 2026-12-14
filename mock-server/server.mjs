import http from 'node:http';
import { randomInt } from 'node:crypto';
import { pathToFileURL } from 'node:url';

const HOST = process.env.HOST || '127.0.0.1';
const PORT = Number(process.env.PORT || 4010);
const MIN_LATENCY_MS = Number(process.env.MIN_LATENCY_MS || 8);
const MAX_LATENCY_MS = Number(process.env.MAX_LATENCY_MS || 30);

const startedAt = Date.now();
let orderSequence = 1000;

const PRODUCTS = [
  { id: 1, sku: 'SKU-KB-001', name: 'Teclado Mecánico TKL', category: 'Periféricos', unitPrice: 120.0, stock: 35, active: true },
  { id: 2, sku: 'SKU-MS-002', name: 'Mouse Inalámbrico Pro', category: 'Periféricos', unitPrice: 65.5, stock: 50, active: true },
  { id: 3, sku: 'SKU-MN-003', name: 'Monitor 27" IPS QHD', category: 'Monitores', unitPrice: 340.0, stock: 12, active: true },
  { id: 4, sku: 'SKU-HD-004', name: 'Auriculares Noise Cancel', category: 'Audio', unitPrice: 180.0, stock: 20, active: true },
  { id: 5, sku: 'SKU-HB-005', name: 'Hub USB-C 8 en 1', category: 'Accesorios', unitPrice: 45.0, stock: 80, active: true },
  { id: 6, sku: 'SKU-ST-006', name: 'Soporte Ergonómico Laptop', category: 'Accesorios', unitPrice: 35.0, stock: 25, active: true },
];

const TAX_RATE = 0.21;

function round2(value) {
  return Math.round((value + Number.EPSILON) * 100) / 100;
}

function simulatedDelay() {
  const low = Math.max(0, MIN_LATENCY_MS);
  const high = Math.max(low + 1, MAX_LATENCY_MS + 1);
  const ms = randomInt(low, high);
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function sendJson(res, statusCode, payload) {
  const body = JSON.stringify(payload);
  res.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    'Content-Length': Buffer.byteLength(body),
    'X-Service': 'qa-ecommerce-mock-api',
  });
  res.end(body);
}

function readJsonBody(req, maxBytes = 64 * 1024) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', (chunk) => {
      raw += chunk;
      if (Buffer.byteLength(raw) > maxBytes) {
        reject(new Error('PAYLOAD_TOO_LARGE'));
        req.destroy();
      }
    });
    req.on('end', () => {
      if (!raw.trim()) {
        resolve({});
        return;
      }
      try {
        resolve(JSON.parse(raw));
      } catch {
        reject(new Error('INVALID_JSON'));
      }
    });
    req.on('error', reject);
  });
}

export function createMockServer() {
  return http.createServer(async (req, res) => {
    try {
      const url = new URL(req.url || '/', `http://${req.headers.host || `${HOST}:${PORT}`}`);
      const { pathname, searchParams } = url;
      const method = req.method || 'GET';

      // GET /health — sin latencia artificial para healthchecks rápidos
      if (method === 'GET' && pathname === '/health') {
        return sendJson(res, 200, {
          status: 'ok',
          service: 'qa-ecommerce-mock-api',
          uptimeMs: Date.now() - startedAt,
          timestamp: new Date().toISOString(),
        });
      }

      // Latencia controlada para simular procesamiento real de API + DB
      await simulatedDelay();

      // GET /api/products
      if (method === 'GET' && pathname === '/api/products') {
        const category = searchParams.get('category');
        const items = category
          ? PRODUCTS.filter((p) => p.category.toLowerCase() === category.toLowerCase())
          : PRODUCTS;

        return sendJson(res, 200, {
          items,
          total: items.length,
        });
      }

      // GET /api/products/:id
      const productMatch = pathname.match(/^\/api\/products\/(\d+)$/);
      if (method === 'GET' && productMatch) {
        const productId = Number(productMatch[1]);
        const product = PRODUCTS.find((p) => p.id === productId);
        if (!product) {
          return sendJson(res, 404, {
            error: 'Product not found',
            productId,
          });
        }
        return sendJson(res, 200, product);
      }

      // POST /api/checkout
      if (method === 'POST' && pathname === '/api/checkout') {
        let body;
        try {
          body = await readJsonBody(req);
        } catch (err) {
          const status = err.message === 'PAYLOAD_TOO_LARGE' ? 413 : 400;
          return sendJson(res, status, { error: err.message });
        }

        const { customerId, items } = body;
        if (!Number.isInteger(customerId) || customerId <= 0) {
          return sendJson(res, 400, { error: 'customerId debe ser un entero positivo' });
        }
        if (!Array.isArray(items) || items.length === 0) {
          return sendJson(res, 400, { error: 'items debe ser un array no vacío' });
        }

        const resolvedItems = [];
        let subtotal = 0;

        for (const item of items) {
          const product = PRODUCTS.find((p) => p.id === item?.productId);
          if (!product) {
            return sendJson(res, 400, { error: `Producto inválido: ${item?.productId}` });
          }
          if (!Number.isInteger(item?.quantity) || item.quantity <= 0) {
            return sendJson(res, 400, { error: 'quantity debe ser un entero positivo' });
          }
          const lineTotal = round2(product.unitPrice * item.quantity);
          subtotal = round2(subtotal + lineTotal);
          resolvedItems.push({
            productId: product.id,
            sku: product.sku,
            quantity: item.quantity,
            unitPrice: product.unitPrice,
            lineTotal,
          });
        }

        const tax = round2(subtotal * TAX_RATE);
        const total = round2(subtotal + tax);
        orderSequence += 1;

        return sendJson(res, 201, {
          orderId: `ORD-${orderSequence}`,
          customerId,
          status: 'paid',
          currency: 'USD',
          items: resolvedItems,
          subtotal,
          tax,
          total,
          createdAt: new Date().toISOString(),
        });
      }

      return sendJson(res, 404, { error: 'Route not found', method, pathname });
    } catch (err) {
      return sendJson(res, 500, { error: 'Internal server error', detail: err.message });
    }
  });
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const server = createMockServer();
  server.listen(PORT, HOST, () => {
    console.log(`[mock-server] Listening on http://${HOST}:${PORT}`);
  });

  const shutdown = (signal) => {
    console.log(`[mock-server] Received ${signal}, shutting down...`);
    server.close(() => process.exit(0));
  };

  process.on('SIGINT', () => shutdown('SIGINT'));
  process.on('SIGTERM', () => shutdown('SIGTERM'));
}
