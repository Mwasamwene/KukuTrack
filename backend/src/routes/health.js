const router = require('express').Router();
const auth = require('../middleware/auth');
const { db, toCamel, getUserFarmIds } = require('../db');

router.get('/', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    if (!farmIds.length) return res.json({ records: [] });
    // mark overdue in bulk before fetching
    db.prepare(
      `UPDATE vaccination_records SET status = 'overdue', updated_at = datetime('now')
       WHERE status = 'pending' AND due_date < datetime('now') AND farm_id IN (${farmIds.join(',')})`
    ).run();
    const rows = db
      .prepare(
        `SELECT vr.*, f.batch_number AS flock_batch_number, f.house_name AS flock_house_name, f.bird_type AS flock_bird_type
         FROM vaccination_records vr LEFT JOIN flocks f ON f.id = vr.flock_id
         WHERE vr.farm_id IN (${farmIds.join(',')})
         ORDER BY vr.due_date ASC`
      )
      .all();
    const records = rows.map((row) => {
      const { flock_batch_number, flock_house_name, flock_bird_type, ...rest } = row;
      const rec = toCamel(rest);
      if (row.flock_id) {
        rec.flock = { id: row.flock_id, batchNumber: flock_batch_number, houseName: flock_house_name, birdType: flock_bird_type };
      }
      return rec;
    });
    res.json({ records });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, (req, res) => {
  try {
    const { farmId, flockId, vaccineName, dueDate, dosage, vetOrSupplier, notes } = req.body;
    const result = db
      .prepare(
        `INSERT INTO vaccination_records (farm_id, flock_id, vaccine_name, due_date, dosage, vet_or_supplier, notes)
         VALUES (?, ?, ?, ?, ?, ?, ?)`
      )
      .run(farmId, flockId || null, vaccineName || null, dueDate || null, dosage || null, vetOrSupplier || null, notes || null);
    const record = toCamel(db.prepare('SELECT * FROM vaccination_records WHERE id = ?').get(result.lastInsertRowid));
    res.status(201).json({ record });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, (req, res) => {
  try {
    const curr = db.prepare('SELECT * FROM vaccination_records WHERE id = ?').get(req.params.id);
    if (!curr) return res.status(404).json({ error: 'Record not found' });
    const b = req.body;
    db.prepare(
      `UPDATE vaccination_records SET vaccine_name = ?, due_date = ?, status = ?, dosage = ?,
       vet_or_supplier = ?, notes = ?, updated_at = datetime('now') WHERE id = ?`
    ).run(
      b.vaccineName ?? curr.vaccine_name,
      b.dueDate ?? curr.due_date,
      b.status ?? curr.status,
      b.dosage ?? curr.dosage,
      b.vetOrSupplier ?? curr.vet_or_supplier,
      b.notes ?? curr.notes,
      curr.id
    );
    res.json({ record: toCamel(db.prepare('SELECT * FROM vaccination_records WHERE id = ?').get(curr.id)) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.patch('/:id/administer', auth, (req, res) => {
  try {
    db.prepare(
      `UPDATE vaccination_records SET status = 'done', administered_date = datetime('now'),
       updated_at = datetime('now') WHERE id = ?`
    ).run(req.params.id);
    const record = toCamel(db.prepare('SELECT * FROM vaccination_records WHERE id = ?').get(req.params.id));
    res.json({ record });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
