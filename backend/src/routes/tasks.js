const router = require('express').Router();
const auth = require('../middleware/auth');
const { db, toCamel, getUserFarmIds } = require('../db');

router.get('/', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    if (!farmIds.length) return res.json({ tasks: [] });
    const ids = req.query.farm ? [Number(req.query.farm)] : farmIds;
    let sql = `SELECT * FROM tasks WHERE farm_id IN (${ids.join(',')})`;
    const params = [];
    if (req.query.date) {
      const d = new Date(req.query.date);
      const start = new Date(d.getFullYear(), d.getMonth(), d.getDate()).toISOString();
      const end = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1).toISOString();
      sql += ' AND date >= ? AND date < ?';
      params.push(start, end);
    }
    sql += ' ORDER BY date ASC';
    const tasks = db.prepare(sql).all(...params).map(toCamel);
    res.json({ tasks });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, (req, res) => {
  try {
    const { farmId, flockId, name, birdType, timeOfDay, scheduledTime, date, done, overdue, recurring, notes } = req.body;
    const result = db
      .prepare(
        `INSERT INTO tasks (farm_id, flock_id, name, bird_type, time_of_day, scheduled_time, date, done, overdue, recurring, notes)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
      )
      .run(
        farmId, flockId || null, name, birdType || null, timeOfDay || null,
        scheduledTime || null, date || null,
        done ? 1 : 0, overdue ? 1 : 0, recurring ? 1 : 0, notes || null
      );
    const task = toCamel(db.prepare('SELECT * FROM tasks WHERE id = ?').get(result.lastInsertRowid));
    res.status(201).json({ task });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, (req, res) => {
  try {
    const curr = db.prepare('SELECT * FROM tasks WHERE id = ?').get(req.params.id);
    if (!curr) return res.status(404).json({ error: 'Task not found' });
    const b = req.body;
    db.prepare(
      `UPDATE tasks SET name = ?, bird_type = ?, time_of_day = ?, scheduled_time = ?,
       date = ?, done = ?, overdue = ?, recurring = ?, notes = ?, updated_at = datetime('now')
       WHERE id = ?`
    ).run(
      b.name ?? curr.name,
      b.birdType ?? curr.bird_type,
      b.timeOfDay ?? curr.time_of_day,
      b.scheduledTime ?? curr.scheduled_time,
      b.date ?? curr.date,
      b.done !== undefined ? (b.done ? 1 : 0) : curr.done,
      b.overdue !== undefined ? (b.overdue ? 1 : 0) : curr.overdue,
      b.recurring !== undefined ? (b.recurring ? 1 : 0) : curr.recurring,
      b.notes ?? curr.notes,
      curr.id
    );
    res.json({ task: toCamel(db.prepare('SELECT * FROM tasks WHERE id = ?').get(curr.id)) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:id', auth, (req, res) => {
  try {
    db.prepare('DELETE FROM tasks WHERE id = ?').run(req.params.id);
    res.json({ message: 'Task deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
