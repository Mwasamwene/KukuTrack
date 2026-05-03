const mongoose = require('mongoose');

const flockSchema = new mongoose.Schema({
  farm: { type: mongoose.Schema.Types.ObjectId, ref: 'Farm', required: true },
  batchNumber: { type: String, required: true },
  houseName: { type: String, required: true },
  birdType: {
    type: String,
    enum: ['broiler', 'layer', 'kienyeji', 'improved'],
    required: true,
  },
  initialCount: { type: Number, required: true },
  currentCount: { type: Number, required: true },
  startDate: { type: Date, required: true },
  status: { type: String, enum: ['active', 'sold', 'closed'], default: 'active' },
  notes: { type: String },
}, { timestamps: true });

module.exports = mongoose.model('Flock', flockSchema);
