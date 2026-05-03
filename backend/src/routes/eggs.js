const router = require('express').Router();
const auth = require('../middleware/auth');
const EggCollection = require('../models/EggCollection');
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
    const collections = await EggCollection.find(query)
      .populate('flock', 'batchNumber houseName birdType')
      .sort('-date');
    res.json({ collections });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, async (req, res) => {
  try {
    const record = await EggCollection.create(req.body);
    res.status(201).json({ record });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, async (req, res) => {
  try {
    const record = await EggCollection.findByIdAndUpdate(req.params.id, req.body, { new: true });
    res.json({ record });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:id', auth, async (req, res) => {
  try {
    await EggCollection.findByIdAndDelete(req.params.id);
    res.json({ message: 'Record deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
