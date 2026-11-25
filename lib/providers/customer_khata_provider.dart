import 'package:flutter/foundation.dart';
import '../data/models/customer_khata_payment_model.dart';
import '../data/models/customer_khata_summary.dart';
import '../data/repositories/customer_khata_repository.dart';

class CustomerKhataProvider with ChangeNotifier {
  CustomerKhataProvider({CustomerKhataRepository? repository})
      : _repository = repository ?? CustomerKhataRepository();

  final CustomerKhataRepository _repository;

  List<CustomerKhataSummary> _summaries = [];
  CustomerKhataSummary? _selectedCustomerDetails;
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';

  List<CustomerKhataSummary> get summaries => List.unmodifiable(_summaries);
  CustomerKhataSummary? get selectedCustomerDetails => _selectedCustomerDetails;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;

  int get totalOutstandingPaise =>
      _summaries.fold(0, (sum, item) => sum + item.pendingDuePaise);

  Future<void> loadKhataSummary() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _summaries = await _repository.getKhataSummaries(query: _searchQuery);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    loadKhataSummary();
  }

  Future<void> loadCustomerDetails(String customerName) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _selectedCustomerDetails =
          await _repository.getCustomerDetails(customerName);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> recordPayment({
    required String customerName,
    required int amount,
    String? notes,
    DateTime? paymentDate,
  }) async {
    try {
      if (amount <= 0) {
        _error = 'Payment amount must be greater than zero.';
        notifyListeners();
        return false;
      }

      await _repository.recordPayment(
        CustomerKhataPaymentModel(
          customerName: customerName,
          amount: amount,
          notes: notes,
          paymentDate: paymentDate ?? DateTime.now(),
        ),
      );

      await loadCustomerDetails(customerName);
      await loadKhataSummary();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
