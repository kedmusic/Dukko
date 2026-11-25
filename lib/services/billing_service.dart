import '../core/constants/payment_methods.dart';
import '../data/database/database_helper.dart';
import '../data/models/product_model.dart';
import '../data/models/sale_item_model.dart';
import '../data/models/sale_model.dart';
import '../data/models/stock_movement_model.dart';
import '../data/repositories/product_repository.dart';
import '../data/repositories/sale_repository.dart';
import '../data/repositories/stock_movement_repository.dart';
import 'notification_service.dart';

class InsufficientStockException implements Exception {
  InsufficientStockException({
    required this.productName,
    required this.availableStock,
    required this.requestedQuantity,
  });

  final String productName;
  final double availableStock;
  final double requestedQuantity;

  @override
  String toString() =>
      'Insufficient stock for $productName: requested $requestedQuantity, '
      'available $availableStock';
}

class SaleItemInput {
  const SaleItemInput({
    required this.productId,
    required this.quantity,
    required this.sellingPrice,
  });

  final int productId;
  final double quantity;
  final int sellingPrice; // in paise

  int get totalPrice => (quantity * sellingPrice).round();
}

class BillingService {
  static final RegExp _percentPattern = RegExp(r'^\d+(?:\.\d{1,2})?$');

  BillingService({
    DatabaseHelper? databaseHelper,
    SaleRepository? saleRepository,
    ProductRepository? productRepository,
    StockMovementRepository? stockMovementRepository,
  })  : _databaseHelper = databaseHelper ?? DatabaseHelper.instance,
        _saleRepository = saleRepository ??
            SaleRepository(
              databaseHelper: databaseHelper ?? DatabaseHelper.instance,
            ),
        _productRepository = productRepository ??
            ProductRepository(
              databaseHelper: databaseHelper ?? DatabaseHelper.instance,
            ),
        _stockMovementRepository = stockMovementRepository ??
            StockMovementRepository(
              databaseHelper: databaseHelper ?? DatabaseHelper.instance,
            );

  final DatabaseHelper _databaseHelper;
  final SaleRepository _saleRepository;
  final ProductRepository _productRepository;
  final StockMovementRepository _stockMovementRepository;

  static String? validateDiscountPercent(String? value) {
    final String input = value?.trim() ?? '';
    if (!_percentPattern.hasMatch(input)) {
      return 'Enter a percentage from 0 to 100';
    }
    final List<String> parts = input.split('.');
    final BigInt whole = BigInt.parse(parts.first);
    final BigInt fraction = BigInt.parse(
      parts.length == 1 ? '0' : parts.last.padRight(2, '0'),
    );
    if (whole * BigInt.from(100) + fraction > BigInt.from(10000)) {
      return 'Enter a percentage from 0 to 100';
    }
    return null;
  }

  static int discountAmountFromPercent({
    required int subtotal,
    required String percent,
  }) {
    if (subtotal < 0 || validateDiscountPercent(percent) != null) {
      throw ArgumentError('Invalid subtotal or discount percentage.');
    }
    final List<String> parts = percent.trim().split('.');
    final BigInt whole = BigInt.parse(parts.first);
    final BigInt fraction = BigInt.parse(
      parts.length == 1 ? '0' : parts.last.padRight(2, '0'),
    );
    final BigInt basisPoints = whole * BigInt.from(100) + fraction;
    final BigInt roundedAmount =
        (BigInt.from(subtotal) * basisPoints + BigInt.from(5000)) ~/
            BigInt.from(10000);
    return roundedAmount.toInt();
  }

