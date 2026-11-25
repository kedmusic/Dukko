class ProfitLossModel {
  final DateTime startDate;
  final DateTime endDate;
  final int grossSales; // in paise
  final int cogs; // Cost of Goods Sold in paise
  final int grossProfit; // in paise
  final int wastageLoss; // in paise
  final int operatingExpenses; // in paise
  final int netProfit; // in paise

  int get revenue => grossSales;

  ProfitLossModel({
    required this.startDate,
    required this.endDate,
    required this.grossSales,
    required this.cogs,
    required this.grossProfit,
    required this.wastageLoss,
    required this.operatingExpenses,
    required this.netProfit,
  });

  factory ProfitLossModel.calculate({
    required DateTime startDate,
    required DateTime endDate,
    required int grossSales,
    required int cogs,
    required int wastageLoss,
    required int operatingExpenses,
  }) {
    final int grossProfit = grossSales - cogs;
    final int netProfit = grossProfit - wastageLoss - operatingExpenses;
    return ProfitLossModel(
      startDate: startDate,
      endDate: endDate,
      grossSales: grossSales,
      cogs: cogs,
      grossProfit: grossProfit,
      wastageLoss: wastageLoss,
      operatingExpenses: operatingExpenses,
      netProfit: netProfit,
    );
  }
}
