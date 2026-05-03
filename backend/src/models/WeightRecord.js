const mongoose = require('mongoose');

const weightRecordSchema = new mongoose.Schema({
  farm: { type: mongoose.Schema.Types.ObjectId, ref: 'Farm', required: true },
  flock: { type: mongoose.Schema.Types.ObjectId, ref: 'Flock', required: true },
  week: { type: Number, required: true },
  averageWeightG: { type: Number, required: true },
  sampleSize: { type: Number, default: 20 },
  date: { type: Date, required: true },
  notes: { type: String },
}, { timestamps: true });

module.exports = mongoose.model('WeightRecord', weightRecordSchema);
