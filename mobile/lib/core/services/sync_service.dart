import '../database/app_database.dart';
import '../models/farm_model.dart';
import '../models/flock_model.dart';
import '../models/task_model.dart';
import '../models/feed_log_model.dart';
import '../models/egg_collection_model.dart';
import '../models/mortality_model.dart';
import '../models/sale_model.dart';
import '../models/inventory_item_model.dart';
import '../models/health_event_model.dart';
import '../models/weight_record_model.dart';
import '../models/expenditure_model.dart';
import '../models/disease_model.dart';
import '../network/api_client.dart';

// ─── Sync metadata stored in SQLite sync_meta table ────────────────────────

class SyncMeta {
  static final _db = AppDatabase.instance;

  static Future<Map<String, dynamic>> _get(String type, String localId) async =>
      await _db.getSyncMeta(type, localId) ?? {};

  static Future<void> markDirty(String type, String localId) async {
    final existing = await _get(type, localId);
    await _db.upsertSyncMeta({
      'type': type,
      'localId': localId,
      'serverId': existing['serverId'],
      'isDirty': 1,
      'syncedAt': existing['syncedAt'],
    });
  }

  static Future<void> markSynced(String type, String localId, {String? serverId}) async {
    final existing = await _get(type, localId);
    await _db.upsertSyncMeta({
      'type': type,
      'localId': localId,
      'serverId': serverId ?? existing['serverId'],
      'isDirty': 0,
      'syncedAt': DateTime.now().toIso8601String(),
    });
  }

  static Future<String?> getServerId(String type, String localId) async =>
      (await _get(type, localId))['serverId'] as String?;

  static Future<bool> isDirty(String type, String localId) async =>
      (await _get(type, localId))['isDirty'] == 1;

  static Future<String?> findLocalId(String type, String serverId) async =>
      _db.findSyncLocalId(type, serverId);
}

// ─── Sync result ───────────────────────────────────────────────────────────

class SyncResult {
  final int pushed;
  final int pulled;
  final int failed;
  final List<String> errors;

  const SyncResult({
    this.pushed = 0,
    this.pulled = 0,
    this.failed = 0,
    this.errors = const [],
  });

  SyncResult operator +(SyncResult other) => SyncResult(
        pushed: pushed + other.pushed,
        pulled: pulled + other.pulled,
        failed: failed + other.failed,
        errors: [...errors, ...other.errors],
      );
}

// ─── Main Sync Service ──────────────────────────────────────────────────────
//
// Talks to e:\KukuTrack\backend (src/index.js) — NOT the old E:\Backend.
// That backend uses: integer IDs (returned as `id`, not `_id`), resource-named
// response envelopes (e.g. `{flocks: [...]}`, `{flock: {...}}`), and a
// multi-farm model where almost every entity requires a `farmId` and most
// accept an optional `flockId`. See KUKUTRACK_PROJECT_SUMMARY.md for the
// full contract notes.

class SyncService {
  final _db = AppDatabase.instance;

  Future<SyncResult> syncAll() async {
    // Farms and flocks must sync first — everything else needs their server IDs.
    final farms = await _syncFarms();
    final flocks = await _syncFlocks();
    final tasks = await _syncTasks();
    final feed = await _syncFeedLogs();
    final eggs = await _syncEggs();
    final mortality = await _syncMortality();
    final sales = await _syncSales();
    final inventory = await _syncInventory();
    final health = await _syncHealthEvents();
    final weights = await _syncWeights();
    final diseases = await _syncDiseases();
    final stockActivities = await _syncStockActivities();

    return farms +
        flocks +
        tasks +
        feed +
        eggs +
        mortality +
        sales +
        inventory +
        health +
        weights +
        diseases +
        stockActivities;
  }

  // ─── Foreign-key resolution helpers ────────────────────────────────────

  Future<int?> _farmServerId(String localFarmId) async {
    final sid = await SyncMeta.getServerId('farm', localFarmId);
    return sid != null ? int.tryParse(sid) : null;
  }

  Future<int?> _flockServerId(String localFlockId) async {
    final sid = await SyncMeta.getServerId('flock', localFlockId);
    return sid != null ? int.tryParse(sid) : null;
  }

  /// Resolves the server farmId that owns a given local flock.
  Future<int?> _farmServerIdForFlock(String localFlockId) async {
    final rows = await _db.getAll('flocks');
    final match = rows.where((r) => r['id'].toString() == localFlockId);
    if (match.isEmpty) return null;
    return _farmServerId(match.first['farmId'].toString());
  }

