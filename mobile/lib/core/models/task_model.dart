class TaskModel {
  final String id;
  final String farmId;
  final String name;
  final String birdType; // broiler | layer | kienyeji | all
  final String badgeLabel; // display label e.g. "Broiler"
  final String period; // morning | midday | evening
  final String time; // e.g. "6:00 AM"
  final bool isDone;
  final bool isOverdue;
  final DateTime date;

  const TaskModel({
    required this.id,
    required this.farmId,
    required this.name,
    required this.birdType,
    required this.badgeLabel,
    required this.period,
    required this.time,
    required this.isDone,
    required this.isOverdue,
    required this.date,
  });

  TaskModel copyWith({
    String? id,
    String? farmId,
    String? name,
    String? birdType,
    String? badgeLabel,
    String? period,
    String? time,
    bool? isDone,
    bool? isOverdue,
    DateTime? date,
  }) =>
      TaskModel(
        id: id ?? this.id,
        farmId: farmId ?? this.farmId,
        name: name ?? this.name,
        birdType: birdType ?? this.birdType,
        badgeLabel: badgeLabel ?? this.badgeLabel,
        period: period ?? this.period,
        time: time ?? this.time,
        isDone: isDone ?? this.isDone,
        isOverdue: isOverdue ?? this.isOverdue,
        date: date ?? this.date,
      );

  factory TaskModel.fromMap(Map m) => TaskModel(
        id: (m['id'] ?? '').toString(),
        farmId: (m['farmId'] ?? '').toString(),
        name: (m['name'] ?? '').toString(),
        birdType: (m['birdType'] ?? 'all').toString(),
        badgeLabel: (m['badgeLabel'] ?? '').toString(),
        period: (m['period'] ?? 'morning').toString(),
        time: (m['time'] ?? '').toString(),
        isDone: m['isDone'] == true || m['isDone'] == 1 || m['isDone'] == 'true',
        isOverdue: m['isOverdue'] == true || m['isOverdue'] == 1 || m['isOverdue'] == 'true',
        date: DateTime.tryParse(m['date']?.toString() ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'farmId': farmId,
        'name': name,
        'birdType': birdType,
        'badgeLabel': badgeLabel,
        'period': period,
        'time': time,
        'isDone': isDone,
        'isOverdue': isOverdue,
        'date': date.toIso8601String(),
      };
}
