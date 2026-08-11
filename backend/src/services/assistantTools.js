const { db, toCamel } = require('../db');
const { evaluateAll } = require('./alertEngine');

class ToolError extends Error {}

function scopeFarmIds(farmIds, requestedFarmId) {
  if (requestedFarmId === undefined || requestedFarmId === null) return farmIds;
  const id = Number(requestedFarmId);
  if (!farmIds.includes(id)) throw new ToolError(`Farm ${id} is not accessible to this user.`);
  return [id];
}

function resolveFlock(flockId, farmIds) {
  const flock = db.prepare('SELECT * FROM flocks WHERE id = ?').get(flockId);
  if (!flock || !farmIds.includes(flock.farm_id)) {
    throw new ToolError(`Flock ${flockId} was not found or is not accessible to this user.`);
  }
  return flock;
}

function resolveItem(itemId, farmIds) {
  const item = db.prepare('SELECT * FROM inventory_items WHERE id = ?').get(itemId);
  if (!item || !farmIds.includes(item.farm_id)) {
    throw new ToolError(`Inventory item ${itemId} was not found or is not accessible to this user.`);
  }
  return item;
}

function resolveVaccination(recordId, farmIds) {
  const rec = db.prepare('SELECT * FROM vaccination_records WHERE id = ?').get(recordId);
  if (!rec || !farmIds.includes(rec.farm_id)) {
    throw new ToolError(`Vaccination record ${recordId} was not found or is not accessible to this user.`);
  }
  return rec;
}

function daysClause(column, days) {
  if (!days) return '';
  return ` AND ${column} >= datetime('now', '-${Number(days)} days')`;
}

// ---------------------------------------------------------------------------
// Tool schemas (Anthropic tool-calling format)
// ---------------------------------------------------------------------------

const READ_TOOL_DEFS = [
  {
    name: 'get_dashboard_summary',
    description:
      "Key farm stats right now: total birds, active batches, tasks today, eggs today, mortality in the last 7 days, low stock item count, overdue vaccine count, outstanding credit balance.",
    input_schema: {
      type: 'object',
      properties: { farmId: { type: 'integer', description: 'Restrict to one farm. Omit to aggregate across every farm the user can access.' } },
    },
  },
  {
    name: 'get_flocks',
    description: 'List flocks (batches) with bird type, counts, house, and status.',
    input_schema: {
      type: 'object',
      properties: {
        farmId: { type: 'integer' },
        status: { type: 'string', enum: ['active', 'sold', 'closed'] },
      },
    },
  },
  {
    name: 'get_mortality_records',
    description: 'List mortality (death) records, most recent first.',
    input_schema: {
      type: 'object',
      properties: {
        flockId: { type: 'integer' },
        days: { type: 'integer', description: 'Only include records from the last N days. Omit for full history.' },
      },
    },
  },
  {
    name: 'get_feed_logs',
    description: 'List feed usage log entries, most recent first.',
    input_schema: {
      type: 'object',
      properties: { flockId: { type: 'integer' }, days: { type: 'integer' } },
    },
  },
  {
    name: 'get_egg_collections',
    description: 'List egg collection records (good/broken/total eggs), most recent first.',
    input_schema: {
      type: 'object',
      properties: { flockId: { type: 'integer' }, days: { type: 'integer' } },
    },
  },
  {
    name: 'get_vaccination_records',
    description: 'List vaccination schedule/history records, ordered by due date.',
    input_schema: {
      type: 'object',
      properties: {
        flockId: { type: 'integer' },
        status: { type: 'string', enum: ['pending', 'overdue', 'done'] },
      },
    },
  },
  {
    name: 'get_weight_records',
    description: 'List weekly average-weight samples for a flock, ordered by week.',
    input_schema: {
      type: 'object',
      properties: { flockId: { type: 'integer' } },
    },
  },
  {
    name: 'get_inventory',
    description: 'List inventory/stock items with current quantity, unit, and low-stock threshold.',
    input_schema: {
      type: 'object',
      properties: { farmId: { type: 'integer' } },
    },
  },
  {
    name: 'get_sales',
    description: 'List sales records, most recent first.',
    input_schema: {
      type: 'object',
      properties: {
        farmId: { type: 'integer' },
        days: { type: 'integer' },
        isCredit: { type: 'boolean', description: 'Filter to only credit (unpaid-eligible) sales.' },
      },
    },
  },
  {
    name: 'get_alerts',
    description:
      'List current farm alerts: low stock, overdue vaccines, overdue credit payments, mortality anomalies, feed depletion projections, weight deviations.',
    input_schema: {
      type: 'object',
      properties: {
        status: { type: 'string', enum: ['open', 'read', 'dismissed', 'resolved', 'all'], description: "Defaults to 'open'." },
      },
    },
  },
  {
    name: 'get_reports_profit_loss',
    description: 'Revenue, expenses, and net profit for a date range, broken down by product and expense category.',
    input_schema: {
      type: 'object',
      properties: {
        farmId: { type: 'integer' },
        from: { type: 'string', description: 'ISO date, inclusive start.' },
        to: { type: 'string', description: 'ISO date, inclusive end.' },
      },
    },
  },
];

