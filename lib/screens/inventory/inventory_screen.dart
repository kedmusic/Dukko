import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/inventory_provider.dart';
import '../../providers/navigation_provider.dart';
import 'product_inventory_screen.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  bool _loaded = false;

  Future<void> _openProduct(int productId) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProductInventoryScreen(productId: productId),
      ),
    );
    if (mounted) context.read<InventoryProvider>().loadInventory();
  }

  @override
  Widget build(BuildContext context) {
    final bool isSelected =
        context.watch<NavigationProvider>().selectedIndex == 4;
    if (isSelected && !_loaded) {
      _loaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<InventoryProvider>().loadInventory();
      });
    }
    return Scaffold(
      body: Consumer<InventoryProvider>(
        builder: (context, inventory, child) {
          if (inventory.isLoading && inventory.products.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (inventory.error != null && inventory.products.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  inventory.error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            );
          }
          if (inventory.products.isEmpty) {
            return const Center(child: Text('No inventory to show.'));
          }
          final lowStockCount = inventory.lowStockProducts.length;

          return RefreshIndicator(
            onRefresh: inventory.loadInventory,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: inventory.products.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      child: ListTile(
                        leading: Icon(
                          Icons.rule_folder_outlined,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        title: const Text(
                          'Restock & Suggestions',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          lowStockCount > 0
                              ? '$lowStockCount items below minimum stock alert limit'
                              : 'Auto restock list & customer demand tracker',
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {
                          context.read<NavigationProvider>().selectTab(6);
                        },
                      ),
                    ),
                  );
                }

                final product = inventory.products[index - 1];
                final bool isLow = product.isLowStock;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isLow
                          ? Theme.of(context).colorScheme.errorContainer
                          : Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(
                        isLow ? Icons.warning_amber_rounded : Icons.inventory,
                        color: isLow
                            ? Theme.of(context).colorScheme.error
                            : Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    title: Text(
                      product.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Minimum ${product.minStockAlert} ${product.unit}',
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${product.currentStock} ${product.unit}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if (isLow)
                          Text(
                            'Low stock',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                    onTap: product.id == null
                        ? null
                        : () => _openProduct(product.id!),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
