import '../data/database/database_helper.dart';
import '../data/models/product_model.dart';
import '../data/models/purchase_item_model.dart';
import '../data/models/purchase_model.dart';
import '../data/models/stock_movement_model.dart';
import '../data/repositories/product_repository.dart';
import '../data/repositories/purchase_repository.dart';
import '../data/repositories/stock_movement_repository.dart';

class PurchaseItemInput {
  final int productId;
  final double quantity;
  final int unitCostPrice; // in paise

  PurchaseItemInput({
    required this.productId,
    required this.quantity,
    required this.unitCostPrice,
  });

  int get totalPrice => (quantity * unitCostPrice).round();
}

int calculateWeightedAverageCost({
  required double currentStock,
  required int currentAvgCostPaise,
  required double purchasedQuantity,
  required int unitCostPaise,
}) {
  if (currentStock <= 0) {
    return unitCostPaise;
  }
  final double newStock = currentStock + purchasedQuantity;
  if (newStock <= 0) {
    return unitCostPaise;
  }
  final double totalExistingValue = currentStock * currentAvgCostPaise;
  final double totalNewValue = purchasedQuantity * unitCostPaise;
  final double weightedAvg = (totalExistingValue + totalNewValue) / newStock;
  return weightedAvg.round();
}

class PurchaseService {
  PurchaseService({
    DatabaseHelper? databaseHelper,
    PurchaseRepository? purchaseRepository,
    ProductRepository? productRepository,
    StockMovementRepository? stockMovementRepository,
  })  : _databaseHelper = databaseHelper ?? DatabaseHelper.instance,
        _purchaseRepository = purchaseRepository ??
            PurchaseRepository(
              databaseHelper: databaseHelper ?? DatabaseHelper.instance,
            ),
        _productRepository = productRepository ??
            ProductRepository(
              databaseHelper: databaseHelper ?? DatabaseHelper.instance,
            ),
        _stockMovementRepository =
            stockMovementRepository ??
                StockMovementRepository(
                  databaseHelper: databaseHelper ?? DatabaseHelper.instance,
                );

  final DatabaseHelper _databaseHelper;
  final PurchaseRepository _purchaseRepository;
  final ProductRepository _productRepository;
  final StockMovementRepository _stockMovementRepository;

  Future<PurchaseModel> recordPurchase({
    int? supplierId,
    required List<PurchaseItemInput> items,
    int amountPaid = 0,
    String? notes,
    DateTime? purchaseDate,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('Purchase must contain at least one item.');
    }
    for (final item in items) {
      if (!item.quantity.isFinite || item.quantity <= 0) {
        throw ArgumentError('Purchase quantities must be positive.');
      }
      if (item.unitCostPrice < 0) {
        throw ArgumentError('Purchase prices cannot be negative.');
      }
      final double itemTotal = item.quantity * item.unitCostPrice;
      if (!itemTotal.isFinite || itemTotal > 9223372036854775807) {
        throw ArgumentError('Purchase line total is too large.');
      }
    }

    final date = purchaseDate ?? DateTime.now();
    final int totalAmount = items.fold(0, (sum, item) => sum + item.totalPrice);
    if (amountPaid < 0 || amountPaid > totalAmount) {
      throw ArgumentError('Amount paid must be between zero and the total.');
    }

    return _databaseHelper.transaction((txn) async {
      final purchase = PurchaseModel(
        supplierId: supplierId,
        purchaseDate: date,
        totalAmount: totalAmount,
        amountPaid: amountPaid,
        notes: notes,
      );

      final int purchaseId = await _purchaseRepository.createPurchase(
        purchase,
        executor: txn,
      );

      final List<PurchaseItemModel> createdItems = [];

      for (final itemInput in items) {
        final ProductModel? product = await _productRepository.getById(
          itemInput.productId,
          executor: txn,
        );

        if (product == null) {
          throw StateError('Product with id ${itemInput.productId} not found.');
        }

        final int newAvgCost = calculateWeightedAverageCost(
          currentStock: product.currentStock,
          currentAvgCostPaise: product.avgCostPrice,
          purchasedQuantity: itemInput.quantity,
          unitCostPaise: itemInput.unitCostPrice,
        );

        await _productRepository.updateStockAndAvgCost(
          itemInput.productId,
          itemInput.quantity,
          newAvgCost,
          latestPurchasePrice: itemInput.unitCostPrice,
          executor: txn,
        );

        final purchaseItem = PurchaseItemModel(
          purchaseId: purchaseId,
          productId: itemInput.productId,
          quantity: itemInput.quantity,
          unitCostPrice: itemInput.unitCostPrice,
          totalPrice: itemInput.totalPrice,
          product: product,
        );

        final int itemId = await _purchaseRepository.createPurchaseItem(
          purchaseItem,
          executor: txn,
        );
        createdItems.add(purchaseItem.copyWith(id: itemId));

        final movement = StockMovementModel(
          productId: itemInput.productId,
          movementType: 'PURCHASE',
          quantity: itemInput.quantity,
          unitPrice: itemInput.unitCostPrice,
          referenceId: purchaseId,
          notes: notes,
          movementDate: date,
        );

        await _stockMovementRepository.create(movement, executor: txn);
      }

      return purchase.copyWith(id: purchaseId, items: createdItems);
    });
  }

  Future<void> deletePurchase(int purchaseId) async {
    final purchase = await _getPurchaseWithProducts(purchaseId);
    if (purchase == null) {
      throw StateError('Purchase #$purchaseId not found.');
    }

    for (final item in purchase.items ?? <PurchaseItemModel>[]) {
      final product = await _productRepository.getById(item.productId);
      if (product != null) {
        if (product.currentStock - item.quantity < 0) {
          throw StateError(
            'Cannot delete purchase: stock for "${product.name}" would become negative '
            '(current stock: ${product.currentStock}, purchase quantity: ${item.quantity}).',
          );
        }
      }
    }

    await _databaseHelper.transaction((txn) async {
      for (final item in purchase.items ?? <PurchaseItemModel>[]) {
        await _productRepository.updateStock(
          item.productId,
          -item.quantity,
          executor: txn,
        );

        await _stockMovementRepository.create(
          StockMovementModel(
            productId: item.productId,
            movementType: 'ADJUSTMENT_OUT',
            quantity: item.quantity,
            unitPrice: item.unitCostPrice,
            referenceId: purchaseId,
            notes: 'Purchase #$purchaseId deleted',
            movementDate: DateTime.now(),
          ),
          executor: txn,
        );
      }

      await txn.delete(
        'purchase_items',
        where: 'purchase_id = ?',
        whereArgs: [purchaseId],
      );
      await txn.delete(
        'purchases',
        where: 'id = ?',
        whereArgs: [purchaseId],
      );
    });
  }

  Future<List<PurchaseModel>> getAllPurchases() {
    return _purchaseRepository.getAll();
  }

  Future<PurchaseModel?> getPurchaseById(int id) {
    return _getPurchaseWithProducts(id);
  }

  Future<PurchaseModel?> _getPurchaseWithProducts(int id) async {
    final PurchaseModel? purchase = await _purchaseRepository.getById(id);
    if (purchase == null) return null;
    final List<PurchaseItemModel> items = [];
    for (final item in purchase.items ?? const <PurchaseItemModel>[]) {
      final ProductModel? product =
          await _productRepository.getById(item.productId);
      items.add(item.copyWith(product: product));
    }
    return purchase.copyWith(items: items);
  }

  Future<List<PurchaseModel>> getPurchasesByDateRange(
      DateTime start, DateTime end) {
    return _purchaseRepository.getByDateRange(start, end);
  }
}
