import { readFile, readdir } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import initSqlJs from 'sql.js';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

export const SQL_QA_DIR = __dirname;
export const QUERIES_DIR = path.join(SQL_QA_DIR, 'queries');
export const SCHEMA_PATH = path.join(SQL_QA_DIR, 'schema.sql');
export const SEED_CLEAN_PATH = path.join(SQL_QA_DIR, 'seed-clean.sql');
export const SEED_DEFECTS_PATH = path.join(SQL_QA_DIR, 'seed-defects.sql');

export const SQL_QA_RULES = [
  { id: 'SQL-QA-01', file: 'SQL-QA-01-negative-stock.sql', title: 'Stock negativo en productos' },
  { id: 'SQL-QA-02', file: 'SQL-QA-02-orphan-order-items.sql', title: 'Ítems de pedido huérfanos' },
  { id: 'SQL-QA-03', file: 'SQL-QA-03-order-total-mismatch.sql', title: 'Discrepancia de totales en pedidos' },
  { id: 'SQL-QA-04', file: 'SQL-QA-04-order-subtotal-vs-items.sql', title: 'Subtotal distinto a suma de ítems' },
  { id: 'SQL-QA-05', file: 'SQL-QA-05-paid-orders-without-approved-payment.sql', title: 'Pedidos paid sin pago aprobado' },
  { id: 'SQL-QA-06', file: 'SQL-QA-06-duplicate-approved-payments.sql', title: 'Pagos aprobados duplicados' },
  { id: 'SQL-QA-07', file: 'SQL-QA-07-invoice-anomalies.sql', title: 'Facturas duplicadas o en pedidos cancelados' },
  { id: 'SQL-QA-08', file: 'SQL-QA-08-customer-email-anomalies.sql', title: 'Emails duplicados o formato inválido' },
  { id: 'SQL-QA-09', file: 'SQL-QA-09-illogical-dates.sql', title: 'Fechas ilógicas (pago/factura previos al pedido)' },
  { id: 'SQL-QA-10', file: 'SQL-QA-10-invalid-price-or-quantity.sql', title: 'Precios o cantidades inválidas (<= 0)' },
  { id: 'SQL-QA-11', file: 'SQL-QA-11-completed-orders-without-items.sql', title: 'Pedidos completados sin ítems' },
  { id: 'SQL-QA-12', file: 'SQL-QA-12-payment-order-total-mismatch.sql', title: 'Monto del pago distinto al total del pedido' },
];

let sqlEnginePromise;

async function getSqlEngine() {
  if (!sqlEnginePromise) {
    sqlEnginePromise = initSqlJs();
  }
  return sqlEnginePromise;
}

/**
 * Crea una base SQLite en memoria usando sql.js, aplica schema.sql y los seeds indicados.
 * @param {string[]} seedPaths Rutas de archivos SQL de seed a ejecutar en orden.
 */
export async function createDatabase(seedPaths = [SEED_CLEAN_PATH]) {
  const SQL = await getSqlEngine();
  const db = new SQL.Database();

  const schemaSql = await readFile(SCHEMA_PATH, 'utf8');
  db.exec(schemaSql);

  for (const seedPath of seedPaths) {
    const seedSql = await readFile(seedPath, 'utf8');
    db.exec(seedSql);
  }

  return db;
}

/**
 * Ejecuta un archivo de consulta QA y devuelve un array de objetos (fila por fila).
 * @param {import('sql.js').Database} db
 * @param {string} queryFilename
 * @returns {Promise<Array<Record<string, unknown>>>}
 */
export async function runRuleQuery(db, queryFilename) {
  const fullPath = path.join(QUERIES_DIR, queryFilename);
  const querySql = await readFile(fullPath, 'utf8');
  const results = db.exec(querySql);

  if (results.length === 0) {
    return [];
  }

  const [{ columns, values }] = results;
  return values.map((row) =>
    Object.fromEntries(columns.map((col, idx) => [col, row[idx]]))
  );
}

/**
 * Ejecuta todas las reglas SQL-QA registradas y retorna un reporte estructurado.
 */
export async function runFullAudit({ includeDefects = false } = {}) {
  const seeds = includeDefects
    ? [SEED_CLEAN_PATH, SEED_DEFECTS_PATH]
    : [SEED_CLEAN_PATH];
  const db = await createDatabase(seeds);

  try {
    const queryFilesOnDisk = (await readdir(QUERIES_DIR))
      .filter((f) => f.endsWith('.sql'))
      .sort();

    const report = [];
    for (const rule of SQL_QA_RULES) {
      if (!queryFilesOnDisk.includes(rule.file)) {
        throw new Error(`Archivo de regla no encontrado: ${rule.file}`);
      }
      const violations = await runRuleQuery(db, rule.file);
      report.push({
        ...rule,
        violationsCount: violations.length,
        violations,
      });
    }
    return report;
  } finally {
    db.close();
  }
}

// Permite ejecutar el auditor directamente desde CLI:
//   npm run audit:sql          -> audita seed-clean.sql
//   npm run audit:sql -- --defects -> audita seed-clean.sql + seed-defects.sql
if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const includeDefects = process.argv.includes('--defects');
  const modeLabel = includeDefects ? 'CLEAN + DEFECTS (Mutation Check)' : 'CLEAN DATASET';

  const report = await runFullAudit({ includeDefects });
  console.log(`\n=== SQL Data Integrity QA Audit [${modeLabel}] ===`);
  let totalViolations = 0;

  for (const item of report) {
    totalViolations += item.violationsCount;
    const status = item.violationsCount === 0 ? 'PASS' : 'FAIL';
    console.log(
      `[${status}] ${item.id} | ${item.title} -> ${item.violationsCount} violación(es)`
    );
  }

  console.log(`\nTotal de reglas evaluadas: ${report.length} | Violaciones detectadas: ${totalViolations}\n`);
}
