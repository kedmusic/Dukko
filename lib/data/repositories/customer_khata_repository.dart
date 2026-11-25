import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/customer_khata_payment_model.dart';
import '../models/customer_khata_summary.dart';
import '../models/sale_model.dart';

class CustomerKhataRepository {
  CustomerKhataRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<List<CustomerKhataSummary>> getKhataSummaries({
    String query = '',
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    final String normalized = query.trim().toLowerCase();

    final salesRows = await exec.rawQuery('''
      SELECT
        COALESCE(NULLIF(customer_name, ''), 'Walk-in Customer') AS c_name,
        MAX(customer_phone) AS c_phone,
        SUM(total_amount) AS total_credit
      FROM sales
      WHERE payment_mode = 'CREDIT'
      GROUP BY c_name
      ORDER BY c_name ASC
    ''');

    final paymentRows = await exec.rawQuery('''
      SELECT customer_name, SUM(amount) AS total_paid
      FROM customer_khata_payments
      GROUP BY customer_name
    ''');

    final Map<String, int> paidMap = {};
    for (final row in paymentRows) {
      final name = (row['customer_name'] as String).trim();
      paidMap[name] = (row['total_paid'] as num?)?.toInt() ?? 0;
    }

    final List<CustomerKhataSummary> summaries = [];
    for (final row in salesRows) {
      final String name = (row['c_name'] as String).trim();
      final String? phone = row['c_phone'] as String?;
      final int credit = (row['total_credit'] as num?)?.toInt() ?? 0;
      final int paid = paidMap[name] ?? 0;

      if (normalized.isNotEmpty) {
        final matchesName = name.toLowerCase().contains(normalized);
        final matchesPhone = phone?.toLowerCase().contains(normalized) ?? false;
        if (!matchesName && !matchesPhone) continue;
      }

      summaries.add(
        CustomerKhataSummary(
          customerName: name,
          customerPhone: phone,
          totalCreditPaise: credit,
          totalPaidPaise: paid,
        ),
      );
    }

    return summaries;
  }

  Future<CustomerKhataSummary> getCustomerDetails(
    String customerName, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;

    final salesRows = await exec.query(
      'sales',
      where: 'payment_mode = ? AND (customer_name = ? OR (customer_name IS NULL AND ? = "Walk-in Customer"))',
      whereArgs: ['CREDIT', customerName, customerName],
      orderBy: 'sale_date DESC',
    );
    final sales = salesRows.map(SaleModel.fromMap).toList();

    final paymentRows = await exec.query(
      'customer_khata_payments',
      where: 'customer_name = ?',
      whereArgs: [customerName],
      orderBy: 'payment_date DESC',
    );
    final payments = paymentRows.map(CustomerKhataPaymentModel.fromMap).toList();

    final int totalCredit = sales.fold(0, (sum, s) => sum + s.totalAmount);
    final int totalPaid = payments.fold(0, (sum, p) => sum + p.amount);

    String? phone;
    for (final s in sales) {
      if (s.customerPhone != null && s.customerPhone!.isNotEmpty) {
        phone = s.customerPhone;
        break;
      }
    }

    return CustomerKhataSummary(
      customerName: customerName,
      customerPhone: phone,
      totalCreditPaise: totalCredit,
      totalPaidPaise: totalPaid,
      sales: sales,
      payments: payments,
    );
  }

  Future<int> recordPayment(
    CustomerKhataPaymentModel payment, {
    DatabaseExecutor? executor,
  }) async {
    final exec = executor ?? await _databaseHelper.database;
    return exec.insert('customer_khata_payments', payment.toMap());
  }
}
