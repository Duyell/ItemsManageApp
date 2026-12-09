class Item {
  const Item({
    required this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.currentStock,
    required this.lowStockThreshold,
    required this.isLowStock,
  });

  final int id;
  final String name;
  final String category;
  final String unit;
  final String currentStock;
  final String lowStockThreshold;
  final bool isLowStock;

  factory Item.fromJson(Map<String, dynamic> json) => Item(
        id: json['id'] as int,
        name: json['name'] as String,
        category: json['category'] as String,
        unit: json['unit'] as String,
        currentStock: json['currentStock'].toString(),
        lowStockThreshold: json['lowStockThreshold'].toString(),
        isLowStock: json['isLowStock'] as bool? ?? false,
      );
}

class StockRecord {
  const StockRecord({required this.operationType, required this.quantity, this.remark, required this.createdAt});

  final String operationType;
  final String quantity;
  final String? remark;
  final String createdAt;

  factory StockRecord.fromJson(Map<String, dynamic> json) => StockRecord(
        operationType: json['operationType'] as String,
        quantity: json['quantity'].toString(),
        remark: json['remark'] as String?,
        createdAt: json['createdAt'] as String,
      );
}
