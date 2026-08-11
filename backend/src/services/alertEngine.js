const { db } = require('../db');

function upsertOpen(alert) {
  try {
    db.prepare(
      `INSERT INTO alerts (farm_id, rule_type, severity, title, body, entity_type, entity_id, dedupe_key, status)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'open')`
    ).run(
      alert.farmId, alert.ruleType, alert.severity, alert.title, alert.body ?? null,
      alert.entityType, alert.entityId, alert.dedupeKey
    );
  } catch (err) {
    if (!/UNIQUE constraint failed/.test(err.message)) throw err;
    // An active (non-resolved) alert already exists for this entity — refresh its content
    // (e.g. stock dropped further) but never overwrite a status the user already set
    // (read/dismissed), otherwise acknowledging an alert would just re-open it on the next check.
    db.prepare(
      `UPDATE alerts SET severity = ?, title = ?, body = ?, updated_at = datetime('now')
       WHERE farm_id = ? AND dedupe_key = ? AND status != 'resolved'`
    ).run(alert.severity, alert.title, alert.body ?? null, alert.farmId, alert.dedupeKey);
  }
}

function resolveStale(ruleType, farmIds, activeDedupeKeys) {
  if (!farmIds.length) return;
  const unresolvedAlerts = db
    .prepare(`SELECT id, dedupe_key FROM alerts WHERE rule_type = ? AND farm_id IN (${farmIds.join(',')}) AND status != 'resolved'`)
    .all(ruleType);
  const staleIds = unresolvedAlerts.filter((a) => !activeDedupeKeys.has(a.dedupe_key)).map((a) => a.id);
  if (staleIds.length) {
    db.prepare(`UPDATE alerts SET status = 'resolved', updated_at = datetime('now') WHERE id IN (${staleIds.join(',')})`).run();
  }
}

function evaluateLowStock(farmIds) {
  if (!farmIds.length) return;
  const items = db
    .prepare(
      `SELECT id, farm_id, name, unit, current_qty, low_stock_threshold
       FROM inventory_items WHERE farm_id IN (${farmIds.join(',')}) AND current_qty <= low_stock_threshold`
    )
    .all();
  const active = new Set();
  for (const item of items) {
    const dedupeKey = `low_stock:item:${item.id}`;
    active.add(dedupeKey);
    upsertOpen({
      farmId: item.farm_id,
      ruleType: 'low_stock',
      severity: item.current_qty <= 0 ? 'critical' : 'warning',
      title: `${item.name} is low on stock`,
      body: `${item.current_qty}${item.unit ? ` ${item.unit}` : ''} remaining (threshold ${item.low_stock_threshold})`,
      entityType: 'inventory_item',
      entityId: item.id,
      dedupeKey,
    });
  }
  resolveStale('low_stock', farmIds, active);
}

function evaluateOverdueVaccines(farmIds) {
  if (!farmIds.length) return;
  db.prepare(
    `UPDATE vaccination_records SET status = 'overdue', updated_at = datetime('now')
     WHERE status = 'pending' AND due_date < datetime('now') AND farm_id IN (${farmIds.join(',')})`
  ).run();
  const records = db
    .prepare(`SELECT id, farm_id, vaccine_name, due_date FROM vaccination_records WHERE farm_id IN (${farmIds.join(',')}) AND status = 'overdue'`)
    .all();
  const active = new Set();
  for (const r of records) {
    const dedupeKey = `overdue_vaccine:record:${r.id}`;
    active.add(dedupeKey);
    upsertOpen({
      farmId: r.farm_id,
      ruleType: 'overdue_vaccine',
      severity: 'warning',
      title: `${r.vaccine_name || 'Vaccine'} overdue`,
      body: r.due_date ? `Was due ${r.due_date}` : null,
      entityType: 'vaccination_record',
      entityId: r.id,
      dedupeKey,
    });
  }
  resolveStale('overdue_vaccine', farmIds, active);
}

