const router = require('express').Router();
const auth = require('../middleware/auth');
const { db, toCamel, getUserFarmIds } = require('../db');

router.get('/activity', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    if (!farmIds.length) return res.json({ activities: [] });
    const rows = db
      .prepare(
        `SELECT sa.*, i.name AS item_name, i.unit AS item_unit
         FROM stock_activities sa JOIN inventory_items i ON i.id = sa.item_id
         WHERE sa.farm_id IN (${farmIds.join(',')})
         ORDER BY sa.date DESC LIMIT 50`
      )
      .all();
    const activities = rows.map((row) => {
      const { item_name, item_unit, ...rest } = row;
      const act = toCamel(rest);
      act.item = { id: row.item_id, name: item_name, unit: item_unit };
      return act;
    });
    res.json({ activities });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    if (!farmIds.length) return res.json({ items: [] });
    const ids = req.query.farm ? [Number(req.query.farm)] : farmIds;
    const items = db
      .prepare(`SELECT * FROM inventory_items WHERE farm_id IN (${ids.join(',')}) ORDER BY name ASC`)
      .all()
      .map(toCamel);
    res.json({ items });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, (req, res) => {
  try {
    const { farmId, name, category, currentQty, unit, lowStockThreshold, costPerUnit } = req.body;
    const result = db
      .prepare(
        `INSERT INTO inventory_items (farm_id, name, category, current_qty, unit, low_stock_threshold, cost_per_unit)
         VALUES (?, ?, ?, ?, ?, ?, ?)`
      )
      .run(farmId, name, category || null, currentQty || 0, unit || null, lowStockThreshold || 0, costPerUnit || 0);
    const item = toCamel(db.prepare('SELECT * FROM inventory_items WHERE id = ?').get(result.lastInsertRowid));
    res.status(201).json({ item });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, (req, res) => {
  try {
    const curr = db.prepare('SELECT * FROM inventory_items WHERE id = ?').get(req.params.id);
    if (!curr) return res.status(404).json({ error: 'Item not found' });
    const b = req.body;
    db.prepare(
      `UPDATE inventory_items SET name = ?, category = ?, unit = ?, low_stock_threshold = ?,
       cost_per_unit = ?, updated_at = datetime('now') WHERE id = ?`
    ).run(
      b.name ?? curr.name,
      b.category ?? curr.category,
      b.unit ?? curr.unit,
      b.lowStockThreshold ?? curr.low_stock_threshold,
      b.costPerUnit ?? curr.cost_per_unit,
      curr.id
    );
    res.json({ item: toCamel(db.prepare('SELECT * FROM inventory_items WHERE id = ?').get(curr.id)) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/:id/stock', auth, (req, res) => {
  try {
    const { action, quantity, totalCost, date, notes, farmId, applyToQuantity } = req.body;
    const item = db.prepare('SELECT * FROM inventory_items WHERE id = ?').get(req.params.id);
    if (!item) return res.status(404).json({ error: 'Item not found' });
    // applyToQuantity defaults true for backward compatibility. Callers pass
    // false when the quantity is already reflected elsewhere (e.g. an item's
    // initial stock, already set by its own creation payload) — this still
    // logs the ledger entry for cost/expense tracking, just skips mutating
    // current_qty a second time.
    if (applyToQuantity !== false) {
      const delta = action === 'added' ? quantity : -quantity;
      const newQty = Math.max(0, item.current_qty + delta);
      db.prepare("UPDATE inventory_items SET current_qty = ?, updated_at = datetime('now') WHERE id = ?")
        .run(newQty, item.id);
    }
    const result = db
      .prepare(
        `INSERT INTO stock_activities (farm_id, item_id, action, quantity, total_cost, date, notes)
         VALUES (?, ?, ?, ?, ?, ?, ?)`
      )
      .run(farmId || item.farm_id, item.id, action, quantity, totalCost || null, date || new Date().toISOString(), notes || null);
    res.json({
      item: toCamel(db.prepare('SELECT * FROM inventory_items WHERE id = ?').get(item.id)),
      activity: toCamel(db.prepare('SELECT * FROM stock_activities WHERE id = ?').get(result.lastInsertRowid)),
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
