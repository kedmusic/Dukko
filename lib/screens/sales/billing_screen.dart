import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/payment_methods.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/validation/product_input_validator.dart';
import '../../data/models/product_model.dart';
import '../../data/models/sale_model.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/sale_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/billing_service.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _discountController =
      TextEditingController(text: '0');
  final TextEditingController _customerNameController =
      TextEditingController();
  final TextEditingController _customerPhoneController =
      TextEditingController();
  final List<_BillLine> _lines = [];
  List<ProductModel> _products = [];
  String _discountType = 'amount';
  bool _isPersonalDiscount = false;
  String _paymentMethod = PaymentMethods.cash;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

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
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  int get _subtotal {
    var total = BigInt.zero;
    for (final _BillLine line in _lines) {
      if (ProductInputValidator.quantity(line.quantityController.text) != null) {
        continue;
      }
      final double quantity =
          ProductInputValidator.quantityToDouble(line.quantityController.text);
      final double lineTotal = quantity * line.product.sellingPrice;
      if (!lineTotal.isFinite || lineTotal >= 9.223372036854776e18) continue;
      total += BigInt.from(lineTotal.round());
    }
    final BigInt maxPaise = BigInt.parse('9223372036854775807');
    return total > maxPaise ? maxPaise.toInt() : total.toInt();
  }

  int get _discountAmount {
    if (_discountType == 'amount') {
      if (ProductInputValidator.rupees(_discountController.text) != null) {
        return 0;
      }
      return ProductInputValidator.rupeesToPaise(_discountController.text);
    }
    if (BillingService.validateDiscountPercent(_discountController.text) !=
        null) {
      return 0;
    }
    return BillingService.discountAmountFromPercent(
      subtotal: _subtotal,
      percent: _discountController.text,
    );
  }

  int get _total {
    final int discount = _discountAmount;
    return discount > _subtotal ? 0 : _subtotal - discount;
  }

  List<ProductModel> get _searchResults {
    final String query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return const [];
    return _products
        .where(
          (product) =>
              product.name.toLowerCase().contains(query) ||
              (product.barcode?.toLowerCase().contains(query) ?? false),
        )
        .take(6)
        .toList(growable: false);
  }

  void _addProduct(ProductModel product) {
    if (product.currentStock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${product.name} is out of stock.')),
      );
      return;
    }
    final int existingIndex =
        _lines.indexWhere((line) => line.product.id == product.id);
    setState(() {
      if (existingIndex >= 0) {
        final _BillLine line = _lines[existingIndex];
        final double current =
            double.tryParse(line.quantityController.text) ?? 0;
        line.quantityController.text = (current + 1).toString();
      } else {
        _lines.add(_BillLine(product));
      }
      _searchController.clear();
    });
  }

  void _removeLine(_BillLine line) {
    setState(() {
      _lines.remove(line);
      line.dispose();
    });
  }

  String? _validateDiscount(String? value) {
    final String input = value?.trim() ?? '';
    if (_discountType == 'amount') {
      final String? error = ProductInputValidator.rupees(input);
      if (error != null) return error;
      if (ProductInputValidator.rupeesToPaise(input) > _subtotal) {
        return 'Discount cannot exceed the subtotal';
      }
      return null;
    }
    return BillingService.validateDiscountPercent(input);
  }

  Future<void> _saveBill() async {
    if (_lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one product.')),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final List<SaleItemInput> items = _lines
        .map(
          (line) => SaleItemInput(
            productId: line.product.id!,
            quantity: ProductInputValidator.quantityToDouble(
              line.quantityController.text,
            ),
            sellingPrice: line.product.sellingPrice,
          ),
        )
        .toList(growable: false);

    setState(() => _isSaving = true);
    final SaleProvider provider = context.read<SaleProvider>();
    final SaleModel? sale = await provider.recordBill(
      items: items,
      paymentMethod: _paymentMethod,
      discountAmount: _discountAmount,
      customerName: _customerNameController.text.trim().isEmpty
          ? null
          : _customerNameController.text.trim(),
      customerPhone: _customerPhoneController.text.trim().isEmpty
          ? null
          : _customerPhoneController.text.trim(),
      isPersonalDiscount: _isPersonalDiscount,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (sale == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.error ?? 'Could not save bill.')),
      );
      return;
    }
    await context.read<ProductProvider>().loadProducts();
    if (!mounted) return;
    await context.read<InventoryProvider>().loadInventory();
    if (!mounted) return;
    Navigator.of(context).pop(sale);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _discountController.dispose();
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    for (final _BillLine line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsProvider = context.watch<SettingsProvider>();
    final shopName = settingsProvider.settings.shopName.isNotEmpty
        ? settingsProvider.settings.shopName
        : AppStrings.appName;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text('New Bill ($shopName)')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text('New Bill ($shopName)')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(_error!, textAlign: TextAlign.center),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text('New Bill ($shopName)')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: AppStrings.search,
                prefixIcon: Icon(Icons.search),
              ),
            ),
            if (_searchResults.isNotEmpty)
              Card(
                child: Column(
                  children: _searchResults
                      .map(
                        (product) => ListTile(
                          title: Text(product.name),
                          subtitle: Text(
                            '${product.currentStock} ${product.unit} available'
                            ' · ${CurrencyFormatter.formatPaise(product.sellingPrice)}',
                          ),
                          trailing: IconButton(
                            tooltip: 'Add to bill',
                            onPressed: () => _addProduct(product),
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                          onTap: () => _addProduct(product),
                        ),
                      )
                      .toList(growable: false),
                ),
              )
            else if (_searchController.text.trim().isNotEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('No matching active products.'),
              ),
            const SizedBox(height: 12),
            Text(
              'Bill Items (${_lines.length})',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            if (_lines.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text('Search for a product and add it to the bill.'),
              ),
            ..._lines.map(_buildLine),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Discount',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                ChoiceChip(
                  label: const Text('Amount'),
                  selected: _discountType == 'amount',
                  onSelected: (_) => setState(() {
                    _discountType = 'amount';
                    _discountController.text = '0';
                  }),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('%'),
                  selected: _discountType == 'percent',
                  onSelected: (_) => setState(() {
                    _discountType = 'percent';
                    _discountController.text = '0';
                  }),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _discountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: InputDecoration(
                labelText: _discountType == 'amount'
                    ? 'Discount amount'
                    : 'Discount percentage',
                prefixText: _discountType == 'amount' ? '₹ ' : null,
                suffixText: _discountType == 'percent' ? '%' : null,
              ),
              validator: _validateDiscount,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Shopkeeper Personal Discount'),
              subtitle: const Text(
                'Hidden from customer receipt, but reduces total bill.',
                style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
              value: _isPersonalDiscount,
              activeColor: AppTheme.primaryGreen,
              onChanged: (val) {
                setState(() => _isPersonalDiscount = val ?? false);
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _paymentMethod,
              decoration: const InputDecoration(
                labelText: AppStrings.paymentMode,
                prefixIcon: Icon(Icons.payments_outlined),
              ),
              items: PaymentMethods.all
                  .map(
                    (method) => DropdownMenuItem<String>(
                      value: method,
                      child: Text(PaymentMethods.label(method)),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (method) {
                if (method != null) setState(() => _paymentMethod = method);
              },
            ),
            if (_paymentMethod == PaymentMethods.credit ||
                _customerNameController.text.isNotEmpty) ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _customerNameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Customer Name *',
                  hintText: 'Required for Udhaar / Credit',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (val) {
                  if (_paymentMethod == PaymentMethods.credit &&
                      (val == null || val.trim().isEmpty)) {
                    return 'Customer name is required for Credit (Udhaar)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _customerPhoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Customer Phone (Optional)',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _BillAmountRow(
                      label: 'Subtotal',
                      amount: _subtotal,
                    ),
                    const SizedBox(height: 8),
                    _BillAmountRow(
                      label: _isPersonalDiscount
                          ? 'Personal Discount (Shopkeeper)'
                          : 'Discount',
                      amount: -_discountAmount,
                    ),
                    const Divider(height: 24),
                    _BillAmountRow(
                      label: 'Total',
                      amount: _total,
                      prominent: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isSaving ? null : _saveBill,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.receipt_long),
              label: Text(_isSaving ? 'Saving…' : 'Complete Bill'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLine(_BillLine line) {
    return Card(
      key: ValueKey<int>(line.product.id!),
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    line.product.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  CurrencyFormatter.formatPaise(
                    line.product.sellingPrice,
                    showDecimals: true,
                  ),
                ),
                IconButton(
                  tooltip: 'Remove item',
                  onPressed: () => _removeLine(line),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Row(
              children: [
                IconButton(
                  tooltip: 'Decrease quantity',
                  onPressed: () {
                    final double current =
                        double.tryParse(line.quantityController.text) ?? 1;
                    if (current <= 1) return;
                    setState(() {
                      line.quantityController.text = (current - 1).toString();
                    });
                  },
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Expanded(
                  child: TextFormField(
                    controller: line.quantityController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      labelText: 'Quantity (${line.product.unit})',
                      errorMaxLines: 2,
                    ),
                    validator: (value) {
                      final String? error =
                          ProductInputValidator.quantity(value);
                      if (error != null) return error;
                      final double quantity =
                          ProductInputValidator.quantityToDouble(value!);
                      if (quantity > line.product.currentStock) {
                        return 'Only ${line.product.currentStock} available';
                      }
                      return null;
                    },
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                IconButton(
                  tooltip: 'Increase quantity',
                  onPressed: () {
                    final double current =
                        double.tryParse(line.quantityController.text) ?? 0;
                    setState(() {
                      line.quantityController.text = (current + 1).toString();
                    });
                  },
                  icon: const Icon(Icons.add_circle_outline),
                ),
                Text(
                  CurrencyFormatter.formatPaise(
                    line.lineTotal,
                    showDecimals: true,
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BillLine {
  _BillLine(this.product)
      : quantityController = TextEditingController(text: '1');

  final ProductModel product;
  final TextEditingController quantityController;

  int get lineTotal {
    final double? quantity = double.tryParse(quantityController.text);
    if (quantity == null || !quantity.isFinite || quantity < 0) return 0;
    final double total = quantity * product.sellingPrice;
    if (!total.isFinite || total >= 9.223372036854776e18) return 0;
    return total.round();
  }

  void dispose() => quantityController.dispose();
}

class _BillAmountRow extends StatelessWidget {
  const _BillAmountRow({
    required this.label,
    required this.amount,
    this.prominent = false,
  });

  final String label;
  final int amount;
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    final TextStyle? textStyle = prominent
        ? Theme.of(context).textTheme.titleLarge
        : Theme.of(context).textTheme.bodyLarge;
    return Row(
      children: [
        Expanded(child: Text(label, style: textStyle)),
        Text(
          CurrencyFormatter.formatPaise(amount.abs(), showDecimals: true)
              .replaceFirst('₹', amount < 0 ? '-₹' : '₹'),
          style: textStyle,
        ),
      ],
    );
  }
}
