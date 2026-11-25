import 'package:flutter/foundation.dart';

import '../data/models/purchase_model.dart';
import '../services/purchase_service.dart';

class PurchaseProvider with ChangeNotifier {
  PurchaseProvider({PurchaseService? service})
      : _service = service ?? PurchaseService();

  final PurchaseService _service;

  List<PurchaseModel> _purchases = [];
  bool _isLoading = false;
  String? _error;

  List<PurchaseModel> get purchases => List.unmodifiable(_purchases);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadPurchases() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _purchases = await _service.getAllPurchases();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<PurchaseModel?> recordPurchase({
    int? supplierId,
    required List<PurchaseItemInput> items,
    int amountPaid = 0,
    String? notes,
    DateTime? purchaseDate,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final purchase = await _service.recordPurchase(
        supplierId: supplierId,
        items: items,
        amountPaid: amountPaid,
        notes: notes,
        purchaseDate: purchaseDate,
      );
      await loadPurchases();
      return purchase;
    } catch (e) {
      _error = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deletePurchase(int purchaseId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _service.deletePurchase(purchaseId);
      await loadPurchases();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<PurchaseModel?> getPurchaseById(int id) {
    return _service.getPurchaseById(id);
  }
}
