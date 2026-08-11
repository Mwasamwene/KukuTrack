const router = require('express').Router();
const auth = require('../middleware/auth');
const { db, getUserFarmIds } = require('../db');

// GET /api/reports/profit-loss?from=&to=&farm=&flock=
// Note: `flock` only narrows the revenue side (sales.flock_id). Inventory
// purchases (stock_activities) aren't tied to a specific flock, so expenses
// always reflect the whole farm regardless of the flock filter.
router.get('/profit-loss', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    const empty = { revenue: 0, cashCollected: 0, expenses: 0, profit: 0, byProduct: [], byCategory: [] };
    if (!farmIds.length) return res.json(empty);

    const ids = req.query.farm ? [Number(req.query.farm)] : farmIds;
    const { from, to, flock } = req.query;

    const dateClause = [];
    const dateParams = [];
    if (from) { dateClause.push('date >= ?'); dateParams.push(from); }
    if (to) { dateClause.push('date <= ?'); dateParams.push(to); }
    const dateSql = dateClause.length ? `AND ${dateClause.join(' AND ')}` : '';

    const salesClause = flock ? `${dateSql} AND flock_id = ?` : dateSql;
    const salesParams = flock ? [...dateParams, Number(flock)] : dateParams;

    const revenueRow = db
      .prepare(
        `SELECT COALESCE(SUM(total_amount), 0) AS revenue, COALESCE(SUM(amount_paid), 0) AS cashCollected
         FROM sales WHERE farm_id IN (${ids.join(',')}) ${salesClause}`
      )
      .get(...salesParams);

    const expenseRow = db
      .prepare(
        `SELECT COALESCE(SUM(total_cost), 0) AS expenses
         FROM stock_activities WHERE farm_id IN (${ids.join(',')}) AND action = 'added' ${dateSql}`
      )
      .get(...dateParams);

    const byProduct = db
      .prepare(
        `SELECT product, COALESCE(SUM(total_amount), 0) AS amount
         FROM sales WHERE farm_id IN (${ids.join(',')}) ${salesClause}
         GROUP BY product ORDER BY amount DESC`
      )
      .all(...salesParams);

    const byCategory = db
      .prepare(
        `SELECT i.category AS category, COALESCE(SUM(sa.total_cost), 0) AS amount
         FROM stock_activities sa JOIN inventory_items i ON i.id = sa.item_id
         WHERE sa.farm_id IN (${ids.join(',')}) AND sa.action = 'added' ${dateSql}
         GROUP BY i.category ORDER BY amount DESC`
      )
      .all(...dateParams);

    res.json({
      revenue: revenueRow.revenue,
      cashCollected: revenueRow.cashCollected,
      expenses: expenseRow.expenses,
      profit: revenueRow.revenue - expenseRow.expenses,
      byProduct,
      byCategory,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
