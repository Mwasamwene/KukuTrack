const router = require('express').Router();
const auth = require('../middleware/auth');
const Farm = require('../models/Farm');
const Flock = require('../models/Flock');
const Task = require('../models/Task');
const EggCollection = require('../models/EggCollection');
const MortalityRecord = require('../models/MortalityRecord');
const Sale = require('../models/Sale');
const { InventoryItem } = require('../models/InventoryItem');
const VaccinationRecord = require('../models/VaccinationRecord');

router.get('/', auth, async (req, res) => {
  try {
    const farms = await Farm.find({ $or: [{ owner: req.user._id }, { workers: req.user._id }] });
    const farmIds = farms.map((f) => f._id);

    const today = new Date();
    today.setHours(0, 0, 0, 0);
    const tomorrow = new Date(today);
    tomorrow.setDate(today.getDate() + 1);
    const weekAgo = new Date(today);
    weekAgo.setDate(today.getDate() - 7);

    const [flocks, tasks, todayEggs, weekMortality, lowStock, overdueVaccines, creditSales] =
      await Promise.all([
        Flock.find({ farm: { $in: farmIds }, status: 'active' }),
        Task.find({ farm: { $in: farmIds }, date: { $gte: today, $lt: tomorrow } }),
        EggCollection.find({ farm: { $in: farmIds }, date: { $gte: today, $lt: tomorrow } }),
        MortalityRecord.find({ farm: { $in: farmIds }, date: { $gte: weekAgo } }),
        InventoryItem.find({
          farm: { $in: farmIds },
          $expr: { $lte: ['$currentQty', '$lowStockThreshold'] },
        }),
        VaccinationRecord.find({ farm: { $in: farmIds }, status: 'overdue' }),
        Sale.find({ farm: { $in: farmIds }, isCredit: true, isPaid: false }),
      ]);

    const totalBirds = flocks.reduce((s, f) => s + f.currentCount, 0);
    const totalEggsToday = todayEggs.reduce((s, e) => s + e.totalEggs, 0);
    const totalMortality7d = weekMortality.reduce((s, m) => s + m.count, 0);
    const tasksDone = tasks.filter((t) => t.done).length;
    const creditBalance = creditSales.reduce((s, sale) => s + (sale.totalAmount - sale.amountPaid), 0);

    res.json({
      totalBirds,
      activeBatches: flocks.length,
      tasksToday: { done: tasksDone, total: tasks.length },
      eggsToday: totalEggsToday,
      mortality7d: totalMortality7d,
      lowStockCount: lowStock.length,
      overdueVaccinesCount: overdueVaccines.length,
      creditBalance,
      farms: farms.length,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
