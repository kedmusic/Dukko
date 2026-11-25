class ExpenseModel {
  final int? id;
  final DateTime expenseDate;
  final String category;
  final int amount; // in paise
  final String? notes;
  final DateTime createdAt;

  ExpenseModel({
    this.id,
    DateTime? expenseDate,
    required this.category,
    required this.amount,
    this.notes,
    DateTime? createdAt,
  })  : expenseDate = expenseDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'expense_date': expenseDate.toIso8601String(),
        'category': category,
        'amount': amount,
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
      };

  factory ExpenseModel.fromMap(Map<String, dynamic> map) {
    return ExpenseModel(
      id: map['id'] as int?,
      expenseDate: DateTime.parse(map['expense_date'] as String),
      category: map['category'] as String,
      amount: (map['amount'] as num).toInt(),
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  ExpenseModel copyWith({
    int? id,
    DateTime? expenseDate,
    String? category,
    int? amount,
    String? notes,
    DateTime? createdAt,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      expenseDate: expenseDate ?? this.expenseDate,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
