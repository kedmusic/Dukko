import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/report_provider.dart';
import '../../providers/settings_provider.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool _loaded = false;

  @override
  Widget build(BuildContext context) {
    final bool isSelected =
        context.watch<NavigationProvider>().selectedIndex == 9;
    if (isSelected && !_loaded) {
      _loaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<ReportProvider>().setPeriodThisMonth();
      });
    }

    final settingsProvider = context.watch<SettingsProvider>();
    final shopName = settingsProvider.settings.shopName.isNotEmpty
        ? settingsProvider.settings.shopName
        : AppStrings.appName;

    return Scaffold(
      body: Consumer<ReportProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.error != null) {
            return Center(
              child: Text(
                provider.error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            );
          }
          final report = provider.profitLoss;
          if (report == null) {
            return const Center(child: Text('No report data.'));
          }
          return RefreshIndicator(
            onRefresh: () => provider.calculateReport(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: AppTheme.primaryGreen.withOpacity(0.06),
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: AppTheme.primaryGreen.withOpacity(0.2),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.analytics,
                          color: AppTheme.primaryGreen,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '$shopName Profit & Loss Report',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SegmentedButton<ReportPeriod>(
                  segments: const [
                    ButtonSegment<ReportPeriod>(
                      value: ReportPeriod.today,
                      label: Text('Today'),
                    ),
                    ButtonSegment<ReportPeriod>(
                      value: ReportPeriod.currentMonth,
                      label: Text('Current Month'),
                    ),
                    ButtonSegment<ReportPeriod>(
                      value: ReportPeriod.lastMonth,
                      label: Text('Last Month'),
                    ),
                  ],
                  selected: {provider.selectedPeriod},
                  onSelectionChanged: (selection) {
                    final selected = selection.first;
                    if (selected == ReportPeriod.today) {
                      provider.setPeriodToday();
                    } else if (selected == ReportPeriod.currentMonth) {
                      provider.setPeriodThisMonth();
                    } else if (selected == ReportPeriod.lastMonth) {
                      provider.setPeriodLastMonth();
                    }
                  },
                ),
                const SizedBox(height: 12),
                _ReportCard('Revenue', report.revenue),
                _ReportCard('Cost of goods sold', report.cogs),
                _ReportCard('Gross profit', report.grossProfit),
                _ReportCard('Wastage loss', report.wastageLoss),
                _ReportCard('Operating expenses', report.operatingExpenses),
                _ReportCard(
                  'Net profit',
                  report.netProfit,
                  emphasized: true,
                  negative: report.netProfit < 0,
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.receipt_long_outlined),
                    title: const Text('Purchases, inventory and wastage'),
                    subtitle: const Text(
                      'Use Purchases, Inventory and Wastage tabs for detailed reports.',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        context.read<NavigationProvider>().selectTab(3),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard(
    this.label,
    this.paise, {
    this.emphasized = false,
    this.negative = false,
  });

  final String label;
  final int paise;
  final bool emphasized;
  final bool negative;

  @override
  Widget build(BuildContext context) {
    final TextStyle? valueStyle = emphasized
        ? Theme.of(context).textTheme.titleLarge
        : Theme.of(context).textTheme.titleMedium;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(label),
        trailing: Text(
          CurrencyFormatter.formatPaise(paise, showDecimals: true),
          style: valueStyle?.copyWith(
            color: negative ? Theme.of(context).colorScheme.error : null,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
