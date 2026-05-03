const router = require('express').Router();
const auth = require('../middleware/auth');
const WeightRecord = require('../models/WeightRecord');
const Farm = require('../models/Farm');

async function userFarmIds(userId) {
  const farms = await Farm.find({ $or: [{ owner: userId }, { workers: userId }] }).select('_id');
  return farms.map((f) => f._id);
}

router.get('/', auth, async (req, res) => {
  try {
    const farmIds = await userFarmIds(req.user._id);
    const query = { farm: { $in: farmIds } };
    if (req.query.flock) query.flock = req.query.flock;
    const records = await WeightRecord.find(query)
      .populate('flock', 'batchNumber houseName')
      .sort('week');
    res.json({ records });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, async (req, res) => {
  try {
    const record = await WeightRecord.create(req.body);
    res.status(201).json({ record });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, async (req, res) => {
  try {
    const record = await WeightRecord.findByIdAndUpdate(req.params.id, req.body, { new: true });
    res.json({ record });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
