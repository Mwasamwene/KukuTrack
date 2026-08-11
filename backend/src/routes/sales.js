const router = require('express').Router();
const auth = require('../middleware/auth');
const { db, toCamel, getUserFarmIds } = require('../db');

router.get('/', auth, (req, res) => {
  try {
    const farmIds = getUserFarmIds(req.user.id);
    if (!farmIds.length) return res.json({ sales: [] });
    const ids = req.query.farm ? [Number(req.query.farm)] : farmIds;
    let sql = `SELECT s.*, f.batch_number AS flock_batch_number, f.bird_type AS flock_bird_type
               FROM sales s LEFT JOIN flocks f ON f.id = s.flock_id
               WHERE s.farm_id IN (${ids.join(',')})`;
    const params = [];
    if (req.query.isCredit !== undefined) {
      sql += ' AND s.is_credit = ?';
      params.push(req.query.isCredit === 'true' ? 1 : 0);
    }
    if (req.query.flock) {
      sql += ' AND s.flock_id = ?';
      params.push(Number(req.query.flock));
    }
    if (req.query.from) {
      sql += ' AND s.date >= ?';
      params.push(req.query.from);
    }
    if (req.query.to) {
      sql += ' AND s.date <= ?';
      params.push(req.query.to);
    }
    sql += ' ORDER BY s.date DESC';
    const rows = db.prepare(sql).all(...params);
    const sales = rows.map((row) => {
      const { flock_batch_number, flock_bird_type, ...rest } = row;
      const sale = toCamel(rest);
      if (row.flock_id) sale.flock = { id: row.flock_id, batchNumber: flock_batch_number, birdType: flock_bird_type };
      return sale;
    });
    res.json({ sales });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, (req, res) => {
  try {
    const { farmId, flockId, product, quantity, unit, pricePerUnit, buyer, isCredit, paymentMethod, dueDate, date, notes } = req.body;
    const totalAmount = (quantity || 0) * (pricePerUnit || 0);
    const credit = isCredit ? 1 : 0;
    const isPaid = credit ? 0 : 1;
    const amountPaid = credit ? 0 : totalAmount;
    const result = db
      .prepare(
        `INSERT INTO sales (farm_id, flock_id, product, quantity, unit, price_per_unit, total_amount,
         buyer, is_credit, is_paid, amount_paid, payment_method, due_date, date, notes)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
      )
      .run(
        farmId, flockId || null, product || null, quantity || null, unit || null,
        pricePerUnit || null, totalAmount, buyer || null, credit, isPaid, amountPaid,
        paymentMethod || null, dueDate || null, date || null, notes || null
      );
    const sale = toCamel(db.prepare('SELECT * FROM sales WHERE id = ?').get(result.lastInsertRowid));
    res.status(201).json({ sale });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, (req, res) => {
  try {
    const curr = db.prepare('SELECT * FROM sales WHERE id = ?').get(req.params.id);
    if (!curr) return res.status(404).json({ error: 'Sale not found' });
    const b = req.body;
    const quantity = b.quantity ?? curr.quantity;
    const pricePerUnit = b.pricePerUnit ?? curr.price_per_unit;
    const totalAmount = quantity * pricePerUnit;
    db.prepare(
      `UPDATE sales SET product = ?, quantity = ?, unit = ?, price_per_unit = ?, total_amount = ?,
       buyer = ?, is_credit = ?, payment_method = ?, due_date = ?, date = ?, notes = ?,
       updated_at = datetime('now') WHERE id = ?`
    ).run(
      b.product ?? curr.product, quantity, b.unit ?? curr.unit, pricePerUnit, totalAmount,
      b.buyer ?? curr.buyer, b.isCredit !== undefined ? (b.isCredit ? 1 : 0) : curr.is_credit,
      b.paymentMethod ?? curr.payment_method, b.dueDate ?? curr.due_date,
      b.date ?? curr.date, b.notes ?? curr.notes, curr.id
    );
    res.json({ sale: toCamel(db.prepare('SELECT * FROM sales WHERE id = ?').get(curr.id)) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.patch('/:id/pay', auth, (req, res) => {
  try {
    const { amountPaid, paymentMethod } = req.body;
    const sale = db.prepare('SELECT * FROM sales WHERE id = ?').get(req.params.id);
    if (!sale) return res.status(404).json({ error: 'Sale not found' });
    const newAmountPaid = (sale.amount_paid || 0) + (amountPaid || 0);
    const isPaid = newAmountPaid >= sale.total_amount ? 1 : 0;
    db.prepare(
      `UPDATE sales SET amount_paid = ?, is_paid = ?, payment_method = ?, updated_at = datetime('now') WHERE id = ?`
    ).run(newAmountPaid, isPaid, paymentMethod || sale.payment_method, sale.id);
    res.json({ sale: toCamel(db.prepare('SELECT * FROM sales WHERE id = ?').get(sale.id)) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:id', auth, (req, res) => {
  try {
    db.prepare('DELETE FROM sales WHERE id = ?').run(req.params.id);
    res.json({ message: 'Sale deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
