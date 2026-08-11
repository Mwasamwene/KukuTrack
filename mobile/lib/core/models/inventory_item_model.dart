class InventoryItemModel {
  final String id;
  final String farmId;
  final String name;
  final String category; // feed | equipment | medication
  final double quantity;
  final String unit; // kg | litres | doses | bags
  final double threshold;
  final double dailyUsage;
  final double pricePerUnit;
  final String supplier;
  final DateTime? expiryDate;

  const InventoryItemModel({
    required this.id,
    required this.farmId,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.threshold,
    required this.dailyUsage,
    required this.pricePerUnit,
    required this.supplier,
    this.expiryDate,
  });

  bool get isLow => quantity > 0 && quantity <= threshold;
  bool get isCritical => quantity <= threshold * 0.5;
  bool get isOut => quantity <= 0;

  String get expenditureCategoryLabel => switch (category) {
        'feed' => 'Feed',
        'equipment' => 'Equipment',
        'medication' => 'Medication',
        _ => 'Other',
      };

  int get daysRemaining {
    if (dailyUsage <= 0) return -1;
    return (quantity / dailyUsage).floor();
  }

  InventoryItemModel copyWith({
    String? id,
    String? farmId,
    String? name,
    String? category,
    double? quantity,
    String? unit,
    double? threshold,
    double? dailyUsage,
    double? pricePerUnit,
    String? supplier,
    DateTime? expiryDate,
  }) =>
      InventoryItemModel(
        id: id ?? this.id,
        farmId: farmId ?? this.farmId,
        name: name ?? this.name,
        category: category ?? this.category,
        quantity: quantity ?? this.quantity,
        unit: unit ?? this.unit,
        threshold: threshold ?? this.threshold,
        dailyUsage: dailyUsage ?? this.dailyUsage,
        pricePerUnit: pricePerUnit ?? this.pricePerUnit,
        supplier: supplier ?? this.supplier,
        expiryDate: expiryDate ?? this.expiryDate,
      );

  factory InventoryItemModel.fromMap(Map m) => InventoryItemModel(
        id: (m['id'] ?? '').toString(),
        farmId: (m['farmId'] ?? '').toString(),
        name: (m['name'] ?? '').toString(),
        category: (m['category'] ?? 'feed').toString(),
        quantity: double.tryParse(m['quantity'].toString()) ?? 0,
        unit: (m['unit'] ?? 'kg').toString(),
        threshold: double.tryParse(m['threshold'].toString()) ?? 0,
        dailyUsage: double.tryParse(m['dailyUsage'].toString()) ?? 0,
        pricePerUnit: double.tryParse(m['pricePerUnit'].toString()) ?? 0,
        supplier: (m['supplier'] ?? '').toString(),
        expiryDate: m['expiryDate'] != null ? DateTime.tryParse(m['expiryDate'].toString()) : null,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'farmId': farmId,
        'name': name,
        'category': category,
        'quantity': quantity,
        'unit': unit,
        'threshold': threshold,
        'dailyUsage': dailyUsage,
        'pricePerUnit': pricePerUnit,
        'supplier': supplier,
        if (expiryDate != null) 'expiryDate': expiryDate!.toIso8601String(),
      };
}
