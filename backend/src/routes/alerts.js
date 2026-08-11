const router = require('express').Router();
const auth = require('../middleware/auth');
const { db, toCamel, getUserFarmIds } = require('../db');
const { evaluateAll } = require('../services/alertEngine');

const SEVERITY_ORDER = "CASE severity WHEN 'critical' THEN 0 WHEN 'warning' THEN 1 ELSE 2 END";

// Alerts for these rule types represent a real-world action that has to happen
// elsewhere (e.g. administering a vaccine in the mobile app) — they can't be
// manually acknowledged away, only auto-resolved by alertEngine once the
// underlying record actually changes. Otherwise dismissing/reading the alert
// would hide the reminder without the task ever getting done.
const ACTION_ONLY_RULE_TYPES = new Set(['overdue_vaccine']);

router.get('/', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    if (!farmIds.length) return res.json({ alerts: [] });
    evaluateAll(farmIds);

    const params = [];
    let where = `farm_id IN (${farmIds.join(',')})`;
    if (req.query.status && req.query.status !== 'all') {
      where += ' AND status = ?';
      params.push(req.query.status);
    } else if (!req.query.status) {
      where += " AND status = 'open'";
    }
    if (req.query.severity) {
      where += ' AND severity = ?';
      params.push(req.query.severity);
    }

    const rows = db
      .prepare(`SELECT * FROM alerts WHERE ${where} ORDER BY ${SEVERITY_ORDER}, created_at DESC`)
      .all(...params);
    res.json({ alerts: rows.map(toCamel) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/summary', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    if (!farmIds.length) return res.json({ openCount: 0, bySeverity: { critical: 0, warning: 0, info: 0 } });
    evaluateAll(farmIds);

    const rows = db
      .prepare(`SELECT severity, COUNT(*) AS c FROM alerts WHERE farm_id IN (${farmIds.join(',')}) AND status = 'open' GROUP BY severity`)
      .all();
    const bySeverity = { critical: 0, warning: 0, info: 0 };
    let openCount = 0;
    for (const r of rows) {
      bySeverity[r.severity] = r.c;
      openCount += r.c;
    }
    res.json({ openCount, bySeverity });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.patch('/:id/read', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    const alert = db.prepare('SELECT * FROM alerts WHERE id = ?').get(req.params.id);
    if (!alert || !farmIds.includes(alert.farm_id)) return res.status(404).json({ error: 'Alert not found' });
    if (ACTION_ONLY_RULE_TYPES.has(alert.rule_type)) {
      return res.status(400).json({ error: 'This alert clears automatically once the underlying record is updated — it can\'t be marked read manually.' });
    }
    db.prepare(
      `UPDATE alerts SET status = 'read', read_by = ?, read_at = datetime('now'), updated_at = datetime('now') WHERE id = ?`
    ).run(req.user.id, alert.id);
    res.json({ alert: toCamel(db.prepare('SELECT * FROM alerts WHERE id = ?').get(alert.id)) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.patch('/:id/dismiss', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    const alert = db.prepare('SELECT * FROM alerts WHERE id = ?').get(req.params.id);
    if (!alert || !farmIds.includes(alert.farm_id)) return res.status(404).json({ error: 'Alert not found' });
    if (ACTION_ONLY_RULE_TYPES.has(alert.rule_type)) {
      return res.status(400).json({ error: 'This alert clears automatically once the underlying record is updated — it can\'t be dismissed manually.' });
    }
    db.prepare(`UPDATE alerts SET status = 'dismissed', updated_at = datetime('now') WHERE id = ?`).run(alert.id);
    res.json({ alert: toCamel(db.prepare('SELECT * FROM alerts WHERE id = ?').get(alert.id)) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
