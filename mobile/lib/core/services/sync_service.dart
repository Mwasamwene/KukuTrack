import '../database/app_database.dart';
import '../models/flock_model.dart';
import '../models/sale_model.dart';
import '../models/inventory_item_model.dart';
import '../models/mortality_model.dart';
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

class SyncService {
  final _db = AppDatabase.instance;

  Future<SyncResult> syncAll() async {
    final flocks = await _syncFlocks();
    final sales = await _syncSales();
    final inventory = await _syncInventory();
    final mortality = await _syncMortality();
    final diseases = await _syncDiseases();

    return flocks + sales + inventory + mortality + diseases;
  }

  // ─── Flocks ──────────────────────────────────────────────────────────────

  Future<SyncResult> _syncFlocks() async {
    int pushed = 0, pulled = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('flocks');
    for (final v in rows) {
      final f = FlockModel.fromMap(v);
      if (!await SyncMeta.isDirty('flock', f.id)) continue;
      final payload = {
        'name': '${f.batchNumber} · ${f.houseName}',
        'flockType': f.birdType,
        'dateStocked': f.startDate.toIso8601String(),
        'initialCount': f.initialCount,
        'currentCount': f.currentCount,
        'shedLocation': f.houseName,
        'source': f.farmName,
        'isActive': f.status == 'active',
        if (f.notes != null) 'notes': f.notes,
      };

      final serverId = await SyncMeta.getServerId('flock', f.id);
      Map<String, dynamic>? res;
      if (serverId != null) {
        res = await apiPut('/flocks/$serverId', payload);
      } else {
        res = await apiPost('/flocks', payload);
      }

      if (res != null) {
        final sid = (res['_id'] ?? res['id'])?.toString();
        await SyncMeta.markSynced('flock', f.id, serverId: sid);
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push flock ${f.batchNumber}');
      }
    }

    final serverFlocks = await apiGetList('/flocks');
    if (serverFlocks != null) {
      for (final sf in serverFlocks) {
        final serverId = (sf['_id'] ?? sf['id'])?.toString();
        if (serverId == null) continue;
        final localId = await SyncMeta.findLocalId('flock', serverId);
        final flock = FlockModel(
          id: localId ?? 'srv_$serverId',
          farmId: 'server',
          farmName: sf['source']?.toString() ?? '',
          batchNumber: sf['name']?.toString() ?? serverId,
          houseName: sf['shedLocation']?.toString() ?? '',
          birdType: sf['flockType']?.toString() ?? 'broiler',
          initialCount: (sf['initialCount'] as num?)?.toInt() ?? 0,
          currentCount: (sf['currentCount'] as num?)?.toInt() ?? 0,
          startDate: DateTime.tryParse(sf['dateStocked']?.toString() ?? '') ?? DateTime.now(),
          status: sf['isActive'] == true ? 'active' : 'completed',
          notes: sf['notes']?.toString(),
        );
        await _db.upsert('flocks', flock.toMap());
        await SyncMeta.markSynced('flock', flock.id, serverId: serverId);
        pulled++;
      }
    }

    return SyncResult(pushed: pushed, pulled: pulled, failed: failed, errors: errors);
  }

  // ─── Sales ────────────────────────────────────────────────────────────────

