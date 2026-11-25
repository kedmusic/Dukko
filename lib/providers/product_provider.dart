import 'package:flutter/foundation.dart';

import '../core/validation/product_input_validator.dart';
import '../data/models/product_model.dart';
import '../data/repositories/product_repository.dart';

class ProductProvider with ChangeNotifier {
  ProductProvider({ProductRepository? repository})
      : _repository = repository ?? ProductRepository();

  final ProductRepository _repository;

  List<ProductModel> _products = [];
  List<ProductModel> _lowStockProducts = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';
  int? _categoryFilterId;

  List<ProductModel> get products => List.unmodifiable(_products);
  List<ProductModel> get lowStockProducts =>
      List.unmodifiable(_lowStockProducts);
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  int? get categoryFilterId => _categoryFilterId;

  Future<void> loadProducts() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _products = await _repository.getFiltered(
        query: _searchQuery,
        categoryId: _categoryFilterId,
      );
      _lowStockProducts = await _repository.getLowStock();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    loadProducts();
  }

  void setCategoryFilter(int? categoryId) {
    _categoryFilterId = categoryId;
    loadProducts();
  }

  Future<ProductModel?> getProductById(int id) => _repository.getById(id);

  Future<List<ProductModel>> getActiveProducts() => _repository.getActive();

  Future<ProductModel?> getByBarcode(String barcode) {
    return _repository.getByBarcode(barcode);
  }

  Future<bool> addProduct(ProductModel product) async {
    try {
      final String? validationError = _validate(product);
      if (validationError != null) {
        _error = validationError;
        notifyListeners();
        return false;
      }
      await _repository.create(product);
      await loadProducts();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProduct(ProductModel product) async {
    try {
      final String? validationError = _validate(product);
      if (validationError != null) {
        _error = validationError;
        notifyListeners();
        return false;
      }
      await _repository.update(product);
      await loadProducts();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> setProductActive(ProductModel product, bool isActive) async {
    final int? id = product.id;
    if (id == null) {
      _error = 'Cannot change the status of an unsaved product.';
      notifyListeners();
      return false;
    }
    try {
      await _repository.setActive(id, isActive);
      await loadProducts();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  String? _validate(ProductModel product) {
    return ProductInputValidator.product(
      name: product.name,
      categoryId: product.categoryId,
      unit: product.unit,
      purchasePricePaise: product.avgCostPrice,
      sellingPricePaise: product.sellingPrice,
      stock: product.currentStock,
      lowStockLimit: product.minStockAlert,
      barcode: product.barcode,
    );
  }
}
