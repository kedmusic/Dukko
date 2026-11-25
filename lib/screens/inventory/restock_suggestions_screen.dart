import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/customer_suggestion_model.dart';
import '../../providers/customer_suggestion_provider.dart';
import '../../providers/inventory_provider.dart';
import '../purchases/purchase_form_screen.dart';

class RestockSuggestionsScreen extends StatefulWidget {
  const RestockSuggestionsScreen({super.key});

  @override
  State<RestockSuggestionsScreen> createState() =>
      _RestockSuggestionsScreenState();
}

class _RestockSuggestionsScreenState extends State<RestockSuggestionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<InventoryProvider>().loadInventory();
      context.read<CustomerSuggestionProvider>().loadSuggestions();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAddSuggestionDialog(BuildContext context) {
    final nameController = TextEditingController();
    final customerController = TextEditingController();
    final phoneController = TextEditingController();
    final notesController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add Customer Suggestion'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Requested Item Name *',
                      hintText: 'e.g. Fortune Sunflower Oil 1L',
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Item name required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: customerController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Customer Name (Optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Customer Phone (Optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Notes / Demand (Optional)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final provider = context.read<CustomerSuggestionProvider>();
                final ok = await provider.addSuggestion(
                  CustomerSuggestionModel(
                    itemName: nameController.text.trim(),
                    customerName: customerController.text.trim().isEmpty
                        ? null
                        : customerController.text.trim(),
                    customerPhone: phoneController.text.trim().isEmpty
                        ? null
                        : phoneController.text.trim(),
                    notes: notesController.text.trim().isEmpty
                        ? null
                        : notesController.text.trim(),
                  ),
                );
                if (mounted && ok) {
                  Navigator.pop(dialogContext);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Restock & Suggestions'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(Icons.warning_amber_rounded),
              text: 'Auto Restock List',
            ),
            Tab(
              icon: Icon(Icons.lightbulb_outline),
              text: 'Customer Suggestions',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRestockListSection(context),
          _buildSuggestionsSection(context),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddSuggestionDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Suggestion'),
      ),
    );
  }

  Widget _buildRestockListSection(BuildContext context) {
    return Consumer<InventoryProvider>(
      builder: (context, inventoryProvider, child) {
        if (inventoryProvider.isLoading && inventoryProvider.products.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        final lowStockItems = inventoryProvider.lowStockProducts;

        if (lowStockItems.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    Icons.check_circle_outline,
                    size: 64,
                    color: AppTheme.primaryGreen,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'All stock levels are sufficient!',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'No items are currently below their minimum quantity limit.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: inventoryProvider.loadInventory,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: lowStockItems.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    '${lowStockItems.length} items below minimum stock threshold',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.error,
                        ),
                  ),
                );
              }
              final product = lowStockItems[index - 1];
              final double requiredQty =
                  (product.minStockAlert - product.currentStock) > 0
                      ? (product.minStockAlert - product.currentStock)
                      : 1.0;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor:
                            Theme.of(context).colorScheme.errorContainer,
                        child: Icon(
                          Icons.warning_amber_rounded,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Current: ${product.currentStock} ${product.unit} · Min: ${product.minStockAlert} ${product.unit}',
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Suggested Restock: +$requiredQty ${product.unit}',
                              style: const TextStyle(
                                color: AppTheme.primaryGreen,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Record Purchase',
                        onPressed: () async {
                          await Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => const PurchaseFormScreen(),
                            ),
                          );
                          if (mounted) {
                            inventoryProvider.loadInventory();
                          }
                        },
                        icon: const Icon(Icons.shopping_bag_outlined),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSuggestionsSection(BuildContext context) {
    return Consumer<CustomerSuggestionProvider>(
      builder: (context, suggestionProvider, child) {
        if (suggestionProvider.isLoading &&
            suggestionProvider.suggestions.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        final suggestions = suggestionProvider.suggestions;

        if (suggestions.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lightbulb_outline,
                    size: 64,
                    color: AppTheme.textMuted,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No customer suggestions recorded yet.',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Keep track of unstocked items requested by customers.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _showAddSuggestionDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Add First Suggestion'),
                  ),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: suggestionProvider.loadSuggestions,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: suggestions.length,
            itemBuilder: (context, index) {
              final suggestion = suggestions[index];
              final bool isFulfilled = suggestion.isFulfilled;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isFulfilled
                        ? Colors.green.shade100
                        : Colors.orange.shade100,
                    child: Icon(
                      isFulfilled ? Icons.check : Icons.lightbulb,
                      color: isFulfilled
                          ? AppTheme.primaryGreen
                          : Colors.orange.shade800,
                    ),
                  ),
                  title: Text(
                    suggestion.itemName,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: isFulfilled
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (suggestion.customerName != null &&
                          suggestion.customerName!.isNotEmpty)
                        Text('Asked by: ${suggestion.customerName}'
                            '${suggestion.customerPhone != null && suggestion.customerPhone!.isNotEmpty ? " (${suggestion.customerPhone})" : ""}'),
                      if (suggestion.notes != null && suggestion.notes!.isNotEmpty)
                        Text('Notes: ${suggestion.notes}'),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: isFulfilled ? 'Mark pending' : 'Mark fulfilled',
                        icon: Icon(
                          isFulfilled
                              ? Icons.check_box
                              : Icons.check_box_outline_blank,
                          color: isFulfilled ? AppTheme.primaryGreen : null,
                        ),
                        onPressed: () {
                          suggestionProvider.toggleFulfilled(suggestion);
                        },
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () {
                          if (suggestion.id != null) {
                            suggestionProvider.deleteSuggestion(suggestion.id!);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
