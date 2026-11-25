import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helpers.dart';
import '../../data/models/purchase_model.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/purchase_provider.dart';
import '../../widgets/page_wrapper.dart';

class PurchaseDetailsScreen extends StatefulWidget {
  const PurchaseDetailsScreen({super.key, required this.purchaseId});

  final int purchaseId;

  @override
  State<PurchaseDetailsScreen> createState() => _PurchaseDetailsScreenState();
}

class _PurchaseDetailsScreenState extends State<PurchaseDetailsScreen> {
  late Future<PurchaseModel?> _purchaseFuture;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _loadPurchase();
  }

  void _loadPurchase() {
    _purchaseFuture =
        context.read<PurchaseProvider>().getPurchaseById(widget.purchaseId);
  }

  Future<void> _deletePurchase(PurchaseModel purchase) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Purchase #${purchase.id}?'),
        content: const Text(
          'Deleting this purchase record will deduct the purchased quantities '
          'from product inventory. Stock cannot become negative.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _deleting = true);
    final purchaseProvider = context.read<PurchaseProvider>();
    final success = await purchaseProvider.deletePurchase(widget.purchaseId);
    if (!mounted) return;
    setState(() => _deleting = false);

    if (success) {
      await context.read<ProductProvider>().loadProducts();
      if (!mounted) return;
      await context.read<InventoryProvider>().loadInventory();
      if (!mounted) return;
      await context.read<DashboardProvider>().load();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Purchase #${widget.purchaseId} deleted.')),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            purchaseProvider.error ?? 'Could not delete purchase.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.purchaseDetails),
        actions: [
          FutureBuilder<PurchaseModel?>(
            future: _purchaseFuture,
            builder: (context, snapshot) {
              final purchase = snapshot.data;
              if (purchase == null) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Delete Purchase',
                onPressed: _deleting ? null : () => _deletePurchase(purchase),
              );
            },
          ),
        ],
      ),
      body: PageWrapper(
        child: FutureBuilder<PurchaseModel?>(
          future: _purchaseFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    snapshot.error.toString(),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            final PurchaseModel? purchase = snapshot.data;
            if (purchase == null) {
              return const Center(child: Text('Purchase not found.'));
            }
            final int due = purchase.totalAmount - purchase.amountPaid;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _PurchaseAmountRow(
                          label: 'Date',
                          value: DateHelpers.formatDate(purchase.purchaseDate),
                        ),
                        _PurchaseAmountRow(
                          label: 'Supplier',
                          value: purchase.supplier?.name ?? 'No supplier',
                        ),
                        _PurchaseAmountRow(
                          label: AppStrings.purchaseTotal,
                          value: CurrencyFormatter.formatPaise(
                            purchase.totalAmount,
                            showDecimals: true,
                          ),
                        ),
                        _PurchaseAmountRow(
                          label: AppStrings.amountPaid,
                          value: CurrencyFormatter.formatPaise(
                            purchase.amountPaid,
                            showDecimals: true,
                          ),
                        ),
                        _PurchaseAmountRow(
                          label: AppStrings.purchaseDue,
                          value: CurrencyFormatter.formatPaise(
                            due,
                            showDecimals: true,
                          ),
                        ),
                        if (purchase.notes?.isNotEmpty ?? false)
                          _PurchaseAmountRow(
                            label: AppStrings.notes,
                            value: purchase.notes!,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppStrings.purchaseItems,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                ...(purchase.items ?? const [])
                    .map(
                      (item) => Card(
                        child: ListTile(
                          title: Text(item.product?.name ?? 'Product'),
                          subtitle: Text(
                            '${item.quantity} ${item.product?.unit ?? ''}'
                            ' × ${CurrencyFormatter.formatPaise(item.unitCostPrice, showDecimals: true)}',
                          ),
                          trailing: Text(
                            CurrencyFormatter.formatPaise(
                              item.totalPrice,
                              showDecimals: true,
                            ),
                          ),
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PurchaseAmountRow extends StatelessWidget {
  const _PurchaseAmountRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: Theme.of(context).colorScheme.secondary),
            ),
          ),
          Flexible(child: Text(value, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}