function evaluateCreditDue(farmIds) {
  if (!farmIds.length) return;
  const sales = db
    .prepare(
      `SELECT id, farm_id, buyer, total_amount, amount_paid, due_date FROM sales
       WHERE farm_id IN (${farmIds.join(',')}) AND is_credit = 1 AND is_paid = 0
       AND due_date IS NOT NULL AND due_date < datetime('now')`
    )
    .all();
  const active = new Set();
  for (const s of sales) {
    const dedupeKey = `credit_due:sale:${s.id}`;
    active.add(dedupeKey);
    const outstanding = (s.total_amount || 0) - (s.amount_paid || 0);
    upsertOpen({
      farmId: s.farm_id,
      ruleType: 'credit_due',
      severity: 'warning',
      title: `Payment overdue: ${s.buyer || 'Unknown buyer'}`,
      body: `${outstanding} outstanding, due ${s.due_date}`,
      entityType: 'sale',
      entityId: s.id,
      dedupeKey,
    });
  }
  resolveStale('credit_due', farmIds, active);
}

const MORTALITY_BASELINE_DAYS = 11; // window is [-14d, -3d), i.e. 14 - 3
const MORTALITY_RECENT_DAYS = 3;
const MORTALITY_MIN_RECENT_COUNT = 2; // floor so a single death never trips this on its own

function evaluateMortalityAnomaly(farmIds) {
  if (!farmIds.length) return;
  const flocks = db
    .prepare(
      `SELECT id, farm_id, batch_number, current_count FROM flocks
       WHERE farm_id IN (${farmIds.join(',')}) AND status = 'active' AND current_count > 0
       AND start_date IS NOT NULL AND start_date < datetime('now', '-7 days')`
    )
    .all();
  const active = new Set();
  for (const f of flocks) {
    const baselineCount = db
      .prepare(
        `SELECT COALESCE(SUM(count), 0) AS c FROM mortality_records
         WHERE flock_id = ? AND date >= datetime('now', '-14 days') AND date < datetime('now', '-3 days')`
      )
      .get(f.id).c;
    const recentCount = db
      .prepare(`SELECT COALESCE(SUM(count), 0) AS c FROM mortality_records WHERE flock_id = ? AND date >= datetime('now', '-3 days')`)
      .get(f.id).c;
    if (recentCount < MORTALITY_MIN_RECENT_COUNT) continue;

    const baselineRate = baselineCount / MORTALITY_BASELINE_DAYS / f.current_count;
    const recentRate = recentCount / MORTALITY_RECENT_DAYS / f.current_count;
    if (recentRate <= 2 * baselineRate) continue;

    const dedupeKey = `mortality_anomaly:flock:${f.id}`;
    active.add(dedupeKey);
    const baselinePerDay = (baselineCount / MORTALITY_BASELINE_DAYS).toFixed(1);
    const recentPerDay = (recentCount / MORTALITY_RECENT_DAYS).toFixed(1);
    upsertOpen({
      farmId: f.farm_id,
      ruleType: 'mortality_anomaly',
      severity: recentCount >= f.current_count * 0.05 ? 'critical' : 'warning',
      title: `${f.batch_number} mortality spike`,
      body: `${recentPerDay}/day over the last 3 days vs. a ${baselinePerDay}/day baseline`,
      entityType: 'flock',
      entityId: f.id,
      dedupeKey,
    });
  }
  resolveStale('mortality_anomaly', farmIds, active);
}

const FEED_DEPLETION_LOOKBACK_DAYS = 14;
const FEED_DEPLETION_MIN_ACTIVITIES = 3; // need a few data points before trusting a rate
const FEED_DEPLETION_WARN_DAYS = 5;

