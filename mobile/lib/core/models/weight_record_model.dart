class WeightRecordModel {
  final String id;
  final String flockId;
  final String batchNumber;
  final int week;
  final double avgWeightGrams;
  final int sampleSize;
  final DateTime date;

  const WeightRecordModel({
    required this.id,
    required this.flockId,
    required this.batchNumber,
    required this.week,
    required this.avgWeightGrams,
    required this.sampleSize,
    required this.date,
  });

  WeightRecordModel copyWith({
    String? id,
    String? flockId,
    String? batchNumber,
    int? week,
    double? avgWeightGrams,
    int? sampleSize,
    DateTime? date,
  }) =>
      WeightRecordModel(
        id: id ?? this.id,
        flockId: flockId ?? this.flockId,
        batchNumber: batchNumber ?? this.batchNumber,
        week: week ?? this.week,
        avgWeightGrams: avgWeightGrams ?? this.avgWeightGrams,
        sampleSize: sampleSize ?? this.sampleSize,
        date: date ?? this.date,
      );

  factory WeightRecordModel.fromMap(Map m) => WeightRecordModel(
        id: (m['id'] ?? '').toString(),
        flockId: (m['flockId'] ?? '').toString(),
        batchNumber: (m['batchNumber'] ?? '').toString(),
        week: int.tryParse(m['week'].toString()) ?? 1,
        avgWeightGrams: double.tryParse(m['avgWeightGrams'].toString()) ?? 0,
        sampleSize: int.tryParse(m['sampleSize'].toString()) ?? 0,
        date: DateTime.tryParse(m['date']?.toString() ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'flockId': flockId,
        'batchNumber': batchNumber,
        'week': week,
        'avgWeightGrams': avgWeightGrams,
        'sampleSize': sampleSize,
        'date': date.toIso8601String(),
      };
}
