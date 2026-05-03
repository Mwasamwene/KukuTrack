const mongoose = require('mongoose');

const saleSchema = new mongoose.Schema({
  farm: { type: mongoose.Schema.Types.ObjectId, ref: 'Farm', required: true },
  flock: { type: mongoose.Schema.Types.ObjectId, ref: 'Flock' },
  product: { type: String, enum: ['eggs', 'live_chicken', 'meat', 'manure'], required: true },
  quantity: { type: Number, required: true },
  unit: { type: String },
  pricePerUnit: { type: Number, required: true },
  totalAmount: { type: Number, required: true },
  buyer: { type: String },
  isCredit: { type: Boolean, default: false },
  isPaid: { type: Boolean, default: true },
  amountPaid: { type: Number, default: 0 },
  paymentMethod: { type: String, enum: ['cash', 'mpesa', 'halopesa', 'airtel', 'other'] },
  dueDate: { type: Date },
  date: { type: Date, required: true },
  notes: { type: String },
}, { timestamps: true });

saleSchema.pre('save', function (next) {
  this.totalAmount = this.quantity * this.pricePerUnit;
  if (!this.isCredit) {
    this.isPaid = true;
    this.amountPaid = this.totalAmount;
  }
  next();
});

module.exports = mongoose.model('Sale', saleSchema);
