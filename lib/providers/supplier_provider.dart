import 'package:flutter/foundation.dart';

import '../data/models/supplier_model.dart';
import '../data/repositories/supplier_repository.dart';

class SupplierProvider with ChangeNotifier {
  SupplierProvider({SupplierRepository? repository})
      : _repository = repository ?? SupplierRepository();

  final SupplierRepository _repository;

  List<SupplierModel> _suppliers = [];
  bool _isLoading = false;
  String? _error;

  List<SupplierModel> get suppliers => List.unmodifiable(_suppliers);
  List<SupplierModel> get activeSuppliers =>
      _suppliers.where((s) => s.isActive).toList(growable: false);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadSuppliers() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _suppliers = await _repository.getAll();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addSupplier(SupplierModel supplier) async {
    try {
      await _repository.create(supplier);
      await loadSuppliers();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateSupplier(SupplierModel supplier) async {
    try {
      await _repository.update(supplier);
      await loadSuppliers();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteSupplier(int id) async {
    try {
      await _repository.delete(id);
      await loadSuppliers();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
