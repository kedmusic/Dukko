import 'package:flutter/foundation.dart';

import '../data/models/stock_movement_model.dart';
import '../services/stock_service.dart';

class StockProvider with ChangeNotifier {
  StockProvider({StockService? service}) : _service = service ?? StockService();

  final StockService _service;

  List<StockMovementModel> _movements = [];
  bool _isLoading = false;
  String? _error;

  List<StockMovementModel> get movements => List.unmodifiable(_movements);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<bool> recordWastage({
    required int productId,
    required double quantity,
    String? notes,
    DateTime? date,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _service.recordWastage(
        productId: productId,
        quantity: quantity,
        notes: notes,
        date: date,
      );
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> adjustStock({
    required int productId,
    required double newStockQuantity,
    String? notes,
    DateTime? date,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _service.adjustStock(
        productId: productId,
        newStockQuantity: newStockQuantity,
        notes: notes,
        date: date,
      );
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMovementsForProduct(int productId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _movements = await _service.getMovementsForProduct(productId);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