  Future<SyncResult> _syncSales() async {
    int pushed = 0, pulled = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('sales');
    for (final v in rows) {
      final s = SaleModel.fromMap(v);
      if (!await SyncMeta.isDirty('sale', s.id)) continue;
      final payload = {
        'productType': s.productType,
        'dateTime': s.saleDate.toIso8601String(),
        'totalAmount': s.totalAmount,
        'amountPaid': s.amountPaid,
        'paymentStatus': s.isPaid ? 'paid' : (s.amountPaid > 0 ? 'partial' : 'outstanding'),
        'paymentMethod': s.paymentMethod,
        'quantity': s.quantity,
        'quantityUnit': s.quantityUnit,
        'pricePerUnit': s.pricePerUnit,
        if (s.buyerName.isNotEmpty) 'buyerName': s.buyerName,
        if (s.notes != null) 'notes': s.notes,
        if (s.dueDate != null) 'dueDate': s.dueDate!.toIso8601String(),
      };

      final serverId = await SyncMeta.getServerId('sale', s.id);
      Map<String, dynamic>? res;
      if (serverId != null) {
        res = await apiPut('/sales/$serverId', payload);
      } else {
        res = await apiPost('/sales', payload);
      }

      if (res != null) {
        final sid = (res['_id'] ?? res['id'])?.toString();
        await SyncMeta.markSynced('sale', s.id, serverId: sid);
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push sale ${s.id}');
      }
    }

    final serverSales = await apiGetList('/sales');
    if (serverSales != null) {
      for (final ss in serverSales) {
        final serverId = (ss['_id'] ?? ss['id'])?.toString();
        if (serverId == null) continue;
        final localId = await SyncMeta.findLocalId('sale', serverId);
        final sale = SaleModel(
          id: localId ?? 'srv_$serverId',
          productType: ss['productType']?.toString() ?? 'eggs',
          quantity: (ss['quantity'] as num?)?.toDouble() ?? 0,
          quantityUnit: ss['quantityUnit']?.toString() ?? 'units',
          pricePerUnit: (ss['pricePerUnit'] as num?)?.toDouble() ?? 0,
          totalAmount: (ss['totalAmount'] as num?)?.toDouble() ?? 0,
          buyerName: ss['buyerName']?.toString() ?? '',
          isCredit: ss['paymentStatus'] != 'paid',
          paymentMethod: ss['paymentMethod']?.toString() ?? 'Cash',
          amountPaid: (ss['amountPaid'] as num?)?.toDouble() ?? 0,
          saleDate: DateTime.tryParse(ss['dateTime']?.toString() ?? '') ?? DateTime.now(),
          dueDate: ss['dueDate'] != null ? DateTime.tryParse(ss['dueDate'].toString()) : null,
          notes: ss['notes']?.toString(),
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
      final payload = {
        'name': item.name,
        'category': _mapCategoryToServer(item.category),
        'quantity': item.quantity,
        'unit': item.unit,
        'dailyUsage': item.dailyUsage,
        'supplier': item.supplier,
        'pricePerUnit': item.pricePerUnit,
        if (item.expiryDate != null) 'expiryDate': item.expiryDate!.toIso8601String(),
      };

      final serverId = await SyncMeta.getServerId('inventory', item.id);
      Map<String, dynamic>? res;
      if (serverId != null) {
        res = await apiPut('/inventory/$serverId', payload);
      } else {
        res = await apiPost('/inventory', payload);
      }

      if (res != null) {
        final sid = (res['_id'] ?? res['id'])?.toString();
        await SyncMeta.markSynced('inventory', item.id, serverId: sid);
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push inventory ${item.name}');
      }
    }

    final serverItems = await apiGetList('/inventory');
    if (serverItems != null) {
      for (final si in serverItems) {
        final serverId = (si['_id'] ?? si['id'])?.toString();
        if (serverId == null) continue;
        final localId = await SyncMeta.findLocalId('inventory', serverId);
        final item = InventoryItemModel(
          id: localId ?? 'srv_$serverId',
          name: si['name']?.toString() ?? '',
          category: _mapCategoryFromServer(si['category']?.toString()),
          quantity: (si['quantity'] as num?)?.toDouble() ?? 0,
          unit: si['unit']?.toString() ?? 'kg',
          threshold: (si['threshold'] as num?)?.toDouble() ?? 0,
          dailyUsage: (si['dailyUsage'] as num?)?.toDouble() ?? 0,
          pricePerUnit: (si['pricePerUnit'] as num?)?.toDouble() ?? 0,
          supplier: si['supplier']?.toString() ?? '',
          expiryDate: si['expiryDate'] != null
              ? DateTime.tryParse(si['expiryDate'].toString())
              : null,
        );
        await _db.upsert('inventory', item.toMap());
        await SyncMeta.markSynced('inventory', item.id, serverId: serverId);
        pulled++;
      }
    }

    return SyncResult(pushed: pushed, pulled: pulled, failed: failed, errors: errors);
  }

  String _mapCategoryToServer(String local) {
    switch (local) {
      case 'commercial_feed':
      case 'local_ingredient':
        return 'feed';
      case 'health':
        return 'health';
      default:
        return 'production';
    }
  }

  String _mapCategoryFromServer(String? server) {
    switch (server) {
      case 'feed':
        return 'commercial_feed';
      case 'health':
        return 'health';
      default:
        return 'equipment';
    }
  }

  // ─── Mortality ────────────────────────────────────────────────────────────

  Future<SyncResult> _syncMortality() async {
    int pushed = 0, pulled = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('mortality');
    for (final v in rows) {
      final m = MortalityModel.fromMap(v);
      if (!await SyncMeta.isDirty('mortality', m.id)) continue;
      final flockServerId = await SyncMeta.getServerId('flock', m.flockId);
      final payload = {
        'birdCount': m.count,
        'reason': m.cause,
        'dateTime': m.date.toIso8601String(),
        if (flockServerId != null) 'flockId': flockServerId,
        if (m.notes != null) 'notes': m.notes,
      };

      final serverId = await SyncMeta.getServerId('mortality', m.id);
      final res = serverId != null
          ? await apiPut('/logs/mortality/$serverId', payload)
          : await apiPost('/logs/mortality', payload);

      if (res != null) {
        final sid = (res['_id'] ?? res['id'])?.toString();
        await SyncMeta.markSynced('mortality', m.id, serverId: sid);
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push mortality ${m.id}');
      }
    }

    final serverRecords = await apiGetList('/logs/mortality');
    if (serverRecords != null) {
      for (final sr in serverRecords) {
        final serverId = (sr['_id'] ?? sr['id'])?.toString();
        if (serverId == null) continue;
        final localId = await SyncMeta.findLocalId('mortality', serverId);
        final serverFlockId = sr['flockId']?.toString();
        final localFlockId = serverFlockId != null
            ? await SyncMeta.findLocalId('flock', serverFlockId) ?? serverFlockId
            : '';

        final record = MortalityModel(
          id: localId ?? 'srv_$serverId',
          count: (sr['birdCount'] as num?)?.toInt() ?? 0,
          flockId: localFlockId,
          flockName: sr['flockName']?.toString() ?? '',
          cause: sr['reason']?.toString() ?? 'Unknown',
          date: DateTime.tryParse(sr['dateTime']?.toString() ?? '') ?? DateTime.now(),
          notes: sr['notes']?.toString(),
        );
        await _db.upsert('mortality', record.toMap());
        await SyncMeta.markSynced('mortality', record.id, serverId: serverId);
        pulled++;
      }
    }

    return SyncResult(pushed: pushed, pulled: pulled, failed: failed, errors: errors);
  }

  // ─── Diseases → backend health events ────────────────────────────────────

  Future<SyncResult> _syncDiseases() async {
    int pushed = 0, pulled = 0, failed = 0;
    final errors = <String>[];

    final rows = await _db.getAll('diseases');
    for (final v in rows) {
      final d = DiseaseModel.fromMap(v);
      if (!await SyncMeta.isDirty('disease', d.id)) continue;
      final flockServerId = await SyncMeta.getServerId('flock', d.flockId);
      final payload = {
        'affectedBirdCount': d.affectedCount,
        'possibleDiagnosis': d.diseaseName,
        'symptoms': [d.diseaseName],
        'severity': 'moderate',
        'dateTime': d.date.toIso8601String(),
        'isResolved': false,
        if (flockServerId != null) 'flockId': flockServerId,
        if (d.treatment != null) 'veterinarian': d.treatment,
        if (d.notes != null) 'notes': d.notes,
      };

      final serverId = await SyncMeta.getServerId('disease', d.id);
      final res = serverId != null
          ? await apiPut('/logs/health/$serverId', payload)
          : await apiPost('/logs/health', payload);

      if (res != null) {
        final sid = (res['_id'] ?? res['id'])?.toString();
        await SyncMeta.markSynced('disease', d.id, serverId: sid);
        pushed++;
      } else {
        failed++;
        errors.add('Failed to push disease ${d.id}');
      }
    }

    final serverEvents = await apiGetList('/logs/health');
    if (serverEvents != null) {
      for (final se in serverEvents) {
        final serverId = (se['_id'] ?? se['id'])?.toString();
        if (serverId == null) continue;
        if (await SyncMeta.findLocalId('disease', serverId) != null) {
          pulled++;
          continue;
        }
        final serverFlockId = se['flockId']?.toString();
        final localFlockId = serverFlockId != null
            ? await SyncMeta.findLocalId('flock', serverFlockId) ?? serverFlockId
            : '';
        final disease = DiseaseModel(
          id: 'srv_$serverId',
          flockId: localFlockId,
          flockName: se['flockName']?.toString() ?? '',
          diseaseName: se['possibleDiagnosis']?.toString() ?? 'Unknown',
          date: DateTime.tryParse(se['dateTime']?.toString() ?? '') ?? DateTime.now(),
          affectedCount: (se['affectedBirdCount'] as num?)?.toInt() ?? 0,
          treatment: se['veterinarian']?.toString(),
          notes: se['notes']?.toString(),
        );
        await _db.upsert('diseases', disease.toMap());
        await SyncMeta.markSynced('disease', disease.id, serverId: serverId);
        pulled++;
      }
    }

    return SyncResult(pushed: pushed, pulled: pulled, failed: failed, errors: errors);
  }
}

final syncService = SyncService();
