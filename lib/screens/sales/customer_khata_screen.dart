import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/customer_khata_provider.dart';
import 'customer_khata_details_screen.dart';

class CustomerKhataScreen extends StatefulWidget {
  const CustomerKhataScreen({super.key});

  @override
  State<CustomerKhataScreen> createState() => _CustomerKhataScreenState();
}

class _CustomerKhataScreenState extends State<CustomerKhataScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CustomerKhataProvider>().loadKhataSummary();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Udhaar Khata'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Search Customer Name or Phone',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) {
                context.read<CustomerKhataProvider>().setSearchQuery(v);
              },
            ),
          ),
          Expanded(
            child: Consumer<CustomerKhataProvider>(
              builder: (context, khataProvider, child) {
                if (khataProvider.isLoading && khataProvider.summaries.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                final summaries = khataProvider.summaries;

                if (summaries.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.account_balance_wallet_outlined, size: 56),
                          SizedBox(height: 12),
                          Text(
                            'No pending customer credit dues',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Sales made with CREDIT (Udhaar) payment mode will appear here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: khataProvider.loadKhataSummary,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: summaries.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total Market Udhaar Due',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                CurrencyFormatter.formatPaise(
                                  khataProvider.totalOutstandingPaise,
                                  showDecimals: true,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      final summary = summaries[index - 1];
                      final bool hasDue = summary.pendingDuePaise > 0;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: hasDue
                                ? Colors.red.shade100
                                : Colors.green.shade100,
                            child: Icon(
                              Icons.person,
                              color: hasDue ? Colors.red : AppTheme.primaryGreen,
                            ),
                          ),
                          title: Text(
                            summary.customerName,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            summary.customerPhone != null &&
                                    summary.customerPhone!.isNotEmpty
                                ? '📞 ${summary.customerPhone}'
                                : 'Credit Customer',
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyFormatter.formatPaise(
                                  summary.pendingDuePaise,
                                  showDecimals: true,
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: hasDue ? Colors.red : AppTheme.primaryGreen,
                                ),
                              ),
                              Text(
                                hasDue ? 'Pending' : 'Cleared',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: hasDue ? Colors.red : AppTheme.primaryGreen,
                                ),
                              ),
                            ],
                          ),
                          onTap: () async {
                            await Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => CustomerKhataDetailsScreen(
                                  customerName: summary.customerName,
                                ),
                              ),
                            );
                            if (mounted) {
                              khataProvider.loadKhataSummary();
                            }
                          },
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
    );
  }
}
