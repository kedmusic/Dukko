import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/payment_methods.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helpers.dart';
import '../../data/models/sale_model.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/sale_provider.dart';
import 'billing_screen.dart';
import 'sale_details_screen.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  DateTimeRange? _dateRange;
  bool _loaded = false;

  Future<void> _loadSales() {
    final DateTimeRange? range = _dateRange;
    return context.read<SaleProvider>().loadSales(
          start: range == null ? null : DateHelpers.startOfDay(range.start),
          end: range == null ? null : DateHelpers.endOfDay(range.end),
        );
  }

  Future<void> _selectDateRange() async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTimeRange? range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      initialDateRange: _dateRange ??
          DateTimeRange(
            start: today.subtract(const Duration(days: 7)),
            end: today,
          ),
    );
    if (range == null) return;
    setState(() => _dateRange = range);
    await _loadSales();
  }

  Future<void> _newBill() async {
    final SaleModel? sale = await Navigator.of(context).push<SaleModel>(
      MaterialPageRoute<SaleModel>(
        builder: (_) => const BillingScreen(),
      ),
    );
    if (!mounted || sale == null) return;
    await _loadSales();
    if (!mounted || sale.id == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Bill ${sale.invoiceNumber} saved.')),
    );
  }

  Future<void> _openSale(SaleModel sale) async {
    final int? id = sale.id;
    if (id == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SaleDetailsScreen(saleId: id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isSelected =
        context.watch<NavigationProvider>().selectedIndex == 2;
    if (isSelected && !_loaded) {
      _loaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadSales();
      });
    }

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _selectDateRange,
                    icon: const Icon(Icons.date_range),
                    label: Text(
                      _dateRange == null
                          ? 'All dates'
                          : '${DateHelpers.formatDate(_dateRange!.start)}'
                              ' – ${DateHelpers.formatDate(_dateRange!.end)}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (_dateRange != null)
                  IconButton(
                    tooltip: 'Clear date filter',
                    onPressed: () {
                      setState(() => _dateRange = null);
                      _loadSales();
                    },
                    icon: const Icon(Icons.clear),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Consumer<SaleProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading && provider.sales.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (provider.error != null && provider.sales.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        provider.error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  );
                }
                if (provider.sales.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.receipt_long_outlined, size: 56),
                          const SizedBox(height: 12),
                          Text(
                            'No sales in this period',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _newBill,
                            icon: const Icon(Icons.add),
                            label: const Text(AppStrings.newSale),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _loadSales,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: provider.sales.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final SaleModel sale = provider.sales[index];
                      return Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.receipt_long_outlined),
                          ),
                          title: Text(
                            sale.invoiceNumber ?? 'Sale ${sale.id}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '${DateHelpers.formatDateTime(sale.saleDate)}'
                            ' · ${PaymentMethods.label(sale.paymentMode)}',
                          ),
                          trailing: Text(
                            CurrencyFormatter.formatPaise(
                              sale.totalAmount,
                              showDecimals: true,
                            ),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onTap: () => _openSale(sale),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'sales-new-bill-fab',
        onPressed: _newBill,
        icon: const Icon(Icons.point_of_sale),
        label: const Text('New Bill'),
      ),
    );
  }
}
