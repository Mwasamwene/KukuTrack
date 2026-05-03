const router = require('express').Router();
const auth = require('../middleware/auth');
const Flock = require('../models/Flock');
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
    if (req.query.status) query.status = req.query.status;
    const flocks = await Flock.find(query).populate('farm', 'name location');
    res.json({ flocks });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, async (req, res) => {
  try {
    const { farmId, birdType, initialCount, houseName, startDate, notes } = req.body;
    const count = await Flock.countDocuments({ farm: farmId });
    const batchNumber = `B-${String(count + 1).padStart(3, '0')}`;
    const flock = await Flock.create({
      farm: farmId,
      batchNumber,
      birdType,
      initialCount,
      currentCount: initialCount,
      houseName,
      startDate,
      notes,
    });
    res.status(201).json({ flock });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/:id', auth, async (req, res) => {
  try {
    const flock = await Flock.findById(req.params.id).populate('farm', 'name location');
    if (!flock) return res.status(404).json({ error: 'Flock not found' });
    res.json({ flock });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, async (req, res) => {
  try {
    const flock = await Flock.findByIdAndUpdate(req.params.id, req.body, { new: true });
    if (!flock) return res.status(404).json({ error: 'Flock not found' });
    res.json({ flock });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:id', auth, async (req, res) => {
  try {
    await Flock.findByIdAndDelete(req.params.id);
    res.json({ message: 'Flock deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
