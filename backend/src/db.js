const Database = require('better-sqlite3');
const path = require('path');

const db = new Database(process.env.DB_PATH || path.join(__dirname, '..', 'kukutrack.db'));
db.pragma('journal_mode = WAL');
db.pragma('foreign_keys = ON');

db.exec(`
  CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    email TEXT UNIQUE NOT NULL,
    phone TEXT,
    password TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'owner',
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS farms (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    owner_id INTEGER NOT NULL REFERENCES users(id),
    name TEXT NOT NULL,
    location TEXT,
    phone TEXT,
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS farm_workers (
    farm_id INTEGER NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role TEXT NOT NULL DEFAULT 'worker',
    created_at TEXT DEFAULT (datetime('now')),
    PRIMARY KEY (farm_id, user_id)
  );
  CREATE TABLE IF NOT EXISTS flocks (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    farm_id INTEGER NOT NULL REFERENCES farms(id),
    batch_number TEXT NOT NULL,
    house_name TEXT,
    bird_type TEXT NOT NULL,
    initial_count INTEGER NOT NULL DEFAULT 0,
    current_count INTEGER NOT NULL DEFAULT 0,
    start_date TEXT,
    status TEXT NOT NULL DEFAULT 'active',
    notes TEXT,
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS tasks (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    farm_id INTEGER NOT NULL REFERENCES farms(id),
    flock_id INTEGER REFERENCES flocks(id),
    name TEXT NOT NULL,
    bird_type TEXT,
    time_of_day TEXT,
    scheduled_time TEXT,
    date TEXT,
    done INTEGER NOT NULL DEFAULT 0,
    overdue INTEGER NOT NULL DEFAULT 0,
    recurring INTEGER NOT NULL DEFAULT 0,
    notes TEXT,
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS feed_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    farm_id INTEGER NOT NULL REFERENCES farms(id),
    flock_id INTEGER REFERENCES flocks(id),
    feed_type TEXT,
    amount_kg REAL,
    date TEXT,
    staff_name TEXT,
    notes TEXT,
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS egg_collections (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    farm_id INTEGER NOT NULL REFERENCES farms(id),
    flock_id INTEGER REFERENCES flocks(id),
    good_eggs INTEGER DEFAULT 0,
    broken_eggs INTEGER DEFAULT 0,
    total_eggs INTEGER DEFAULT 0,
    date TEXT,
    notes TEXT,
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS mortality_records (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    farm_id INTEGER NOT NULL REFERENCES farms(id),
    flock_id INTEGER REFERENCES flocks(id),
    count INTEGER NOT NULL DEFAULT 0,
    cause TEXT,
    date TEXT,
    notes TEXT,
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS disease_records (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    farm_id INTEGER NOT NULL REFERENCES farms(id),
    flock_id INTEGER REFERENCES flocks(id),
    disease_name TEXT,
    affected_count INTEGER NOT NULL DEFAULT 0,
    treatment TEXT,
    date TEXT,
    notes TEXT,
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS sales (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    farm_id INTEGER NOT NULL REFERENCES farms(id),
    flock_id INTEGER REFERENCES flocks(id),
    product TEXT,
    quantity REAL,
    unit TEXT,
    price_per_unit REAL,
    total_amount REAL,
    buyer TEXT,
    is_credit INTEGER DEFAULT 0,
    is_paid INTEGER DEFAULT 0,
    amount_paid REAL DEFAULT 0,
    payment_method TEXT,
    due_date TEXT,
    date TEXT,
    notes TEXT,
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS inventory_items (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    farm_id INTEGER NOT NULL REFERENCES farms(id),
    name TEXT NOT NULL,
    category TEXT,
    current_qty REAL DEFAULT 0,
    unit TEXT,
    low_stock_threshold REAL DEFAULT 0,
    cost_per_unit REAL DEFAULT 0,
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS stock_activities (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    farm_id INTEGER NOT NULL REFERENCES farms(id),
    item_id INTEGER NOT NULL REFERENCES inventory_items(id),
    action TEXT NOT NULL,
    quantity REAL NOT NULL,
    total_cost REAL,
    date TEXT,
    notes TEXT,
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS vaccination_records (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    farm_id INTEGER NOT NULL REFERENCES farms(id),
    flock_id INTEGER REFERENCES flocks(id),
    vaccine_name TEXT,
    due_date TEXT,
    administered_date TEXT,
    status TEXT DEFAULT 'pending',
    dosage TEXT,
    vet_or_supplier TEXT,
    notes TEXT,
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS weight_records (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    farm_id INTEGER NOT NULL REFERENCES farms(id),
    flock_id INTEGER REFERENCES flocks(id),
    week INTEGER,
    average_weight_g REAL,
    sample_size INTEGER DEFAULT 20,
    date TEXT,
    notes TEXT,
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS alert_rules (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    farm_id INTEGER NOT NULL REFERENCES farms(id),
    type TEXT NOT NULL,
    enabled INTEGER NOT NULL DEFAULT 1,
    config TEXT,
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS alerts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    farm_id INTEGER NOT NULL REFERENCES farms(id),
    rule_type TEXT NOT NULL,
    severity TEXT NOT NULL DEFAULT 'warning',
    title TEXT NOT NULL,
    body TEXT,
    entity_type TEXT,
    entity_id INTEGER,
    dedupe_key TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'open',
    read_by INTEGER REFERENCES users(id),
    read_at TEXT,
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE INDEX IF NOT EXISTS idx_alerts_farm_status ON alerts(farm_id, status);
  CREATE TABLE IF NOT EXISTS assistant_conversations (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    farm_id INTEGER NOT NULL REFERENCES farms(id),
    user_id INTEGER NOT NULL REFERENCES users(id),
    title TEXT,
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS assistant_messages (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    conversation_id INTEGER NOT NULL REFERENCES assistant_conversations(id) ON DELETE CASCADE,
    role TEXT NOT NULL,
    content TEXT NOT NULL,
    created_at TEXT DEFAULT (datetime('now'))
  );
  CREATE TABLE IF NOT EXISTS assistant_pending_actions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    conversation_id INTEGER NOT NULL REFERENCES assistant_conversations(id) ON DELETE CASCADE,
    tool_use_id TEXT NOT NULL,
    tool_name TEXT NOT NULL,
    tool_input TEXT NOT NULL,
    preview TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending',
    created_at TEXT DEFAULT (datetime('now'))
  );
  CREATE INDEX IF NOT EXISTS idx_assistant_messages_conv ON assistant_messages(conversation_id);
`);

