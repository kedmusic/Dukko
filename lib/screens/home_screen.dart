import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/currency_formatter.dart';
import '../data/models/dashboard_snapshot.dart';
import '../providers/dashboard_provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/page_wrapper.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loaded = false;

  @override
  Widget build(BuildContext context) {
    final bool isSelected =
        context.watch<NavigationProvider>().selectedIndex == 0;
    if (isSelected && !_loaded) {
      _loaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<DashboardProvider>().load();
      });
    }

    final settingsProvider = context.watch<SettingsProvider>();
    final shopName = settingsProvider.settings.shopName.isNotEmpty
        ? settingsProvider.settings.shopName
        : AppStrings.appName;

    return Scaffold(
      body: PageWrapper(
        child: Consumer<DashboardProvider>(
          builder: (context, provider, child) {
            final DashboardSnapshot? snapshot = provider.snapshot;

            return RefreshIndicator(
              onRefresh: provider.load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    color: AppTheme.primaryGreen.withOpacity(0.08),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: AppTheme.primaryGreen.withOpacity(0.2),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryGreen,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.storefront,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  shopName,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryGreen,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Text(
                                      AppStrings.appTagline,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: AppTheme.primaryGreen,
                                      ),
                                    ),
                                    Text(
                                      AppStrings.offlineReady,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (provider.isLoading && snapshot == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (provider.error != null && snapshot == null)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          provider.error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    )
                  else if (snapshot == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: Text('No dashboard data.')),
                    )
                  else ...[
                    GridView.count(
                      crossAxisCount:
                          MediaQuery.sizeOf(context).width > 600 ? 4 : 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.45,
                      children: [
                        _Card(
                          "Today's sales",
                          CurrencyFormatter.formatPaise(
                              snapshot.todaySalesPaise),
                          Icons.point_of_sale,
                        ),
                        _Card(
                          'Monthly sales',
                          CurrencyFormatter.formatPaise(
                              snapshot.monthSalesPaise),
                          Icons.calendar_month,
                        ),
                        _Card(
                          'Pending udhaar',
                          CurrencyFormatter.formatPaise(
                              snapshot.pendingUdhaarPaise),
                          Icons.account_balance_wallet_outlined,
                        ),
                        _Card(
                          'Low stock',
                          '${snapshot.lowStockCount}',
                          Icons.warning_amber_rounded,
                        ),
                        _Card(
                          'Total products',
                          '${snapshot.productCount}',
                          Icons.inventory_2_outlined,
                        ),
                        _Card(
                          "Today's expenses",
                          CurrencyFormatter.formatPaise(
                              snapshot.todayExpensesPaise),
                          Icons.payments_outlined,
                        ),
                        _Card(
                          'Monthly expenses',
                          CurrencyFormatter.formatPaise(
                              snapshot.monthExpensesPaise),
                          Icons.receipt_long_outlined,
                        ),
                        _Card(
                          'Est. profit',
                          CurrencyFormatter.formatPaise(
                            snapshot.estimatedMonthProfitPaise,
                            showDecimals: true,
                          ),
                          Icons.trending_up,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 16, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '7-day sales',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 14),
                            if (!snapshot.lastSevenDaysSales
                                .any((s) => s.amountPaise > 0))
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 36),
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.bar_chart_outlined,
                                        size: 40,
                                        color: AppTheme.textMuted,
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'No sales in the last 7 days',
                                        style: TextStyle(
                                          color: AppTheme.textMuted,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              SizedBox(
                                height: 210,
                                child: LineChart(
                                  LineChartData(
                                    minY: 0,
                                    titlesData: FlTitlesData(
                                      topTitles: const AxisTitles(
                                        sideTitles:
                                            SideTitles(showTitles: false),
                                      ),
                                      rightTitles: const AxisTitles(
                                        sideTitles:
                                            SideTitles(showTitles: false),
                                      ),
                                      leftTitles: const AxisTitles(
                                        sideTitles:
                                            SideTitles(showTitles: false),
                                      ),
                                      bottomTitles: AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: true,
                                          reservedSize: 28,
                                          interval: 1,
                                          getTitlesWidget: (value, meta) {
                                            final int index = value.toInt();
                                            if (index >= 0 &&
                                                index <
                                                    snapshot
                                                        .lastSevenDaysSales
                                                        .length &&
                                                value == index.toDouble()) {
                                              final DateTime date = snapshot
                                                  .lastSevenDaysSales[index]
                                                  .date;
                                              final String dayLabel =
                                                  DateFormat('E').format(date);
                                              return Padding(
                                                padding: const EdgeInsets.only(
                                                    top: 8),
                                                child: Text(
                                                  dayLabel,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    color: AppTheme.textMuted,
                                                  ),
                                                ),
                                              );
                                            }
                                            return const SizedBox.shrink();
                                          },
                                        ),
                                      ),
                                    ),
                                    gridData: FlGridData(
                                      show: true,
                                      drawVerticalLine: false,
                                      getDrawingHorizontalLine: (value) =>
                                          FlLine(
                                        color: AppTheme.cardBorder
                                            .withOpacity(0.5),
                                        strokeWidth: 1,
                                      ),
                                    ),
                                    borderData: FlBorderData(show: false),
                                    lineBarsData: [
                                      LineChartBarData(
                                        spots: [
                                          for (int i = 0;
                                              i <
                                                  snapshot
                                                      .lastSevenDaysSales
                                                      .length;
                                              i++)
                                            FlSpot(
                                              i.toDouble(),
                                              snapshot
                                                      .lastSevenDaysSales[i]
                                                      .amountPaise /
                                                  100,
                                            ),
                                        ],
                                        isCurved: true,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        barWidth: 3,
                                        dotData: const FlDotData(show: true),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card(this.label, this.value, this.icon);

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