const WRITE_TOOL_DEFS = [
  {
    name: 'log_mortality',
    description: "Record bird deaths for a flock and decrement the flock's current count. Requires user confirmation.",
    input_schema: {
      type: 'object',
      properties: {
        flockId: { type: 'integer' },
        count: { type: 'integer', description: 'Number of birds that died.' },
        cause: { type: 'string' },
        date: { type: 'string', description: 'ISO date, defaults to today.' },
        notes: { type: 'string' },
      },
      required: ['flockId', 'count'],
    },
  },
  {
    name: 'log_feed',
    description: 'Record feed usage for a flock. Requires user confirmation.',
    input_schema: {
      type: 'object',
      properties: {
        flockId: { type: 'integer' },
        feedType: { type: 'string' },
        amountKg: { type: 'number' },
        date: { type: 'string', description: 'ISO date, defaults to today.' },
        notes: { type: 'string' },
      },
      required: ['flockId', 'amountKg'],
    },
  },
  {
    name: 'log_egg_collection',
    description: 'Record an egg collection for a flock. Requires user confirmation.',
    input_schema: {
      type: 'object',
      properties: {
        flockId: { type: 'integer' },
        goodEggs: { type: 'integer' },
        brokenEggs: { type: 'integer' },
        date: { type: 'string', description: 'ISO date, defaults to today.' },
        notes: { type: 'string' },
      },
      required: ['flockId'],
    },
  },
  {
    name: 'log_weight_record',
    description: 'Record a weekly average-weight sample for a flock. Requires user confirmation.',
    input_schema: {
      type: 'object',
      properties: {
        flockId: { type: 'integer' },
        week: { type: 'integer' },
        averageWeightG: { type: 'number' },
        sampleSize: { type: 'integer' },
        date: { type: 'string', description: 'ISO date, defaults to today.' },
        notes: { type: 'string' },
      },
      required: ['flockId', 'averageWeightG'],
    },
  },
  {
    name: 'create_task',
    description: 'Create a farm task/reminder. Requires user confirmation.',
    input_schema: {
      type: 'object',
      properties: {
        farmId: { type: 'integer', description: 'Required unless flockId is given (farm is inferred from the flock).' },
        flockId: { type: 'integer' },
        name: { type: 'string' },
        date: { type: 'string', description: 'ISO date.' },
        timeOfDay: { type: 'string' },
        notes: { type: 'string' },
      },
      required: ['name'],
    },
  },
  {
    name: 'mark_vaccination_administered',
    description: 'Mark a vaccination record as administered/done, clearing any overdue alert for it. Requires user confirmation.',
    input_schema: {
      type: 'object',
      properties: { vaccinationRecordId: { type: 'integer' } },
      required: ['vaccinationRecordId'],
    },
  },
];

const TOOL_DEFS = [...READ_TOOL_DEFS, ...WRITE_TOOL_DEFS];
const WRITE_TOOL_NAMES = new Set(WRITE_TOOL_DEFS.map((t) => t.name));

// ---------------------------------------------------------------------------
// Read handlers — executed immediately, no confirmation
// ---------------------------------------------------------------------------

