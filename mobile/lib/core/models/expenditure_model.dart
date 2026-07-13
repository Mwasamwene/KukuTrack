class ExpenditureModel {
  final String id;
  final String category; // Feed | Equipment | Medication | Other (matches backend expenditureCategories)
  final String description;
  final double amount;
  final double quantity;
  final DateTime date;
  final String? itemId;
  final String? itemName;
  final String? notes;

  const ExpenditureModel({
    required this.id,
    required this.category,
    required this.description,
    required this.amount,
    required this.quantity,
    required this.date,
    this.itemId,
    this.itemName,
    this.notes,
  });

  factory ExpenditureModel.fromMap(Map m) => ExpenditureModel(
        id: (m['id'] ?? '').toString(),
        category: (m['category'] ?? 'Other').toString(),
        description: (m['description'] ?? '').toString(),
        amount: double.tryParse(m['amount'].toString()) ?? 0,
        quantity: double.tryParse(m['quantity']?.toString() ?? '') ?? 0,
        date: DateTime.tryParse(m['date']?.toString() ?? '') ?? DateTime.now(),
        itemId: m['itemId']?.toString(),
        itemName: m['itemName']?.toString(),
        notes: m['notes']?.toString(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'category': category,
        'description': description,
        'amount': amount,
        'quantity': quantity,
        'date': date.toIso8601String(),
        if (itemId != null) 'itemId': itemId,
        if (itemName != null) 'itemName': itemName,
        if (notes != null) 'notes': notes,
      };
}
