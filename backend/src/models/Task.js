const mongoose = require('mongoose');

const taskSchema = new mongoose.Schema({
  farm: { type: mongoose.Schema.Types.ObjectId, ref: 'Farm', required: true },
  flock: { type: mongoose.Schema.Types.ObjectId, ref: 'Flock' },
  name: { type: String, required: true },
  birdType: { type: String, enum: ['broiler', 'layer', 'kienyeji', 'improved', 'all'] },
  timeOfDay: { type: String, enum: ['morning', 'midday', 'evening'], default: 'morning' },
  scheduledTime: { type: String },
  date: { type: Date, required: true },
  done: { type: Boolean, default: false },
  overdue: { type: Boolean, default: false },
  recurring: { type: Boolean, default: false },
  notes: { type: String },
}, { timestamps: true });

module.exports = mongoose.model('Task', taskSchema);
