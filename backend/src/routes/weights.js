const router = require('express').Router();
const auth = require('../middleware/auth');
const { db, toCamel, getUserFarmIds } = require('../db');

router.get('/', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    if (!farmIds.length) return res.json({ records: [] });
    let sql = `SELECT wr.*, f.batch_number AS flock_batch_number, f.house_name AS flock_house_name
               FROM weight_records wr LEFT JOIN flocks f ON f.id = wr.flock_id
               WHERE wr.farm_id IN (${farmIds.join(',')})`;
    const params = [];
    if (req.query.flock) { sql += ' AND wr.flock_id = ?'; params.push(req.query.flock); }
    sql += ' ORDER BY wr.week ASC';
    const rows = db.prepare(sql).all(...params);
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
    const { farmId, flockId, week, averageWeightG, sampleSize, date, notes } = req.body;
    const result = db
      .prepare(
        `INSERT INTO weight_records (farm_id, flock_id, week, average_weight_g, sample_size, date, notes)
         VALUES (?, ?, ?, ?, ?, ?, ?)`
      )
      .run(farmId, flockId || null, week || null, averageWeightG || null, sampleSize || 20, date || null, notes || null);
    const record = toCamel(db.prepare('SELECT * FROM weight_records WHERE id = ?').get(result.lastInsertRowid));
    res.status(201).json({ record });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, (req, res) => {
  try {
    const curr = db.prepare('SELECT * FROM weight_records WHERE id = ?').get(req.params.id);
    if (!curr) return res.status(404).json({ error: 'Record not found' });
    const b = req.body;
    db.prepare(
      `UPDATE weight_records SET week = ?, average_weight_g = ?, sample_size = ?, date = ?, notes = ?,
       updated_at = datetime('now') WHERE id = ?`
    ).run(
      b.week ?? curr.week,
      b.averageWeightG ?? curr.average_weight_g,
      b.sampleSize ?? curr.sample_size,
      b.date ?? curr.date,
      b.notes ?? curr.notes,
      curr.id
    );
    res.json({ record: toCamel(db.prepare('SELECT * FROM weight_records WHERE id = ?').get(curr.id)) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
