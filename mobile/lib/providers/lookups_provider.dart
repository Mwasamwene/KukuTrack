import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';

class LookupsNotifier extends StateNotifier<Map<String, List<String>>> {
  static const defaults = <String, List<String>>{
    'saleProducts': ['Eggs', 'Live chicken', 'Meat', 'Manure'],
    'paymentMethods': ['Cash', 'Mpesa', 'HaloPesa', 'Airtel Money'],
    'mortalityCauses': ['Coccidiosis', 'Newcastle', 'Fowl Pox', "Marek's Disease", 'Heat Stress', 'Unknown'],
    'adminMethods': ['Drinking water', 'Eye drop', 'Wing-web stab', 'Intramuscular injection', 'Subcutaneous injection', 'Spray'],
    'suppliers': ['Unga Feeds', 'Local market', 'Vetcare', 'Other'],
    'diseases': ['Coccidiosis', 'Newcastle Disease', 'Fowl Typhoid', "Marek's Disease", 'Fowl Pox', 'Infectious Bronchitis', 'Heat Stress', 'Unknown'],
    'inventoryUnits': ['kg', 'litres', 'doses', 'bags', 'pieces'],
    'inventoryFeeds': ['Broiler Starter', 'Broiler Finisher', 'Layer Mash', 'Kienyeji Mash', 'Chick Mash'],
    'inventoryEquipment': ['Drinker', 'Feeder', 'Brooder Heater', 'Egg Tray', 'Weighing Scale'],
    'inventoryMedications': ['Newcastle ND Vaccine', 'Gumboro Vaccine', 'Amprolium', 'Tetracycline', 'Multivitamins'],
  };

  // These categories are fully editable — defaults can be removed.
  static const _editableCategories = {
    'paymentMethods', 'suppliers', 'inventoryFeeds', 'inventoryEquipment', 'inventoryMedications',
  };

  LookupsNotifier() : super(_buildState({}, {})) {
    _load();
  }

  final _db = AppDatabase.instance;

  static Map<String, List<String>> _buildState(
    Map<String, List<String>> custom,
    Set<String> seededCategories,
  ) {
    final result = <String, List<String>>{};
    for (final key in defaults.keys) {
      if (_editableCategories.contains(key) && seededCategories.contains(key)) {
        // Fully editable: use exactly what's in the DB (no default merging).
        result[key] = List<String>.from(custom[key] ?? []);
      } else {
        // Standard: always include defaults, then add custom extras.
        final merged = List<String>.from(defaults[key]!);
        for (final item in (custom[key] ?? [])) {
          if (!merged.contains(item)) merged.add(item);
        }
        result[key] = merged;
      }
    }
    return result;
  }

  Future<void> _load() async {
    final seededCategories = <String>{};
    final custom = <String, List<String>>{};

    for (final key in defaults.keys) {
      custom[key] = await _db.getLookupValues(key);

      if (_editableCategories.contains(key)) {
        final seeded = await _db.getSetting('lookupsSeeded_$key');
        if (seeded == 'true') {
          seededCategories.add(key);
        } else {
          // First run: seed defaults into DB so they become editable.
          for (final item in defaults[key]!) {
            await _db.addLookup(key, item);
          }
          await _db.setSetting('lookupsSeeded_$key', 'true');
          custom[key] = List<String>.from(defaults[key]!);
          seededCategories.add(key);
        }
      }
    }

    _seededCategories = seededCategories;
    state = _buildState(custom, seededCategories);
  }

  Set<String> _seededCategories = {};

  List<String> getList(String key) => state[key] ?? defaults[key] ?? [];

  bool isDefault(String key, String value) {
    if (_editableCategories.contains(key)) return false;
    return (defaults[key] ?? []).contains(value);
  }

  bool isEditable(String key) => _editableCategories.contains(key);

  Future<void> addItem(String key, String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty || getList(key).contains(trimmed)) return;
    await _db.addLookup(key, trimmed);
    final newState = Map<String, List<String>>.from(state);
    newState[key] = [...(newState[key] ?? []), trimmed];
    state = newState;
  }

  Future<void> removeItem(String key, String value) async {
    // For editable categories, allow removing any item.
    // For standard categories, block removal of defaults.
    if (!_editableCategories.contains(key) && isDefault(key, value)) return;
    await _db.removeLookup(key, value);
    final newState = Map<String, List<String>>.from(state);
    newState[key] = List<String>.from(newState[key] ?? [])..remove(value);
    state = newState;
  }
}

final lookupsProvider = StateNotifierProvider<LookupsNotifier, Map<String, List<String>>>(
  (_) => LookupsNotifier(),
);
