const router = require('express').Router();
const auth = require('../middleware/auth');
const { db, toCamel, getUserFarmIds } = require('../db');

router.get('/', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    if (!farmIds.length) return res.json({ flocks: [] });
    const ids = req.query.farm ? [Number(req.query.farm)] : farmIds;
    let sql = `SELECT f.*, fm.name AS farm_name, fm.location AS farm_location
               FROM flocks f JOIN farms fm ON fm.id = f.farm_id
               WHERE f.farm_id IN (${ids.join(',')})`;
    const params = [];
    if (req.query.status) { sql += ' AND f.status = ?'; params.push(req.query.status); }
    const rows = db.prepare(sql).all(...params);
    const flocks = rows.map((row) => {
      const { farm_name, farm_location, ...rest } = row;
      const flock = toCamel(rest);
      flock.farm = { id: row.farm_id, name: farm_name, location: farm_location };
      return flock;
    });
    res.json({ flocks });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, (req, res) => {
  try {
    const { farmId, birdType, initialCount, houseName, startDate, notes } = req.body;
    const count = db.prepare('SELECT COUNT(*) AS c FROM flocks WHERE farm_id = ?').get(farmId).c;
    const batchNumber = `B-${String(count + 1).padStart(3, '0')}`;
    const result = db
      .prepare(
        `INSERT INTO flocks (farm_id, batch_number, bird_type, initial_count, current_count, house_name, start_date, notes)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)`
      )
      .run(farmId, batchNumber, birdType, initialCount, initialCount, houseName || null, startDate || null, notes || null);
    const flock = toCamel(db.prepare('SELECT * FROM flocks WHERE id = ?').get(result.lastInsertRowid));
    res.status(201).json({ flock });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/:id', auth, (req, res) => {
  try {
    const row = db
      .prepare(
        `SELECT f.*, fm.name AS farm_name, fm.location AS farm_location
         FROM flocks f JOIN farms fm ON fm.id = f.farm_id
         WHERE f.id = ?`
      )
      .get(req.params.id);
    if (!row) return res.status(404).json({ error: 'Flock not found' });
    const { farm_name, farm_location, ...rest } = row;
    const flock = toCamel(rest);
    flock.farm = { id: row.farm_id, name: farm_name, location: farm_location };
    res.json({ flock });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, (req, res) => {
  try {
    const curr = db.prepare('SELECT * FROM flocks WHERE id = ?').get(req.params.id);
    if (!curr) return res.status(404).json({ error: 'Flock not found' });
    const b = req.body;
    db.prepare(
      `UPDATE flocks SET bird_type = ?, house_name = ?, status = ?, current_count = ?,
       initial_count = ?, start_date = ?, notes = ?, updated_at = datetime('now') WHERE id = ?`
    ).run(
      b.birdType ?? curr.bird_type,
      b.houseName ?? curr.house_name,
      b.status ?? curr.status,
      b.currentCount ?? curr.current_count,
      b.initialCount ?? curr.initial_count,
      b.startDate ?? curr.start_date,
      b.notes ?? curr.notes,
      curr.id
    );
    res.json({ flock: toCamel(db.prepare('SELECT * FROM flocks WHERE id = ?').get(curr.id)) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:id', auth, (req, res) => {
  try {
    db.prepare('DELETE FROM flocks WHERE id = ?').run(req.params.id);
    res.json({ message: 'Flock deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
