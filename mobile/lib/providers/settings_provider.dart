import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';

class SettingsNotifier extends StateNotifier<Map<String, bool>> {
  SettingsNotifier() : super({}) {
    _load();
  }

  final _db = AppDatabase.instance;

  static const _defaults = {
    'alerts': true,
    'tasks': true,
    'stock': true,
    'sync': true,
  };

  Future<void> _load() async {
    final stored = <String, bool>{};
    for (final key in _defaults.keys) {
      final val = await _db.getSetting(key);
      stored[key] = val == 'true' ? true : (val == 'false' ? false : _defaults[key]!);
    }
    state = stored;
  }

  Future<void> toggle(String key) async {
    final newVal = !(state[key] ?? false);
    await _db.setSetting(key, newVal.toString());
    state = {...state, key: newVal};
  }

  bool get alerts => state['alerts'] ?? true;
  bool get tasks => state['tasks'] ?? true;
  bool get stock => state['stock'] ?? true;
  bool get sync => state['sync'] ?? true;
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, Map<String, bool>>(
  (_) => SettingsNotifier(),
);
