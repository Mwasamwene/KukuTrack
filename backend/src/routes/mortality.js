const router = require('express').Router();
const auth = require('../middleware/auth');
const { db, toCamel, getUserFarmIds } = require('../db');

router.get('/', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    if (!farmIds.length) return res.json({ records: [] });
    const rows = db
      .prepare(
        `SELECT mr.*, f.batch_number AS flock_batch_number, f.house_name AS flock_house_name
         FROM mortality_records mr LEFT JOIN flocks f ON f.id = mr.flock_id
         WHERE mr.farm_id IN (${farmIds.join(',')})
         ORDER BY mr.date DESC`
      )
      .all();
    const records = rows.map((row) => {
      const { flock_batch_number, flock_house_name, ...rest } = row;
      const rec = toCamel(rest);
      if (row.flock_id) rec.flock = { id: row.flock_id, batchNumber: flock_batch_number, houseName: flock_house_name };
      return rec;
    });
    res.json({ records });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, (req, res) => {
  try {
    const { farmId, flockId, count, cause, date, notes, applyToFlock } = req.body;
    const result = db
      .prepare(
        `INSERT INTO mortality_records (farm_id, flock_id, count, cause, date, notes)
         VALUES (?, ?, ?, ?, ?, ?)`
      )
      .run(farmId, flockId || null, count || 0, cause || null, date || null, notes || null);
    // applyToFlock defaults true for backward compatibility. Callers pass
    // false when the flock's current_count already reflects this death count
    // via its own sync (the mobile app decrements locally and pushes the
    // flock separately) — otherwise the deduction would apply twice.
    if (flockId && count && applyToFlock !== false) {
      db.prepare("UPDATE flocks SET current_count = MAX(0, current_count - ?), updated_at = datetime('now') WHERE id = ?")
        .run(count, flockId);
    }
    const record = toCamel(db.prepare('SELECT * FROM mortality_records WHERE id = ?').get(result.lastInsertRowid));
    res.status(201).json({ record });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, (req, res) => {
  try {
    const curr = db.prepare('SELECT * FROM mortality_records WHERE id = ?').get(req.params.id);
    if (!curr) return res.status(404).json({ error: 'Record not found' });
    const b = req.body;
    db.prepare(
      `UPDATE mortality_records SET count = ?, cause = ?, date = ?, notes = ?,
       updated_at = datetime('now') WHERE id = ?`
    ).run(b.count ?? curr.count, b.cause ?? curr.cause, b.date ?? curr.date, b.notes ?? curr.notes, curr.id);
    res.json({ record: toCamel(db.prepare('SELECT * FROM mortality_records WHERE id = ?').get(curr.id)) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:id', auth, (req, res) => {
  try {
    db.prepare('DELETE FROM mortality_records WHERE id = ?').run(req.params.id);
    res.json({ message: 'Record deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
