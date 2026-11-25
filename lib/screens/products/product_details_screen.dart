import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/product_model.dart';
import '../../providers/product_provider.dart';
import 'product_form_screen.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({super.key, required this.product});

  final ProductModel product;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  late ProductModel _product;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProduct());
  }

  Future<void> _loadProduct() async {
    final int? id = _product.id;
    if (id == null) return;
    final ProductModel? latest =
        await context.read<ProductProvider>().getProductById(id);
    if (mounted && latest != null) setState(() => _product = latest);
  }

  Future<void> _edit() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProductFormScreen(product: _product),
      ),
    );
    if (mounted) _loadProduct();
  }

  Future<void> _setActive(bool isActive) async {
    setState(() => _updating = true);
    final ProductProvider provider = context.read<ProductProvider>();
    final bool updated = await provider.setProductActive(_product, isActive);
    if (!mounted) return;
    setState(() => _updating = false);
    if (updated) {
      setState(() => _product = _product.copyWith(isActive: isActive));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isActive ? 'Product reactivated.' : 'Product deactivated.',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.error ?? 'Could not update product.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Product Details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _product.name,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      if (!_product.isActive)
                        const Chip(label: Text('Inactive')),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _DetailRow(
                    label: 'Category',
                    value: _product.category?.name ?? 'Uncategorized',
                  ),
                  _DetailRow(label: 'Unit', value: _product.unit),
                  _DetailRow(
                    label: AppStrings.currentStock,
                    value: '${_product.currentStock} ${_product.unit}',
                  ),
                  _DetailRow(
                    label: AppStrings.purchasePrice,
                    value: CurrencyFormatter.formatPaise(
                      _product.avgCostPrice,
                      showDecimals: true,
                    ),
                  ),
                  _DetailRow(
                    label: 'Latest Purchase Price',
                    value: CurrencyFormatter.formatPaise(
                      _product.latestPurchasePrice,
                      showDecimals: true,
                    ),
                  ),
                  _DetailRow(
                    label: AppStrings.sellingPrice,
                    value: CurrencyFormatter.formatPaise(
                      _product.sellingPrice,
                      showDecimals: true,
                    ),
                  ),
                  _DetailRow(
                    label: AppStrings.lowStockLimit,
                    value: '${_product.minStockAlert} ${_product.unit}',
                  ),
                  _DetailRow(
                    label: AppStrings.barcode,
                    value: _product.barcode ?? 'Not set',
                  ),
                  if (_product.isLowStock)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Low stock',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _edit,
            icon: const Icon(Icons.edit_outlined),
            label: const Text(AppStrings.editProduct),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: _updating ? null : () => _setActive(!_product.isActive),
            icon: _updating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    _product.isActive
                        ? Icons.inventory_2_outlined
                        : Icons.replay,
                  ),
            label: Text(
              _product.isActive
                  ? AppStrings.deactivateProduct
                  : AppStrings.reactivateProduct,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: Theme.of(context).colorScheme.secondary),
            ),
          ),
          Flexible(
            child: Text(value, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}
