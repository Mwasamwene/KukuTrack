const mongoose = require('mongoose');

const mortalitySchema = new mongoose.Schema({
  farm: { type: mongoose.Schema.Types.ObjectId, ref: 'Farm', required: true },
  flock: { type: mongoose.Schema.Types.ObjectId, ref: 'Flock', required: true },
  count: { type: Number, required: true },
  cause: {
    type: String,
    enum: ['coccidiosis', 'newcastle', 'fowl_pox', 'gumboro', 'typhoid', 'unknown', 'other'],
    default: 'unknown',
  },
  date: { type: Date, required: true },
  notes: { type: String },
}, { timestamps: true });

module.exports = mongoose.model('MortalityRecord', mortalitySchema);
