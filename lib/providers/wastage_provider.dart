import 'package:flutter/foundation.dart';

import '../data/models/product_model.dart';
import '../data/models/stock_movement_model.dart';
import '../services/wastage_service.dart';

class WastageProvider with ChangeNotifier {
  WastageProvider({WastageService? service})
      : _service = service ?? WastageService();

  final WastageService _service;

  List<ProductModel> _products = [];
  List<StockMovementModel> _history = [];
  bool _isLoading = false;
  String? _error;

  List<ProductModel> get products => List.unmodifiable(_products);
  List<ProductModel> get activeProducts =>
      List.unmodifiable(_products.where((product) => product.isActive));
  List<StockMovementModel> get history => List.unmodifiable(_history);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _products = await _service.getProducts();
      _history = await _service.getWastageHistory();
    } catch (error) {
      _error = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<int?> recordWastage({
    required int productId,
    required double quantity,
    required String reason,
    required DateTime date,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final int lossPaise = await _service.recordWastage(
        productId: productId,
        quantity: quantity,
        reason: reason,
        date: date,
      );
      _products = await _service.getProducts();
      _history = await _service.getWastageHistory();
      return lossPaise;
    } catch (error) {
      _error = error.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
