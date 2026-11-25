import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/wastage_reasons.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/validation/product_input_validator.dart';
import '../../data/models/product_model.dart';
import '../../providers/product_provider.dart';
import '../../providers/wastage_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/wastage_service.dart';

class WastageFormScreen extends StatefulWidget {
  const WastageFormScreen({super.key});

  @override
  State<WastageFormScreen> createState() => _WastageFormScreenState();
}

class _WastageFormScreenState extends State<WastageFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _quantityController =
      TextEditingController(text: '1');
  List<ProductModel> _products = [];
  int? _productId;
  String? _reason;
  DateTime _date = DateTime.now();
  bool _loading = true;
  bool _saving = false;
  String? _loadError;

  ProductModel? get _selectedProduct {
    for (final product in _products) {
      if (product.id == _productId) return product;
    }
    return null;
  }

  int get _estimatedLoss {
    final ProductModel? product = _selectedProduct;
    if (product == null ||
        ProductInputValidator.quantity(_quantityController.text) != null) {
      return 0;
    }
    return WastageService.lossAmountPaise(
      quantity:
          ProductInputValidator.quantityToDouble(_quantityController.text),
      averageCostPaise: product.avgCostPrice,
    );
  }

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final List<ProductModel> products =
          await context.read<ProductProvider>().getActiveProducts();
      if (!mounted) return;
      setState(() {
        _products = products;
        _productId = products.isEmpty ? null : products.first.id;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _selectDate() async {
    final DateTime today = DateHelpers.startOfDay(DateTime.now());
    final DateTime? selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (selected != null) setState(() => _date = selected);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ProductModel? product = _selectedProduct;
    if (product?.id == null || _reason == null) return;

    setState(() => _saving = true);
    final WastageProvider provider = context.read<WastageProvider>();
    final int? lossPaise = await provider.recordWastage(
      productId: product!.id!,
      quantity:
          ProductInputValidator.quantityToDouble(_quantityController.text),
      reason: _reason!,
      date: _date,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (lossPaise == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.error ?? 'Could not record wastage.')),
      );
      return;
    }
    await context.read<ProductProvider>().loadProducts();
    if (!mounted) return;
    await context.read<InventoryProvider>().loadInventory();
    if (!mounted) return;
    await context.read<DashboardProvider>().load();
    if (!mounted) return;
    Navigator.of(context).pop(lossPaise);
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Record wastage')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Record wastage')),
        body: Center(child: Text(_loadError!)),
      );
    }
    if (_products.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Record wastage')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Add an active product before recording wastage.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Record wastage')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<int>(
              initialValue: _productId,
              decoration: const InputDecoration(
                labelText: 'Product',
                prefixIcon: Icon(Icons.inventory_2_outlined),
              ),
              items: _products
                  .where((product) => product.id != null)
                  .map(
                    (product) => DropdownMenuItem<int>(
                      value: product.id,
                      child: Text(
                        '${product.name} · ${product.currentStock} '
                        '${product.unit} available',
                      ),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (value) => setState(() => _productId = value),
              validator: (value) =>
                  value == null ? 'Select a product' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _quantityController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: InputDecoration(
                labelText: 'Quantity',
                helperText: _selectedProduct == null
                    ? null
                    : 'Available: ${_selectedProduct!.currentStock} '
                        '${_selectedProduct!.unit}',
              ),
              validator: (value) {
                final String? error = ProductInputValidator.quantity(value);
                if (error != null) return error;
                final double quantity =
                    ProductInputValidator.quantityToDouble(value!);
                final ProductModel? product = _selectedProduct;
                if (quantity <= 0) return 'Quantity must be greater than zero';
                if (product != null && quantity > product.currentStock) {
                  return 'Quantity exceeds available stock';
                }
                return null;
              },
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _reason,
              decoration: const InputDecoration(
                labelText: 'Reason',
                prefixIcon: Icon(Icons.info_outline),
              ),
              items: WastageReasons.all
                  .map(
                    (reason) => DropdownMenuItem<String>(
                      value: reason,
                      child: Text(reason),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (value) => setState(() => _reason = value),
              validator: (value) =>
                  value == null ? 'Select a reason' : null,
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _selectDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text('${AppStrings.expenseDate}: '
                  '${DateHelpers.formatDate(_date)}'),
            ),
            const SizedBox(height: 18),
            Card(
              child: ListTile(
                title: const Text('Estimated loss'),
                trailing: Text(
                  CurrencyFormatter.formatPaise(
                    _estimatedLoss,
                    showDecimals: true,
                  ),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save wastage'),
            ),
          ],
        ),
      ),
    );
  }
}
