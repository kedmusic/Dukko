import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/category_model.dart';

class CategoryRepository {
  CategoryRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<List<CategoryModel>> getAll({DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query('categories', orderBy: 'name COLLATE NOCASE');
    return rows.map(CategoryModel.fromMap).toList(growable: false);
  }

  Future<List<CategoryModel>> getActive({DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query(
      'categories',
      where: 'is_active = 1',
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(CategoryModel.fromMap).toList(growable: false);
  }

  Future<CategoryModel?> getById(int id, {DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : CategoryModel.fromMap(rows.first);
  }

  Future<int> create(
    CategoryModel category, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.insert('categories', category.toMap());
  }

  Future<int> update(
    CategoryModel category, {
    DatabaseExecutor? executor,
  }) async {
    final int? id = category.id;
    if (id == null) {
      throw ArgumentError.value(category.id, 'category.id', 'Must not be null.');
    }
    final exec = executor ?? await _databaseHelper.database;
    return exec.update(
      'categories',
      category.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(int id, {DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.delete('categories', where: 'id = ?', whereArgs: [id]);
  }
}
