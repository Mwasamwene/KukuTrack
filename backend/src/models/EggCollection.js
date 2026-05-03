const mongoose = require('mongoose');

const eggCollectionSchema = new mongoose.Schema({
  farm: { type: mongoose.Schema.Types.ObjectId, ref: 'Farm', required: true },
  flock: { type: mongoose.Schema.Types.ObjectId, ref: 'Flock', required: true },
  goodEggs: { type: Number, required: true, default: 0 },
  brokenEggs: { type: Number, default: 0 },
  totalEggs: { type: Number, required: true },
  date: { type: Date, required: true },
  notes: { type: String },
}, { timestamps: true });

eggCollectionSchema.pre('save', function (next) {
  this.totalEggs = this.goodEggs + this.brokenEggs;
  next();
});

module.exports = mongoose.model('EggCollection', eggCollectionSchema);