const READ_HANDLERS = {
  get_dashboard_summary(farmIds, input) {
    const ids = scopeFarmIds(farmIds, input.farmId);
    if (!ids.length) return { totalBirds: 0, activeBatches: 0, eggsToday: 0, mortality7d: 0, lowStockCount: 0, overdueVaccinesCount: 0, creditBalance: 0 };
    evaluateAll(ids);
    const idList = ids.join(',');
    const flockStats = db.prepare(`SELECT COUNT(*) AS batches, COALESCE(SUM(current_count),0) AS birds FROM flocks WHERE farm_id IN (${idList}) AND status='active'`).get();
    const eggsToday = db.prepare(`SELECT COALESCE(SUM(total_eggs),0) AS c FROM egg_collections WHERE farm_id IN (${idList}) AND date(date) = date('now')`).get().c;
    const mortality7d = db.prepare(`SELECT COALESCE(SUM(count),0) AS c FROM mortality_records WHERE farm_id IN (${idList}) AND date >= datetime('now','-7 days')`).get().c;
    const lowStockCount = db.prepare(`SELECT COUNT(*) AS c FROM inventory_items WHERE farm_id IN (${idList}) AND current_qty <= low_stock_threshold`).get().c;
    const overdueVaccinesCount = db.prepare(`SELECT COUNT(*) AS c FROM vaccination_records WHERE farm_id IN (${idList}) AND status='overdue'`).get().c;
    const creditBalance = db.prepare(`SELECT COALESCE(SUM(total_amount - amount_paid),0) AS c FROM sales WHERE farm_id IN (${idList}) AND is_credit=1 AND is_paid=0`).get().c;
    return {
      totalBirds: flockStats.birds,
      activeBatches: flockStats.batches,
      eggsToday,
      mortality7d,
      lowStockCount,
      overdueVaccinesCount,
      creditBalance,
    };
  },

  get_flocks(farmIds, input) {
    const ids = scopeFarmIds(farmIds, input.farmId);
    if (!ids.length) return [];
    let sql = `SELECT id, farm_id, batch_number, house_name, bird_type, initial_count, current_count, start_date, status FROM flocks WHERE farm_id IN (${ids.join(',')})`;
    const params = [];
    if (input.status) { sql += ' AND status = ?'; params.push(input.status); }
    sql += ' ORDER BY start_date DESC';
    return db.prepare(sql).all(...params).map(toCamel);
  },

  get_mortality_records(farmIds, input) {
    if (!farmIds.length) return [];
    let sql = `SELECT id, farm_id, flock_id, count, cause, date, notes FROM mortality_records WHERE farm_id IN (${farmIds.join(',')})`;
    const params = [];
    if (input.flockId) { resolveFlock(input.flockId, farmIds); sql += ' AND flock_id = ?'; params.push(input.flockId); }
    sql += daysClause('date', input.days);
    sql += ' ORDER BY date DESC LIMIT 50';
    return db.prepare(sql).all(...params).map(toCamel);
  },

  get_feed_logs(farmIds, input) {
    if (!farmIds.length) return [];
    let sql = `SELECT id, farm_id, flock_id, feed_type, amount_kg, date, notes FROM feed_logs WHERE farm_id IN (${farmIds.join(',')})`;
    const params = [];
    if (input.flockId) { resolveFlock(input.flockId, farmIds); sql += ' AND flock_id = ?'; params.push(input.flockId); }
    sql += daysClause('date', input.days);
    sql += ' ORDER BY date DESC LIMIT 50';
    return db.prepare(sql).all(...params).map(toCamel);
  },

  get_egg_collections(farmIds, input) {
    if (!farmIds.length) return [];
    let sql = `SELECT id, farm_id, flock_id, good_eggs, broken_eggs, total_eggs, date, notes FROM egg_collections WHERE farm_id IN (${farmIds.join(',')})`;
    const params = [];
    if (input.flockId) { resolveFlock(input.flockId, farmIds); sql += ' AND flock_id = ?'; params.push(input.flockId); }
    sql += daysClause('date', input.days);
    sql += ' ORDER BY date DESC LIMIT 50';
    return db.prepare(sql).all(...params).map(toCamel);
  },

  get_vaccination_records(farmIds, input) {
    if (!farmIds.length) return [];
    evaluateAll(farmIds); // flips pending -> overdue first, same as the health route
    let sql = `SELECT id, farm_id, flock_id, vaccine_name, due_date, administered_date, status FROM vaccination_records WHERE farm_id IN (${farmIds.join(',')})`;
    const params = [];
    if (input.flockId) { resolveFlock(input.flockId, farmIds); sql += ' AND flock_id = ?'; params.push(input.flockId); }
    if (input.status) { sql += ' AND status = ?'; params.push(input.status); }
    sql += ' ORDER BY due_date ASC LIMIT 50';
    return db.prepare(sql).all(...params).map(toCamel);
  },

  get_weight_records(farmIds, input) {
    if (!farmIds.length) return [];
    if (!input.flockId) throw new ToolError('flockId is required.');
    resolveFlock(input.flockId, farmIds);
    return db
      .prepare('SELECT id, farm_id, flock_id, week, average_weight_g, sample_size, date FROM weight_records WHERE flock_id = ? ORDER BY week ASC')
      .all(input.flockId)
      .map(toCamel);
  },

  get_inventory(farmIds, input) {
    const ids = scopeFarmIds(farmIds, input.farmId);
    if (!ids.length) return [];
    return db
      .prepare(`SELECT id, farm_id, name, category, current_qty, unit, low_stock_threshold, cost_per_unit FROM inventory_items WHERE farm_id IN (${ids.join(',')}) ORDER BY name ASC`)
      .all()
      .map(toCamel);
  },

  get_sales(farmIds, input) {
    const ids = scopeFarmIds(farmIds, input.farmId);
    if (!ids.length) return [];
    let sql = `SELECT id, farm_id, flock_id, product, quantity, unit, price_per_unit, total_amount, buyer, is_credit, is_paid, amount_paid, due_date, date FROM sales WHERE farm_id IN (${ids.join(',')})`;
    const params = [];
    if (input.isCredit !== undefined) { sql += ' AND is_credit = ?'; params.push(input.isCredit ? 1 : 0); }
    sql += daysClause('date', input.days);
    sql += ' ORDER BY date DESC LIMIT 50';
    return db.prepare(sql).all(...params).map(toCamel);
  },

  get_alerts(farmIds, input) {
    if (!farmIds.length) return [];
    evaluateAll(farmIds);
    const status = input.status && input.status !== 'all' ? input.status : input.status === 'all' ? null : 'open';
    let sql = `SELECT id, farm_id, rule_type, severity, title, body, entity_type, entity_id, status, created_at FROM alerts WHERE farm_id IN (${farmIds.join(',')})`;
    const params = [];
    if (status) { sql += ' AND status = ?'; params.push(status); }
    sql += ' ORDER BY created_at DESC LIMIT 50';
    return db.prepare(sql).all(...params).map(toCamel);
  },

  get_reports_profit_loss(farmIds, input) {
    const ids = scopeFarmIds(farmIds, input.farmId);
    if (!ids.length) return { revenue: 0, expenses: 0, profit: 0 };
    const idList = ids.join(',');
    const params = [];
    let saleClause = `farm_id IN (${idList})`;
    if (input.from) { saleClause += ' AND date >= ?'; params.push(input.from); }
    if (input.to) { saleClause += ' AND date <= ?'; params.push(input.to); }
    const revenue = db.prepare(`SELECT COALESCE(SUM(total_amount),0) AS c FROM sales WHERE ${saleClause}`).get(...params).c;
    const cashCollected = db.prepare(`SELECT COALESCE(SUM(amount_paid),0) AS c FROM sales WHERE ${saleClause} AND is_credit=1 UNION ALL SELECT COALESCE(SUM(total_amount),0) FROM sales WHERE ${saleClause} AND is_credit=0`).all(...params, ...params).reduce((a, r) => a + r.c, 0);
    const expenseParams = [];
    let expenseClause = `sa.farm_id IN (${idList}) AND sa.action = 'added'`;
    if (input.from) { expenseClause += ' AND sa.date >= ?'; expenseParams.push(input.from); }
    if (input.to) { expenseClause += ' AND sa.date <= ?'; expenseParams.push(input.to); }
    const expenses = db.prepare(`SELECT COALESCE(SUM(sa.total_cost),0) AS c FROM stock_activities sa WHERE ${expenseClause}`).get(...expenseParams).c;
    return { revenue, cashCollected, expenses, profit: revenue - expenses };
  },
};

