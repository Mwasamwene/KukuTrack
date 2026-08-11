const router = require('express').Router();
const auth = require('../middleware/auth');
const { db, getUserFarmIds } = require('../db');
const { evaluateAll } = require('../services/alertEngine');

// GET /api/dashboard?farm=&flock=
// Note: `flock` narrows everything except lowStockCount — inventory_items
// has no flock_id (stock isn't tracked per batch), so low-stock count always
// reflects the whole farm regardless of the batch filter.
router.get('/', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    const empty = {
      totalBirds: 0, activeBatches: 0, tasksToday: { done: 0, total: 0 },
      eggsToday: 0, mortality7d: 0, lowStockCount: 0, overdueVaccinesCount: 0,
      creditBalance: 0, farms: 0,
    };
    if (!farmIds.length) return res.json(empty);
    evaluateAll(farmIds);

    const ids = req.query.farm ? [Number(req.query.farm)] : farmIds;
    const flockId = req.query.flock ? Number(req.query.flock) : null;
    const flockClause = flockId ? 'AND flock_id = ?' : '';
    const flockParam = flockId ? [flockId] : [];

    const idList = ids.join(',');
    const now = new Date();
    const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate()).toISOString();
    const todayEnd = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1).toISOString();
    const weekAgo = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 7).toISOString();

    const flockStats = db
      .prepare(
        `SELECT COUNT(*) AS batches, COALESCE(SUM(current_count), 0) AS birds
         FROM flocks WHERE farm_id IN (${idList}) AND status = 'active' ${flockId ? 'AND id = ?' : ''}`
      )
      .get(...(flockId ? [flockId] : []));

    const taskStats = db
      .prepare(
        `SELECT COUNT(*) AS total, COALESCE(SUM(done), 0) AS done
         FROM tasks WHERE farm_id IN (${idList}) AND date >= ? AND date < ? ${flockClause}`
      )
      .get(todayStart, todayEnd, ...flockParam);

    const eggsToday = db
      .prepare(
        `SELECT COALESCE(SUM(total_eggs), 0) AS total
         FROM egg_collections WHERE farm_id IN (${idList}) AND date >= ? AND date < ? ${flockClause}`
      )
      .get(todayStart, todayEnd, ...flockParam).total;

    const mortality7d = db
      .prepare(
        `SELECT COALESCE(SUM(count), 0) AS total
         FROM mortality_records WHERE farm_id IN (${idList}) AND date >= ? ${flockClause}`
      )
      .get(weekAgo, ...flockParam).total;

    const lowStockCount = db
      .prepare(`SELECT COUNT(*) AS c FROM inventory_items WHERE farm_id IN (${idList}) AND current_qty <= low_stock_threshold`)
      .get().c;

    const overdueVaccinesCount = db
      .prepare(
        `SELECT COUNT(*) AS c FROM vaccination_records WHERE farm_id IN (${idList}) AND status = 'overdue' ${flockClause}`
      )
      .get(...flockParam).c;

    const creditBalance = db
      .prepare(
        `SELECT COALESCE(SUM(total_amount - amount_paid), 0) AS bal
         FROM sales WHERE farm_id IN (${idList}) AND is_credit = 1 AND is_paid = 0 ${flockClause}`
      )
      .get(...flockParam).bal;

    res.json({
      totalBirds: flockStats.birds,
      activeBatches: flockStats.batches,
      tasksToday: { done: taskStats.done, total: taskStats.total },
      eggsToday,
      mortality7d,
      lowStockCount,
      overdueVaccinesCount,
      creditBalance,
      farms: ids.length,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
