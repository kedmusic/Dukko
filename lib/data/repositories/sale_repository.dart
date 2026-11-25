import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/sale_item_model.dart';
import '../models/sale_model.dart';

class SaleRepository {
  SaleRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<List<SaleModel>> getAll({DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query('sales', orderBy: 'sale_date DESC');
    return rows.map(SaleModel.fromMap).toList(growable: false);
  }

  Future<SaleModel?> getById(int id, {DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query(
      'sales',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final items = await getItemsForSale(id, executor: exec);
    return SaleModel.fromMap(rows.first, items: items);
  }

  Future<List<SaleModel>> getByDateRange(
    DateTime start,
    DateTime end, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query(
      'sales',
      where: 'sale_date >= ? AND sale_date <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'sale_date DESC',
    );
    return rows.map(SaleModel.fromMap).toList(growable: false);
  }

  Future<int> createSale(
    SaleModel sale, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.insert('sales', sale.toMap());
  }

  Future<int> createSaleItem(
    SaleItemModel item, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.insert('sale_items', item.toMap());
  }

  Future<int> setInvoiceNumber(
    int saleId,
    String invoiceNumber, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.update(
      'sales',
      {'invoice_number': invoiceNumber},
      where: 'id = ?',
      whereArgs: [saleId],
    );
  }

  Future<List<SaleItemModel>> getItemsForSale(
    int saleId, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query(
      'sale_items',
      where: 'sale_id = ?',
      whereArgs: [saleId],
    );
    return rows.map(SaleItemModel.fromMap).toList(growable: false);
  }
}
