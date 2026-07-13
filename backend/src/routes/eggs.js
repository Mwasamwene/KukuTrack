const router = require('express').Router();
const auth = require('../middleware/auth');
const { db, toCamel, getUserFarmIds } = require('../db');

router.get('/', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    if (!farmIds.length) return res.json({ collections: [] });
    const ids = req.query.farm ? [Number(req.query.farm)] : farmIds;
    let sql = `SELECT ec.*, f.batch_number AS flock_batch_number, f.house_name AS flock_house_name, f.bird_type AS flock_bird_type
               FROM egg_collections ec LEFT JOIN flocks f ON f.id = ec.flock_id
               WHERE ec.farm_id IN (${ids.join(',')})`;
    const params = [];
    if (req.query.flock) { sql += ' AND ec.flock_id = ?'; params.push(req.query.flock); }
    sql += ' ORDER BY ec.date DESC';
    const rows = db.prepare(sql).all(...params);
    const collections = rows.map((row) => {
      const { flock_batch_number, flock_house_name, flock_bird_type, ...rest } = row;
      const rec = toCamel(rest);
      if (row.flock_id) {
        rec.flock = { id: row.flock_id, batchNumber: flock_batch_number, houseName: flock_house_name, birdType: flock_bird_type };
      }
      return rec;
    });
    res.json({ collections });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, (req, res) => {
  try {
    const { farmId, flockId, goodEggs, brokenEggs, date, notes } = req.body;
    const totalEggs = (goodEggs || 0) + (brokenEggs || 0);
    const result = db
      .prepare(
        `INSERT INTO egg_collections (farm_id, flock_id, good_eggs, broken_eggs, total_eggs, date, notes)
         VALUES (?, ?, ?, ?, ?, ?, ?)`
      )
      .run(farmId, flockId || null, goodEggs || 0, brokenEggs || 0, totalEggs, date || null, notes || null);
    const record = toCamel(db.prepare('SELECT * FROM egg_collections WHERE id = ?').get(result.lastInsertRowid));
    res.status(201).json({ record });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, (req, res) => {
  try {
    const curr = db.prepare('SELECT * FROM egg_collections WHERE id = ?').get(req.params.id);
    if (!curr) return res.status(404).json({ error: 'Record not found' });
    const b = req.body;
    const goodEggs = b.goodEggs ?? curr.good_eggs;
    const brokenEggs = b.brokenEggs ?? curr.broken_eggs;
    db.prepare(
      `UPDATE egg_collections SET good_eggs = ?, broken_eggs = ?, total_eggs = ?, date = ?, notes = ?,
       updated_at = datetime('now') WHERE id = ?`
    ).run(goodEggs, brokenEggs, goodEggs + brokenEggs, b.date ?? curr.date, b.notes ?? curr.notes, curr.id);
    res.json({ record: toCamel(db.prepare('SELECT * FROM egg_collections WHERE id = ?').get(curr.id)) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:id', auth, (req, res) => {
  try {
    db.prepare('DELETE FROM egg_collections WHERE id = ?').run(req.params.id);
    res.json({ message: 'Record deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