  Future<SaleModel> recordBill({
    required List<SaleItemInput> items,
    String paymentMethod = PaymentMethods.cash,
    int discountAmount = 0,
    String? notes,
    String? customerName,
    String? customerPhone,
    bool isPersonalDiscount = false,
    DateTime? saleDate,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('A bill must contain at least one product.');
    }
    if (!PaymentMethods.all.contains(paymentMethod)) {
      throw ArgumentError.value(paymentMethod, 'paymentMethod');
    }

    final Map<int, double> requestedByProduct = {};
    var subtotal = BigInt.zero;
    for (final SaleItemInput item in items) {
      if (!item.quantity.isFinite || item.quantity <= 0) {
        throw ArgumentError('Sale quantities must be positive.');
      }
      if (item.sellingPrice < 0) {
        throw ArgumentError('Selling prices cannot be negative.');
      }
      final double lineTotal = item.quantity * item.sellingPrice;
      if (!lineTotal.isFinite || lineTotal >= 9.223372036854776e18) {
        throw ArgumentError('Sale line total is too large.');
      }
      final double requested =
          (requestedByProduct[item.productId] ?? 0) + item.quantity;
      if (!requested.isFinite) {
        throw ArgumentError('Requested quantity is too large.');
      }
      requestedByProduct[item.productId] = requested;
      subtotal += BigInt.from(lineTotal.round());
    }
    if (subtotal > BigInt.parse('9223372036854775807')) {
      throw ArgumentError('Sale total is too large.');
    }
    if (discountAmount < 0 || BigInt.from(discountAmount) > subtotal) {
      throw ArgumentError('Discount must be between zero and the subtotal.');
    }

    final DateTime date = saleDate ?? DateTime.now();
    return _databaseHelper.transaction((txn) async {
      final Map<int, ProductModel> products = {};
      for (final MapEntry<int, double> request
          in requestedByProduct.entries) {
        final ProductModel? product = await _productRepository.getById(
          request.key,
          executor: txn,
        );
        if (product == null || !product.isActive) {
          throw StateError('Product with id ${request.key} is unavailable.');
        }
        if (request.value > product.currentStock) {
          throw InsufficientStockException(
            productName: product.name,
            availableStock: product.currentStock,
            requestedQuantity: request.value,
          );
        }
        products[request.key] = product;
      }

      final SaleModel sale = SaleModel(
        saleDate: date,
        discountAmount: discountAmount,
        totalAmount: subtotal.toInt() - discountAmount,
        paymentMode: paymentMethod,
        notes: notes,
        customerName: customerName,
        customerPhone: customerPhone,
        isPersonalDiscount: isPersonalDiscount,
      );
      final int saleId =
          await _saleRepository.createSale(sale, executor: txn);
      final String invoiceNumber =
          'INV-${date.year.toString().padLeft(4, '0')}'
          '${date.month.toString().padLeft(2, '0')}'
          '${date.day.toString().padLeft(2, '0')}-'
          '${saleId.toString().padLeft(6, '0')}';
      await _saleRepository.setInvoiceNumber(
        saleId,
        invoiceNumber,
        executor: txn,
      );

      final List<SaleItemModel> createdItems = [];
      for (final SaleItemInput item in items) {
        final ProductModel product = products[item.productId]!;
        final SaleItemModel saleItem = SaleItemModel(
          saleId: saleId,
          productId: item.productId,
          quantity: item.quantity,
          sellingPrice: item.sellingPrice,
          costPriceSnapshot: product.avgCostPrice,
          totalPrice: item.totalPrice,
          product: product,
        );
        final int itemId =
            await _saleRepository.createSaleItem(saleItem, executor: txn);
        createdItems.add(saleItem.copyWith(id: itemId));

        final double newStock = product.currentStock - item.quantity;
        await _productRepository.updateStock(
          item.productId,
          -item.quantity,
          executor: txn,
        );
        if (newStock <= product.minStockAlert) {
          NotificationService.instance.showLowStock(
            itemName: product.name,
            currentQty: newStock,
            minQty: product.minStockAlert,
            unit: product.unit,
          );
        }
        await _stockMovementRepository.create(
          StockMovementModel(
            productId: item.productId,
            movementType: 'SALE',
            quantity: -item.quantity,
            unitPrice: item.sellingPrice,
            referenceId: saleId,
            notes: notes,
            movementDate: date,
          ),
          executor: txn,
        );
      }

      return sale.copyWith(
        id: saleId,
        invoiceNumber: invoiceNumber,
        items: createdItems,
      );
    });
  }

  Future<List<SaleModel>> getAllSales() => _saleRepository.getAll();

  Future<SaleModel?> getSaleById(int id) async {
    final SaleModel? sale = await _saleRepository.getById(id);
    if (sale == null) return null;
    final List<SaleItemModel> items = [];
    for (final SaleItemModel item in sale.items ?? const <SaleItemModel>[]) {
      final ProductModel? product =
          await _productRepository.getById(item.productId);
      items.add(item.copyWith(product: product));
    }
    return sale.copyWith(items: items);
  }

  Future<List<SaleModel>> getSalesByDateRange(
    DateTime start,
    DateTime end,
  ) {
    return _saleRepository.getByDateRange(start, end);
  }
}
