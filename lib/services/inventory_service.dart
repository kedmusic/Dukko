import '../data/database/database_helper.dart';
import '../data/models/product_model.dart';
import '../data/models/stock_movement_model.dart';
import '../data/repositories/product_repository.dart';
import '../data/repositories/stock_movement_repository.dart';
import 'notification_service.dart';

class InventoryService {
  InventoryService({
    DatabaseHelper? databaseHelper,
    ProductRepository? productRepository,
    StockMovementRepository? stockMovementRepository,
  })  : _databaseHelper = databaseHelper ?? DatabaseHelper.instance,
        _productRepository = productRepository ??
            ProductRepository(
              databaseHelper: databaseHelper ?? DatabaseHelper.instance,
            ),
        _stockMovementRepository = stockMovementRepository ??
            StockMovementRepository(
              databaseHelper: databaseHelper ?? DatabaseHelper.instance,
            );

  final DatabaseHelper _databaseHelper;
  final ProductRepository _productRepository;
  final StockMovementRepository _stockMovementRepository;

  Future<List<ProductModel>> getInventory() => _productRepository.getAll();

  Future<List<StockMovementModel>> getProductMovements(int productId) {
    return _stockMovementRepository.getByProduct(productId);
  }

  Future<StockMovementModel> adjustStock({
    required int productId,
    required double newStockQuantity,
    required String reason,
    DateTime? date,
  }) async {
    final String normalizedReason = reason.trim();
    if (normalizedReason.isEmpty) {
      throw ArgumentError('A reason is required for stock adjustments.');
    }
    if (!newStockQuantity.isFinite || newStockQuantity < 0) {
      throw ArgumentError('Stock quantity must be a non-negative number.');
    }

    return _databaseHelper.transaction((txn) async {
      final ProductModel? product =
          await _productRepository.getById(productId, executor: txn);
      if (product == null) {
        throw StateError('Product with id $productId not found.');
      }

      final double difference = newStockQuantity - product.currentStock;
      if (difference == 0) {
        throw ArgumentError('New stock quantity is identical to current stock.');
      }

      await _productRepository.setStock(
        productId,
        newStockQuantity,
        executor: txn,
      );

      if (newStockQuantity <= product.minStockAlert) {
        NotificationService.instance.showLowStock(
          itemName: product.name,
          currentQty: newStockQuantity,
          minQty: product.minStockAlert,
          unit: product.unit,
        );
      }
      final StockMovementModel movement = StockMovementModel(
        productId: productId,
        movementType:
            difference > 0 ? 'ADJUSTMENT_IN' : 'ADJUSTMENT_OUT',
        quantity: difference.abs(),
        unitPrice: product.avgCostPrice,
        notes: normalizedReason,
        movementDate: date,
      );
      final int movementId = await _stockMovementRepository.create(
        movement,
        executor: txn,
      );
      return movement.copyWith(id: movementId);
    });
  }
}
