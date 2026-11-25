import 'purchase_item_model.dart';
import 'supplier_model.dart';

class PurchaseModel {
  final int? id;
  final int? supplierId;
  final DateTime purchaseDate;
  final int totalAmount; // in paise
  final int amountPaid; // in paise
  final String? notes;
  final DateTime createdAt;

  // Populated fields
  final SupplierModel? supplier;
  final List<PurchaseItemModel>? items;

  PurchaseModel({
    this.id,
    this.supplierId,
    DateTime? purchaseDate,
    required this.totalAmount,
    this.amountPaid = 0,
    this.notes,
    DateTime? createdAt,
    this.supplier,
    this.items,
  })  : purchaseDate = purchaseDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'supplier_id': supplierId,
      'purchase_date': purchaseDate.toIso8601String(),
      'total_amount': totalAmount,
      'amount_paid': amountPaid,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory PurchaseModel.fromMap(
    Map<String, dynamic> map, {
    SupplierModel? supplier,
    List<PurchaseItemModel>? items,
  }) {
    return PurchaseModel(
      id: map['id'] as int?,
      supplierId: map['supplier_id'] as int?,
      purchaseDate: DateTime.parse(map['purchase_date'] as String),
      totalAmount: (map['total_amount'] as num).toInt(),
      amountPaid: (map['amount_paid'] as num?)?.toInt() ?? 0,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      supplier: supplier,
      items: items,
    );
  }

  PurchaseModel copyWith({
    int? id,
    int? supplierId,
    DateTime? purchaseDate,
    int? totalAmount,
    int? amountPaid,
    String? notes,
    DateTime? createdAt,
    SupplierModel? supplier,
    List<PurchaseItemModel>? items,
  }) {
    return PurchaseModel(
      id: id ?? this.id,
      supplierId: supplierId ?? this.supplierId,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      totalAmount: totalAmount ?? this.totalAmount,
      amountPaid: amountPaid ?? this.amountPaid,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      supplier: supplier ?? this.supplier,
      items: items ?? this.items,
    );
  }
}
