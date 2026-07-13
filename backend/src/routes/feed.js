const router = require('express').Router();
const auth = require('../middleware/auth');
const { db, toCamel, getUserFarmIds } = require('../db');

router.get('/', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    if (!farmIds.length) return res.json({ logs: [] });
    const ids = req.query.farm ? [Number(req.query.farm)] : farmIds;
    let sql = `SELECT fl.*, f.batch_number AS flock_batch_number, f.house_name AS flock_house_name
               FROM feed_logs fl LEFT JOIN flocks f ON f.id = fl.flock_id
               WHERE fl.farm_id IN (${ids.join(',')})`;
    const params = [];
    if (req.query.flock) { sql += ' AND fl.flock_id = ?'; params.push(req.query.flock); }
    sql += ' ORDER BY fl.date DESC';
    const rows = db.prepare(sql).all(...params);
    const logs = rows.map((row) => {
      const { flock_batch_number, flock_house_name, ...rest } = row;
      const log = toCamel(rest);
      if (row.flock_id) log.flock = { id: row.flock_id, batchNumber: flock_batch_number, houseName: flock_house_name };
      return log;
    });
    res.json({ logs });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, (req, res) => {
  try {
    const { farmId, flockId, feedType, amountKg, date, staffName, notes } = req.body;
    const result = db
      .prepare(
        `INSERT INTO feed_logs (farm_id, flock_id, feed_type, amount_kg, date, staff_name, notes)
         VALUES (?, ?, ?, ?, ?, ?, ?)`
      )
      .run(farmId, flockId || null, feedType || null, amountKg || null, date || null, staffName || null, notes || null);
    const log = toCamel(db.prepare('SELECT * FROM feed_logs WHERE id = ?').get(result.lastInsertRowid));
    res.status(201).json({ log });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, (req, res) => {
  try {
    const curr = db.prepare('SELECT * FROM feed_logs WHERE id = ?').get(req.params.id);
    if (!curr) return res.status(404).json({ error: 'Feed log not found' });
    const b = req.body;
    db.prepare(
      `UPDATE feed_logs SET feed_type = ?, amount_kg = ?, date = ?, staff_name = ?, notes = ?,
       updated_at = datetime('now') WHERE id = ?`
    ).run(
      b.feedType ?? curr.feed_type,
      b.amountKg ?? curr.amount_kg,
      b.date ?? curr.date,
      b.staffName ?? curr.staff_name,
      b.notes ?? curr.notes,
      curr.id
    );
    res.json({ log: toCamel(db.prepare('SELECT * FROM feed_logs WHERE id = ?').get(curr.id)) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:id', auth, (req, res) => {
  try {
    db.prepare('DELETE FROM feed_logs WHERE id = ?').run(req.params.id);
    res.json({ message: 'Feed log deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
