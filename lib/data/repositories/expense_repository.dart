import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/expense_model.dart';

class ExpenseRepository {
  ExpenseRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<List<ExpenseModel>> getAll({
    String? category,
    DateTime? start,
    DateTime? endExclusive,
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    final filters = <String>[];
    final arguments = <Object?>[];
    if (category != null) {
      filters.add('category = ?');
      arguments.add(category);
    }
    if (start != null) {
      filters.add('expense_date >= ?');
      arguments.add(start.toIso8601String());
    }
    if (endExclusive != null) {
      filters.add('expense_date < ?');
      arguments.add(endExclusive.toIso8601String());
    }
    final rows = await exec.query(
      'expenses',
      where: filters.isEmpty ? null : filters.join(' AND '),
      whereArgs: arguments.isEmpty ? null : arguments,
      orderBy: 'expense_date DESC, id DESC',
    );
    return rows.map(ExpenseModel.fromMap).toList(growable: false);
  }

  Future<ExpenseModel?> getById(int id, {DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query(
      'expenses',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : ExpenseModel.fromMap(rows.first);
  }

  Future<List<ExpenseModel>> getByDateRange(
    DateTime start,
    DateTime end, {
    String? category,
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    final where = category == null
        ? 'expense_date >= ? AND expense_date < ?'
        : 'expense_date >= ? AND expense_date < ? AND category = ?';
    final whereArgs = <Object?>[
      start.toIso8601String(),
      end.toIso8601String(),
      if (category != null) category,
    ];
    final rows = await exec.query(
      'expenses',
      where: where,
      whereArgs: whereArgs,
      orderBy: 'expense_date DESC, id DESC',
    );
    return rows.map(ExpenseModel.fromMap).toList(growable: false);
  }

  Future<int> getTotal({
    required DateTime start,
    required DateTime endExclusive,
    String? category,
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.rawQuery(
      category == null
          ? '''
            SELECT COALESCE(SUM(amount), 0) AS total
            FROM expenses
            WHERE expense_date >= ? AND expense_date < ?
          '''
          : '''
            SELECT COALESCE(SUM(amount), 0) AS total
            FROM expenses
            WHERE expense_date >= ? AND expense_date < ? AND category = ?
          ''',
      [
        start.toIso8601String(),
        endExclusive.toIso8601String(),
        if (category != null) category,
      ],
    );
    return (rows.first['total'] as num).toInt();
  }

  Future<int> create(
    ExpenseModel expense, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.insert('expenses', expense.toMap());
  }

  Future<int> update(
    ExpenseModel expense, {
    DatabaseExecutor? executor,
  }) async {
    final int? id = expense.id;
    if (id == null) {
      throw ArgumentError.value(expense.id, 'expense.id', 'Must not be null.');
    }
    final exec = executor ?? await _databaseHelper.database;
    return exec.update(
      'expenses',
      expense.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(int id, {DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }
}
