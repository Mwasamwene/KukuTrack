const router = require('express').Router();
const auth = require('../middleware/auth');
const { InventoryItem, StockActivity } = require('../models/InventoryItem');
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
    const items = await InventoryItem.find(query).sort('name');
    res.json({ items });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, async (req, res) => {
  try {
    const item = await InventoryItem.create(req.body);
    res.status(201).json({ item });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, async (req, res) => {
  try {
    const item = await InventoryItem.findByIdAndUpdate(req.params.id, req.body, { new: true });
    res.json({ item });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/:id/stock', auth, async (req, res) => {
  try {
    const { action, quantity, totalCost, date, notes, farmId } = req.body;
    const item = await InventoryItem.findById(req.params.id);
    if (!item) return res.status(404).json({ error: 'Item not found' });
    const delta = action === 'added' ? quantity : -quantity;
    item.currentQty = Math.max(0, item.currentQty + delta);
    await item.save();
    const activity = await StockActivity.create({
      farm: farmId || item.farm,
      item: item._id,
      action,
      quantity,
      totalCost,
      date: date || new Date(),
      notes,
    });
    res.json({ item, activity });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/activity', auth, async (req, res) => {
  try {
    const farmIds = await userFarmIds(req.user._id);
    const activities = await StockActivity.find({ farm: { $in: farmIds } })
      .populate('item', 'name unit')
      .sort('-date')
      .limit(50);
    res.json({ activities });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
