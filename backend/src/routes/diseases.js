const router = require('express').Router();
const auth = require('../middleware/auth');
const { db, toCamel, getUserFarmIds } = require('../db');

router.get('/', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    if (!farmIds.length) return res.json({ records: [] });
    const rows = db
      .prepare(
        `SELECT dr.*, f.batch_number AS flock_batch_number, f.house_name AS flock_house_name
         FROM disease_records dr LEFT JOIN flocks f ON f.id = dr.flock_id
         WHERE dr.farm_id IN (${farmIds.join(',')})
         ORDER BY dr.date DESC`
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
    const { farmId, flockId, diseaseName, affectedCount, treatment, date, notes } = req.body;
    const result = db
      .prepare(
        `INSERT INTO disease_records (farm_id, flock_id, disease_name, affected_count, treatment, date, notes)
         VALUES (?, ?, ?, ?, ?, ?, ?)`
      )
      .run(farmId, flockId || null, diseaseName || null, affectedCount || 0, treatment || null, date || null, notes || null);
    const record = toCamel(db.prepare('SELECT * FROM disease_records WHERE id = ?').get(result.lastInsertRowid));
    res.status(201).json({ record });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, (req, res) => {
  try {
    const curr = db.prepare('SELECT * FROM disease_records WHERE id = ?').get(req.params.id);
    if (!curr) return res.status(404).json({ error: 'Record not found' });
    const b = req.body;
    db.prepare(
      `UPDATE disease_records SET disease_name = ?, affected_count = ?, treatment = ?, date = ?, notes = ?,
       updated_at = datetime('now') WHERE id = ?`
    ).run(
      b.diseaseName ?? curr.disease_name,
      b.affectedCount ?? curr.affected_count,
      b.treatment ?? curr.treatment,
      b.date ?? curr.date,
      b.notes ?? curr.notes,
      curr.id
    );
    res.json({ record: toCamel(db.prepare('SELECT * FROM disease_records WHERE id = ?').get(curr.id)) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:id', auth, (req, res) => {
  try {
    db.prepare('DELETE FROM disease_records WHERE id = ?').run(req.params.id);
    res.json({ message: 'Record deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
