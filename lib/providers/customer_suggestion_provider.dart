import 'package:flutter/foundation.dart';
import '../data/models/customer_suggestion_model.dart';
import '../data/repositories/customer_suggestion_repository.dart';

class CustomerSuggestionProvider with ChangeNotifier {
  CustomerSuggestionProvider({CustomerSuggestionRepository? repository})
      : _repository = repository ?? CustomerSuggestionRepository();

  final CustomerSuggestionRepository _repository;

  List<CustomerSuggestionModel> _suggestions = [];
  bool _isLoading = false;
  String? _error;

  List<CustomerSuggestionModel> get suggestions => List.unmodifiable(_suggestions);
  List<CustomerSuggestionModel> get pendingSuggestions =>
      List.unmodifiable(_suggestions.where((s) => !s.isFulfilled));
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadSuggestions() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _suggestions = await _repository.getAll();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addSuggestion(CustomerSuggestionModel suggestion) async {
    try {
      if (suggestion.itemName.trim().isEmpty) {
        _error = 'Item name is required.';
        notifyListeners();
        return false;
      }
      await _repository.create(suggestion);
      await loadSuggestions();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleFulfilled(CustomerSuggestionModel suggestion) async {
    final int? id = suggestion.id;
    if (id == null) return false;
    try {
      await _repository.toggleFulfilled(id, !suggestion.isFulfilled);
      await loadSuggestions();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteSuggestion(int id) async {
    try {
      await _repository.delete(id);
      await loadSuggestions();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
