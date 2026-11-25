import 'product_model.dart';

class PurchaseItemModel {
  final int? id;
  final int purchaseId;
  final int productId;
  final double quantity;
  final int unitCostPrice; // in paise
  final int totalPrice; // in paise

  // Populated UI field
  final ProductModel? product;

  PurchaseItemModel({
    this.id,
    required this.purchaseId,
    required this.productId,
    required this.quantity,
    required this.unitCostPrice,
    required this.totalPrice,
    this.product,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'purchase_id': purchaseId,
      'product_id': productId,
      'quantity': quantity,
      'unit_cost_price': unitCostPrice,
      'total_price': totalPrice,
    };
  }

  factory PurchaseItemModel.fromMap(
    Map<String, dynamic> map, {
    ProductModel? product,
  }) {
    return PurchaseItemModel(
      id: map['id'] as int?,
      purchaseId: (map['purchase_id'] as num).toInt(),
      productId: (map['product_id'] as num).toInt(),
      quantity: (map['quantity'] as num).toDouble(),
      unitCostPrice: (map['unit_cost_price'] as num).toInt(),
      totalPrice: (map['total_price'] as num).toInt(),
      product: product,
    );
  }

  PurchaseItemModel copyWith({
    int? id,
    int? purchaseId,
    int? productId,
    double? quantity,
    int? unitCostPrice,
    int? totalPrice,
    ProductModel? product,
  }) {
    return PurchaseItemModel(
      id: id ?? this.id,
      purchaseId: purchaseId ?? this.purchaseId,
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      unitCostPrice: unitCostPrice ?? this.unitCostPrice,
      totalPrice: totalPrice ?? this.totalPrice,
      product: product ?? this.product,
    );
  }
}
