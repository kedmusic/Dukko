import 'product_model.dart';

class StockMovementModel {
  final int? id;
  final int productId;
  final String movementType;
  final double quantity;
  final int? unitPrice; // in paise
  final int? referenceId;
  final String? notes;
  final DateTime movementDate;
  final DateTime createdAt;
  final ProductModel? product;

  StockMovementModel({
    this.id,
    required this.productId,
    required this.movementType,
    required this.quantity,
    this.unitPrice,
    this.referenceId,
    this.notes,
    DateTime? movementDate,
    DateTime? createdAt,
    this.product,
  })  : movementDate = movementDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'product_id': productId,
        'movement_type': movementType,
        'quantity': quantity,
        'unit_price': unitPrice,
        'reference_id': referenceId,
        'notes': notes,
        'movement_date': movementDate.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
      };

  factory StockMovementModel.fromMap(
    Map<String, dynamic> map, {
    ProductModel? product,
  }) {
    return StockMovementModel(
      id: map['id'] as int?,
      productId: (map['product_id'] as num).toInt(),
      movementType: map['movement_type'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      unitPrice: (map['unit_price'] as num?)?.toInt(),
      referenceId: (map['reference_id'] as num?)?.toInt(),
      notes: map['notes'] as String?,
      movementDate: DateTime.parse(map['movement_date'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
      product: product,
    );
  }

  StockMovementModel copyWith({
    int? id,
    int? productId,
    String? movementType,
    double? quantity,
    int? unitPrice,
    int? referenceId,
    String? notes,
    DateTime? movementDate,
    DateTime? createdAt,
    ProductModel? product,
  }) {
    return StockMovementModel(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      movementType: movementType ?? this.movementType,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      referenceId: referenceId ?? this.referenceId,
      notes: notes ?? this.notes,
      movementDate: movementDate ?? this.movementDate,
      createdAt: createdAt ?? this.createdAt,
      product: product ?? this.product,
    );
  }
}
