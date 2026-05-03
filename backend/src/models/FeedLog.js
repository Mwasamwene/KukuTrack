const mongoose = require('mongoose');

const feedLogSchema = new mongoose.Schema({
  farm: { type: mongoose.Schema.Types.ObjectId, ref: 'Farm', required: true },
  flock: { type: mongoose.Schema.Types.ObjectId, ref: 'Flock', required: true },
  feedType: {
    type: String,
    enum: ['chick_mash', 'grower_mash', 'layer_mash', 'finisher', 'other'],
    required: true,
  },
  amountKg: { type: Number, required: true },
  date: { type: Date, required: true },
  staffName: { type: String },
  notes: { type: String },
}, { timestamps: true });

module.exports = mongoose.model('FeedLog', feedLogSchema);
