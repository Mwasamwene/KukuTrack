class MortalityModel {
  final String id;
  final int count;
  final String flockId;
  final String flockName;
  final String cause;
  final DateTime date;
  final String? notes;

  const MortalityModel({
    required this.id,
    required this.count,
    required this.flockId,
    required this.flockName,
    required this.cause,
    required this.date,
    this.notes,
  });

  MortalityModel copyWith({
    String? id,
    int? count,
    String? flockId,
    String? flockName,
    String? cause,
    DateTime? date,
    String? notes,
  }) =>
      MortalityModel(
        id: id ?? this.id,
        count: count ?? this.count,
        flockId: flockId ?? this.flockId,
        flockName: flockName ?? this.flockName,
        cause: cause ?? this.cause,
        date: date ?? this.date,
        notes: notes ?? this.notes,
      );

  factory MortalityModel.fromMap(Map m) => MortalityModel(
        id: (m['id'] ?? '').toString(),
        count: int.tryParse(m['count'].toString()) ?? 0,
        flockId: (m['flockId'] ?? '').toString(),
        flockName: (m['flockName'] ?? '').toString(),
        cause: (m['cause'] ?? 'Unknown').toString(),
        date: DateTime.tryParse(m['date']?.toString() ?? '') ?? DateTime.now(),
        notes: m['notes']?.toString(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'count': count,
        'flockId': flockId,
        'flockName': flockName,
        'cause': cause,
        'date': date.toIso8601String(),
        if (notes != null) 'notes': notes,
      };
}