  Map<String, dynamic>? _unwrap(Map<String, dynamic>? res, String key) {
    if (res == null) return null;
    final v = res[key];
    if (v is Map) return Map<String, dynamic>.from(v);
    return res;
  }

  // ─── Farms ──────────────────────────────────────────────────────────────

  Future<SyncResult> _syncFarms() async {
    int pushed = 0, pulled = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('farms');
    for (final v in rows) {
      final f = FarmModel.fromMap(v);
      if (!await SyncMeta.isDirty('farm', f.id)) continue;
      final payload = {'name': f.name, 'location': f.location, 'phone': f.phone};

      final serverId = await SyncMeta.getServerId('farm', f.id);
      final res = serverId != null
          ? await apiPut('/farms/$serverId', payload)
          : await apiPost('/farms', payload);
      final farm = _unwrap(res, 'farm');

      if (farm != null && farm['id'] != null) {
        await SyncMeta.markSynced('farm', f.id, serverId: farm['id'].toString());
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push farm ${f.name}');
      }
    }

    final serverFarms = await apiGetList('/farms');
    if (serverFarms != null) {
      for (final sf in serverFarms) {
        final serverId = sf['id']?.toString();
        if (serverId == null) continue;
        final localId = await SyncMeta.findLocalId('farm', serverId);
        final farm = FarmModel(
          id: localId ?? 'srv_$serverId',
          name: sf['name']?.toString() ?? '',
          location: sf['location']?.toString() ?? '',
          phone: sf['phone']?.toString() ?? '',
          ownerId: sf['ownerId']?.toString() ?? '',
        );
        await _db.upsert('farms', farm.toMap());
        await SyncMeta.markSynced('farm', farm.id, serverId: serverId);
        pulled++;
      }
    }

    return SyncResult(pushed: pushed, pulled: pulled, failed: failed, errors: errors);
  }

  // ─── Flocks ─────────────────────────────────────────────────────────────

  Future<SyncResult> _syncFlocks() async {
    int pushed = 0, pulled = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('flocks');
    for (final v in rows) {
      final f = FlockModel.fromMap(v);
      if (!await SyncMeta.isDirty('flock', f.id)) continue;
      final farmServerId = await _farmServerId(f.farmId);
      if (farmServerId == null) continue; // farm not synced yet — retry next pass

      final payload = {
        'farmId': farmServerId,
        'birdType': f.birdType,
        'initialCount': f.initialCount,
        'currentCount': f.currentCount,
        'houseName': f.houseName,
        'startDate': f.startDate.toUtc().toIso8601String(),
        'status': f.status,
        if (f.notes != null) 'notes': f.notes,
      };

      final serverId = await SyncMeta.getServerId('flock', f.id);
      final res = serverId != null
          ? await apiPut('/flocks/$serverId', payload)
          : await apiPost('/flocks', payload);
      final flock = _unwrap(res, 'flock');

      if (flock != null && flock['id'] != null) {
        await SyncMeta.markSynced('flock', f.id, serverId: flock['id'].toString());
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push flock ${f.batchNumber}');
      }
    }

    final serverFlocks = await apiGetList('/flocks');
    if (serverFlocks != null) {
      for (final sf in serverFlocks) {
        final serverId = sf['id']?.toString();
        if (serverId == null) continue;
        final serverFarmId = (sf['farmId'] ?? (sf['farm'] is Map ? sf['farm']['id'] : null))?.toString();
        final localFarmId = serverFarmId != null ? await SyncMeta.findLocalId('farm', serverFarmId) : null;
        if (localFarmId == null) { pulled++; continue; } // unknown farm locally — skip to avoid orphans

        final localId = await SyncMeta.findLocalId('flock', serverId);
        final flock = FlockModel(
          id: localId ?? 'srv_$serverId',
          farmId: localFarmId,
          farmName: sf['farm'] is Map ? (sf['farm']['name']?.toString() ?? '') : '',
          batchNumber: sf['batchNumber']?.toString() ?? serverId,
          houseName: sf['houseName']?.toString() ?? '',
          birdType: sf['birdType']?.toString() ?? 'broiler',
          initialCount: (sf['initialCount'] as num?)?.toInt() ?? 0,
          currentCount: (sf['currentCount'] as num?)?.toInt() ?? 0,
          startDate: DateTime.tryParse(sf['startDate']?.toString() ?? '') ?? DateTime.now(),
          status: sf['status']?.toString() ?? 'active',
          notes: sf['notes']?.toString(),
        );
        await _db.upsert('flocks', flock.toMap());
        await SyncMeta.markSynced('flock', flock.id, serverId: serverId);
        pulled++;
      }
    }

    return SyncResult(pushed: pushed, pulled: pulled, failed: failed, errors: errors);
  }

