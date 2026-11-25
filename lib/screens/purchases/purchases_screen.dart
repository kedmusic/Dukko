import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helpers.dart';
import '../../data/models/purchase_model.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/purchase_provider.dart';
import '../../widgets/page_wrapper.dart';
import 'purchase_details_screen.dart';
import 'purchase_form_screen.dart';

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  bool _loaded = false;

  Future<void> _recordPurchase() async {
    final PurchaseModel? purchase = await Navigator.of(context)
        .push<PurchaseModel>(
      MaterialPageRoute<PurchaseModel>(
        builder: (_) => const PurchaseFormScreen(),
      ),
    );
    if (purchase != null && mounted) {
      await context.read<PurchaseProvider>().loadPurchases();
    }
  }

  Future<void> _openPurchase(PurchaseModel purchase) async {
    final int? id = purchase.id;
    if (id == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PurchaseDetailsScreen(purchaseId: id),
      ),
    );
    if (mounted) {
      await context.read<PurchaseProvider>().loadPurchases();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isSelected =
        context.watch<NavigationProvider>().selectedIndex == 3;
    if (isSelected && !_loaded) {
      _loaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<PurchaseProvider>().loadPurchases();
      });
    }
    return Scaffold(
      body: PageWrapper(
        child: Consumer<PurchaseProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading && provider.purchases.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (provider.error != null && provider.purchases.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    provider.error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              );
            }
            if (provider.purchases.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.receipt_long_outlined, size: 56),
                      const SizedBox(height: 12),
                      Text(
                        'No purchases recorded',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Record a purchase to update stock and costs.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _recordPurchase,
                        icon: const Icon(Icons.add),
                        label: const Text(AppStrings.recordPurchase),
                      ),
                    ],
                  ),
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: provider.loadPurchases,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                itemCount: provider.purchases.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final PurchaseModel purchase = provider.purchases[index];
                  final int due = purchase.totalAmount - purchase.amountPaid;
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text('${purchase.id ?? ''}'),
                      ),
                      title: Text(
                        purchase.supplier?.name ?? 'Walk-in supplier',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${DateHelpers.formatDate(purchase.purchaseDate)}'
                        '${purchase.notes == null ? '' : '\n${purchase.notes}'}',
                      ),
                      isThreeLine: purchase.notes != null,
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.formatPaise(purchase.totalAmount),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (due > 0)
                            Text(
                              'Due ${CurrencyFormatter.formatPaise(due)}',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontSize: 12,
                              ),
                            )
                          else
                            const Text('Paid', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                      onTap: () => _openPurchase(purchase),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'purchases-add-fab',
        onPressed: _recordPurchase,
        icon: const Icon(Icons.add),
        label: const Text(AppStrings.recordPurchase),
      ),
    );
  }
}
