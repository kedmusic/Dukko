class CustomerKhataPaymentModel {
  CustomerKhataPaymentModel({
    this.id,
    required this.customerName,
    required this.amount,
    DateTime? paymentDate,
    this.notes,
    DateTime? createdAt,
  })  : paymentDate = paymentDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  final int? id;
  final String customerName;
  final int amount; // in paise
  final DateTime paymentDate;
  final String? notes;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'customer_name': customerName,
      'amount': amount,
      'payment_date': paymentDate.toIso8601String(),
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory CustomerKhataPaymentModel.fromMap(Map<String, dynamic> map) {
    return CustomerKhataPaymentModel(
      id: map['id'] as int?,
      customerName: map['customer_name'] as String,
      amount: map['amount'] as int,
      paymentDate: DateTime.parse(map['payment_date'] as String),
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