  // ─── Tasks ──────────────────────────────────────────────────────────────

  Future<SyncResult> _syncTasks() async {
    int pushed = 0, pulled = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('tasks');
    for (final v in rows) {
      final t = TaskModel.fromMap(v);
      if (!await SyncMeta.isDirty('task', t.id)) continue;
      final farmServerId = await _farmServerId(t.farmId);
      if (farmServerId == null) continue; // farm not synced yet — retry next pass

      final payload = {
        'farmId': farmServerId,
        'name': t.name,
        'birdType': t.birdType,
        'timeOfDay': t.period,
        'scheduledTime': t.time,
        'date': t.date.toUtc().toIso8601String(),
        'done': t.isDone,
        'overdue': t.isOverdue,
      };

      final serverId = await SyncMeta.getServerId('task', t.id);
      final res = serverId != null
          ? await apiPut('/tasks/$serverId', payload)
          : await apiPost('/tasks', payload);
      final task = _unwrap(res, 'task');

      if (task != null && task['id'] != null) {
        await SyncMeta.markSynced('task', t.id, serverId: task['id'].toString());
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push task ${t.name}');
      }
    }

    final serverTasks = await apiGetList('/tasks');
    if (serverTasks != null) {
      for (final st in serverTasks) {
        final serverId = st['id']?.toString();
        if (serverId == null) continue;
        if (await SyncMeta.findLocalId('task', serverId) != null) { pulled++; continue; }
        final serverFarmId = st['farmId']?.toString();
        final localFarmId = serverFarmId != null ? await SyncMeta.findLocalId('farm', serverFarmId) : null;
        if (localFarmId == null) { pulled++; continue; } // unknown farm locally — skip to avoid orphans
        final birdType = st['birdType']?.toString() ?? 'all';
        final task = TaskModel(
          id: 'srv_$serverId',
          farmId: localFarmId,
          name: st['name']?.toString() ?? '',
          birdType: birdType,
          badgeLabel: birdType[0].toUpperCase() + birdType.substring(1),
          period: st['timeOfDay']?.toString() ?? 'morning',
          time: st['scheduledTime']?.toString() ?? '',
          isDone: st['done'] == true,
          isOverdue: st['overdue'] == true,
          date: DateTime.tryParse(st['date']?.toString() ?? '') ?? DateTime.now(),
        );
        await _db.upsert('tasks', task.toMap());
        await SyncMeta.markSynced('task', task.id, serverId: serverId);
        pulled++;
      }
    }

    return SyncResult(pushed: pushed, pulled: pulled, failed: failed, errors: errors);
  }

  // ─── Feed Logs ──────────────────────────────────────────────────────────

  Future<SyncResult> _syncFeedLogs() async {
    int pushed = 0, pulled = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('feed_logs');
    for (final v in rows) {
      final l = FeedLogModel.fromMap(v);
      if (!await SyncMeta.isDirty('feedLog', l.id)) continue;
      final farmServerId = await _farmServerIdForFlock(l.flockId);
      if (farmServerId == null) continue;
      final flockServerId = await _flockServerId(l.flockId);

      final payload = {
        'farmId': farmServerId,
        if (flockServerId != null) 'flockId': flockServerId,
        'feedType': l.feedType,
        'amountKg': l.amountKg,
        'date': l.date.toUtc().toIso8601String(),
      };

      final serverId = await SyncMeta.getServerId('feedLog', l.id);
      final res = serverId != null
          ? await apiPut('/feed/$serverId', payload)
          : await apiPost('/feed', payload);
      final log = _unwrap(res, 'log');

      if (log != null && log['id'] != null) {
        await SyncMeta.markSynced('feedLog', l.id, serverId: log['id'].toString());
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push feed log ${l.id}');
      }
    }

    final serverLogs = await apiGetList('/feed');
    if (serverLogs != null) {
      for (final sl in serverLogs) {
        final serverId = sl['id']?.toString();
        if (serverId == null) continue;
        if (await SyncMeta.findLocalId('feedLog', serverId) != null) { pulled++; continue; }
        final serverFlockId = sl['flockId']?.toString();
        final localFlockId = serverFlockId != null ? await SyncMeta.findLocalId('flock', serverFlockId) : null;
        final flockInfo = sl['flock'] is Map ? sl['flock'] as Map : null;
        final log = FeedLogModel(
          id: 'srv_$serverId',
          feedType: sl['feedType']?.toString() ?? '',
          flockId: localFlockId ?? '',
          flockName: flockInfo != null
              ? '${flockInfo['batchNumber'] ?? ''} · ${flockInfo['houseName'] ?? ''}'
              : '',
          amountKg: (sl['amountKg'] as num?)?.toDouble() ?? 0,
          date: DateTime.tryParse(sl['date']?.toString() ?? '') ?? DateTime.now(),
        );
        await _db.upsert('feed_logs', log.toMap());
        await SyncMeta.markSynced('feedLog', log.id, serverId: serverId);
        pulled++;
      }
    }

    return SyncResult(pushed: pushed, pulled: pulled, failed: failed, errors: errors);
  }

