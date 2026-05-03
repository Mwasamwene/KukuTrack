class TaskTemplateModel {
  final String id;
  final String birdType; // broiler | layer | kienyeji | improved
  final String name;
  final String period; // morning | midday | evening
  final String time;
  /// Minimum flock age in days before this task should appear. 0 = from day one.
  final int minAgeDays;

  const TaskTemplateModel({
    required this.id,
    required this.birdType,
    required this.name,
    required this.period,
    required this.time,
    this.minAgeDays = 0,
  });

  factory TaskTemplateModel.fromMap(Map m) => TaskTemplateModel(
        id: (m['id'] ?? '').toString(),
        birdType: (m['birdType'] ?? 'broiler').toString(),
        name: (m['name'] ?? '').toString(),
        period: (m['period'] ?? 'morning').toString(),
        time: (m['time'] ?? '6:00 AM').toString(),
        minAgeDays: int.tryParse(m['minAgeDays']?.toString() ?? '0') ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'birdType': birdType,
        'name': name,
        'period': period,
        'time': time,
        'minAgeDays': minAgeDays,
      };

  String get birdTypeLabel {
    switch (birdType) {
      case 'broiler':
        return 'Broiler';
      case 'layer':
        return 'Layer';
      case 'kienyeji':
        return 'Kienyeji';
      case 'improved':
        return 'Improved Kienyeji';
      default:
        return birdType;
    }
  }
}
