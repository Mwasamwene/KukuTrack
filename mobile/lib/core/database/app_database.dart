import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  // Converts Dart booleans to SQLite integers (0/1)
  static Map<String, dynamic> normBools(Map<String, dynamic> m) =>
      m.map((k, v) => MapEntry(k, v is bool ? (v ? 1 : 0) : v));

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'kukutrack.db');
    return openDatabase(path, version: 7, onCreate: _onCreate, onUpgrade: _onUpgrade);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''CREATE TABLE IF NOT EXISTS task_templates (
        id TEXT PRIMARY KEY, birdType TEXT NOT NULL, name TEXT NOT NULL,
        period TEXT NOT NULL, time TEXT NOT NULL)''');
    }
    if (oldVersion < 3) {
      await db.execute(
          'ALTER TABLE task_templates ADD COLUMN minAgeDays INTEGER NOT NULL DEFAULT 0');
    }
    if (oldVersion < 4) {
      await db.execute('ALTER TABLE sales ADD COLUMN buyerPhone TEXT');
    }
    if (oldVersion < 5) {
      await db.execute('''CREATE TABLE IF NOT EXISTS expenditures (
        id TEXT PRIMARY KEY, category TEXT NOT NULL, description TEXT NOT NULL,
        amount REAL NOT NULL, date TEXT NOT NULL, itemId TEXT, itemName TEXT, notes TEXT)''');
      // Consolidate inventory categories: commercial_feed/local_ingredient -> feed, health -> medication
      await db.execute(
          "UPDATE inventory SET category = 'feed' WHERE category IN ('commercial_feed', 'local_ingredient')");
      await db.execute("UPDATE inventory SET category = 'medication' WHERE category = 'health'");
    }
    if (oldVersion < 6) {
      await db.execute('ALTER TABLE expenditures ADD COLUMN quantity REAL NOT NULL DEFAULT 0');
    }
    if (oldVersion < 7) {
      await db.execute('ALTER TABLE sales ADD COLUMN syncedAmountPaid REAL NOT NULL DEFAULT 0');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''CREATE TABLE farms (
      id TEXT PRIMARY KEY, name TEXT NOT NULL, location TEXT NOT NULL,
      phone TEXT NOT NULL, ownerId TEXT NOT NULL)''');

    await db.execute('''CREATE TABLE flocks (
      id TEXT PRIMARY KEY, farmId TEXT NOT NULL, farmName TEXT NOT NULL,
      batchNumber TEXT NOT NULL, houseName TEXT NOT NULL, birdType TEXT NOT NULL,
      initialCount INTEGER NOT NULL, currentCount INTEGER NOT NULL,
      startDate TEXT NOT NULL, status TEXT NOT NULL, notes TEXT)''');

    await db.execute('''CREATE TABLE tasks (
      id TEXT PRIMARY KEY, name TEXT NOT NULL, birdType TEXT NOT NULL,
      badgeLabel TEXT NOT NULL, period TEXT NOT NULL, time TEXT NOT NULL,
      isDone INTEGER NOT NULL DEFAULT 0, isOverdue INTEGER NOT NULL DEFAULT 0,
      date TEXT NOT NULL)''');

    await db.execute('''CREATE TABLE sales (
      id TEXT PRIMARY KEY, productType TEXT NOT NULL, quantity REAL NOT NULL,
      quantityUnit TEXT NOT NULL, pricePerUnit REAL NOT NULL,
      totalAmount REAL NOT NULL, buyerName TEXT NOT NULL, buyerPhone TEXT,
      isCredit INTEGER NOT NULL DEFAULT 0, paymentMethod TEXT NOT NULL,
      amountPaid REAL NOT NULL, saleDate TEXT NOT NULL,
      dueDate TEXT, notes TEXT, syncedAmountPaid REAL NOT NULL DEFAULT 0)''');

    await db.execute('''CREATE TABLE feed_logs (
      id TEXT PRIMARY KEY, feedType TEXT NOT NULL, flockId TEXT NOT NULL,
      flockName TEXT NOT NULL, amountKg REAL NOT NULL, date TEXT NOT NULL)''');

    await db.execute('''CREATE TABLE eggs (
      id TEXT PRIMARY KEY, flockId TEXT NOT NULL, location TEXT NOT NULL,
      goodEggs INTEGER NOT NULL, brokenEggs INTEGER NOT NULL,
      date TEXT NOT NULL, notes TEXT)''');

    await db.execute('''CREATE TABLE mortality (
      id TEXT PRIMARY KEY, count INTEGER NOT NULL, flockId TEXT NOT NULL,
      flockName TEXT NOT NULL, cause TEXT NOT NULL, date TEXT NOT NULL,
      notes TEXT)''');

    await db.execute('''CREATE TABLE inventory (
      id TEXT PRIMARY KEY, name TEXT NOT NULL, category TEXT NOT NULL,
      quantity REAL NOT NULL, unit TEXT NOT NULL, threshold REAL NOT NULL,
      dailyUsage REAL NOT NULL, pricePerUnit REAL NOT NULL,
      supplier TEXT NOT NULL, expiryDate TEXT)''');

    await db.execute('''CREATE TABLE weights (
      id TEXT PRIMARY KEY, flockId TEXT NOT NULL, batchNumber TEXT NOT NULL,
      week INTEGER NOT NULL, avgWeightGrams REAL NOT NULL,
      sampleSize INTEGER NOT NULL, date TEXT NOT NULL)''');

    await db.execute('''CREATE TABLE health_events (
      id TEXT PRIMARY KEY, flockId TEXT NOT NULL, flockName TEXT NOT NULL,
      eventType TEXT NOT NULL, name TEXT NOT NULL, dose TEXT,
      scheduledDay INTEGER, dueDate TEXT NOT NULL,
      isCompleted INTEGER NOT NULL DEFAULT 0,
      completedDate TEXT, notes TEXT)''');

    await db.execute('''CREATE TABLE diseases (
      id TEXT PRIMARY KEY, flockId TEXT NOT NULL, flockName TEXT NOT NULL,
      diseaseName TEXT NOT NULL, date TEXT NOT NULL,
      affectedCount INTEGER NOT NULL, treatment TEXT, notes TEXT)''');

    await db.execute('''CREATE TABLE settings (
      key TEXT PRIMARY KEY, value TEXT NOT NULL)''');

    await db.execute('''CREATE TABLE lookups (
      category TEXT NOT NULL, value TEXT NOT NULL,
      PRIMARY KEY (category, value))''');

    await db.execute('''CREATE TABLE sync_meta (
      type TEXT NOT NULL, localId TEXT NOT NULL, serverId TEXT,
      isDirty INTEGER NOT NULL DEFAULT 1, syncedAt TEXT,
      PRIMARY KEY (type, localId))''');

    await db.execute('''CREATE TABLE task_templates (
      id TEXT PRIMARY KEY, birdType TEXT NOT NULL, name TEXT NOT NULL,
      period TEXT NOT NULL, time TEXT NOT NULL,
      minAgeDays INTEGER NOT NULL DEFAULT 0)''');

    await db.execute('''CREATE TABLE expenditures (
      id TEXT PRIMARY KEY, category TEXT NOT NULL, description TEXT NOT NULL,
      amount REAL NOT NULL, quantity REAL NOT NULL DEFAULT 0, date TEXT NOT NULL,
      itemId TEXT, itemName TEXT, notes TEXT)''');
  }

  // ─── Generic helpers ───────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getAll(String table) async =>
      (await db).query(table);

  Future<int> count(String table) async {
    final result = await (await db).rawQuery('SELECT COUNT(*) AS c FROM $table');
    return result.first['c'] as int? ?? 0;
  }

  Future<void> upsert(String table, Map<String, dynamic> data) async =>
      (await db).insert(table, normBools(data),
          conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> deleteById(String table, String id) async =>
      (await db).delete(table, where: 'id = ?', whereArgs: [id]);

  // ─── Tasks ─────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getTasksForDate(String datePrefix) async =>
      (await db).query('tasks', where: "date LIKE ?", whereArgs: ['$datePrefix%']);

  // ─── Settings ──────────────────────────────────────────────────────────────

  Future<String?> getSetting(String key) async {
    final rows =
        await (await db).query('settings', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async =>
      (await db).insert('settings', {'key': key, 'value': value},
          conflictAlgorithm: ConflictAlgorithm.replace);

  // ─── Lookups ───────────────────────────────────────────────────────────────

  Future<List<String>> getLookupValues(String category) async {
    final rows = await (await db)
        .query('lookups', where: 'category = ?', whereArgs: [category]);
    return rows.map((r) => r['value'] as String).toList();
  }

  Future<void> addLookup(String category, String value) async =>
      (await db).insert('lookups', {'category': category, 'value': value},
          conflictAlgorithm: ConflictAlgorithm.ignore);

  Future<void> removeLookup(String category, String value) async =>
      (await db).delete('lookups',
          where: 'category = ? AND value = ?', whereArgs: [category, value]);

  // ─── Sync Meta ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> getSyncMeta(String type, String localId) async {
    final rows = await (await db).query('sync_meta',
        where: 'type = ? AND localId = ?', whereArgs: [type, localId]);
    return rows.isEmpty ? null : Map<String, dynamic>.from(rows.first);
  }

  Future<void> upsertSyncMeta(Map<String, dynamic> data) async =>
      (await db).insert('sync_meta', normBools(data),
          conflictAlgorithm: ConflictAlgorithm.replace);

  Future<String?> findSyncLocalId(String type, String serverId) async {
    final rows = await (await db).query('sync_meta',
        where: 'type = ? AND serverId = ?', whereArgs: [type, serverId]);
    return rows.isEmpty ? null : rows.first['localId'] as String?;
  }
}