  // ─── Egg Collections ────────────────────────────────────────────────────

  Future<SyncResult> _syncEggs() async {
    int pushed = 0, pulled = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('eggs');
    for (final v in rows) {
      final e = EggCollectionModel.fromMap(v);
      if (!await SyncMeta.isDirty('egg', e.id)) continue;
      final farmServerId = await _farmServerIdForFlock(e.flockId);
      if (farmServerId == null) continue;
      final flockServerId = await _flockServerId(e.flockId);

      final payload = {
        'farmId': farmServerId,
        if (flockServerId != null) 'flockId': flockServerId,
        'goodEggs': e.goodEggs,
        'brokenEggs': e.brokenEggs,
        'date': e.date.toUtc().toIso8601String(),
        if (e.notes != null) 'notes': e.notes,
      };

      final serverId = await SyncMeta.getServerId('egg', e.id);
      final res = serverId != null
          ? await apiPut('/eggs/$serverId', payload)
          : await apiPost('/eggs', payload);
      final record = _unwrap(res, 'record');

      if (record != null && record['id'] != null) {
        await SyncMeta.markSynced('egg', e.id, serverId: record['id'].toString());
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push egg collection ${e.id}');
      }
    }

    final serverRecords = await apiGetList('/eggs');
    if (serverRecords != null) {
      for (final sr in serverRecords) {
        final serverId = sr['id']?.toString();
        if (serverId == null) continue;
        if (await SyncMeta.findLocalId('egg', serverId) != null) { pulled++; continue; }
        final serverFlockId = sr['flockId']?.toString();
        final localFlockId = serverFlockId != null ? await SyncMeta.findLocalId('flock', serverFlockId) : null;
        final record = EggCollectionModel(
          id: 'srv_$serverId',
          flockId: localFlockId ?? '',
          location: '',
          goodEggs: (sr['goodEggs'] as num?)?.toInt() ?? 0,
          brokenEggs: (sr['brokenEggs'] as num?)?.toInt() ?? 0,
          date: DateTime.tryParse(sr['date']?.toString() ?? '') ?? DateTime.now(),
          notes: sr['notes']?.toString(),
        );
        await _db.upsert('eggs', record.toMap());
        await SyncMeta.markSynced('egg', record.id, serverId: serverId);
        pulled++;
      }
    }

    return SyncResult(pushed: pushed, pulled: pulled, failed: failed, errors: errors);
  }

  // ─── Mortality ────────────────────────────────────────────────────────────

  Future<SyncResult> _syncMortality() async {
    int pushed = 0, pulled = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('mortality');
    for (final v in rows) {
      final m = MortalityModel.fromMap(v);
      if (!await SyncMeta.isDirty('mortality', m.id)) continue;
      final farmServerId = await _farmServerIdForFlock(m.flockId);
      if (farmServerId == null) continue;
      final flockServerId = await _flockServerId(m.flockId);

      final payload = {
        'farmId': farmServerId,
        if (flockServerId != null) 'flockId': flockServerId,
        'count': m.count,
        'cause': m.cause,
        'date': m.date.toUtc().toIso8601String(),
        if (m.notes != null) 'notes': m.notes,
        // The mobile app already decrements the flock's currentCount locally
        // and pushes it via _syncFlocks() — tell the backend not to also
        // auto-decrement here, or the death count would be applied twice.
        'applyToFlock': false,
      };

      final serverId = await SyncMeta.getServerId('mortality', m.id);
      final res = serverId != null
          ? await apiPut('/mortality/$serverId', payload)
          : await apiPost('/mortality', payload);
      final record = _unwrap(res, 'record');

      if (record != null && record['id'] != null) {
        await SyncMeta.markSynced('mortality', m.id, serverId: record['id'].toString());
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push mortality ${m.id}');
      }
    }

    final serverRecords = await apiGetList('/mortality');
    if (serverRecords != null) {
      for (final sr in serverRecords) {
        final serverId = sr['id']?.toString();
        if (serverId == null) continue;
        if (await SyncMeta.findLocalId('mortality', serverId) != null) { pulled++; continue; }
        final serverFlockId = sr['flockId']?.toString();
        final localFlockId = serverFlockId != null ? await SyncMeta.findLocalId('flock', serverFlockId) : null;
        final flockInfo = sr['flock'] is Map ? sr['flock'] as Map : null;
        final record = MortalityModel(
          id: 'srv_$serverId',
          count: (sr['count'] as num?)?.toInt() ?? 0,
          flockId: localFlockId ?? '',
          flockName: flockInfo != null
              ? '${flockInfo['batchNumber'] ?? ''} · ${flockInfo['houseName'] ?? ''}'
              : '',
          cause: sr['cause']?.toString() ?? 'Unknown',
          date: DateTime.tryParse(sr['date']?.toString() ?? '') ?? DateTime.now(),
          notes: sr['notes']?.toString(),
        );
        await _db.upsert('mortality', record.toMap());
        await SyncMeta.markSynced('mortality', record.id, serverId: serverId);
        pulled++;
      }
    }

    return SyncResult(pushed: pushed, pulled: pulled, failed: failed, errors: errors);
  }

