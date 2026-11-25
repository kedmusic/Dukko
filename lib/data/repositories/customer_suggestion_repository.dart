import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/customer_suggestion_model.dart';

class CustomerSuggestionRepository {
  CustomerSuggestionRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<List<CustomerSuggestionModel>> getAll({DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query(
      'customer_suggestions',
      orderBy: 'is_fulfilled ASC, created_at DESC',
    );
    return rows.map(CustomerSuggestionModel.fromMap).toList(growable: false);
  }

  Future<int> create(
    CustomerSuggestionModel suggestion, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.insert('customer_suggestions', suggestion.toMap());
  }

  Future<int> toggleFulfilled(
    int id,
    bool isFulfilled, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.update(
      'customer_suggestions',
      {'is_fulfilled': isFulfilled ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(
    int id, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.delete(
      'customer_suggestions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
