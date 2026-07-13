const router = require('express').Router();
const auth = require('../middleware/auth');
const { db, toCamel, getUserFarmIds } = require('../db');

router.get('/', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    if (!farmIds.length) return res.json({ farms: [] });
    const farms = db.prepare(`SELECT * FROM farms WHERE id IN (${farmIds.join(',')})`).all();
    res.json({ farms: farms.map(toCamel) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, (req, res) => {
  try {
    const { name, location, phone } = req.body;
    const result = db
      .prepare('INSERT INTO farms (owner_id, name, location, phone) VALUES (?, ?, ?, ?)')
      .run(req.user.id, name, location || null, phone || null);
    const farm = toCamel(db.prepare('SELECT * FROM farms WHERE id = ?').get(result.lastInsertRowid));
    res.status(201).json({ farm });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/:id', auth, (req, res) => {
  try {
    const row = db
      .prepare(
        `SELECT f.*, u.name AS owner_name, u.email AS owner_email
         FROM farms f JOIN users u ON u.id = f.owner_id
         WHERE f.id = ?`
      )
      .get(req.params.id);
    if (!row) return res.status(404).json({ error: 'Farm not found' });
    const { owner_name, owner_email, ...rest } = row;
    const farm = toCamel(rest);
    farm.owner = { id: row.owner_id, name: owner_name, email: owner_email };
    res.json({ farm });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, (req, res) => {
  try {
    const { name, location, phone } = req.body;
    const info = db
      .prepare(
        `UPDATE farms SET name = ?, location = ?, phone = ?, updated_at = datetime('now')
         WHERE id = ? AND owner_id = ?`
      )
      .run(name, location || null, phone || null, req.params.id, req.user.id);
    if (!info.changes) return res.status(404).json({ error: 'Farm not found' });
    res.json({ farm: toCamel(db.prepare('SELECT * FROM farms WHERE id = ?').get(req.params.id)) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:id', auth, (req, res) => {
  try {
    db.prepare('DELETE FROM farms WHERE id = ? AND owner_id = ?').run(req.params.id, req.user.id);
    res.json({ message: 'Farm deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
