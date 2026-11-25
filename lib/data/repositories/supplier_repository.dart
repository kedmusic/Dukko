import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/supplier_model.dart';

class SupplierRepository {
  SupplierRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<List<SupplierModel>> getAll({DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query('suppliers', orderBy: 'name COLLATE NOCASE');
    return rows.map(SupplierModel.fromMap).toList(growable: false);
  }

  Future<List<SupplierModel>> getActive({DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query(
      'suppliers',
      where: 'is_active = 1',
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(SupplierModel.fromMap).toList(growable: false);
  }

  Future<SupplierModel?> getById(int id, {DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query(
      'suppliers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : SupplierModel.fromMap(rows.first);
  }

  Future<int> create(
    SupplierModel supplier, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.insert('suppliers', supplier.toMap());
  }

  Future<int> update(
    SupplierModel supplier, {
    DatabaseExecutor? executor,
  }) async {
    final int? id = supplier.id;
    if (id == null) {
      throw ArgumentError.value(supplier.id, 'supplier.id', 'Must not be null.');
    }
    final exec = executor ?? await _databaseHelper.database;
    return exec.update(
      'suppliers',
      supplier.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(int id, {DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.delete('suppliers', where: 'id = ?', whereArgs: [id]);
  }
}
