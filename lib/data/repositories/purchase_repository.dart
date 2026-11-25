import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/purchase_item_model.dart';
import '../models/purchase_model.dart';
import '../models/supplier_model.dart';

class PurchaseRepository {
  PurchaseRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<List<PurchaseModel>> getAll({DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.rawQuery('''
      SELECT p.*, s.name as supplier_name, s.phone as supplier_phone, s.address as supplier_address, s.is_active as supplier_is_active, s.created_at as supplier_created_at
      FROM purchases p
      LEFT JOIN suppliers s ON p.supplier_id = s.id
      ORDER BY p.purchase_date DESC
    ''');
    return rows.map((row) {
      SupplierModel? supplier;
      if (row['supplier_id'] != null && row['supplier_name'] != null) {
        supplier = SupplierModel(
          id: row['supplier_id'] as int,
          name: row['supplier_name'] as String,
          phone: row['supplier_phone'] as String?,
          address: row['supplier_address'] as String?,
          isActive: (row['supplier_is_active'] as int?) == 1,
          createdAt: DateTime.parse(row['supplier_created_at'] as String),
        );
      }
      return PurchaseModel.fromMap(row, supplier: supplier);
    }).toList(growable: false);
  }

  Future<PurchaseModel?> getById(int id, {DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.rawQuery('''
      SELECT p.*, s.name as supplier_name, s.phone as supplier_phone, s.address as supplier_address, s.is_active as supplier_is_active, s.created_at as supplier_created_at
      FROM purchases p
      LEFT JOIN suppliers s ON p.supplier_id = s.id
      WHERE p.id = ?
      LIMIT 1
    ''', [id]);
    if (rows.isEmpty) return null;
    final row = rows.first;
    SupplierModel? supplier;
    if (row['supplier_id'] != null && row['supplier_name'] != null) {
      supplier = SupplierModel(
        id: row['supplier_id'] as int,
        name: row['supplier_name'] as String,
        phone: row['supplier_phone'] as String?,
        address: row['supplier_address'] as String?,
        isActive: (row['supplier_is_active'] as int?) == 1,
        createdAt: DateTime.parse(row['supplier_created_at'] as String),
      );
    }
    final items = await getItemsForPurchase(id, executor: exec);
    return PurchaseModel.fromMap(row, supplier: supplier, items: items);
  }

  Future<List<PurchaseModel>> getByDateRange(
    DateTime start,
    DateTime end, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.rawQuery('''
      SELECT p.*, s.name as supplier_name, s.phone as supplier_phone, s.address as supplier_address, s.is_active as supplier_is_active, s.created_at as supplier_created_at
      FROM purchases p
      LEFT JOIN suppliers s ON p.supplier_id = s.id
      WHERE p.purchase_date >= ? AND p.purchase_date <= ?
      ORDER BY p.purchase_date DESC
    ''', [start.toIso8601String(), end.toIso8601String()]);
    return rows.map((row) {
      SupplierModel? supplier;
      if (row['supplier_id'] != null && row['supplier_name'] != null) {
        supplier = SupplierModel(
          id: row['supplier_id'] as int,
          name: row['supplier_name'] as String,
          phone: row['supplier_phone'] as String?,
          address: row['supplier_address'] as String?,
          isActive: (row['supplier_is_active'] as int?) == 1,
          createdAt: DateTime.parse(row['supplier_created_at'] as String),
        );
      }
      return PurchaseModel.fromMap(row, supplier: supplier);
    }).toList(growable: false);
  }

  Future<int> createPurchase(
    PurchaseModel purchase, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.insert('purchases', purchase.toMap());
  }

  Future<int> createPurchaseItem(
    PurchaseItemModel item, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.insert('purchase_items', item.toMap());
  }

  Future<List<PurchaseItemModel>> getItemsForPurchase(
    int purchaseId, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.query(
      'purchase_items',
      where: 'purchase_id = ?',
      whereArgs: [purchaseId],
      orderBy: 'id',
    );
    return rows.map(PurchaseItemModel.fromMap).toList(growable: false);
  }
}
