import 'product_model.dart';

class SaleItemModel {
  final int? id;
  final int saleId;
  final int productId;
  final double quantity;
  final int sellingPrice; // in paise
  final int costPriceSnapshot; // in paise
  final int totalPrice; // in paise
  final ProductModel? product;

  const SaleItemModel({
    this.id,
    required this.saleId,
    required this.productId,
    required this.quantity,
    required this.sellingPrice,
    required this.costPriceSnapshot,
    required this.totalPrice,
    this.product,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'sale_id': saleId,
        'product_id': productId,
        'quantity': quantity,
        'selling_price': sellingPrice,
        'cost_price_snapshot': costPriceSnapshot,
        'total_price': totalPrice,
      };

  factory SaleItemModel.fromMap(
    Map<String, dynamic> map, {
    ProductModel? product,
  }) {
    return SaleItemModel(
      id: map['id'] as int?,
      saleId: (map['sale_id'] as num).toInt(),
      productId: (map['product_id'] as num).toInt(),
      quantity: (map['quantity'] as num).toDouble(),
      sellingPrice: (map['selling_price'] as num).toInt(),
      costPriceSnapshot: (map['cost_price_snapshot'] as num).toInt(),
      totalPrice: (map['total_price'] as num).toInt(),
      product: product,
    );
  }

  SaleItemModel copyWith({
    int? id,
    int? saleId,
    int? productId,
    double? quantity,
    int? sellingPrice,
    int? costPriceSnapshot,
    int? totalPrice,
    ProductModel? product,
  }) {
    return SaleItemModel(
      id: id ?? this.id,
      saleId: saleId ?? this.saleId,
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      costPriceSnapshot: costPriceSnapshot ?? this.costPriceSnapshot,
      totalPrice: totalPrice ?? this.totalPrice,
      product: product ?? this.product,
    );
  }
}