  // ─── Sales ────────────────────────────────────────────────────────────────
  //
  // The backend only accepts incremental payment updates via
  // `PATCH /sales/:id/pay` — it adds whatever amount you send to its running
  // total. We track `syncedAmountPaid` locally (part of SaleModel, so it
  // survives the INSERT-OR-REPLACE upserts used elsewhere) and push only the
  // unsynced delta each sync. `receivePayment()` re-marks the sale dirty, so
  // top-up payments made after the initial sync are picked up here too.

  Future<SyncResult> _syncSales() async {
    int pushed = 0, pulled = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('sales');
    for (final v in rows) {
      final s = SaleModel.fromMap(v);
      if (!await SyncMeta.isDirty('sale', s.id)) continue;
      final farmServerId = await _farmServerId(s.farmId);
      if (farmServerId == null) continue; // farm not synced yet — retry next pass

      final payload = {
        'farmId': farmServerId,
        'product': s.productType,
        'quantity': s.quantity,
        'unit': s.quantityUnit,
        'pricePerUnit': s.pricePerUnit,
        'buyer': s.buyerName,
        'isCredit': s.isCredit,
        'paymentMethod': s.paymentMethod,
        if (s.dueDate != null) 'dueDate': s.dueDate!.toUtc().toIso8601String(),
        'date': s.saleDate.toUtc().toIso8601String(),
        if (s.notes != null) 'notes': s.notes,
      };

      final existingServerId = await SyncMeta.getServerId('sale', s.id);
      final res = existingServerId != null
          ? await apiPut('/sales/$existingServerId', payload)
          : await apiPost('/sales', payload);
      final sale = _unwrap(res, 'sale');

      if (sale == null || sale['id'] == null) {
        failed++;
        errors.add('Failed to push sale ${s.id}');
        continue;
      }

      final saleServerId = sale['id'].toString();
      await SyncMeta.markSynced('sale', s.id, serverId: saleServerId);
      pushed++;

      final unsyncedPayment = s.amountPaid - s.syncedAmountPaid;
      if (s.isCredit && unsyncedPayment > 0) {
        final payRes = await apiPatch('/sales/$saleServerId/pay', {
          'amountPaid': unsyncedPayment,
          'paymentMethod': s.paymentMethod,
        });
        if (payRes != null) {
          await _db.upsert('sales', s.copyWith(syncedAmountPaid: s.amountPaid).toMap());
        }
      }
    }

    final serverSales = await apiGetList('/sales');
    if (serverSales != null) {
      for (final ss in serverSales) {
        final serverId = ss['id']?.toString();
        if (serverId == null) continue;
        if (await SyncMeta.findLocalId('sale', serverId) != null) { pulled++; continue; }
        final serverFarmId = ss['farmId']?.toString();
        final localFarmId = serverFarmId != null ? await SyncMeta.findLocalId('farm', serverFarmId) : null;
        if (localFarmId == null) { pulled++; continue; } // unknown farm locally — skip to avoid orphans
        final amountPaid = (ss['amountPaid'] as num?)?.toDouble() ?? 0;
        final sale = SaleModel(
          id: 'srv_$serverId',
          farmId: localFarmId,
          productType: ss['product']?.toString() ?? 'eggs',
          quantity: (ss['quantity'] as num?)?.toDouble() ?? 0,
          quantityUnit: ss['unit']?.toString() ?? 'units',
          pricePerUnit: (ss['pricePerUnit'] as num?)?.toDouble() ?? 0,
          totalAmount: (ss['totalAmount'] as num?)?.toDouble() ?? 0,
          buyerName: ss['buyer']?.toString() ?? '',
          isCredit: ss['isCredit'] == true,
          paymentMethod: ss['paymentMethod']?.toString() ?? 'Cash',
          amountPaid: amountPaid,
          saleDate: DateTime.tryParse(ss['date']?.toString() ?? '') ?? DateTime.now(),
          dueDate: ss['dueDate'] != null ? DateTime.tryParse(ss['dueDate'].toString()) : null,
          notes: ss['notes']?.toString(),
          syncedAmountPaid: amountPaid, // fresh from server — already reconciled
        );
        await _db.upsert('sales', sale.toMap());
        await SyncMeta.markSynced('sale', sale.id, serverId: serverId);
        pulled++;
      }
    }

    return SyncResult(pushed: pushed, pulled: pulled, failed: failed, errors: errors);
  }

