class SaleModel {
  final String id;
  final String farmId;
  final String productType; // eggs | live_chicken | meat | manure
  final double quantity;
  final String quantityUnit; // trays | birds | kg | bags
  final double pricePerUnit;
  final double totalAmount;
  final String buyerName;
  final String? buyerPhone;
  final bool isCredit;
  final String paymentMethod; // Cash | Mpesa | HaloPesa | Airtel Money
  final double amountPaid;
  final DateTime saleDate;
  final DateTime? dueDate;
  final String? notes;
  /// How much of [amountPaid] has already been pushed to the backend via
  /// `PATCH /sales/:id/pay`. Lets sync push only the unsynced delta instead
  /// of double-counting payments recorded across multiple sync cycles.
  final double syncedAmountPaid;

  const SaleModel({
    required this.id,
    required this.farmId,
    required this.productType,
    required this.quantity,
    required this.quantityUnit,
    required this.pricePerUnit,
    required this.totalAmount,
    required this.buyerName,
    this.buyerPhone,
    required this.isCredit,
    required this.paymentMethod,
    required this.amountPaid,
    required this.saleDate,
    this.dueDate,
    this.notes,
    this.syncedAmountPaid = 0,
  });

  bool get isPaid => !isCredit || amountPaid >= totalAmount;
  double get balance => totalAmount - amountPaid;

  String get productLabel {
    switch (productType) {
      case 'eggs':
        return 'Eggs';
      case 'live_chicken':
        return 'Live chicken';
      case 'meat':
        return 'Meat';
      case 'manure':
        return 'Manure';
      default:
        return productType;
    }
  }

  SaleModel copyWith({
    String? id,
    String? farmId,
    String? productType,
    double? quantity,
    String? quantityUnit,
    double? pricePerUnit,
    double? totalAmount,
    String? buyerName,
    String? buyerPhone,
    bool? isCredit,
    String? paymentMethod,
    double? amountPaid,
    DateTime? saleDate,
    DateTime? dueDate,
    String? notes,
    double? syncedAmountPaid,
  }) =>
      SaleModel(
        id: id ?? this.id,
        farmId: farmId ?? this.farmId,
        productType: productType ?? this.productType,
        quantity: quantity ?? this.quantity,
        quantityUnit: quantityUnit ?? this.quantityUnit,
        pricePerUnit: pricePerUnit ?? this.pricePerUnit,
        totalAmount: totalAmount ?? this.totalAmount,
        buyerName: buyerName ?? this.buyerName,
        buyerPhone: buyerPhone ?? this.buyerPhone,
        isCredit: isCredit ?? this.isCredit,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        amountPaid: amountPaid ?? this.amountPaid,
        saleDate: saleDate ?? this.saleDate,
        dueDate: dueDate ?? this.dueDate,
        notes: notes ?? this.notes,
        syncedAmountPaid: syncedAmountPaid ?? this.syncedAmountPaid,
      );

  factory SaleModel.fromMap(Map m) => SaleModel(
        id: (m['id'] ?? '').toString(),
        farmId: (m['farmId'] ?? '').toString(),
        productType: (m['productType'] ?? 'eggs').toString(),
        quantity: double.tryParse(m['quantity'].toString()) ?? 0,
        quantityUnit: (m['quantityUnit'] ?? '').toString(),
        pricePerUnit: double.tryParse(m['pricePerUnit'].toString()) ?? 0,
        totalAmount: double.tryParse(m['totalAmount'].toString()) ?? 0,
        buyerName: (m['buyerName'] ?? '').toString(),
        buyerPhone: m['buyerPhone']?.toString(),
        isCredit: m['isCredit'] == true || m['isCredit'] == 1 || m['isCredit'] == 'true',
        paymentMethod: (m['paymentMethod'] ?? 'Cash').toString(),
        amountPaid: double.tryParse(m['amountPaid'].toString()) ?? 0,
        saleDate: DateTime.tryParse(m['saleDate']?.toString() ?? '') ?? DateTime.now(),
        dueDate: m['dueDate'] != null ? DateTime.tryParse(m['dueDate'].toString()) : null,
        notes: m['notes']?.toString(),
        syncedAmountPaid: double.tryParse(m['syncedAmountPaid']?.toString() ?? '') ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'farmId': farmId,
        'productType': productType,
        'quantity': quantity,
        'quantityUnit': quantityUnit,
        'pricePerUnit': pricePerUnit,
        'totalAmount': totalAmount,
        'buyerName': buyerName,
        if (buyerPhone != null) 'buyerPhone': buyerPhone,
        'isCredit': isCredit,
        'paymentMethod': paymentMethod,
        'amountPaid': amountPaid,
        'saleDate': saleDate.toIso8601String(),
        if (dueDate != null) 'dueDate': dueDate!.toIso8601String(),
        if (notes != null) 'notes': notes,
        'syncedAmountPaid': syncedAmountPaid,
      };
}
