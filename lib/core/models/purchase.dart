class Purchase {
  final int id;
  final int supplierId;
  final DateTime? purchaseDate;
  final double totalAmount;

  Purchase({
    required this.id,
    required this.supplierId,
    this.purchaseDate,
    required this.totalAmount,
  });

  factory Purchase.fromJson(Map<String, dynamic> json) => Purchase(
    id: (json['id'] as num).toInt(),
    supplierId: (json['supplierId'] as num).toInt(),
    purchaseDate: json['purchaseDate'] != null
        ? DateTime.tryParse(json['purchaseDate'].toString())
        : null,
    totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
  );
}

class PurchaseItem {
  final int id;
  final int purchaseId;
  final int rawMaterialId;
  final double quantity;
  final double unitPrice;

  PurchaseItem({
    required this.id,
    required this.purchaseId,
    required this.rawMaterialId,
    required this.quantity,
    required this.unitPrice,
  });

  double get subtotal => quantity * unitPrice;

  factory PurchaseItem.fromJson(Map<String, dynamic> json) => PurchaseItem(
    id: (json['id'] as num).toInt(),
    purchaseId: (json['purchaseId'] as num).toInt(),
    rawMaterialId: (json['rawMaterialId'] as num).toInt(),
    quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
    unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
  );
}
