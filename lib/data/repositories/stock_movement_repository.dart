import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/stock_movement_model.dart';

class StockMovementRepository {
  StockMovementRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<List<StockMovementModel>> getAll({DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query('stock_movements', orderBy: 'movement_date DESC');
    return rows.map(StockMovementModel.fromMap).toList(growable: false);
  }

  Future<List<StockMovementModel>> getByProduct(
    int productId, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query(
      'stock_movements',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'movement_date DESC',
    );
    return rows.map(StockMovementModel.fromMap).toList(growable: false);
  }

  Future<List<StockMovementModel>> getByType(
    String movementType, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query(
      'stock_movements',
      where: 'movement_type = ?',
      whereArgs: [movementType],
      orderBy: 'movement_date DESC, id DESC',
    );
    return rows.map(StockMovementModel.fromMap).toList(growable: false);
  }

  Future<List<StockMovementModel>> getByDateRange(
    DateTime start,
    DateTime end, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query(
      'stock_movements',
      where: 'movement_date >= ? AND movement_date <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'movement_date DESC',
    );
    return rows.map(StockMovementModel.fromMap).toList(growable: false);
  }

  Future<List<StockMovementModel>> getByTypeAndDateRange(
    String movementType,
    DateTime start,
    DateTime end, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query(
      'stock_movements',
      where: 'movement_type = ? AND movement_date >= ? AND movement_date <= ?',
      whereArgs: [movementType, start.toIso8601String(), end.toIso8601String()],
      orderBy: 'movement_date DESC',
    );
    return rows.map(StockMovementModel.fromMap).toList(growable: false);
  }

  Future<int> create(
    StockMovementModel movement, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.insert('stock_movements', movement.toMap());
  }
}
