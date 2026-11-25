import '../data/models/sale_model.dart';
import 'billing_service.dart';

export 'billing_service.dart' show InsufficientStockException, SaleItemInput;

class SaleService extends BillingService {
  SaleService({
    super.databaseHelper,
    super.saleRepository,
    super.productRepository,
    super.stockMovementRepository,
  });

  Future<SaleModel> recordSale({
    required List<SaleItemInput> items,
    String paymentMode = 'CASH',
    int discountAmount = 0,
    String? notes,
    DateTime? saleDate,
  }) {
    return recordBill(
      items: items,
      paymentMethod: paymentMode,
      discountAmount: discountAmount,
      notes: notes,
      saleDate: saleDate,
    );
  }
}
