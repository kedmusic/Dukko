import 'package:sqflite/sqflite.dart';
import '../data/database/database_helper.dart';
import '../data/models/dashboard_snapshot.dart';
import '../data/models/profit_loss_model.dart';
import '../data/repositories/customer_khata_repository.dart';
import '../data/repositories/expense_repository.dart';
import '../data/repositories/product_repository.dart';
import 'profit_loss_service.dart';

class DashboardService {
  DashboardService({
    DatabaseHelper? databaseHelper,
    ExpenseRepository? expenseRepository,
    ProductRepository? productRepository,
    ProfitService? profitService,
    CustomerKhataRepository? customerKhataRepository,
  })  : _databaseHelper = databaseHelper ?? DatabaseHelper.instance,
        _expenseRepository = expenseRepository ?? ExpenseRepository(),
        _productRepository = productRepository ?? ProductRepository(),
        _profitService = profitService ?? ProfitService(),
        _customerKhataRepository = customerKhataRepository ?? CustomerKhataRepository();

  final DatabaseHelper _databaseHelper;
  final ExpenseRepository _expenseRepository;
  final ProductRepository _productRepository;
  final ProfitService _profitService;
  final CustomerKhataRepository _customerKhataRepository;

  Future<DashboardSnapshot> load() async {
    final DateTime now = DateTime.now();
    final DateTime todayStart = DateTime(now.year, now.month, now.day);
    final DateTime tomorrow = todayStart.add(const Duration(days: 1));
    final DateTime monthStart = DateTime(now.year, now.month);
    final DateTime nextMonth = DateTime(now.year, now.month + 1);
    final DateTime monthEnd = nextMonth.subtract(const Duration(microseconds: 1));
    final DateTime chartStart = todayStart.subtract(const Duration(days: 6));

    final database = await _databaseHelper.database;
    final int todaySales = await _salesTotal(database, todayStart, tomorrow);
    final int monthSales = await _salesTotal(database, monthStart, nextMonth);
    final int todayExpenses = await _expenseRepository.getTotal(
      start: todayStart,
      endExclusive: tomorrow,
    );
    final int monthExpenses = await _expenseRepository.getTotal(
      start: monthStart,
      endExclusive: nextMonth,
    );
    final products = await _productRepository.getAll();
    final lowStockProducts = await _productRepository.getLowStock();
    final ProfitLossModel profit = await _profitService.calculateProfitLoss(
      startDate: monthStart,
      endDate: monthEnd,
    );
    final khataSummaries = await _customerKhataRepository.getKhataSummaries();
    final int pendingUdhaar = khataSummaries.fold(0, (sum, item) => sum + item.pendingDuePaise);
    final List<DailySalesTotal> chart =
        await _getLastSevenDaysSales(database, chartStart, tomorrow);

    return DashboardSnapshot(
      todaySalesPaise: todaySales,
      monthSalesPaise: monthSales,
      productCount: products.length,
      lowStockCount: lowStockProducts.length,
      todayExpensesPaise: todayExpenses,
      monthExpensesPaise: monthExpenses,
      estimatedMonthProfitPaise: profit.netProfit,
      pendingUdhaarPaise: pendingUdhaar,
      lastSevenDaysSales: chart,
    );
  }

  Future<int> _salesTotal(
    DatabaseExecutor database,
    DateTime start,
    DateTime endExclusive,
  ) async {
    final rows = await database.rawQuery('''
      SELECT COALESCE(SUM(total_amount), 0) AS total
      FROM sales
      WHERE sale_date >= ? AND sale_date < ?
    ''', [start.toIso8601String(), endExclusive.toIso8601String()]);
    return (rows.first['total'] as num).toInt();
  }

  Future<List<DailySalesTotal>> _getLastSevenDaysSales(
    DatabaseExecutor database,
    DateTime start,
    DateTime endExclusive,
  ) async {
    final rows = await database.rawQuery('''
      SELECT substr(sale_date, 1, 10) AS sale_day,
             COALESCE(SUM(total_amount), 0) AS total
      FROM sales
      WHERE sale_date >= ? AND sale_date < ?
      GROUP BY substr(sale_date, 1, 10)
    ''', [start.toIso8601String(), endExclusive.toIso8601String()]);
    final Map<String, int> totals = {
      for (final row in rows)
        row['sale_day'] as String: (row['total'] as num).toInt(),
    };
    return List<DailySalesTotal>.generate(7, (index) {
      final DateTime date = start.add(Duration(days: index));
      final String key =
          '${date.year.toString().padLeft(4, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';
      return DailySalesTotal(date: date, amountPaise: totals[key] ?? 0);
    }, growable: false);
  }
}
