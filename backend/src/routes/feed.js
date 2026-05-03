const router = require('express').Router();
const auth = require('../middleware/auth');
const FeedLog = require('../models/FeedLog');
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
    if (req.query.flock) query.flock = req.query.flock;
    const logs = await FeedLog.find(query).populate('flock', 'batchNumber houseName').sort('-date');
    res.json({ logs });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, async (req, res) => {
  try {
    const log = await FeedLog.create(req.body);
    res.status(201).json({ log });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, async (req, res) => {
  try {
    const log = await FeedLog.findByIdAndUpdate(req.params.id, req.body, { new: true });
    res.json({ log });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:id', auth, async (req, res) => {
  try {
    await FeedLog.findByIdAndDelete(req.params.id);
    res.json({ message: 'Feed log deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
