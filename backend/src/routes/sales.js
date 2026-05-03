const router = require('express').Router();
const auth = require('../middleware/auth');
const Sale = require('../models/Sale');
const Farm = require('../models/Farm');

async function userFarmIds(userId) {
  const farms = await Farm.find({ $or: [{ owner: userId }, { workers: userId }] }).select('_id');
  return farms.map((f) => f._id);
}

router.get('/', auth, async (req, res) => {
  try {
    const farmIds = await userFarmIds(req.user._id);
    const query = { farm: { $in: farmIds } };
    if (req.query.farm) query.farm = req.query.farm;
    if (req.query.isCredit) query.isCredit = req.query.isCredit === 'true';
    const sales = await Sale.find(query).populate('flock', 'batchNumber birdType').sort('-date');
    res.json({ sales });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, async (req, res) => {
  try {
    const sale = await Sale.create(req.body);
    res.status(201).json({ sale });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, async (req, res) => {
  try {
    const sale = await Sale.findByIdAndUpdate(req.params.id, req.body, { new: true });
    if (!sale) return res.status(404).json({ error: 'Sale not found' });
    res.json({ sale });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.patch('/:id/pay', auth, async (req, res) => {
  try {
    const { amountPaid, paymentMethod } = req.body;
    const sale = await Sale.findById(req.params.id);
    if (!sale) return res.status(404).json({ error: 'Sale not found' });
    sale.amountPaid = (sale.amountPaid || 0) + amountPaid;
    sale.paymentMethod = paymentMethod || sale.paymentMethod;
    if (sale.amountPaid >= sale.totalAmount) sale.isPaid = true;
    await sale.save();
    res.json({ sale });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:id', auth, async (req, res) => {
  try {
    await Sale.findByIdAndDelete(req.params.id);
    res.json({ message: 'Sale deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
