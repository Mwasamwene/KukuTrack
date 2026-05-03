require('dotenv').config();
const express = require('express');
const cors = require('cors');
const morgan = require('morgan');
const mongoose = require('mongoose');

const authRoutes = require('./routes/auth');
const farmRoutes = require('./routes/farms');
const flockRoutes = require('./routes/flocks');
const taskRoutes = require('./routes/tasks');
const feedRoutes = require('./routes/feed');
const eggRoutes = require('./routes/eggs');
const mortalityRoutes = require('./routes/mortality');
const saleRoutes = require('./routes/sales');
const inventoryRoutes = require('./routes/inventory');
const healthRoutes = require('./routes/health');
const weightRoutes = require('./routes/weights');
const dashboardRoutes = require('./routes/dashboard');

const app = express();

app.use(cors());
app.use(morgan('dev'));
app.use(express.json());

app.use('/api/auth', authRoutes);
app.use('/api/farms', farmRoutes);
app.use('/api/flocks', flockRoutes);
app.use('/api/tasks', taskRoutes);
app.use('/api/feed', feedRoutes);
app.use('/api/eggs', eggRoutes);
app.use('/api/mortality', mortalityRoutes);
app.use('/api/sales', saleRoutes);
app.use('/api/inventory', inventoryRoutes);
app.use('/api/health', healthRoutes);
app.use('/api/weights', weightRoutes);
app.use('/api/dashboard', dashboardRoutes);

app.get('/api/ping', (req, res) => res.json({ ok: true, ts: Date.now() }));

app.use((err, req, res, next) => {
  console.error(err.stack);
  res.status(err.status || 500).json({ error: err.message || 'Server error' });
});

const PORT = process.env.PORT || 5000;

mongoose
  .connect(process.env.MONGODB_URI)
  .then(() => {
    console.log('MongoDB connected');
    app.listen(PORT, () => console.log(`KukuTrack API running on port ${PORT}`));
  })
  .catch((err) => {
    console.error('MongoDB connection error:', err);
    process.exit(1);
  });