function evaluateFeedDepletion(farmIds) {
  if (!farmIds.length) return;
  const items = db
    .prepare(
      `SELECT id, farm_id, name, unit, current_qty, low_stock_threshold
       FROM inventory_items WHERE farm_id IN (${farmIds.join(',')}) AND current_qty > low_stock_threshold`
    )
    .all();
  const active = new Set();
  for (const item of items) {
    const usage = db
      .prepare(
        `SELECT COALESCE(SUM(quantity), 0) AS total, COUNT(*) AS n FROM stock_activities
         WHERE item_id = ? AND action = 'removed' AND date >= datetime('now', '-${FEED_DEPLETION_LOOKBACK_DAYS} days')`
      )
      .get(item.id);
    if (usage.n < FEED_DEPLETION_MIN_ACTIVITIES || usage.total <= 0) continue;

    const dailyRate = usage.total / FEED_DEPLETION_LOOKBACK_DAYS;
    const daysRemaining = item.current_qty / dailyRate;
    if (daysRemaining >= FEED_DEPLETION_WARN_DAYS) continue;

    const dedupeKey = `feed_depletion:item:${item.id}`;
    active.add(dedupeKey);
    upsertOpen({
      farmId: item.farm_id,
      ruleType: 'feed_depletion',
      severity: daysRemaining < 2 ? 'critical' : 'warning',
      title: `${item.name} projected to run out in ${Math.max(0, Math.ceil(daysRemaining))} day${Math.ceil(daysRemaining) === 1 ? '' : 's'}`,
      body: `~${dailyRate.toFixed(1)}${item.unit ? ` ${item.unit}` : ''}/day usage, ${item.current_qty}${item.unit ? ` ${item.unit}` : ''} left`,
      entityType: 'inventory_item',
      entityId: item.id,
      dedupeKey,
    });
  }
  resolveStale('feed_depletion', farmIds, active);
}

const WEIGHT_PLATEAU_FRACTION = 0.01; // week-over-week change within 1% counts as "flat"

function evaluateWeightDeviation(farmIds) {
  if (!farmIds.length) return;
  const flocks = db
    .prepare(`SELECT id, farm_id, batch_number FROM flocks WHERE farm_id IN (${farmIds.join(',')}) AND status = 'active'`)
    .all();
  const active = new Set();
  for (const f of flocks) {
    const records = db
      .prepare(`SELECT week, average_weight_g, date FROM weight_records WHERE flock_id = ? ORDER BY week DESC LIMIT 3`)
      .all(f.id)
      .reverse(); // oldest -> newest
    if (records.length < 2) continue;

    const latest = records[records.length - 1];
    const prev = records[records.length - 2];
    const latestDiff = latest.average_weight_g - prev.average_weight_g;

    let reason = null;
    if (latestDiff < 0) {
      reason = 'drop';
    } else if (records.length === 3) {
      const prevPrev = records[0];
      const prevDiff = prev.average_weight_g - prevPrev.average_weight_g;
      if (Math.abs(latestDiff) <= prev.average_weight_g * WEIGHT_PLATEAU_FRACTION &&
          Math.abs(prevDiff) <= prevPrev.average_weight_g * WEIGHT_PLATEAU_FRACTION) {
        reason = 'plateau';
      }
    }
    if (!reason) continue;

    const dedupeKey = `weight_deviation:flock:${f.id}`;
    active.add(dedupeKey);
    const dropPct = prev.average_weight_g > 0 ? Math.abs(latestDiff) / prev.average_weight_g : 0;
    upsertOpen({
      farmId: f.farm_id,
      ruleType: 'weight_deviation',
      severity: reason === 'drop' && dropPct >= 0.05 ? 'critical' : 'warning',
      title: reason === 'drop' ? `${f.batch_number} weight dropped` : `${f.batch_number} weight has plateaued`,
      body: reason === 'drop'
        ? `${latest.average_weight_g}g (week ${latest.week}) vs ${prev.average_weight_g}g (week ${prev.week})`
        : `~${latest.average_weight_g}g for the last 2 recorded weeks`,
      entityType: 'flock',
      entityId: f.id,
      dedupeKey,
    });
  }
  resolveStale('weight_deviation', farmIds, active);
}

function evaluateAll(farmIds) {
  evaluateLowStock(farmIds);
  evaluateOverdueVaccines(farmIds);
  evaluateCreditDue(farmIds);
  evaluateMortalityAnomaly(farmIds);
  evaluateFeedDepletion(farmIds);
  evaluateWeightDeviation(farmIds);
}

module.exports = {
  evaluateAll,
  evaluateLowStock,
  evaluateOverdueVaccines,
  evaluateCreditDue,
  evaluateMortalityAnomaly,
  evaluateFeedDepletion,
  evaluateWeightDeviation,
};
