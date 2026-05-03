class VaccineEntry {
  /// Unique key within a bird type — used to build idempotent event IDs.
  final String key;
  final String name;
  final String dose;
  /// Day number from the batch start date when this vaccine is due.
  final int day;
  /// Typical administration method shown as a hint.
  final String method;

  const VaccineEntry({
    required this.key,
    required this.name,
    required this.dose,
    required this.day,
    required this.method,
  });
}

class VaccineSchedules {
  static const broiler = <VaccineEntry>[
    VaccineEntry(key: 'nd_1',  name: 'Newcastle Disease', dose: '1st Dose',         day: 7,  method: 'Eye drop / Drinking water'),
    VaccineEntry(key: 'ibd_1', name: 'Gumboro (IBD)',     dose: '1st Dose',         day: 14, method: 'Drinking water'),
    VaccineEntry(key: 'fp_1',  name: 'Fowl Pox',          dose: '1st Dose',         day: 14, method: 'Wing-web stab'),
    VaccineEntry(key: 'nd_2',  name: 'Newcastle Disease', dose: '2nd Dose',         day: 21, method: 'Eye drop / Drinking water'),
    VaccineEntry(key: 'ibd_2', name: 'Gumboro (IBD)',     dose: '2nd Dose',         day: 28, method: 'Drinking water'),
  ];

  static const layer = <VaccineEntry>[
    VaccineEntry(key: 'mrk_1', name: "Marek's Disease",   dose: '1st Dose',         day: 1,   method: 'Subcutaneous injection'),
    VaccineEntry(key: 'nd_1',  name: 'Newcastle Disease', dose: '1st Dose',         day: 7,   method: 'Eye drop / Drinking water'),
    VaccineEntry(key: 'ibd_1', name: 'Gumboro (IBD)',     dose: '1st Dose',         day: 14,  method: 'Drinking water'),
    VaccineEntry(key: 'nd_2',  name: 'Newcastle Disease', dose: '2nd Dose',         day: 21,  method: 'Eye drop / Drinking water'),
    VaccineEntry(key: 'ibd_2', name: 'Gumboro (IBD)',     dose: '2nd Dose',         day: 28,  method: 'Drinking water'),
    VaccineEntry(key: 'fp_1',  name: 'Fowl Pox',          dose: '1st Dose',         day: 42,  method: 'Wing-web stab'),
    VaccineEntry(key: 'ft_1',  name: 'Fowl Typhoid',      dose: '1st Dose',         day: 56,  method: 'Intramuscular injection'),
    VaccineEntry(key: 'nd_3',  name: 'Newcastle Disease', dose: '3rd Dose (Booster)', day: 112, method: 'Drinking water'),
    VaccineEntry(key: 'nd_4',  name: 'Newcastle Disease', dose: '4th Dose (Booster)', day: 196, method: 'Drinking water'),
  ];

  static const kienyeji = <VaccineEntry>[
    VaccineEntry(key: 'nd_1', name: 'Newcastle Disease', dose: '1st Dose',           day: 7,   method: 'Eye drop / Drinking water'),
    VaccineEntry(key: 'nd_2', name: 'Newcastle Disease', dose: '2nd Dose',           day: 21,  method: 'Eye drop / Drinking water'),
    VaccineEntry(key: 'fp_1', name: 'Fowl Pox',          dose: '1st Dose',           day: 42,  method: 'Wing-web stab'),
    VaccineEntry(key: 'ft_1', name: 'Fowl Typhoid',      dose: '1st Dose',           day: 56,  method: 'Intramuscular injection'),
    VaccineEntry(key: 'nd_3', name: 'Newcastle Disease', dose: 'Booster',            day: 112, method: 'Drinking water'),
  ];

  static List<VaccineEntry> forBirdType(String birdType) {
    switch (birdType) {
      case 'layer':
        return layer;
      case 'kienyeji':
      case 'improved':
        return kienyeji;
      default:
        return broiler;
    }
  }
}
