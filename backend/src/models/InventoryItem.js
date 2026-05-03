const mongoose = require('mongoose');

const inventoryItemSchema = new mongoose.Schema({
  farm: { type: mongoose.Schema.Types.ObjectId, ref: 'Farm', required: true },
  name: { type: String, required: true },
  category: {
    type: String,
    enum: ['commercial_feed', 'local_ingredient', 'medicine', 'equipment', 'other'],
    default: 'commercial_feed',
  },
  currentQty: { type: Number, required: true, default: 0 },
  unit: { type: String, enum: ['kg', 'litres', 'doses', 'bags', 'pieces'], default: 'kg' },
  lowStockThreshold: { type: Number, default: 0 },
  costPerUnit: { type: Number },
}, { timestamps: true });

const stockActivitySchema = new mongoose.Schema({
  farm: { type: mongoose.Schema.Types.ObjectId, ref: 'Farm', required: true },
  item: { type: mongoose.Schema.Types.ObjectId, ref: 'InventoryItem', required: true },
  action: { type: String, enum: ['added', 'used', 'adjusted'], required: true },
  quantity: { type: Number, required: true },
  totalCost: { type: Number },
  date: { type: Date, required: true },
  notes: { type: String },
}, { timestamps: true });

const InventoryItem = mongoose.model('InventoryItem', inventoryItemSchema);
const StockActivity = mongoose.model('StockActivity', stockActivitySchema);

module.exports = { InventoryItem, StockActivity };
