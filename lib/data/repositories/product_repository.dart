import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../models/stock_movement_model.dart';
import 'stock_movement_repository.dart';

class ProductRepository {
  ProductRepository({
    DatabaseHelper? databaseHelper,
    StockMovementRepository? stockMovementRepository,
  })  : _databaseHelper = databaseHelper ?? DatabaseHelper.instance,
        _stockMovementRepository =
            stockMovementRepository ??
                StockMovementRepository(
                  databaseHelper: databaseHelper ?? DatabaseHelper.instance,
                );

  final DatabaseHelper _databaseHelper;
  final StockMovementRepository _stockMovementRepository;

  Future<List<ProductModel>> getAll({DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.rawQuery('''
      SELECT p.*, c.name as category_name, c.is_active as category_is_active, c.created_at as category_created_at
      FROM products p
      LEFT JOIN categories c ON p.category_id = c.id
      ORDER BY p.name COLLATE NOCASE
    ''');
    return rows.map((row) {
      CategoryModel? category;
      if (row['category_id'] != null && row['category_name'] != null) {
        category = CategoryModel(
          id: row['category_id'] as int,
          name: row['category_name'] as String,
          isActive: (row['category_is_active'] as int?) == 1,
          createdAt: DateTime.parse(row['category_created_at'] as String),
        );
      }
      return ProductModel.fromMap(row, category: category);
    }).toList(growable: false);
  }

  Future<List<ProductModel>> getActive({DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.rawQuery('''
      SELECT p.*, c.name as category_name, c.is_active as category_is_active, c.created_at as category_created_at
      FROM products p
      LEFT JOIN categories c ON p.category_id = c.id
      WHERE p.is_active = 1
      ORDER BY p.name COLLATE NOCASE
    ''');
    return rows.map((row) {
      CategoryModel? category;
      if (row['category_id'] != null && row['category_name'] != null) {
        category = CategoryModel(
          id: row['category_id'] as int,
          name: row['category_name'] as String,
          isActive: (row['category_is_active'] as int?) == 1,
          createdAt: DateTime.parse(row['category_created_at'] as String),
        );
      }
      return ProductModel.fromMap(row, category: category);
    }).toList(growable: false);
  }

  Future<ProductModel?> getById(int id, {DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.rawQuery('''
      SELECT p.*, c.name as category_name, c.is_active as category_is_active, c.created_at as category_created_at
      FROM products p
      LEFT JOIN categories c ON p.category_id = c.id
      WHERE p.id = ?
      LIMIT 1
    ''', [id]);
    if (rows.isEmpty) return null;
    final row = rows.first;
    CategoryModel? category;
    if (row['category_id'] != null && row['category_name'] != null) {
      category = CategoryModel(
        id: row['category_id'] as int,
        name: row['category_name'] as String,
        isActive: (row['category_is_active'] as int?) == 1,
        createdAt: DateTime.parse(row['category_created_at'] as String),
      );
    }
    return ProductModel.fromMap(row, category: category);
  }

  Future<ProductModel?> getByBarcode(String barcode, {DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.rawQuery('''
      SELECT p.*, c.name as category_name, c.is_active as category_is_active, c.created_at as category_created_at
      FROM products p
      LEFT JOIN categories c ON p.category_id = c.id
      WHERE p.barcode = ? AND p.is_active = 1
      LIMIT 1
    ''', [barcode]);
    if (rows.isEmpty) return null;
    final row = rows.first;
    CategoryModel? category;
    if (row['category_id'] != null && row['category_name'] != null) {
      category = CategoryModel(
        id: row['category_id'] as int,
        name: row['category_name'] as String,
        isActive: (row['category_is_active'] as int?) == 1,
        createdAt: DateTime.parse(row['category_created_at'] as String),
      );
    }
    return ProductModel.fromMap(row, category: category);
  }

  Future<List<ProductModel>> getLowStock({DatabaseExecutor? executor}) async {
    final exec = executor ?? await _databaseHelper.database;
    final rows = await exec.rawQuery('''
      SELECT p.*, c.name as category_name, c.is_active as category_is_active, c.created_at as category_created_at
      FROM products p
      LEFT JOIN categories c ON p.category_id = c.id
      WHERE p.is_active = 1 AND p.current_stock <= p.min_stock_alert
      ORDER BY p.current_stock ASC
    ''');
    return rows.map((row) {
      CategoryModel? category;
      if (row['category_id'] != null && row['category_name'] != null) {
        category = CategoryModel(
          id: row['category_id'] as int,
          name: row['category_name'] as String,
          isActive: (row['category_is_active'] as int?) == 1,
          createdAt: DateTime.parse(row['category_created_at'] as String),
        );
      }
      return ProductModel.fromMap(row, category: category);
    }).toList(growable: false);
  }

  Future<List<ProductModel>> search(
    String query, {
    DatabaseExecutor? executor,
  }) async {
    return getFiltered(query: query, executor: executor);
  }

  Future<List<ProductModel>> getFiltered({
    String query = '',
    int? categoryId,
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    final filters = <String>[];
    final arguments = <Object?>[];
    final String normalizedQuery = query.trim();
    if (normalizedQuery.isNotEmpty) {
      filters.add('(p.name LIKE ? OR p.barcode LIKE ?)');
      arguments
        ..add('%$normalizedQuery%')
        ..add('%$normalizedQuery%');
    }
    if (categoryId != null) {
      filters.add('p.category_id = ?');
      arguments.add(categoryId);
    }
    final String whereClause =
        filters.isEmpty ? '' : 'WHERE ${filters.join(' AND ')}';
    final rows = await exec.rawQuery('''
      SELECT p.*, c.name as category_name, c.is_active as category_is_active, c.created_at as category_created_at
      FROM products p
      LEFT JOIN categories c ON p.category_id = c.id
      $whereClause
      ORDER BY p.name COLLATE NOCASE
    ''', arguments);
    return rows.map((row) {
      CategoryModel? category;
      if (row['category_id'] != null && row['category_name'] != null) {
        category = CategoryModel(
          id: row['category_id'] as int,
          name: row['category_name'] as String,
          isActive: (row['category_is_active'] as int?) == 1,
          createdAt: DateTime.parse(row['category_created_at'] as String),
        );
      }
      return ProductModel.fromMap(row, category: category);
    }).toList(growable: false);
  }

  Future<int> create(
    ProductModel product, {
    DatabaseExecutor? executor,
  }) async {
    if (product.currentStock < 0) {
      throw ArgumentError.value(
        product.currentStock,
        'product.currentStock',
        'Must not be negative.',
      );
    }
    if (executor != null) {
      return _create(product, executor);
    }
    return _databaseHelper.transaction((txn) => _create(product, txn));
  }

  Future<int> _create(ProductModel product, DatabaseExecutor executor) async {
    final int productId = await executor.insert('products', product.toMap());
    if (product.currentStock > 0) {
      await _stockMovementRepository.create(
        StockMovementModel(
          productId: productId,
          movementType: 'OPENING_STOCK',
          quantity: product.currentStock,
          unitPrice: product.avgCostPrice,
          notes: 'Opening stock',
        ),
        executor: executor,
      );
    }
    return productId;
  }

  Future<int> update(
    ProductModel product, {
    DatabaseExecutor? executor,
  }) async {
    final int? id = product.id;
    if (id == null) {
      throw ArgumentError.value(product.id, 'product.id', 'Must not be null.');
    }
    if (product.currentStock < 0) {
      throw ArgumentError.value(
        product.currentStock,
        'product.currentStock',
        'Must not be negative.',
      );
    }
    if (executor != null) {
      return _update(product, executor);
    }
    return _databaseHelper.transaction((txn) => _update(product, txn));
  }

  Future<int> setActive(
    int id,
    bool isActive, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.update(
      'products',
      {'is_active': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> _update(
    ProductModel product,
    DatabaseExecutor executor,
  ) async {
    final int id = product.id!;
    final ProductModel? existing = await getById(id, executor: executor);
    if (existing == null) {
      throw StateError('Product with id $id not found.');
    }
    final double stockDelta = product.currentStock - existing.currentStock;
    final int updated = await executor.update(
      'products',
      product.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [id],
    );
    if (stockDelta != 0) {
      await _stockMovementRepository.create(
        StockMovementModel(
          productId: id,
          movementType: stockDelta > 0 ? 'ADJUSTMENT_IN' : 'ADJUSTMENT_OUT',
          quantity: stockDelta.abs(),
          unitPrice: product.avgCostPrice,
          notes: 'Stock updated from product form',
        ),
        executor: executor,
      );
    }
    return updated;
  }

  Future<int> updateStockAndAvgCost(
    int productId,
    double stockDelta,
    int newAvgCostPrice, {
    int? latestPurchasePrice,
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    if (latestPurchasePrice == null) {
      return exec.rawUpdate('''
        UPDATE products
        SET current_stock = current_stock + ?,
            avg_cost_price = ?
        WHERE id = ?
      ''', [stockDelta, newAvgCostPrice, productId]);
    }
    return exec.rawUpdate('''
      UPDATE products
      SET current_stock = current_stock + ?,
          avg_cost_price = ?,
          latest_purchase_price = ?
      WHERE id = ?
    ''', [stockDelta, newAvgCostPrice, latestPurchasePrice, productId]);
  }

  Future<int> updateStock(
    int productId,
    double stockDelta, {
    DatabaseExecutor? executor,
  }) async {
    if (!stockDelta.isFinite) {
      throw ArgumentError.value(stockDelta, 'stockDelta', 'Must be finite.');
    }
    final exec = executor ?? await _databaseHelper.database;
    final int updated = stockDelta < 0
        ? await exec.rawUpdate('''
            UPDATE products
            SET current_stock = current_stock + ?
            WHERE id = ? AND current_stock >= ?
          ''', [stockDelta, productId, -stockDelta])
        : await exec.rawUpdate('''
            UPDATE products
            SET current_stock = current_stock + ?
            WHERE id = ?
          ''', [stockDelta, productId]);
    if (updated == 1) return updated;

    final ProductModel? product = await getById(productId, executor: exec);
    if (product == null) {
      throw StateError('Product with id $productId not found.');
    }
    if (stockDelta < 0) {
      throw StateError('Insufficient stock for product ${product.name}.');
    }
    throw StateError('Could not update stock for product ${product.name}.');
  }

  Future<int> setStock(
    int productId,
    double newStock, {
    DatabaseExecutor? executor,
  }) async {
    if (!newStock.isFinite || newStock < 0) {
      throw ArgumentError.value(
        newStock,
        'newStock',
        'Must be a non-negative number.',
      );
    }
    final exec = executor ?? await _databaseHelper.database;
    final int updated = await exec.rawUpdate('''
      UPDATE products
      SET current_stock = ?
      WHERE id = ?
    ''', [newStock, productId]);
    if (updated != 1) {
      throw StateError('Product with id $productId not found.');
    }
    return updated;
  }
}
