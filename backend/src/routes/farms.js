const router = require('express').Router();
const auth = require('../middleware/auth');
const Farm = require('../models/Farm');
const User = require('../models/User');

router.get('/', auth, async (req, res) => {
  try {
    const farms = await Farm.find({ $or: [{ owner: req.user._id }, { workers: req.user._id }] });
    res.json({ farms });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', auth, async (req, res) => {
  try {
    const { name, location, phone } = req.body;
    const farm = await Farm.create({ owner: req.user._id, name, location, phone });
    await User.findByIdAndUpdate(req.user._id, { $addToSet: { farms: farm._id } });
    res.status(201).json({ farm });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/:id', auth, async (req, res) => {
  try {
    const farm = await Farm.findById(req.params.id).populate('owner', 'name email');
    if (!farm) return res.status(404).json({ error: 'Farm not found' });
    res.json({ farm });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/:id', auth, async (req, res) => {
  try {
    const farm = await Farm.findOneAndUpdate(
      { _id: req.params.id, owner: req.user._id },
      req.body,
      { new: true }
    );
    if (!farm) return res.status(404).json({ error: 'Farm not found' });
    res.json({ farm });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.delete('/:id', auth, async (req, res) => {
  try {
    await Farm.findOneAndDelete({ _id: req.params.id, owner: req.user._id });
    res.json({ message: 'Farm deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
