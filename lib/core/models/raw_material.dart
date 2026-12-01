class RawMaterial {
  final int id;
  final String name;
  final int materialTypeId;
  final int unitId;
  final double reorderLevel;
  final double currentStock;
  final bool lowStock;

  RawMaterial({
    required this.id,
    required this.name,
    required this.materialTypeId,
    required this.unitId,
    required this.reorderLevel,
    required this.currentStock,
    required this.lowStock,
  });

  factory RawMaterial.fromJson(Map<String, dynamic> j) => RawMaterial(
        id: j['id'],
        name: j['name'],
        materialTypeId: j['materialTypeId'],
        unitId: j['unitId'],
        reorderLevel: (j['reorderLevel'] ?? 0).toDouble(),
        currentStock: (j['currentStock'] ?? 0).toDouble(),
        lowStock: j['lowStock'] ?? false,
      );
}

class StockMovement {
  final int id;
  final int rawMaterialId;
  final String type; // IN or OUT
  final double quantity;
  final String? reason;
  final DateTime? movedOn;

  StockMovement({
    required this.id,
    required this.rawMaterialId,
    required this.type,
    required this.quantity,
    this.reason,
    this.movedOn,
  });

  factory StockMovement.fromJson(Map<String, dynamic> j) => StockMovement(
        id: j['id'],
        rawMaterialId: j['rawMaterialId'],
        type: j['type'] ?? 'IN',
        quantity: (j['quantity'] ?? 0).toDouble(),
        reason: j['reason'],
        movedOn: j['movedOn'] != null ? DateTime.tryParse(j['movedOn']) : null,
      );
}
