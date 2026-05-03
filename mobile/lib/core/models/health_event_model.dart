class HealthEventModel {
  final String id;
  final String flockId;
  final String flockName;
  final String eventType; // vaccination | treatment | checkup
  final String name;
  final String? dose;         // e.g. "1st Dose", "2nd Dose (Booster)"
  final int? scheduledDay;    // day from batch start date (e.g. 7, 14, 21)
  final DateTime dueDate;
  final bool isCompleted;
  final DateTime? completedDate;
  final String? notes;

  const HealthEventModel({
    required this.id,
    required this.flockId,
    required this.flockName,
    required this.eventType,
    required this.name,
    this.dose,
    this.scheduledDay,
    required this.dueDate,
    required this.isCompleted,
    this.completedDate,
    this.notes,
  });

  bool get isOverdue => !isCompleted && dueDate.isBefore(DateTime.now());

  int get daysOverdue => isOverdue ? DateTime.now().difference(dueDate).inDays : 0;

  int get daysUntilDue => !isCompleted && !isOverdue
      ? dueDate.difference(DateTime.now()).inDays
      : 0;

  HealthEventModel copyWith({
    String? id,
    String? flockId,
    String? flockName,
    String? eventType,
    String? name,
    String? dose,
    int? scheduledDay,
    DateTime? dueDate,
    bool? isCompleted,
    DateTime? completedDate,
    String? notes,
  }) =>
      HealthEventModel(
        id: id ?? this.id,
        flockId: flockId ?? this.flockId,
        flockName: flockName ?? this.flockName,
        eventType: eventType ?? this.eventType,
        name: name ?? this.name,
        dose: dose ?? this.dose,
        scheduledDay: scheduledDay ?? this.scheduledDay,
        dueDate: dueDate ?? this.dueDate,
        isCompleted: isCompleted ?? this.isCompleted,
        completedDate: completedDate ?? this.completedDate,
        notes: notes ?? this.notes,
      );

  factory HealthEventModel.fromMap(Map m) => HealthEventModel(
        id: (m['id'] ?? '').toString(),
        flockId: (m['flockId'] ?? '').toString(),
        flockName: (m['flockName'] ?? '').toString(),
        eventType: (m['eventType'] ?? 'vaccination').toString(),
        name: (m['name'] ?? '').toString(),
        dose: m['dose']?.toString(),
        scheduledDay: m['scheduledDay'] != null ? int.tryParse(m['scheduledDay'].toString()) : null,
        dueDate: DateTime.tryParse(m['dueDate']?.toString() ?? '') ?? DateTime.now(),
        isCompleted: m['isCompleted'] == true || m['isCompleted'] == 1 || m['isCompleted'] == 'true',
        completedDate: m['completedDate'] != null ? DateTime.tryParse(m['completedDate'].toString()) : null,
        notes: m['notes']?.toString(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'flockId': flockId,
        'flockName': flockName,
        'eventType': eventType,
        'name': name,
        if (dose != null) 'dose': dose,
        if (scheduledDay != null) 'scheduledDay': scheduledDay,
        'dueDate': dueDate.toIso8601String(),
        'isCompleted': isCompleted,
        if (completedDate != null) 'completedDate': completedDate!.toIso8601String(),
        if (notes != null) 'notes': notes,
      };
}
