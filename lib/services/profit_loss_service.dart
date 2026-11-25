import '../data/database/database_helper.dart';
import '../data/models/profit_loss_model.dart';

ProfitLossModel calculateProfitLossMath({
  required DateTime startDate,
  required DateTime endDate,
  required int grossSales,
  required int cogs,
  required int wastageLoss,
  required int operatingExpenses,
}) {
  return ProfitLossModel.calculate(
    startDate: startDate,
    endDate: endDate,
    grossSales: grossSales,
    cogs: cogs,
    wastageLoss: wastageLoss,
    operatingExpenses: operatingExpenses,
  );
}

class ProfitService {
  ProfitService({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<ProfitLossModel> calculateProfitLoss({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (endDate.isBefore(startDate)) {
      throw ArgumentError('The report end date must not precede its start.');
    }

    final exec = await _databaseHelper.database;
    final List<Object?> rangeArgs = [
      startDate.toIso8601String(),
      endDate.toIso8601String(),
    ];
    final revenueRows = await exec.rawQuery('''
      SELECT COALESCE(SUM(total_amount), 0) AS revenue
      FROM sales
      WHERE sale_date >= ? AND sale_date <= ?
    ''', rangeArgs);
    final int revenue = (revenueRows.first['revenue'] as num).toInt();

    final saleItemRows = await exec.rawQuery('''
      SELECT si.quantity, si.cost_price_snapshot
      FROM sale_items si
      INNER JOIN sales s ON si.sale_id = s.id
      WHERE s.sale_date >= ? AND s.sale_date <= ?
    ''', rangeArgs);
    int cogs = 0;
    for (final row in saleItemRows) {
      final double quantity = (row['quantity'] as num).toDouble();
      final int costSnapshot =
          (row['cost_price_snapshot'] as num).toInt();
      cogs += (quantity * costSnapshot).round();
    }

    final wastageRows = await exec.rawQuery('''
      SELECT quantity, unit_price
      FROM stock_movements
      WHERE movement_type = 'WASTAGE'
        AND movement_date >= ? AND movement_date <= ?
    ''', rangeArgs);
    int wastageLoss = 0;
    for (final row in wastageRows) {
      final double quantity = (row['quantity'] as num).toDouble();
      final int averageCostPaise = (row['unit_price'] as num?)?.toInt() ?? 0;
      wastageLoss += (quantity * averageCostPaise).round();
    }

    final expenseRows = await exec.rawQuery('''
      SELECT COALESCE(SUM(amount), 0) AS total
      FROM expenses
      WHERE expense_date >= ? AND expense_date <= ?
    ''', rangeArgs);
    final int operatingExpenses = (expenseRows.first['total'] as num).toInt();

    return calculateProfitLossMath(
      startDate: startDate,
      endDate: endDate,
      grossSales: revenue,
      cogs: cogs,
      wastageLoss: wastageLoss,
      operatingExpenses: operatingExpenses,
    );
  }
}

class ProfitLossService extends ProfitService {
  ProfitLossService({super.databaseHelper});
}
