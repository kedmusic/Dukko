import 'sale_item_model.dart';

class SaleModel {
  final int? id;
  final String? invoiceNumber;
  final DateTime saleDate;
  final int discountAmount; // in paise
  final int totalAmount; // final bill total in paise
  final String paymentMode;
  final String? notes;
  final String? customerName;
  final String? customerPhone;
  final bool isPersonalDiscount;
  final DateTime createdAt;
  final List<SaleItemModel>? items;

  SaleModel({
    this.id,
    this.invoiceNumber,
    DateTime? saleDate,
    this.discountAmount = 0,
    required this.totalAmount,
    this.paymentMode = 'CASH',
    this.notes,
    this.customerName,
    this.customerPhone,
    this.isPersonalDiscount = false,
    DateTime? createdAt,
    this.items,
  })  : saleDate = saleDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'invoice_number': invoiceNumber,
        'sale_date': saleDate.toIso8601String(),
        'discount_amount': discountAmount,
        'total_amount': totalAmount,
        'payment_mode': paymentMode,
        'notes': notes,
        'customer_name': customerName,
        'customer_phone': customerPhone,
        'is_personal_discount': isPersonalDiscount ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory SaleModel.fromMap(
    Map<String, dynamic> map, {
    List<SaleItemModel>? items,
  }) {
    return SaleModel(
      id: map['id'] as int?,
      invoiceNumber: map['invoice_number'] as String?,
      saleDate: DateTime.parse(map['sale_date'] as String),
      discountAmount: (map['discount_amount'] as num?)?.toInt() ?? 0,
      totalAmount: (map['total_amount'] as num).toInt(),
      paymentMode: map['payment_mode'] as String,
      notes: map['notes'] as String?,
      customerName: map['customer_name'] as String?,
      customerPhone: map['customer_phone'] as String?,
      isPersonalDiscount: (map['is_personal_discount'] as int?) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      items: items,
    );
  }

  SaleModel copyWith({
    int? id,
    String? invoiceNumber,
    DateTime? saleDate,
    int? discountAmount,
    int? totalAmount,
    String? paymentMode,
    String? notes,
    String? customerName,
    String? customerPhone,
    bool? isPersonalDiscount,
    DateTime? createdAt,
    List<SaleItemModel>? items,
  }) {
    return SaleModel(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      saleDate: saleDate ?? this.saleDate,
      discountAmount: discountAmount ?? this.discountAmount,
      totalAmount: totalAmount ?? this.totalAmount,
      paymentMode: paymentMode ?? this.paymentMode,
      notes: notes ?? this.notes,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      isPersonalDiscount: isPersonalDiscount ?? this.isPersonalDiscount,
      createdAt: createdAt ?? this.createdAt,
      items: items ?? this.items,
    );
  }
}
