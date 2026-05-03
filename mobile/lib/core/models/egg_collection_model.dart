class EggCollectionModel {
  final String id;
  final String flockId;
  final String location;
  final int goodEggs;
  final int brokenEggs;
  final DateTime date;
  final String? notes;

  const EggCollectionModel({
    required this.id,
    required this.flockId,
    required this.location,
    required this.goodEggs,
    required this.brokenEggs,
    required this.date,
    this.notes,
  });

  int get totalEggs => goodEggs + brokenEggs;

  EggCollectionModel copyWith({
    String? id,
    String? flockId,
    String? location,
    int? goodEggs,
    int? brokenEggs,
    DateTime? date,
    String? notes,
  }) =>
      EggCollectionModel(
        id: id ?? this.id,
        flockId: flockId ?? this.flockId,
        location: location ?? this.location,
        goodEggs: goodEggs ?? this.goodEggs,
        brokenEggs: brokenEggs ?? this.brokenEggs,
        date: date ?? this.date,
        notes: notes ?? this.notes,
      );

  factory EggCollectionModel.fromMap(Map m) => EggCollectionModel(
        id: (m['id'] ?? '').toString(),
        flockId: (m['flockId'] ?? '').toString(),
        location: (m['location'] ?? '').toString(),
        goodEggs: int.tryParse(m['goodEggs'].toString()) ?? 0,
        brokenEggs: int.tryParse(m['brokenEggs'].toString()) ?? 0,
        date: DateTime.tryParse(m['date']?.toString() ?? '') ?? DateTime.now(),
        notes: m['notes']?.toString(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'flockId': flockId,
        'location': location,
        'goodEggs': goodEggs,
        'brokenEggs': brokenEggs,
        'date': date.toIso8601String(),
        if (notes != null) 'notes': notes,
      };
}
