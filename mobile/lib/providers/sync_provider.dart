import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/services/sync_service.dart';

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
  SyncNotifier() : super(const SyncState());

  final _service = SyncService();

  Future<void> syncNow() async {
    if (state.isSyncing) return;
    state = state.copyWith(isSyncing: true, error: null);
    try {
      final result = await _service.syncAll();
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
}

final syncProvider = StateNotifierProvider<SyncNotifier, SyncState>(
  (_) => SyncNotifier(),
);
