class FlockModel {
  final String id;
  final String farmId;
  final String farmName;
  final String batchNumber;
  final String houseName;
  final String birdType; // broiler | layer | kienyeji | improved
  final int initialCount;
  final int currentCount;
  final DateTime startDate;
  final String status; // active | sold | closed
  final String? notes;

  const FlockModel({
    required this.id,
    required this.farmId,
    required this.farmName,
    required this.batchNumber,
    required this.houseName,
    required this.birdType,
    required this.initialCount,
    required this.currentCount,
    required this.startDate,
    required this.status,
    this.notes,
  });

  FlockModel copyWith({
    String? id,
    String? farmId,
    String? farmName,
    String? batchNumber,
    String? houseName,
    String? birdType,
    int? initialCount,
    int? currentCount,
    DateTime? startDate,
    String? status,
    String? notes,
  }) =>
      FlockModel(
        id: id ?? this.id,
        farmId: farmId ?? this.farmId,
        farmName: farmName ?? this.farmName,
        batchNumber: batchNumber ?? this.batchNumber,
        houseName: houseName ?? this.houseName,
        birdType: birdType ?? this.birdType,
        initialCount: initialCount ?? this.initialCount,
        currentCount: currentCount ?? this.currentCount,
        startDate: startDate ?? this.startDate,
        status: status ?? this.status,
        notes: notes ?? this.notes,
      );

  factory FlockModel.fromMap(Map m) => FlockModel(
        id: (m['id'] ?? '').toString(),
        farmId: (m['farmId'] ?? '').toString(),
        farmName: (m['farmName'] ?? '').toString(),
        batchNumber: (m['batchNumber'] ?? '').toString(),
        houseName: (m['houseName'] ?? '').toString(),
        birdType: (m['birdType'] ?? 'broiler').toString(),
        initialCount: int.tryParse(m['initialCount'].toString()) ?? 0,
        currentCount: int.tryParse(m['currentCount'].toString()) ?? 0,
        startDate: DateTime.tryParse(m['startDate']?.toString() ?? '') ?? DateTime.now(),
        status: (m['status'] ?? 'active').toString(),
        notes: m['notes']?.toString(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'farmId': farmId,
        'farmName': farmName,
        'batchNumber': batchNumber,
        'houseName': houseName,
        'birdType': birdType,
        'initialCount': initialCount,
        'currentCount': currentCount,
        'startDate': startDate.toIso8601String(),
        'status': status,
        if (notes != null) 'notes': notes,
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

  String get displayLabel => '$batchNumber · $houseName';
}
