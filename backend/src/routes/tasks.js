const router = require('express').Router();
const auth = require('../middleware/auth');
const Task = require('../models/Task');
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
    if (req.query.date) {
      const d = new Date(req.query.date);
      const next = new Date(d);
      next.setDate(d.getDate() + 1);
      query.date = { $gte: d, $lt: next };
    }
    const tasks = await Task.find(query).sort('date');
    res.json({ tasks });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, async (req, res) => {
  try {
    const task = await Task.create(req.body);
    res.status(201).json({ task });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, async (req, res) => {
  try {
    const task = await Task.findByIdAndUpdate(req.params.id, req.body, { new: true });
    if (!task) return res.status(404).json({ error: 'Task not found' });
    res.json({ task });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:id', auth, async (req, res) => {
  try {
    await Task.findByIdAndDelete(req.params.id);
    res.json({ message: 'Task deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
