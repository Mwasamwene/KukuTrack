const router = require('express').Router();
const auth = require('../middleware/auth');
const VaccinationRecord = require('../models/VaccinationRecord');
const Farm = require('../models/Farm');

async function userFarmIds(userId) {
  const farms = await Farm.find({ $or: [{ owner: userId }, { workers: userId }] }).select('_id');
  return farms.map((f) => f._id);
}

router.get('/', auth, async (req, res) => {
  try {
    const farmIds = await userFarmIds(req.user._id);
    const now = new Date();
    const records = await VaccinationRecord.find({ farm: { $in: farmIds } })
      .populate('flock', 'batchNumber houseName birdType')
      .sort('dueDate');
    const overdue = records.filter((r) => r.status === 'pending' && r.dueDate < now);
    overdue.forEach(async (r) => {
      r.status = 'overdue';
      await r.save();
    });
    res.json({ records });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, async (req, res) => {
  try {
    const record = await VaccinationRecord.create(req.body);
    res.status(201).json({ record });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, async (req, res) => {
  try {
    const record = await VaccinationRecord.findByIdAndUpdate(req.params.id, req.body, { new: true });
    if (!record) return res.status(404).json({ error: 'Record not found' });
    res.json({ record });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.patch('/:id/administer', auth, async (req, res) => {
  try {
    const record = await VaccinationRecord.findByIdAndUpdate(
      req.params.id,
      { status: 'done', administeredDate: new Date() },
      { new: true }
    );
    res.json({ record });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
