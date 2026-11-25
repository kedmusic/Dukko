import 'package:flutter/foundation.dart';

import '../data/models/product_model.dart';
import '../data/models/stock_movement_model.dart';
import '../services/inventory_service.dart';

class InventoryProvider with ChangeNotifier {
  InventoryProvider({InventoryService? service})
      : _service = service ?? InventoryService();

  final InventoryService _service;

  List<ProductModel> _products = [];
  List<StockMovementModel> _movements = [];
  bool _isLoading = false;
  String? _error;

  List<ProductModel> get products => List.unmodifiable(_products);
  List<StockMovementModel> get movements => List.unmodifiable(_movements);
  List<ProductModel> get lowStockProducts =>
      List.unmodifiable(_products.where((product) => product.isLowStock));
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadInventory() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _products = await _service.getInventory();
    } catch (error) {
      _error = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMovements(int productId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _movements = await _service.getProductMovements(productId);
    } catch (error) {
      _error = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> adjustStock({
    required int productId,
    required double newStockQuantity,
    required String reason,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _service.adjustStock(
        productId: productId,
        newStockQuantity: newStockQuantity,
        reason: reason,
      );
      _products = await _service.getInventory();
      _movements = await _service.getProductMovements(productId);
      return true;
    } catch (error) {
      _error = error.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