db.exec('DROP INDEX IF EXISTS idx_alerts_dedupe_open');
db.exec(
  `CREATE UNIQUE INDEX IF NOT EXISTS idx_alerts_dedupe_active ON alerts(farm_id, dedupe_key) WHERE status != 'resolved'`
);

const farmWorkerColumns = db.prepare('PRAGMA table_info(farm_workers)').all().map((c) => c.name);
if (!farmWorkerColumns.includes('role')) {
  db.exec("ALTER TABLE farm_workers ADD COLUMN role TEXT NOT NULL DEFAULT 'worker'");
}
if (!farmWorkerColumns.includes('created_at')) {
  db.exec("ALTER TABLE farm_workers ADD COLUMN created_at TEXT DEFAULT (datetime('now'))");
}

const BOOL_FIELDS = new Set(['done', 'overdue', 'recurring', 'isCredit', 'isPaid']);

function toCamel(row) {
  if (!row) return null;
  const out = {};
  for (const [k, v] of Object.entries(row)) {
    const camel = k.replace(/_([a-z])/g, (_, c) => c.toUpperCase());
    out[camel] = BOOL_FIELDS.has(camel) ? Boolean(v) : v;
  }
  return out;
}

function getUserFarmIds(userId) {
  return db
    .prepare(
      `SELECT id FROM farms WHERE owner_id = ?
       UNION
       SELECT farm_id AS id FROM farm_workers WHERE user_id = ?`
    )
    .all(userId, userId)
    .map((r) => r.id);
}

module.exports = { db, toCamel, getUserFarmIds };
