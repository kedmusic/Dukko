import 'package:flutter/foundation.dart';

import '../data/models/sale_model.dart';
import '../services/billing_service.dart';

class SaleProvider with ChangeNotifier {
  SaleProvider({BillingService? service})
      : _service = service ?? BillingService();

  final BillingService _service;

  List<SaleModel> _sales = [];
  bool _isLoading = false;
  String? _error;

  List<SaleModel> get sales => List.unmodifiable(_sales);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadSales({DateTime? start, DateTime? end}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if ((start == null) != (end == null)) {
        throw ArgumentError('Both sale date range endpoints are required.');
      }
      _sales = start == null
          ? await _service.getAllSales()
          : await _service.getSalesByDateRange(start, end!);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<SaleModel?> recordSale({
    required List<SaleItemInput> items,
    String paymentMode = 'CASH',
    int discountAmount = 0,
    String? notes,
    String? customerName,
    String? customerPhone,
    bool isPersonalDiscount = false,
    DateTime? saleDate,
  }) {
    return recordBill(
      items: items,
      paymentMethod: paymentMode,
      discountAmount: discountAmount,
      notes: notes,
      customerName: customerName,
      customerPhone: customerPhone,
      isPersonalDiscount: isPersonalDiscount,
      saleDate: saleDate,
    );
  }

  Future<SaleModel?> recordBill({
    required List<SaleItemInput> items,
    String paymentMethod = 'CASH',
    int discountAmount = 0,
    String? notes,
    String? customerName,
    String? customerPhone,
    bool isPersonalDiscount = false,
    DateTime? saleDate,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final sale = await _service.recordBill(
        items: items,
        paymentMethod: paymentMethod,
        discountAmount: discountAmount,
        notes: notes,
        customerName: customerName,
        customerPhone: customerPhone,
        isPersonalDiscount: isPersonalDiscount,
        saleDate: saleDate,
      );
      await loadSales();
      return sale;
    } catch (e) {
      _error = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<SaleModel?> getSaleById(int id) => _service.getSaleById(id);
}
