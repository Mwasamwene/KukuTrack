const mongoose = require('mongoose');

const vaccinationSchema = new mongoose.Schema({
  farm: { type: mongoose.Schema.Types.ObjectId, ref: 'Farm', required: true },
  flock: { type: mongoose.Schema.Types.ObjectId, ref: 'Flock', required: true },
  vaccineName: { type: String, required: true },
  dueDate: { type: Date, required: true },
  administeredDate: { type: Date },
  status: { type: String, enum: ['pending', 'done', 'overdue'], default: 'pending' },
  dosage: { type: String },
  vetOrSupplier: { type: String },
  notes: { type: String },
}, { timestamps: true });

module.exports = mongoose.model('VaccinationRecord', vaccinationSchema);
