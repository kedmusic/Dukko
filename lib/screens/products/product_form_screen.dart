import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/app_units.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/validation/product_input_validator.dart';
import '../../data/models/category_model.dart';
import '../../data/models/product_model.dart';
import '../../providers/category_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/product_provider.dart';
import '../../widgets/page_wrapper.dart';

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product});

  final ProductModel? product;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _barcodeController;
  late final TextEditingController _purchasePriceController;
  late final TextEditingController _sellingPriceController;
  late final TextEditingController _stockController;
  late final TextEditingController _lowStockController;
  int? _categoryId;
  late String _unit;
  bool _saving = false;
  final List<String> _customUnits = [];
  String? _unitChangeNote;
  String? _duplicateWarning;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final ProductModel? product = widget.product;
    _nameController = TextEditingController(text: product?.name ?? '');
    _barcodeController = TextEditingController(text: product?.barcode ?? '');
    _purchasePriceController = TextEditingController(
      text: product == null
          ? ''
          : CurrencyFormatter.formatPaise(
              product.avgCostPrice,
              symbol: false,
              showDecimals: true,
            ),
    );
    _sellingPriceController = TextEditingController(
      text: product == null
          ? ''
          : CurrencyFormatter.formatPaise(
              product.sellingPrice,
              symbol: false,
              showDecimals: true,
            ),
    );
    _stockController = TextEditingController(
      text: product == null ? '0' : _formatQuantity(product.currentStock),
    );
    _lowStockController = TextEditingController(
      text: product == null ? '5' : _formatQuantity(product.minStockAlert),
    );
    _categoryId = product?.categoryId;
    _unit = product?.unit ?? AppUnits.standard.first;

    _nameController.addListener(_onNameChanged);
    _purchasePriceController.addListener(() => setState(() {}));
    _sellingPriceController.addListener(() => setState(() {}));

    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCategories());
  }

  void _onNameChanged() {
    final input = _nameController.text.trim();
    if (input.isEmpty) {
      if (_duplicateWarning != null) setState(() => _duplicateWarning = null);
      return;
    }
    final products = context.read<ProductProvider>().products;
    final match = products.where(
      (p) =>
          p.id != widget.product?.id &&
          p.isActive &&
          p.name.trim().toLowerCase() == input.toLowerCase(),
    );
    if (match.isNotEmpty) {
      setState(() {
        _duplicateWarning =
            "Warning: A product with name '${match.first.name}' already exists.";
      });
      return;
    }
    final partial = products.where(
      (p) =>
          p.id != widget.product?.id &&
          p.isActive &&
          (p.name.trim().toLowerCase().contains(input.toLowerCase()) ||
              input.toLowerCase().contains(p.name.trim().toLowerCase())),
    );
    if (partial.isNotEmpty) {
      setState(() {
        _duplicateWarning =
            "Warning: A product with a similar name '${partial.first.name}' exists.";
      });
      return;
    }
    if (_duplicateWarning != null) setState(() => _duplicateWarning = null);
  }

  Future<void> _loadCategories() async {
    final CategoryProvider provider = context.read<CategoryProvider>();
    await provider.loadCategories();
    if (!mounted || _categoryId != null) return;
    final List<CategoryModel> active = provider.activeCategories;
    if (active.isNotEmpty) setState(() => _categoryId = active.first.id);
  }

  String _formatQuantity(double value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toString();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _barcodeController.dispose();
    _purchasePriceController.dispose();
    _sellingPriceController.dispose();
    _stockController.dispose();
    _lowStockController.dispose();
    super.dispose();
  }

  Future<void> _scanBarcode() async {
    final controller = TextEditingController();
    final scanned = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Scan Barcode'),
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
            child: const Text('Set Barcode'),
          ),
        ],
      ),
    );
    if (scanned != null && scanned.isNotEmpty) {
      setState(() => _barcodeController.text = scanned);
    }
  }

  Future<void> _addCustomUnitDialog() async {
    final controller = TextEditingController();
    final newUnit = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Custom Unit'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Unit Name (e.g. dozen, packet, bori)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Add Unit'),
          ),
        ],
      ),
    );
    if (newUnit != null && newUnit.isNotEmpty) {
      setState(() {
        if (!_customUnits.contains(newUnit)) _customUnits.add(newUnit);
        _unit = newUnit;
        if (_purchasePriceController.text.isNotEmpty ||
            _sellingPriceController.text.isNotEmpty) {
          _unitChangeNote = 'Prices are now per $_unit.';
        }
      });
    }
  }

  Future<void> _addCustomCategoryDialog() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add New Category'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Category Name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Add Category'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      final categoryProvider = context.read<CategoryProvider>();
      final bool success = await categoryProvider.addCategory(name);
      if (success && mounted) {
        final match = categoryProvider.categories
            .where((c) => c.name.toLowerCase() == name.toLowerCase())
            .firstOrNull;
        if (match != null) {
          setState(() => _categoryId = match.id);
        }
      }
    }
  }

  Future<void> _save({bool addAnother = false}) async {
    if (!_formKey.currentState!.validate()) return;
    final ProductModel? original = widget.product;
    final String productName = _nameController.text.trim();

    final ProductModel product = ProductModel(
      id: original?.id,
      categoryId: _categoryId,
      name: productName,
      barcode: _barcodeController.text.trim().isEmpty
          ? null
          : _barcodeController.text.trim(),
      unit: _unit,
      currentStock:
          ProductInputValidator.quantityToDouble(_stockController.text),
      avgCostPrice:
          ProductInputValidator.rupeesToPaise(_purchasePriceController.text),
      latestPurchasePrice: original?.latestPurchasePrice ??
          ProductInputValidator.rupeesToPaise(_purchasePriceController.text),
      sellingPrice:
          ProductInputValidator.rupeesToPaise(_sellingPriceController.text),
      minStockAlert:
          ProductInputValidator.quantityToDouble(_lowStockController.text),
      isActive: original?.isActive ?? true,
      createdAt: original?.createdAt,
    );

    setState(() => _saving = true);
    final ProductProvider provider = context.read<ProductProvider>();
    final bool saved = _isEditing
        ? await provider.updateProduct(product)
        : await provider.addProduct(product);
    if (!mounted) return;
    setState(() => _saving = false);
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.error ?? 'Could not save product.')),
      );
      return;
    }
    await context.read<InventoryProvider>().loadInventory();
    await context.read<DashboardProvider>().load();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Product '$productName' saved successfully!")),
    );

    if (addAnother && !_isEditing) {
      _formKey.currentState?.reset();
      _nameController.clear();
      _barcodeController.clear();
      _purchasePriceController.clear();
      _sellingPriceController.clear();
      _stockController.text = '0';
      _lowStockController.text = '5';
      setState(() {
        _unitChangeNote = null;
        _duplicateWarning = null;
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final CategoryProvider categoryProvider =
        context.watch<CategoryProvider>();
    final List<CategoryModel> categories = categoryProvider.categories
        .where(
          (category) =>
              category.isActive || category.id == widget.product?.categoryId,
        )
        .toList(growable: false);

    final List<String> units = [
      ...AppUnits.standard,
      ..._customUnits,
      if (!AppUnits.standard.contains(_unit) && !_customUnits.contains(_unit))
        _unit,
    ];

    final double purchaseVal =
        double.tryParse(_purchasePriceController.text.trim()) ?? 0;
    final double sellingVal =
        double.tryParse(_sellingPriceController.text.trim()) ?? 0;
    final bool isBelowCost =
        sellingVal > 0 && purchaseVal > 0 && sellingVal < purchaseVal;

    return Scaffold(
      appBar: AppBar(
        title: Text(
            _isEditing ? AppStrings.editProduct : AppStrings.addProduct),
      ),
      body: PageWrapper(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: '${AppStrings.productName} *',
                  errorText: _duplicateWarning != null ? null : null,
                ),
                validator: ProductInputValidator.requiredText,
              ),
              if (_duplicateWarning != null) ...[
                const SizedBox(height: 4),
                Text(
                  _duplicateWarning!,
                  style: const TextStyle(color: Colors.orange, fontSize: 12),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      key: ValueKey<int?>(_categoryId),
                      initialValue: _categoryId,
                      decoration: const InputDecoration(labelText: 'Category *'),
                      items: [
                        ...categories
                            .where((category) => category.id != null)
                            .map(
                              (category) => DropdownMenuItem<int>(
                                value: category.id,
                                child: Text(category.name),
                              ),
                            ),
                        const DropdownMenuItem<int>(
                          value: -1,
                          child: Text(
                            '+ Add Custom Category',
                            style: TextStyle(
                              color: Colors.teal,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == -1) {
                          _addCustomCategoryDialog();
                        } else {
                          setState(() => _categoryId = value);
                        }
                      },
                      validator: (value) =>
                          value == null || value == -1 ? 'Select a category' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey<String>(_unit),
                      initialValue: _unit,
                      decoration: const InputDecoration(labelText: '${AppStrings.unit} *'),
                      items: [
                        ...units.map(
                          (unit) => DropdownMenuItem<String>(
                            value: unit,
                            child: Text(unit),
                          ),
                        ),
                        const DropdownMenuItem<String>(
                          value: '__custom__',
                          child: Text(
                            '+ Add Custom Unit',
                            style: TextStyle(
                              color: Colors.teal,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == '__custom__') {
                          _addCustomUnitDialog();
                        } else if (value != null) {
                          setState(() {
                            _unit = value;
                            if (_purchasePriceController.text.isNotEmpty ||
                                _sellingPriceController.text.isNotEmpty) {
                              _unitChangeNote = 'Prices are now per $_unit.';
                            }
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
              if (_unitChangeNote != null) ...[
                const SizedBox(height: 4),
                Text(
                  _unitChangeNote!,
                  style: const TextStyle(color: Colors.teal, fontSize: 12),
                ),
              ],
              const SizedBox(height: 14),
              TextFormField(
                controller: _purchasePriceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                ],
                decoration: InputDecoration(
                  labelText: 'Purchase Price *',
                  prefixText: '₹ ',
                  suffixText: '/ $_unit',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Purchase price is required';
                  }
                  final double? numVal = double.tryParse(value.trim());
                  if (numVal == null) return 'Enter a valid price';
                  if (numVal <= 0) return 'Price must be greater than 0';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _sellingPriceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                ],
                decoration: InputDecoration(
                  labelText: 'Selling Price *',
                  prefixText: '₹ ',
                  suffixText: '/ $_unit',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Selling price is required';
                  }
                  final double? numVal = double.tryParse(value.trim());
                  if (numVal == null) return 'Enter a valid price';
                  if (numVal <= 0) return 'Price must be greater than 0';
                  return null;
                },
              ),
              if (isBelowCost) ...[
                const SizedBox(height: 4),
                const Text(
                  'Warning: Selling price is below purchase price.',
                  style: TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              TextFormField(
                controller: _stockController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                ],
                decoration: InputDecoration(
                  labelText:
                      _isEditing ? 'Current Stock' : AppStrings.openingStock,
                  helperText: _isEditing
                      ? 'Changes are recorded as stock adjustments.'
                      : 'Opening stock for new product. Stock can also be updated later through Purchases.',
                  helperMaxLines: 2,
                  suffixText: _unit,
                ),
                validator: ProductInputValidator.quantity,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _lowStockController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                ],
                decoration: InputDecoration(
                  labelText: AppStrings.lowStockLimit,
                  helperText:
                      'Alert triggers when stock drops to or below this level.',
                  suffixText: _unit,
                ),
                validator: ProductInputValidator.quantity,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _barcodeController,
                decoration: InputDecoration(
                  labelText: AppStrings.barcode,
                  hintText: 'Optional',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.qr_code_scanner),
                    onPressed: _scanBarcode,
                    tooltip: 'Scan Barcode',
                  ),
                ),
                maxLength: 64,
                buildCounter: (context,
                        {required currentLength,
                        required isFocused,
                        maxLength}) =>
                    null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : () => _save(addAnother: false),
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(AppStrings.save),
                    ),
                  ),
                  if (!_isEditing) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed:
                            _saving ? null : () => _save(addAnother: true),
                        child: const Text('Save & Add Another'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
