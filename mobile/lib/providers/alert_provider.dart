import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/models/alert_model.dart';
import '../core/network/api_client.dart';
import 'settings_provider.dart';

class AlertNotifier extends StateNotifier<List<AlertModel>> {
  AlertNotifier() : super([]);

  /// Pulls open alerts from the server. Server-computed and read-mostly, so
  /// unlike the other providers this isn't backed by local SQLite — it's a
  /// live fetch, refreshed whenever the home screen is opened. Leaves the
  /// previous state in place if offline rather than clearing it to empty.
  Future<void> refresh() async {
    final list = await apiGetList('/alerts');
    if (list == null) return;
    state = list.map((e) => AlertModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> markRead(int id) async {
    final result = await apiPatch('/alerts/$id/read', {});
    if (result != null) state = state.where((a) => a.id != id).toList();
  }

  Future<void> dismiss(int id) async {
    final result = await apiPatch('/alerts/$id/dismiss', {});
    if (result != null) state = state.where((a) => a.id != id).toList();
  }

  List<AlertModel> get overdueVaccines => state.where((a) => a.ruleType == 'overdue_vaccine').toList();
  List<AlertModel> get lowStock => state.where((a) => a.ruleType == 'low_stock').toList();
  List<AlertModel> get creditDue => state.where((a) => a.ruleType == 'credit_due').toList();
}

final alertProvider = StateNotifierProvider<AlertNotifier, List<AlertModel>>((_) => AlertNotifier());

/// Alerts filtered through the settings screen's mute toggles — the first
/// real consumer of those toggles, which previously had nothing wired to them.
final visibleAlertsProvider = Provider<List<AlertModel>>((ref) {
  final all = ref.watch(alertProvider);
  final settings = ref.watch(settingsProvider);
  if (!(settings['alerts'] ?? true)) return const [];
  if (settings['stock'] ?? true) return all;
  return all.where((a) => a.ruleType != 'low_stock').toList();
});
