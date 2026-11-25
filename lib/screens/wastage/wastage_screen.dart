import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helpers.dart';
import '../../data/models/product_model.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/wastage_provider.dart';
import 'wastage_form_screen.dart';

class WastageScreen extends StatefulWidget {
  const WastageScreen({super.key});

  @override
  State<WastageScreen> createState() => _WastageScreenState();
}

class _WastageScreenState extends State<WastageScreen> {
  bool _loaded = false;

  Future<void> _openForm() async {
    final int? lossPaise = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(builder: (_) => const WastageFormScreen()),
    );
    if (!mounted || lossPaise == null) return;
    await context.read<ProductProvider>().loadProducts();
    if (!mounted) return;
    await context.read<WastageProvider>().load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Wastage recorded. Loss: '
          '${CurrencyFormatter.formatPaise(lossPaise, showDecimals: true)}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isSelected =
        context.watch<NavigationProvider>().selectedIndex == 7;
    if (isSelected && !_loaded) {
      _loaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<WastageProvider>().load();
      });
    }

    return Scaffold(
      body: Consumer<WastageProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.history.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.error != null && provider.history.isEmpty) {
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
          if (provider.history.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No wastage recorded yet.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final Map<int, ProductModel> products = {
            for (final product in provider.products)
              if (product.id != null) product.id!: product,
          };
          return RefreshIndicator(
            onRefresh: provider.load,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: provider.history.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final movement = provider.history[index];
                final ProductModel? product = products[movement.productId];
                final int lossPaise =
                    (movement.quantity * (movement.unitPrice ?? 0)).round();
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.delete_outline),
                    ),
                    title: Text(
                      product?.name ?? 'Product ${movement.productId}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${movement.quantity} ${product?.unit ?? ''}'
                      ' · ${movement.notes ?? 'Wastage'}'
                      ' · ${DateHelpers.formatDate(movement.movementDate)}',
                    ),
                    trailing: Text(
                      CurrencyFormatter.formatPaise(
                        lossPaise,
                        showDecimals: true,
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'wastage-add-fab',
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Record wastage'),
      ),
    );
  }
}
