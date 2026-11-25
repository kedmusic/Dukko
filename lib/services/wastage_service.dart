import '../core/constants/wastage_reasons.dart';
import '../data/database/database_helper.dart';
import '../data/models/product_model.dart';
import '../data/models/stock_movement_model.dart';
import '../data/repositories/product_repository.dart';
import '../data/repositories/stock_movement_repository.dart';

class WastageService {
  WastageService({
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

  Future<List<ProductModel>> getProducts() => _productRepository.getAll();

  Future<List<StockMovementModel>> getWastageHistory() {
    return _stockMovementRepository.getByType('WASTAGE');
  }

  Future<int> recordWastage({
    required int productId,
    required double quantity,
    required String reason,
    required DateTime date,
  }) async {
    if (!quantity.isFinite || quantity <= 0) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be positive.');
    }
    if (!WastageReasons.all.contains(reason)) {
      throw ArgumentError.value(reason, 'reason', 'Invalid wastage reason.');
    }

    return _databaseHelper.transaction((txn) async {
      final ProductModel? product =
          await _productRepository.getById(productId, executor: txn);
      if (product == null || !product.isActive) {
        throw StateError('The selected product is no longer available.');
      }
      if (quantity > product.currentStock) {
        throw StateError(
          'Insufficient stock. ${product.currentStock} ${product.unit} available.',
        );
      }

      final int updated = await _productRepository.updateStock(
        productId,
        -quantity,
        executor: txn,
      );
      if (updated != 1) {
        throw StateError('Could not update product stock.');
      }

      await _stockMovementRepository.create(
        StockMovementModel(
          productId: productId,
          movementType: 'WASTAGE',
          quantity: quantity,
          unitPrice: product.avgCostPrice,
          notes: reason,
          movementDate: date,
        ),
        executor: txn,
      );
      return lossAmountPaise(
        quantity: quantity,
        averageCostPaise: product.avgCostPrice,
      );
    });
  }

  static int lossAmountPaise({
    required double quantity,
    required int averageCostPaise,
  }) {
    return (quantity * averageCostPaise).round();
  }
}
