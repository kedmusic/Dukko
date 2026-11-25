import 'package:flutter/foundation.dart';

import '../data/models/expense_model.dart';
import '../services/expense_service.dart';

class ExpenseProvider with ChangeNotifier {
  ExpenseProvider({ExpenseService? service})
      : _service = service ?? ExpenseService();

  final ExpenseService _service;

  List<ExpenseModel> _expenses = [];
  bool _isLoading = false;
  String? _error;
  int _todayTotal = 0;
  int _monthTotal = 0;
  DateTime? _startDate;
  DateTime? _endExclusive;
  String? _category;

  List<ExpenseModel> get expenses => List.unmodifiable(_expenses);
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get todayTotal => _todayTotal;
  int get monthTotal => _monthTotal;

  Future<void> loadExpenses({
    DateTime? start,
    DateTime? endExclusive,
    String? category,
  }) async {
    _startDate = start;
    _endExclusive = endExclusive;
    _category = category;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final DateTime now = DateTime.now();
      final DateTime todayStart = DateTime(now.year, now.month, now.day);
      final DateTime monthStart = DateTime(now.year, now.month);
      _expenses = await _service.getAllExpenses(
        category: category,
        start: start,
        endExclusive: endExclusive,
      );
      _todayTotal = await _service.getExpenseTotal(
        start: todayStart,
        endExclusive: todayStart.add(const Duration(days: 1)),
        category: category,
      );
      _monthTotal = await _service.getExpenseTotal(
        start: monthStart,
        endExclusive: DateTime(now.year, now.month + 1),
        category: category,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addExpense({
    required String category,
    required int amount,
    String? notes,
    DateTime? expenseDate,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _service.addExpense(
        category: category,
        amount: amount,
        notes: notes,
        expenseDate: expenseDate,
      );
      await _reload();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateExpense(ExpenseModel expense) async {
    try {
      await _service.updateExpense(expense);
      await _reload();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteExpense(int id) async {
    try {
      await _service.deleteExpense(id);
      await loadExpenses();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> _reload() => loadExpenses(
        start: _startDate,
        endExclusive: _endExclusive,
        category: _category,
      );
}
