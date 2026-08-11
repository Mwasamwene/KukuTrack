require('dotenv').config();
const express = require('express');
const cors = require('cors');
const morgan = require('morgan');

require('./db'); // initialize SQLite and create tables

const authRoutes = require('./routes/auth');
const farmRoutes = require('./routes/farms');
const flockRoutes = require('./routes/flocks');
const taskRoutes = require('./routes/tasks');
const feedRoutes = require('./routes/feed');
const eggRoutes = require('./routes/eggs');
const mortalityRoutes = require('./routes/mortality');
const diseaseRoutes = require('./routes/diseases');
const saleRoutes = require('./routes/sales');
const inventoryRoutes = require('./routes/inventory');
const healthRoutes = require('./routes/health');
const weightRoutes = require('./routes/weights');
const dashboardRoutes = require('./routes/dashboard');
const reportRoutes = require('./routes/reports');
const teamRoutes = require('./routes/team');
const alertRoutes = require('./routes/alerts');
const assistantRoutes = require('./routes/assistant');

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
app.use('/api/diseases', diseaseRoutes);
app.use('/api/sales', saleRoutes);
app.use('/api/inventory', inventoryRoutes);
app.use('/api/health', healthRoutes);
app.use('/api/weights', weightRoutes);
app.use('/api/dashboard', dashboardRoutes);
app.use('/api/reports', reportRoutes);
app.use('/api/team', teamRoutes);
app.use('/api/alerts', alertRoutes);
app.use('/api/assistant', assistantRoutes);

app.get('/api/ping', (req, res) => res.json({ ok: true, ts: Date.now() }));

app.use((err, req, res, next) => {
  console.error(err.stack);
  res.status(err.status || 500).json({ error: err.message || 'Server error' });
});

const PORT = process.env.PORT || 5000;
app.listen(PORT, () => console.log(`KukuTrack API running on port ${PORT}`));
