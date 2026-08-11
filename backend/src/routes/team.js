const router = require('express').Router();
const bcrypt = require('bcryptjs');
const auth = require('../middleware/auth');
const { db, toCamel } = require('../db');

const ROLES = new Set(['worker', 'manager']);

function getFarm(farmId) {
  return db.prepare('SELECT * FROM farms WHERE id = ?').get(farmId);
}

router.get('/', auth, (req, res) => {
  try {
    const farmId = Number(req.query.farm);
    if (!farmId) return res.status(400).json({ error: 'farm is required' });
    const farm = getFarm(farmId);
    if (!farm) return res.status(404).json({ error: 'Farm not found' });

    const isMember =
      farm.owner_id === req.user.id ||
      db.prepare('SELECT 1 FROM farm_workers WHERE farm_id = ? AND user_id = ?').get(farmId, req.user.id);
    if (!isMember) return res.status(403).json({ error: 'Not a member of this farm' });

    const owner = toCamel(db.prepare('SELECT id, name, email, phone FROM users WHERE id = ?').get(farm.owner_id));
    const workers = db
      .prepare(
        `SELECT u.id, u.name, u.email, u.phone, fw.role, fw.created_at
         FROM farm_workers fw JOIN users u ON u.id = fw.user_id
         WHERE fw.farm_id = ? ORDER BY fw.created_at ASC`
      )
      .all(farmId)
      .map(toCamel);

    res.json({
      members: [{ ...owner, role: 'owner', isOwner: true }, ...workers.map((w) => ({ ...w, isOwner: false }))],
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, async (req, res) => {
  try {
    const { farmId, name, email, password, phone, role } = req.body;
    if (!farmId || !email) return res.status(400).json({ error: 'farmId and email are required' });
    const farm = getFarm(farmId);
    if (!farm) return res.status(404).json({ error: 'Farm not found' });
    if (farm.owner_id !== req.user.id) return res.status(403).json({ error: 'Only the farm owner can manage the team' });

    const memberRole = ROLES.has(role) ? role : 'worker';
    let member = db.prepare('SELECT * FROM users WHERE email = ?').get(email);

    if (!member) {
      if (!name || !password) return res.status(400).json({ error: 'Name and password are required for a new member' });
      if (password.length < 6) return res.status(400).json({ error: 'Password must be at least 6 characters' });
      const hashed = await bcrypt.hash(password, 12);
      const result = db
        .prepare('INSERT INTO users (name, email, password, phone, role) VALUES (?, ?, ?, ?, ?)')
        .run(name, email, hashed, phone || null, 'worker');
      member = db.prepare('SELECT * FROM users WHERE id = ?').get(result.lastInsertRowid);
    }

    if (member.id === farm.owner_id) {
      return res.status(409).json({ error: 'This user already owns the farm' });
    }

    db.prepare('INSERT OR REPLACE INTO farm_workers (farm_id, user_id, role) VALUES (?, ?, ?)').run(
      farmId,
      member.id,
      memberRole
    );

    res.status(201).json({
      member: { id: member.id, name: member.name, email: member.email, phone: member.phone, role: memberRole, isOwner: false },
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:userId', auth, (req, res) => {
  try {
    const { farmId, role } = req.body;
    if (!farmId || !ROLES.has(role)) return res.status(400).json({ error: 'farmId and a valid role are required' });
    const farm = getFarm(farmId);
    if (!farm) return res.status(404).json({ error: 'Farm not found' });
    if (farm.owner_id !== req.user.id) return res.status(403).json({ error: 'Only the farm owner can manage the team' });
    if (Number(req.params.userId) === farm.owner_id) return res.status(400).json({ error: "Can't change the owner's role" });

    const info = db
      .prepare("UPDATE farm_workers SET role = ? WHERE farm_id = ? AND user_id = ?")
      .run(role, farmId, req.params.userId);
    if (!info.changes) return res.status(404).json({ error: 'Team member not found' });
    res.json({ message: 'Role updated' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/:userId/reset-password', auth, async (req, res) => {
  try {
    const { farmId, newPassword } = req.body;
    if (!farmId || !newPassword) return res.status(400).json({ error: 'farmId and newPassword are required' });
    if (newPassword.length < 6) return res.status(400).json({ error: 'Password must be at least 6 characters' });
    const farm = getFarm(farmId);
    if (!farm) return res.status(404).json({ error: 'Farm not found' });
    if (farm.owner_id !== req.user.id) return res.status(403).json({ error: 'Only the farm owner can manage the team' });
    if (Number(req.params.userId) === farm.owner_id) return res.status(400).json({ error: "Can't reset the owner's password here" });

    const isMember = db
      .prepare('SELECT 1 FROM farm_workers WHERE farm_id = ? AND user_id = ?')
      .get(farmId, req.params.userId);
    if (!isMember) return res.status(404).json({ error: 'Team member not found' });

    const hashed = await bcrypt.hash(newPassword, 12);
    db.prepare("UPDATE users SET password = ?, updated_at = datetime('now') WHERE id = ?").run(hashed, req.params.userId);
    res.json({ message: 'Password reset' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:userId', auth, (req, res) => {
  try {
    const farmId = Number(req.query.farm);
    if (!farmId) return res.status(400).json({ error: 'farm is required' });
    const farm = getFarm(farmId);
    if (!farm) return res.status(404).json({ error: 'Farm not found' });
    if (farm.owner_id !== req.user.id) return res.status(403).json({ error: 'Only the farm owner can manage the team' });
    if (Number(req.params.userId) === farm.owner_id) return res.status(400).json({ error: "Can't remove the farm owner" });

    db.prepare('DELETE FROM farm_workers WHERE farm_id = ? AND user_id = ?').run(farmId, req.params.userId);
    res.json({ message: 'Removed from farm' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
