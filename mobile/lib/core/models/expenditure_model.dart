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
  /// Whether this expenditure's [quantity] should also change the linked
  /// item's stock when synced. True for a genuine stock movement not yet
  /// reflected anywhere else (a restock, or usage deducted via
  /// [action] 'removed'). False for an item's initial stock — that quantity
  /// is already set by the item's own creation payload, so applying it
  /// again here would double it server-side.
  final bool appliesToInventory;
  /// 'added' (purchase/restock, the default) or 'removed' (usage/deduction,
  /// e.g. feed fed to a flock). Mirrors the backend's stock_activities.action.
  final String action;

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
    this.appliesToInventory = true,
    this.action = 'added',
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
        appliesToInventory: m['appliesToInventory'] == null
            ? true
            : (m['appliesToInventory'] == true || m['appliesToInventory'] == 1 || m['appliesToInventory'] == 'true'),
        action: (m['action'] ?? 'added').toString(),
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
        'appliesToInventory': appliesToInventory,
        'action': action,
      };
}
