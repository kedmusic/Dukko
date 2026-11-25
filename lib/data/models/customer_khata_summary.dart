import 'sale_model.dart';
import 'customer_khata_payment_model.dart';

class CustomerKhataSummary {
  const CustomerKhataSummary({
    required this.customerName,
    this.customerPhone,
    required this.totalCreditPaise,
    required this.totalPaidPaise,
    this.sales = const [],
    this.payments = const [],
  });

  final String customerName;
  final String? customerPhone;
  final int totalCreditPaise;
  final int totalPaidPaise;
  final List<SaleModel> sales;
  final List<CustomerKhataPaymentModel> payments;

  int get pendingDuePaise =>
      (totalCreditPaise - totalPaidPaise) < 0 ? 0 : (totalCreditPaise - totalPaidPaise);
}