// ---------------------------------------------------------------------------
// Write handlers — only ever invoked after the user confirms
// ---------------------------------------------------------------------------

const WRITE_HANDLERS = {
  log_mortality(farmIds, input) {
    const flock = resolveFlock(input.flockId, farmIds);
    const date = input.date || new Date().toISOString();
    const result = db
      .prepare('INSERT INTO mortality_records (farm_id, flock_id, count, cause, date, notes) VALUES (?, ?, ?, ?, ?, ?)')
      .run(flock.farm_id, flock.id, input.count, input.cause || null, date, input.notes || null);
    db.prepare("UPDATE flocks SET current_count = MAX(0, current_count - ?), updated_at = datetime('now') WHERE id = ?").run(input.count, flock.id);
    return toCamel(db.prepare('SELECT * FROM mortality_records WHERE id = ?').get(result.lastInsertRowid));
  },

  log_feed(farmIds, input) {
    const flock = resolveFlock(input.flockId, farmIds);
    const date = input.date || new Date().toISOString();
    const result = db
      .prepare('INSERT INTO feed_logs (farm_id, flock_id, feed_type, amount_kg, date, notes) VALUES (?, ?, ?, ?, ?, ?)')
      .run(flock.farm_id, flock.id, input.feedType || null, input.amountKg, date, input.notes || null);
    return toCamel(db.prepare('SELECT * FROM feed_logs WHERE id = ?').get(result.lastInsertRowid));
  },

  log_egg_collection(farmIds, input) {
    const flock = resolveFlock(input.flockId, farmIds);
    const date = input.date || new Date().toISOString();
    const good = input.goodEggs || 0;
    const broken = input.brokenEggs || 0;
    const result = db
      .prepare('INSERT INTO egg_collections (farm_id, flock_id, good_eggs, broken_eggs, total_eggs, date, notes) VALUES (?, ?, ?, ?, ?, ?, ?)')
      .run(flock.farm_id, flock.id, good, broken, good + broken, date, input.notes || null);
    return toCamel(db.prepare('SELECT * FROM egg_collections WHERE id = ?').get(result.lastInsertRowid));
  },

  log_weight_record(farmIds, input) {
    const flock = resolveFlock(input.flockId, farmIds);
    const date = input.date || new Date().toISOString();
    const result = db
      .prepare('INSERT INTO weight_records (farm_id, flock_id, week, average_weight_g, sample_size, date) VALUES (?, ?, ?, ?, ?, ?)')
      .run(flock.farm_id, flock.id, input.week || null, input.averageWeightG, input.sampleSize || 20, date);
    return toCamel(db.prepare('SELECT * FROM weight_records WHERE id = ?').get(result.lastInsertRowid));
  },

  create_task(farmIds, input) {
    let farmId = input.farmId ? Number(input.farmId) : null;
    let flockId = null;
    if (input.flockId) {
      const flock = resolveFlock(input.flockId, farmIds);
      flockId = flock.id;
      farmId = flock.farm_id;
    }
    if (!farmId || !farmIds.includes(farmId)) throw new ToolError('A valid farmId or flockId is required.');
    const result = db
      .prepare('INSERT INTO tasks (farm_id, flock_id, name, date, time_of_day, notes) VALUES (?, ?, ?, ?, ?, ?)')
      .run(farmId, flockId, input.name, input.date || null, input.timeOfDay || null, input.notes || null);
    return toCamel(db.prepare('SELECT * FROM tasks WHERE id = ?').get(result.lastInsertRowid));
  },

  mark_vaccination_administered(farmIds, input) {
    const rec = resolveVaccination(input.vaccinationRecordId, farmIds);
    db.prepare("UPDATE vaccination_records SET status='done', administered_date=datetime('now'), updated_at=datetime('now') WHERE id = ?").run(rec.id);
    return toCamel(db.prepare('SELECT * FROM vaccination_records WHERE id = ?').get(rec.id));
  },
};

