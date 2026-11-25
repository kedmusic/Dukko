import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/validation/product_input_validator.dart';
import '../../data/models/product_model.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/dashboard_provider.dart';

class ProductInventoryScreen extends StatefulWidget {
  const ProductInventoryScreen({super.key, required this.productId});

  final int productId;

  @override
  State<ProductInventoryScreen> createState() => _ProductInventoryScreenState();
}

class _ProductInventoryScreenState extends State<ProductInventoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<InventoryProvider>().loadMovements(widget.productId);
      }
    });
  }

  ProductModel? _product(InventoryProvider provider) {
    for (final product in provider.products) {
      if (product.id == widget.productId) return product;
    }
    return null;
  }

  Future<void> _adjust(ProductModel product) async {
    final bool? adjusted = await showDialog<bool>(
      context: context,
      builder: (_) => _StockAdjustmentDialog(
        product: product,
        onSave: (quantity, reason) async {
          return context.read<InventoryProvider>().adjustStock(
                productId: widget.productId,
                newStockQuantity: quantity,
                reason: reason,
              );
        },
      ),
    );
    if (!mounted || adjusted != true) return;
    await context.read<ProductProvider>().loadProducts();
    if (!mounted) return;
    await context.read<DashboardProvider>().load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Inventory adjusted.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<InventoryProvider>(
      builder: (context, provider, child) {
        final ProductModel? product = _product(provider);
        return Scaffold(
          appBar: AppBar(
            title: Text(product?.name ?? AppStrings.inventory),
            actions: [
              if (product != null)
                IconButton(
                  tooltip: AppStrings.stockAdjustment,
                  onPressed: () => _adjust(product),
                  icon: const Icon(Icons.tune),
                ),
            ],
          ),
          body: product == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: () =>
                      provider.loadMovements(widget.productId),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.inventory_2_outlined),
                          title: Text(
                            '${product.currentStock} ${product.unit}',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          subtitle: Text(
                            'Minimum level: '
                            '${product.minStockAlert} ${product.unit}',
                          ),
                          trailing: product.isLowStock
                              ? const Chip(label: Text('Low stock'))
                              : null,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => _adjust(product),
                        icon: const Icon(Icons.tune),
                        label: const Text(AppStrings.stockAdjustment),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Movement History',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      if (provider.isLoading && provider.movements.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (provider.error != null)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            provider.error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        )
                      else if (provider.movements.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No stock movements recorded.'),
                        )
                      else
                        ...provider.movements.map((movement) {
                          final bool incoming = movement.movementType ==
                                  'PURCHASE' ||
                              movement.movementType == 'OPENING_STOCK' ||
                              movement.movementType == 'ADJUSTMENT_IN';
                          return Card(
                            child: ListTile(
                              leading: Icon(
                                incoming
                                    ? Icons.south_west
                                    : Icons.north_east,
                                color: incoming
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.error,
                              ),
                              title: Text(
                                movement.movementType.replaceAll('_', ' '),
                              ),
                              subtitle: Text(
                                '${DateHelpers.formatDateTime(movement.movementDate)}'
                                '${movement.notes == null ? '' : '\n${movement.notes}'}',
                              ),
                              isThreeLine: movement.notes != null,
                              trailing: Text(
                                '${incoming ? '+' : '-'}${movement.quantity.abs()} ${product.unit}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

class _StockAdjustmentDialog extends StatefulWidget {
  const _StockAdjustmentDialog({
    required this.product,
    required this.onSave,
  });

  final ProductModel product;
  final Future<bool> Function(double quantity, String reason) onSave;

  @override
  State<_StockAdjustmentDialog> createState() => _StockAdjustmentDialogState();
}

class _StockAdjustmentDialogState extends State<_StockAdjustmentDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _quantityController;
  final TextEditingController _reasonController = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final double stock = widget.product.currentStock;
    _quantityController = TextEditingController(
      text: stock == stock.roundToDouble()
          ? stock.toInt().toString()
          : stock.toString(),
    );
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final bool success = await widget.onSave(
      ProductInputValidator.quantityToDouble(_quantityController.text),
      _reasonController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (success) {
      Navigator.of(context).pop(true);
    } else {
      final String? error = context.read<InventoryProvider>().error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Could not adjust inventory.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Adjust ${widget.product.name}'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _quantityController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: InputDecoration(
                labelText: 'New stock quantity',
                suffixText: widget.product.unit,
              ),
              validator: ProductInputValidator.quantity,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _reasonController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: AppStrings.stockAdjustmentReason,
                hintText: 'Required',
              ),
              validator: ProductInputValidator.requiredText,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text(AppStrings.save),
        ),
      ],
    );
  }
}
