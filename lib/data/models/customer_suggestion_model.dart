class CustomerSuggestionModel {
  CustomerSuggestionModel({
    this.id,
    required this.itemName,
    this.customerName,
    this.customerPhone,
    this.notes,
    this.isFulfilled = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final int? id;
  final String itemName;
  final String? customerName;
  final String? customerPhone;
  final String? notes;
  final bool isFulfilled;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'item_name': itemName,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'notes': notes,
      'is_fulfilled': isFulfilled ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory CustomerSuggestionModel.fromMap(Map<String, dynamic> map) {
    return CustomerSuggestionModel(
      id: map['id'] as int?,
      itemName: map['item_name'] as String,
      customerName: map['customer_name'] as String?,
      customerPhone: map['customer_phone'] as String?,
      notes: map['notes'] as String?,
      isFulfilled: (map['is_fulfilled'] as int?) == 1,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : DateTime.now(),
    );
  }

  CustomerSuggestionModel copyWith({
    int? id,
    String? itemName,
    String? customerName,
    String? customerPhone,
    String? notes,
    bool? isFulfilled,
    DateTime? createdAt,
  }) {
    return CustomerSuggestionModel(
      id: id ?? this.id,
      itemName: itemName ?? this.itemName,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      notes: notes ?? this.notes,
      isFulfilled: isFulfilled ?? this.isFulfilled,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
