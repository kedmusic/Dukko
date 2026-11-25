import '../data/database/database_helper.dart';
import '../data/models/product_model.dart';
import '../data/models/stock_movement_model.dart';
import '../data/repositories/product_repository.dart';
import '../data/repositories/stock_movement_repository.dart';

class StockService {
  StockService({
    DatabaseHelper? databaseHelper,
    ProductRepository? productRepository,
    StockMovementRepository? stockMovementRepository,
  })  : _databaseHelper = databaseHelper ?? DatabaseHelper.instance,
        _productRepository = productRepository ?? ProductRepository(),
        _stockMovementRepository =
            stockMovementRepository ?? StockMovementRepository();

  final DatabaseHelper _databaseHelper;
  final ProductRepository _productRepository;
  final StockMovementRepository _stockMovementRepository;

  /// Records stock wastage / damage / expiry
  Future<StockMovementModel> recordWastage({
    required int productId,
    required double quantity,
    String? notes,
    DateTime? date,
  }) async {
    if (quantity <= 0) {
      throw ArgumentError('Wastage quantity must be positive.');
    }

    final movementDate = date ?? DateTime.now();

    return _databaseHelper.transaction((txn) async {
      final ProductModel? product = await _productRepository.getById(
        productId,
        executor: txn,
      );

      if (product == null) {
        throw StateError('Product with id $productId not found.');
      }
      if (quantity > product.currentStock) {
        throw StateError('Insufficient stock for wastage.');
      }

      await _productRepository.updateStock(
        productId,
        -quantity,
        executor: txn,
      );

      final movement = StockMovementModel(
        productId: productId,
        movementType: 'WASTAGE',
        quantity: quantity,
        unitPrice: product.avgCostPrice,
        notes: notes,
        movementDate: movementDate,
      );

      final int id = await _stockMovementRepository.create(
        movement,
        executor: txn,
      );

      return movement.copyWith(id: id);
    });
  }

  /// Adjusts product stock to target stock quantity (ADJUSTMENT_IN or ADJUSTMENT_OUT)
  Future<StockMovementModel> adjustStock({
    required int productId,
    required double newStockQuantity,
    String? notes,
    DateTime? date,
  }) async {
    final movementDate = date ?? DateTime.now();

    return _databaseHelper.transaction((txn) async {
      final ProductModel? product = await _productRepository.getById(
        productId,
        executor: txn,
      );

      if (product == null) {
        throw StateError('Product with id $productId not found.');
      }

      final double diff = newStockQuantity - product.currentStock;
      if (!newStockQuantity.isFinite || newStockQuantity < 0) {
        throw ArgumentError('Stock cannot be negative.');
      }
      if (diff == 0) {
        throw ArgumentError('New stock quantity is identical to current stock.');
      }

      await _productRepository.setStock(
        productId,
        newStockQuantity,
        executor: txn,
      );

      final String movementType = diff > 0 ? 'ADJUSTMENT_IN' : 'ADJUSTMENT_OUT';

      final movement = StockMovementModel(
        productId: productId,
        movementType: movementType,
        quantity: diff.abs(),
        unitPrice: product.avgCostPrice,
        notes: notes,
        movementDate: movementDate,
      );

      final int id = await _stockMovementRepository.create(
        movement,
        executor: txn,
      );

      return movement.copyWith(id: id);
    });
  }

  Future<List<StockMovementModel>> getMovementsForProduct(int productId) {
    return _stockMovementRepository.getByProduct(productId);
  }

  Future<List<StockMovementModel>> getMovementsByDateRange(
    DateTime start,
    DateTime end,
  ) {
    return _stockMovementRepository.getByDateRange(start, end);
  }
}
