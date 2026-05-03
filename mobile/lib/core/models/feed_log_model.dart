class FeedLogModel {
  final String id;
  final String feedType;
  final String flockId;
  final String flockName;
  final double amountKg;
  final DateTime date;

  const FeedLogModel({
    required this.id,
    required this.feedType,
    required this.flockId,
    required this.flockName,
    required this.amountKg,
    required this.date,
  });

  FeedLogModel copyWith({
    String? id,
    String? feedType,
    String? flockId,
    String? flockName,
    double? amountKg,
    DateTime? date,
  }) =>
      FeedLogModel(
        id: id ?? this.id,
        feedType: feedType ?? this.feedType,
        flockId: flockId ?? this.flockId,
        flockName: flockName ?? this.flockName,
        amountKg: amountKg ?? this.amountKg,
        date: date ?? this.date,
      );

  factory FeedLogModel.fromMap(Map m) => FeedLogModel(
        id: (m['id'] ?? '').toString(),
        feedType: (m['feedType'] ?? '').toString(),
        flockId: (m['flockId'] ?? '').toString(),
        flockName: (m['flockName'] ?? '').toString(),
        amountKg: double.tryParse(m['amountKg'].toString()) ?? 0,
        date: DateTime.tryParse(m['date']?.toString() ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'feedType': feedType,
        'flockId': flockId,
        'flockName': flockName,
        'amountKg': amountKg,
        'date': date.toIso8601String(),
      };
}