  // ─── Inventory ────────────────────────────────────────────────────────────

  Future<SyncResult> _syncInventory() async {
    int pushed = 0, pulled = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('inventory');
    for (final v in rows) {
      final item = InventoryItemModel.fromMap(v);
      if (!await SyncMeta.isDirty('inventory', item.id)) continue;
      final farmServerId = await _farmServerId(item.farmId);
      if (farmServerId == null) continue; // farm not synced yet — retry next pass

      final payload = {
        'farmId': farmServerId,
        'name': item.name,
        'category': item.category,
        'currentQty': item.quantity,
        'unit': item.unit,
        'lowStockThreshold': item.threshold,
        'costPerUnit': item.pricePerUnit,
      };

      final serverId = await SyncMeta.getServerId('inventory', item.id);
      final res = serverId != null
          ? await apiPut('/inventory/$serverId', payload)
          : await apiPost('/inventory', payload);
      final serverItem = _unwrap(res, 'item');

      if (serverItem != null && serverItem['id'] != null) {
        await SyncMeta.markSynced('inventory', item.id, serverId: serverItem['id'].toString());
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push inventory ${item.name}');
      }
    }

    final serverItems = await apiGetList('/inventory');
    if (serverItems != null) {
      for (final si in serverItems) {
        final serverId = si['id']?.toString();
        if (serverId == null) continue;
        final serverFarmId = si['farmId']?.toString();
        final localFarmId = serverFarmId != null ? await SyncMeta.findLocalId('farm', serverFarmId) : null;
        if (localFarmId == null) continue; // unknown farm locally — skip to avoid orphans
        final localId = await SyncMeta.findLocalId('inventory', serverId);
        final item = InventoryItemModel(
          id: localId ?? 'srv_$serverId',
          farmId: localFarmId,
          name: si['name']?.toString() ?? '',
          category: si['category']?.toString() ?? 'feed',
          quantity: (si['currentQty'] as num?)?.toDouble() ?? 0,
          unit: si['unit']?.toString() ?? 'kg',
          threshold: (si['lowStockThreshold'] as num?)?.toDouble() ?? 0,
          dailyUsage: 0,
          pricePerUnit: (si['costPerUnit'] as num?)?.toDouble() ?? 0,
          supplier: '',
        );
        await _db.upsert('inventory', item.toMap());
        await SyncMeta.markSynced('inventory', item.id, serverId: serverId);
        pulled++;
      }
    }

    return SyncResult(pushed: pushed, pulled: pulled, failed: failed, errors: errors);
  }

  // ─── Health Events → vaccination_records ──────────────────────────────────
  //
  // The backend's /api/health endpoint is vaccination-shaped (vaccineName,
  // dosage, due/administered dates, status pending|done|overdue) — a good
  // fit for HealthEventModel. It has no field for symptom-based disease
  // outbreak logging, so DiseaseModel (record_disease_sheet.dart) has no
  // sync target and stays local-only for now.

