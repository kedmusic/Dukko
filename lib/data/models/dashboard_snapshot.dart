class DailySalesTotal {
  const DailySalesTotal({required this.date, required this.amountPaise});

  final DateTime date;
  final int amountPaise;
}

class DashboardSnapshot {
  const DashboardSnapshot({
    required this.todaySalesPaise,
    required this.monthSalesPaise,
    required this.productCount,
    required this.lowStockCount,
    required this.todayExpensesPaise,
    required this.monthExpensesPaise,
    required this.estimatedMonthProfitPaise,
    required this.pendingUdhaarPaise,
    required this.lastSevenDaysSales,
  });

  final int todaySalesPaise;
  final int monthSalesPaise;
  final int productCount;
  final int lowStockCount;
  final int todayExpensesPaise;
  final int monthExpensesPaise;
  final int estimatedMonthProfitPaise;
  final int pendingUdhaarPaise;
  final List<DailySalesTotal> lastSevenDaysSales;
}
