const router = require('express').Router();
const auth = require('../middleware/auth');
const MortalityRecord = require('../models/MortalityRecord');
const Flock = require('../models/Flock');
const Farm = require('../models/Farm');

async function userFarmIds(userId) {
  const farms = await Farm.find({ $or: [{ owner: userId }, { workers: userId }] }).select('_id');
  return farms.map((f) => f._id);
}

router.get('/', auth, async (req, res) => {
  try {
    const farmIds = await userFarmIds(req.user._id);
    const records = await MortalityRecord.find({ farm: { $in: farmIds } })
      .populate('flock', 'batchNumber houseName')
      .sort('-date');
    res.json({ records });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, async (req, res) => {
  try {
    const record = await MortalityRecord.create(req.body);
    await Flock.findByIdAndUpdate(req.body.flock, { $inc: { currentCount: -req.body.count } });
    res.status(201).json({ record });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, async (req, res) => {
  try {
    const record = await MortalityRecord.findByIdAndUpdate(req.params.id, req.body, { new: true });
    res.json({ record });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:id', auth, async (req, res) => {
  try {
    await MortalityRecord.findByIdAndDelete(req.params.id);
    res.json({ message: 'Record deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