  Future<SyncResult> _syncHealthEvents() async {
    int pushed = 0, pulled = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('health_events');
    for (final v in rows) {
      final e = HealthEventModel.fromMap(v);
      if (!await SyncMeta.isDirty('healthEvent', e.id)) continue;
      final farmServerId = await _farmServerIdForFlock(e.flockId);
      if (farmServerId == null) continue;
      final flockServerId = await _flockServerId(e.flockId);

      final payload = {
        'farmId': farmServerId,
        if (flockServerId != null) 'flockId': flockServerId,
        'vaccineName': e.name,
        'dueDate': e.dueDate.toUtc().toIso8601String(),
        if (e.dose != null) 'dosage': e.dose,
        if (e.notes != null) 'notes': e.notes,
      };

      final existingServerId = await SyncMeta.getServerId('healthEvent', e.id);
      final isCreate = existingServerId == null;
      final res = isCreate
          ? await apiPost('/health', payload)
          : await apiPut('/health/$existingServerId', payload);
      final record = _unwrap(res, 'record');

      if (record != null && record['id'] != null) {
        final eventServerId = record['id'].toString();
        await SyncMeta.markSynced('healthEvent', e.id, serverId: eventServerId);
        // The PUT payload above has no status/administeredDate fields — this is
        // the only path that actually marks a vaccination administered
        // server-side, so it must run on updates too, not just first-time
        // creation (isCreate was previously the only trigger, which meant
        // administering an already-synced event — the normal real-world case
        // — never reached the server at all).
        if (e.isCompleted) {
          await apiPatch('/health/$eventServerId/administer', {});
        }
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push health event ${e.name}');
      }
    }

    final serverRecords = await apiGetList('/health');
    if (serverRecords != null) {
      for (final sr in serverRecords) {
        final serverId = sr['id']?.toString();
        if (serverId == null) continue;
        if (await SyncMeta.findLocalId('healthEvent', serverId) != null) { pulled++; continue; }
        final serverFlockId = sr['flockId']?.toString();
        final localFlockId = serverFlockId != null ? await SyncMeta.findLocalId('flock', serverFlockId) : null;
        final flockInfo = sr['flock'] is Map ? sr['flock'] as Map : null;
        final status = sr['status']?.toString() ?? 'pending';
        final event = HealthEventModel(
          id: 'srv_$serverId',
          flockId: localFlockId ?? '',
          flockName: flockInfo != null
              ? '${flockInfo['batchNumber'] ?? ''} · ${flockInfo['houseName'] ?? ''}'
              : '',
          eventType: 'vaccination',
          name: sr['vaccineName']?.toString() ?? '',
          dose: sr['dosage']?.toString(),
          dueDate: DateTime.tryParse(sr['dueDate']?.toString() ?? '') ?? DateTime.now(),
          isCompleted: status == 'done',
          completedDate: sr['administeredDate'] != null
              ? DateTime.tryParse(sr['administeredDate'].toString())
              : null,
          notes: sr['notes']?.toString(),
        );
        await _db.upsert('health_events', event.toMap());
        await SyncMeta.markSynced('healthEvent', event.id, serverId: serverId);
        pulled++;
      }
    }

    return SyncResult(pushed: pushed, pulled: pulled, failed: failed, errors: errors);
  }

  // ─── Weight Records ────────────────────────────────────────────────────────

  Future<SyncResult> _syncWeights() async {
    int pushed = 0, pulled = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('weights');
    for (final v in rows) {
      final w = WeightRecordModel.fromMap(v);
      if (!await SyncMeta.isDirty('weight', w.id)) continue;
      final farmServerId = await _farmServerIdForFlock(w.flockId);
      if (farmServerId == null) continue;
      final flockServerId = await _flockServerId(w.flockId);

      final payload = {
        'farmId': farmServerId,
        if (flockServerId != null) 'flockId': flockServerId,
        'week': w.week,
        'averageWeightG': w.avgWeightGrams,
        'sampleSize': w.sampleSize,
        'date': w.date.toUtc().toIso8601String(),
      };

      final serverId = await SyncMeta.getServerId('weight', w.id);
      final res = serverId != null
          ? await apiPut('/weights/$serverId', payload)
          : await apiPost('/weights', payload);
      final record = _unwrap(res, 'record');

      if (record != null && record['id'] != null) {
        await SyncMeta.markSynced('weight', w.id, serverId: record['id'].toString());
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push weight record ${w.id}');
      }
    }

    final serverRecords = await apiGetList('/weights');
    if (serverRecords != null) {
      for (final sr in serverRecords) {
        final serverId = sr['id']?.toString();
        if (serverId == null) continue;
        if (await SyncMeta.findLocalId('weight', serverId) != null) { pulled++; continue; }
        final serverFlockId = sr['flockId']?.toString();
        final localFlockId = serverFlockId != null ? await SyncMeta.findLocalId('flock', serverFlockId) : null;
        if (localFlockId == null) { pulled++; continue; }
        final record = WeightRecordModel(
          id: 'srv_$serverId',
          flockId: localFlockId,
          batchNumber: '',
          week: (sr['week'] as num?)?.toInt() ?? 1,
          avgWeightGrams: (sr['averageWeightG'] as num?)?.toDouble() ?? 0,
          sampleSize: (sr['sampleSize'] as num?)?.toInt() ?? 0,
          date: DateTime.tryParse(sr['date']?.toString() ?? '') ?? DateTime.now(),
        );
        await _db.upsert('weights', record.toMap());
        await SyncMeta.markSynced('weight', record.id, serverId: serverId);
        pulled++;
      }
    }

    return SyncResult(pushed: pushed, pulled: pulled, failed: failed, errors: errors);
  }

