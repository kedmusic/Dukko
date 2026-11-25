import 'category_model.dart';

class ProductModel {
  final int? id;
  final int? categoryId;
  final String name;
  final String? barcode;
  final String unit;
  final double currentStock;
  final int avgCostPrice; // in paise
  final int latestPurchasePrice; // in paise
  final int sellingPrice; // in paise
  final double minStockAlert;
  final bool isActive;
  final DateTime createdAt;

  // Populated UI fields
  final CategoryModel? category;

  ProductModel({
    this.id,
    this.categoryId,
    required this.name,
    this.barcode,
    required this.unit,
    this.currentStock = 0.0,
    this.avgCostPrice = 0,
    this.latestPurchasePrice = 0,
    this.sellingPrice = 0,
    this.minStockAlert = 0.0,
    this.isActive = true,
    DateTime? createdAt,
    this.category,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isLowStock => currentStock <= minStockAlert;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'category_id': categoryId,
      'name': name,
      'barcode': barcode,
      'unit': unit,
      'current_stock': currentStock,
      'avg_cost_price': avgCostPrice,
      'latest_purchase_price': latestPurchasePrice,
      'selling_price': sellingPrice,
      'min_stock_alert': minStockAlert,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ProductModel.fromMap(
    Map<String, dynamic> map, {
    CategoryModel? category,
  }) {
    return ProductModel(
      id: map['id'] as int?,
      categoryId: map['category_id'] as int?,
      name: map['name'] as String,
      barcode: map['barcode'] as String?,
      unit: map['unit'] as String,
      currentStock: (map['current_stock'] as num).toDouble(),
      avgCostPrice: (map['avg_cost_price'] as num).toInt(),
      latestPurchasePrice:
          (map['latest_purchase_price'] as num?)?.toInt() ?? 0,
      sellingPrice: (map['selling_price'] as num).toInt(),
      minStockAlert: (map['min_stock_alert'] as num).toDouble(),
      isActive: (map['is_active'] as int?) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      category: category,
    );
  }

  ProductModel copyWith({
    int? id,
    int? categoryId,
    String? name,
    String? barcode,
    String? unit,
    double? currentStock,
    int? avgCostPrice,
    int? latestPurchasePrice,
    int? sellingPrice,
    double? minStockAlert,
    bool? isActive,
    DateTime? createdAt,
    CategoryModel? category,
  }) {
    return ProductModel(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      unit: unit ?? this.unit,
      currentStock: currentStock ?? this.currentStock,
      avgCostPrice: avgCostPrice ?? this.avgCostPrice,
      latestPurchasePrice:
          latestPurchasePrice ?? this.latestPurchasePrice,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      minStockAlert: minStockAlert ?? this.minStockAlert,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      category: category ?? this.category,
    );
  }
}
