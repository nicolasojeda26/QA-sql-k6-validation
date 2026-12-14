import { after, before, describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  SEED_CLEAN_PATH,
  SEED_DEFECTS_PATH,
  SQL_QA_RULES,
  createDatabase,
  runRuleQuery,
} from '../sql-qa/runner.mjs';

const ruleById = Object.fromEntries(SQL_QA_RULES.map((rule) => [rule.id, rule]));

describe('SQL Data Integrity QA — Dataset limpio (seed-clean.sql: 0 violaciones)', () => {
  let cleanDb;

  before(async () => {
    cleanDb = await createDatabase([SEED_CLEAN_PATH]);
  });

  after(() => {
    cleanDb?.close();
  });

  for (const rule of SQL_QA_RULES) {
    it(`${rule.id}: ${rule.title} debe retornar 0 violaciones en dataset limpio`, async () => {
      const violations = await runRuleQuery(cleanDb, rule.file);
      assert.equal(
        violations.length,
        0,
        `Se esperaban 0 violaciones para ${rule.id}, pero se encontraron ${violations.length}: ${JSON.stringify(violations)}`
      );
    });
  }
});

describe('SQL Data Integrity QA — Mutation testing (seed-defects.sql: 0 falsos negativos)', () => {
  let defectsDb;

  before(async () => {
    defectsDb = await createDatabase([SEED_CLEAN_PATH, SEED_DEFECTS_PATH]);
  });

  after(() => {
    defectsDb?.close();
  });

  it('SQL-QA-01: detecta producto con stock negativo (product_id=901, stock=-5)', async () => {
    const rows = await runRuleQuery(defectsDb, ruleById['SQL-QA-01'].file);
    assert.equal(rows.length, 1);
    assert.equal(rows[0].product_id, 901);
    assert.equal(rows[0].stock, -5);
  });

  it('SQL-QA-02: detecta ítems huérfanos sin pedido (9021) y sin producto (9022)', async () => {
    const rows = await runRuleQuery(defectsDb, ruleById['SQL-QA-02'].file);
    assert.equal(rows.length, 2);
    assert.deepEqual(
      rows.map((r) => ({ id: r.order_item_id, issue: r.issue_type })),
      [
        { id: 9021, issue: 'missing_order' },
        { id: 9022, issue: 'missing_product' },
      ]
    );
  });

  it('SQL-QA-03: detecta discrepancia en total del pedido (order_id=903, diff=-6)', async () => {
    const rows = await runRuleQuery(defectsDb, ruleById['SQL-QA-03'].file);
    assert.equal(rows.length, 1);
    assert.equal(rows[0].order_id, 903);
    assert.equal(rows[0].expected_total, 121);
    assert.equal(rows[0].recorded_total, 115);
    assert.equal(rows[0].diff, -6);
  });

  it('SQL-QA-04: detecta subtotal de pedido distinto a suma de ítems (order_id=904)', async () => {
    const rows = await runRuleQuery(defectsDb, ruleById['SQL-QA-04'].file);
    assert.equal(rows.length, 1);
    assert.equal(rows[0].order_id, 904);
    assert.equal(rows[0].recorded_subtotal, 250);
    assert.equal(rows[0].items_subtotal, 200);
    assert.equal(rows[0].diff, 50);
  });

  it('SQL-QA-05: detecta pedido en estado paid sin pago aprobado (order_id=905)', async () => {
    const rows = await runRuleQuery(defectsDb, ruleById['SQL-QA-05'].file);
    assert.equal(rows.length, 1);
    assert.equal(rows[0].order_id, 905);
    assert.equal(rows[0].status, 'paid');
  });

  it('SQL-QA-06: detecta pagos aprobados duplicados para el mismo pedido (order_id=906)', async () => {
    const rows = await runRuleQuery(defectsDb, ruleById['SQL-QA-06'].file);
    assert.equal(rows.length, 1);
    assert.equal(rows[0].order_id, 906);
    assert.equal(rows[0].approved_payment_count, 2);
    assert.equal(rows[0].total_charged, 363);
  });

  it('SQL-QA-07: detecta facturas con número duplicado (9071, 9072) y en pedido cancelado (9073)', async () => {
    const rows = await runRuleQuery(defectsDb, ruleById['SQL-QA-07'].file);
    assert.equal(rows.length, 3);
    assert.deepEqual(
      rows.map((r) => ({ id: r.invoice_id, issue: r.issue_type })),
      [
        { id: 9071, issue: 'duplicate_invoice_number' },
        { id: 9072, issue: 'duplicate_invoice_number' },
        { id: 9073, issue: 'invoice_on_cancelled_order' },
      ]
    );
  });

  it('SQL-QA-08: detecta emails duplicados case-insensitive (1, 9081) y formato inválido (9082)', async () => {
    const rows = await runRuleQuery(defectsDb, ruleById['SQL-QA-08'].file);
    assert.equal(rows.length, 3);
    assert.deepEqual(
      rows.map((r) => ({ id: r.customer_id, issue: r.issue_type })),
      [
        { id: 1, issue: 'duplicate_email' },
        { id: 9081, issue: 'duplicate_email' },
        { id: 9082, issue: 'invalid_email_format' },
      ]
    );
  });

  it('SQL-QA-09: detecta fechas ilógicas en pago y factura previos al pedido (order_id=909)', async () => {
    const rows = await runRuleQuery(defectsDb, ruleById['SQL-QA-09'].file);
    assert.equal(rows.length, 2);
    assert.deepEqual(
      rows.map((r) => ({ type: r.entity_type, id: r.entity_id, issue: r.issue_type })),
      [
        { type: 'invoice', id: 9091, issue: 'invoiced_before_order' },
        { type: 'payment', id: 9091, issue: 'paid_before_order' },
      ]
    );
  });

  it('SQL-QA-10: detecta precios o cantidades <= 0 en productos (910) e ítems (9101, 9102)', async () => {
    const rows = await runRuleQuery(defectsDb, ruleById['SQL-QA-10'].file);
    assert.equal(rows.length, 3);
    assert.deepEqual(
      rows.map((r) => ({ type: r.entity_type, id: r.entity_id, issue: r.issue_type })),
      [
        { type: 'order_item', id: 9101, issue: 'invalid_item_quantity' },
        { type: 'order_item', id: 9102, issue: 'invalid_item_price' },
        { type: 'product', id: 910, issue: 'invalid_product_price' },
      ]
    );
  });

  it('SQL-QA-11: detecta pedido completado sin ítems asociados (order_id=911)', async () => {
    const rows = await runRuleQuery(defectsDb, ruleById['SQL-QA-11'].file);
    assert.equal(rows.length, 1);
    assert.equal(rows[0].order_id, 911);
    assert.equal(rows[0].status, 'completed');
  });

  it('SQL-QA-12: detecta pago aprobado cuyo monto difiere del total del pedido (payment_id=9121)', async () => {
    const rows = await runRuleQuery(defectsDb, ruleById['SQL-QA-12'].file);
    assert.equal(rows.length, 1);
    assert.equal(rows[0].payment_id, 9121);
    assert.equal(rows[0].order_id, 912);
    assert.equal(rows[0].payment_amount, 200);
    assert.equal(rows[0].order_total, 242);
    assert.equal(rows[0].diff, -42);
  });
});