// ---------------------------------------------------------------------------
// Human-readable confirmation previews for write tools
// ---------------------------------------------------------------------------

function previewFor(name, input, farmIds) {
  switch (name) {
    case 'log_mortality': {
      const flock = resolveFlock(input.flockId, farmIds);
      return `Log ${input.count} death${input.count === 1 ? '' : 's'} for ${flock.batch_number}${input.cause ? ` (${input.cause})` : ''}?`;
    }
    case 'log_feed': {
      const flock = resolveFlock(input.flockId, farmIds);
      return `Log ${input.amountKg}kg${input.feedType ? ` of ${input.feedType}` : ''} fed to ${flock.batch_number}?`;
    }
    case 'log_egg_collection': {
      const flock = resolveFlock(input.flockId, farmIds);
      const good = input.goodEggs || 0;
      const broken = input.brokenEggs || 0;
      return `Log ${good + broken} eggs (${good} good, ${broken} broken) for ${flock.batch_number}?`;
    }
    case 'log_weight_record': {
      const flock = resolveFlock(input.flockId, farmIds);
      return `Log a weight sample of ${input.averageWeightG}g for ${flock.batch_number}${input.week ? ` (week ${input.week})` : ''}?`;
    }
    case 'create_task':
      return `Create task "${input.name}"${input.date ? ` on ${input.date}` : ''}?`;
    case 'mark_vaccination_administered': {
      const rec = resolveVaccination(input.vaccinationRecordId, farmIds);
      return `Mark "${rec.vaccine_name || 'vaccine'}" as administered?`;
    }
    default:
      return `Run ${name}?`;
  }
}

module.exports = {
  ToolError,
  TOOL_DEFS,
  WRITE_TOOL_NAMES,
  READ_HANDLERS,
  WRITE_HANDLERS,
  previewFor,
};
