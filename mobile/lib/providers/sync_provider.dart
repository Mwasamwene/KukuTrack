import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/services/sync_service.dart';
import 'disease_provider.dart';
import 'egg_provider.dart';
import 'farm_provider.dart';
import 'feed_log_provider.dart';
import 'flock_provider.dart';
import 'health_provider.dart';
import 'inventory_provider.dart';
import 'mortality_provider.dart';
import 'sale_provider.dart';
import 'task_provider.dart';
import 'weight_provider.dart';

class SyncState {
  final bool isSyncing;
  final DateTime? lastSyncAt;
  final SyncResult? lastResult;
  final String? error;

  const SyncState({
    this.isSyncing = false,
    this.lastSyncAt,
    this.lastResult,
    this.error,
  });

  SyncState copyWith({
    bool? isSyncing,
    DateTime? lastSyncAt,
    SyncResult? lastResult,
    String? error,
  }) =>
      SyncState(
        isSyncing: isSyncing ?? this.isSyncing,
        lastSyncAt: lastSyncAt ?? this.lastSyncAt,
        lastResult: lastResult ?? this.lastResult,
        error: error,
      );
}

class SyncNotifier extends StateNotifier<SyncState> {
  SyncNotifier(this._ref) : super(const SyncState());

  final Ref _ref;
  final _service = SyncService();

  Future<void> syncNow() async {
    if (state.isSyncing) return;
    state = state.copyWith(isSyncing: true, error: null);
    try {
      final result = await _service.syncAll();
      await _reloadProviders();
      state = state.copyWith(
        isSyncing: false,
        lastSyncAt: DateTime.now(),
        lastResult: result,
      );
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        error: e.toString(),
      );
    }
  }

  // Sync writes straight to SQLite; local providers only load once at
  // startup, so anything pulled from the server (e.g. a farm created on the
  // web portal) needs an explicit reload to actually show up in the UI.
  Future<void> _reloadProviders() async {
    await Future.wait([
      _ref.read(farmProvider.notifier).reload(),
      _ref.read(flockProvider.notifier).reload(),
      _ref.read(taskProvider.notifier).reload(),
      _ref.read(feedLogProvider.notifier).reload(),
      _ref.read(eggProvider.notifier).reload(),
      _ref.read(mortalityProvider.notifier).reload(),
      _ref.read(saleProvider.notifier).reload(),
      _ref.read(inventoryProvider.notifier).reload(),
      _ref.read(healthProvider.notifier).reload(),
      _ref.read(weightProvider.notifier).reload(),
      _ref.read(diseaseProvider.notifier).reload(),
    ]);
  }
}

final syncProvider = StateNotifierProvider<SyncNotifier, SyncState>(
  (ref) => SyncNotifier(ref),
);
