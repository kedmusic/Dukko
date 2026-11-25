import '../core/constants/expense_categories.dart';
import '../data/models/expense_model.dart';
import '../data/repositories/expense_repository.dart';

class ExpenseService {
  ExpenseService({ExpenseRepository? expenseRepository})
      : _expenseRepository = expenseRepository ?? ExpenseRepository();

  final ExpenseRepository _expenseRepository;

  Future<ExpenseModel> addExpense({
    required String category,
    required int amount, // in paise
    String? notes,
    DateTime? expenseDate,
  }) async {
    _validate(category, amount);
    final String? normalizedNotes = notes?.trim();
    final expense = ExpenseModel(
      category: category,
      amount: amount,
      notes: normalizedNotes == null || normalizedNotes.isEmpty
          ? null
          : normalizedNotes,
      expenseDate: expenseDate ?? DateTime.now(),
    );
    final id = await _expenseRepository.create(expense);
    return expense.copyWith(id: id);
  }

  Future<int> updateExpense(ExpenseModel expense) {
    _validate(expense.category, expense.amount);
    return _expenseRepository.update(expense);
  }

  Future<int> deleteExpense(int id) {
    return _expenseRepository.delete(id);
  }

  Future<List<ExpenseModel>> getAllExpenses({
    String? category,
    DateTime? start,
    DateTime? endExclusive,
  }) {
    return _expenseRepository.getAll(
      category: category,
      start: start,
      endExclusive: endExclusive,
    );
  }

  Future<List<ExpenseModel>> getExpensesByDateRange(
    DateTime start,
    DateTime endExclusive, {
    String? category,
  }) {
    return _expenseRepository.getByDateRange(
      start,
      endExclusive,
      category: category,
    );
  }

  Future<int> getExpenseTotal({
    required DateTime start,
    required DateTime endExclusive,
    String? category,
  }) {
    return _expenseRepository.getTotal(
      start: start,
      endExclusive: endExclusive,
      category: category,
    );
  }

  void _validate(String category, int amount) {
    if (!ExpenseCategories.all.contains(category)) {
      throw ArgumentError.value(category, 'category', 'Invalid category.');
    }
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'Must be positive.');
    }
  }
}
