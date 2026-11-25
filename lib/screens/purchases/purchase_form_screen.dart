import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/validation/product_input_validator.dart';
import '../../data/models/product_model.dart';
import '../../data/models/purchase_model.dart';
import '../../data/models/supplier_model.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/purchase_provider.dart';
import '../../providers/supplier_provider.dart';
import '../../services/purchase_service.dart';
import '../../widgets/page_wrapper.dart';

class PurchaseFormScreen extends StatefulWidget {
  const PurchaseFormScreen({super.key});

  @override
  State<PurchaseFormScreen> createState() => _PurchaseFormScreenState();
}

class _PurchaseFormScreenState extends State<PurchaseFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amountPaidController =
      TextEditingController(text: '0');
  final TextEditingController _notesController = TextEditingController();
  final List<_PurchaseLine> _lines = [];
  List<ProductModel> _products = [];
  List<SupplierModel> _suppliers = [];
  DateTime _purchaseDate = DateTime.now();
  int? _supplierId;
  bool _loadingChoices = true;
  bool _saving = false;
  String? _choiceError;

  @override
  void initState() {
    super.initState();
    _lines.add(_PurchaseLine());
    _loadChoices();
  }

  Future<void> _loadChoices() async {
    try {
      final List<ProductModel> products =
          await context.read<ProductProvider>().getActiveProducts();
      if (!mounted) return;
      await context.read<SupplierProvider>().loadSuppliers();
      if (!mounted) return;
      setState(() {
        _products = products;
        _suppliers = context.read<SupplierProvider>().activeSuppliers;
        _loadingChoices = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _choiceError = error.toString();
        _loadingChoices = false;
      });
    }
  }

  int get _totalAmount {
    var total = 0;
    for (final line in _lines) {
      final q = double.tryParse(line.quantityController.text) ?? 0;
      final c = ProductInputValidator.rupeesToPaise(line.costController.text);
      if (q <= 0 || c <= 0) continue;
      total += (q * c).round();
    }
    return total;
  }

  Future<void> _selectDate() async {
    final DateTime? selected = await showDatePicker(
      context: context,
      initialDate: _purchaseDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 366)),
    );
    if (selected != null) setState(() => _purchaseDate = selected);
  }

  void _addLine() => setState(() => _lines.add(_PurchaseLine()));

  void _removeLine(int index) {
    if (_lines.length == 1) return;
    setState(() {
      _lines.removeAt(index).dispose();
    });
  }

  Future<void> _scanBarcodeForLine(_PurchaseLine line) async {
    final controller = TextEditingController();
    final scanned = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Scan Product Barcode'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Barcode Number',
            hintText: 'Enter or scan barcode...',
            prefixIcon: Icon(Icons.qr_code_scanner),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Find Product'),
          ),
        ],
      ),
    );
    if (scanned != null && scanned.isNotEmpty) {
      final match = _products.where((p) => p.barcode == scanned).firstOrNull;
      if (match != null && match.id != null) {
        setState(() {
          line.productId = match.id;
          if (line.costController.text.isEmpty ||
              line.costController.text == '0') {
            line.costController.text = CurrencyFormatter.formatPaise(
              match.avgCostPrice,
              symbol: false,
              showDecimals: true,
            );
          }
        });
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("No product found with barcode '$scanned'")),
        );
      }
    }
  }

  Future<void> _save({bool addAnother = false}) async {
    if (_loadingChoices || _choiceError != null || _products.isEmpty) return;
    if (!_formKey.currentState!.validate()) return;

    final List<PurchaseItemInput> items = _lines.map((line) {
      return PurchaseItemInput(
        productId: line.productId!,
        quantity:
            ProductInputValidator.quantityToDouble(line.quantityController.text),
        unitCostPrice:
            ProductInputValidator.rupeesToPaise(line.costController.text),
      );
    }).toList(growable: false);
    final int amountPaid =
        ProductInputValidator.rupeesToPaise(_amountPaidController.text);

    setState(() => _saving = true);
    final PurchaseProvider provider = context.read<PurchaseProvider>();
    final PurchaseModel? purchase = await provider.recordPurchase(
      supplierId: _supplierId,
      items: items,
      amountPaid: amountPaid,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      purchaseDate: _purchaseDate,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (purchase == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.error ?? 'Could not save purchase.')),
      );
      return;
    }

    await context.read<ProductProvider>().loadProducts();
    if (!mounted) return;
    await context.read<InventoryProvider>().loadInventory();
    if (!mounted) return;
    await context.read<DashboardProvider>().load();
    if (!mounted) return;

    // Construct confirmation message
    String confirmationMsg;
    if (items.length == 1) {
      final itemInput = items.first;
      final product = _products.firstWhere((p) => p.id == itemInput.productId);
      final double newStock = product.currentStock + itemInput.quantity;
      final String formattedQty = itemInput.quantity == itemInput.quantity.roundToDouble()
          ? itemInput.quantity.toInt().toString()
          : itemInput.quantity.toString();
      final String formattedNewStock = newStock == newStock.roundToDouble()
          ? newStock.toInt().toString()
          : newStock.toString();
      confirmationMsg =
          "${product.name}: +$formattedQty ${product.unit} added. Stock is now $formattedNewStock ${product.unit}.";
    } else {
      confirmationMsg = "${items.length} restock items added successfully!";
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(confirmationMsg)),
    );

    if (addAnother) {
      setState(() {
        for (final line in _lines) {
          line.dispose();
        }
        _lines.clear();
        _lines.add(_PurchaseLine());
        _amountPaidController.text = '0';
        _notesController.clear();
      });
    } else {
      Navigator.of(context).pop(purchase);
    }
  }

  @override
  void dispose() {
    _amountPaidController.dispose();
    _notesController.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingChoices) {
      return Scaffold(
        appBar: AppBar(title: const Text(AppStrings.recordPurchase)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.recordPurchase)),
      body: PageWrapper(
        child: _choiceError != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _choiceError!,
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              )
            : _products.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Add an active product before recording a purchase.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        OutlinedButton.icon(
                          onPressed: _selectDate,
                          icon: const Icon(Icons.calendar_today_outlined),
                          label: Text(
                            '${AppStrings.purchaseDate}: '
                            '${DateHelpers.formatDate(_purchaseDate)}',
                          ),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<int?>(
                          initialValue: _supplierId,
                          decoration: const InputDecoration(
                            labelText: AppStrings.selectSupplier,
                            prefixIcon: Icon(Icons.store_outlined),
                          ),
                          items: [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('No supplier'),
                            ),
                            ..._suppliers
                                .where((supplier) => supplier.id != null)
                                .map(
                                  (supplier) => DropdownMenuItem<int?>(
                                    value: supplier.id,
                                    child: Text(supplier.name),
                                  ),
                                ),
                          ],
                          onChanged: (value) =>
                              setState(() => _supplierId = value),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          AppStrings.purchaseItems,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        ...List.generate(_lines.length, _buildLine),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _addLine,
                            icon: const Icon(Icons.add),
                            label: const Text('Add product line'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                _AmountRow(
                                  label: AppStrings.purchaseTotal,
                                  paise: _totalAmount,
                                  prominent: true,
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _amountPaidController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'^\d*\.?\d*'),
                                    ),
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: AppStrings.amountPaid,
                                    prefixText: '₹ ',
                                  ),
                                  onChanged: (_) => setState(() {}),
                                  validator: (value) {
                                    final String? error =
                                        ProductInputValidator.rupees(value);
                                    if (error != null) return error;
                                    final int paid = ProductInputValidator
                                        .rupeesToPaise(value!);
                                    if (paid > _totalAmount) {
                                      return 'Paid amount cannot exceed the total';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                _AmountRow(
                                  label: AppStrings.purchaseDue,
                                  paise: _totalAmount -
                                      _paidAmountOrZero(
                                          _amountPaidController.text),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _notesController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: AppStrings.notes,
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                onPressed: _saving
                                    ? null
                                    : () => _save(addAnother: false),
                                child: _saving
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(AppStrings.recordPurchase),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _saving
                                    ? null
                                    : () => _save(addAnother: true),
                                child: const Text('Save & Add Another'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildLine(int index) {
    final _PurchaseLine line = _lines[index];
    final ProductModel? selectedProduct =
        _products.where((p) => p.id == line.productId).firstOrNull;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Product ${index + 1}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Scan Barcode',
                  icon: const Icon(Icons.qr_code_scanner, color: Colors.teal),
                  onPressed: () => _scanBarcodeForLine(line),
                ),
                IconButton(
                  tooltip: 'Remove line',
                  onPressed: _lines.length == 1 ? null : () => _removeLine(index),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            ),
            DropdownButtonFormField<int>(
              key: ValueKey<int?>(line.productId),
              initialValue: line.productId,
              decoration: const InputDecoration(labelText: 'Product *'),
              items: _products
                  .where((product) => product.id != null)
                  .map(
                    (product) => DropdownMenuItem<int>(
                      value: product.id,
                      child: Text('${product.name} (${product.unit})'),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (value) {
                setState(() {
                  line.productId = value;
                  final p = _products.where((prod) => prod.id == value).firstOrNull;
                  if (p != null &&
                      (line.costController.text.isEmpty ||
                          line.costController.text == '0')) {
                    line.costController.text = CurrencyFormatter.formatPaise(
                      p.avgCostPrice,
                      symbol: false,
                      showDecimals: true,
                    );
                  }
                });
              },
              validator: (value) => value == null ? 'Select a product' : null,
            ),
            if (selectedProduct != null) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Current Stock: ${selectedProduct.currentStock} ${selectedProduct.unit}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: line.quantityController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Quantity *',
                      suffixText: selectedProduct?.unit ?? '',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Quantity required';
                      }
                      final double? val = double.tryParse(value.trim());
                      if (val == null) return 'Invalid number';
                      if (val <= 0) return 'Must be > 0';
                      return null;
                    },
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: line.costController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Unit Price *',
                      prefixText: '₹ ',
                      suffixText: selectedProduct != null
                          ? '/ ${selectedProduct.unit}'
                          : null,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Price required';
                      }
                      final double? val = double.tryParse(value.trim());
                      if (val == null) return 'Invalid price';
                      if (val <= 0) return 'Must be > 0';
                      return null;
                    },
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  int _paidAmountOrZero(String input) {
    if (ProductInputValidator.rupees(input) != null) return 0;
    return ProductInputValidator.rupeesToPaise(input);
  }
}

class _PurchaseLine {
  int? productId;
  final TextEditingController quantityController =
      TextEditingController(text: '1');
  final TextEditingController costController = TextEditingController();

  void dispose() {
    quantityController.dispose();
    costController.dispose();
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.paise,
    this.prominent = false,
  });

  final String label;
  final int paise;
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    final TextStyle? style = prominent
        ? Theme.of(context).textTheme.titleLarge
        : Theme.of(context).textTheme.bodyLarge;
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(
          CurrencyFormatter.formatPaise(paise, showDecimals: true),
          style: style,
        ),
      ],
    );
  }
}