  // ─── Diseases → disease_records ────────────────────────────────────────

  Future<SyncResult> _syncDiseases() async {
    int pushed = 0, pulled = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('diseases');
    for (final v in rows) {
      final d = DiseaseModel.fromMap(v);
      if (!await SyncMeta.isDirty('disease', d.id)) continue;
      final farmServerId = await _farmServerIdForFlock(d.flockId);
      if (farmServerId == null) continue;
      final flockServerId = await _flockServerId(d.flockId);

      final payload = {
        'farmId': farmServerId,
        if (flockServerId != null) 'flockId': flockServerId,
        'diseaseName': d.diseaseName,
        'affectedCount': d.affectedCount,
        if (d.treatment != null) 'treatment': d.treatment,
        'date': d.date.toUtc().toIso8601String(),
        if (d.notes != null) 'notes': d.notes,
      };

      final serverId = await SyncMeta.getServerId('disease', d.id);
      final res = serverId != null
          ? await apiPut('/diseases/$serverId', payload)
          : await apiPost('/diseases', payload);
      final record = _unwrap(res, 'record');

      if (record != null && record['id'] != null) {
        await SyncMeta.markSynced('disease', d.id, serverId: record['id'].toString());
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push disease record ${d.id}');
      }
    }

    final serverRecords = await apiGetList('/diseases');
    if (serverRecords != null) {
      for (final sr in serverRecords) {
        final serverId = sr['id']?.toString();
        if (serverId == null) continue;
        if (await SyncMeta.findLocalId('disease', serverId) != null) { pulled++; continue; }
        final serverFlockId = sr['flockId']?.toString();
        final localFlockId = serverFlockId != null ? await SyncMeta.findLocalId('flock', serverFlockId) : null;
        final flockInfo = sr['flock'] is Map ? sr['flock'] as Map : null;
        final disease = DiseaseModel(
          id: 'srv_$serverId',
          flockId: localFlockId ?? '',
          flockName: flockInfo != null
              ? '${flockInfo['batchNumber'] ?? ''} · ${flockInfo['houseName'] ?? ''}'
              : '',
          diseaseName: sr['diseaseName']?.toString() ?? 'Unknown',
          date: DateTime.tryParse(sr['date']?.toString() ?? '') ?? DateTime.now(),
          affectedCount: (sr['affectedCount'] as num?)?.toInt() ?? 0,
          treatment: sr['treatment']?.toString(),
          notes: sr['notes']?.toString(),
        );
        await _db.upsert('diseases', disease.toMap());
        await SyncMeta.markSynced('disease', disease.id, serverId: serverId);
        pulled++;
      }
    }

    return SyncResult(pushed: pushed, pulled: pulled, failed: failed, errors: errors);
  }

  // ─── Inventory purchase costs → stock_activities ledger (for P&L) ────────
  //
  // Pushes each locally-recorded stock addition to POST /inventory/:id/stock,
  // which both logs the cost in the backend's ledger AND syncs the quantity
  // delta server-side. Requires the item to already be synced (has a server
  // inventory id) — entries for not-yet-synced items retry on the next pass.

  Future<SyncResult> _syncStockActivities() async {
    int pushed = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('expenditures');
    for (final v in rows) {
      final e = ExpenditureModel.fromMap(v);
      if (!await SyncMeta.isDirty('expenditure', e.id)) continue;
      if (e.itemId == null) continue; // no target item — nothing to push
      final itemServerId = await SyncMeta.getServerId('inventory', e.itemId!);
      if (itemServerId == null) continue;

      final res = await apiPost('/inventory/$itemServerId/stock', {
        'action': e.action,
        'quantity': e.quantity,
        'totalCost': e.amount,
        'date': e.date.toUtc().toIso8601String(),
        if (e.notes != null) 'notes': e.notes,
        // False for an item's initial stock — already counted via the
        // item's own creation quantity; applying it again here would
        // double-count. True for a genuine restock not reflected elsewhere.
        'applyToQuantity': e.appliesToInventory,
      });

      if (res != null && res['activity'] != null) {
        final activity = res['activity'] as Map;
        await SyncMeta.markSynced('expenditure', e.id, serverId: activity['id']?.toString());
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push stock activity ${e.id}');
      }
    }

    // No pull side — the ledger is a write-mostly log; local expenditures are
    // the source of truth for what this device recorded.
    return SyncResult(pushed: pushed, pulled: 0, failed: failed, errors: errors);
  }
}

final syncService = SyncService();
