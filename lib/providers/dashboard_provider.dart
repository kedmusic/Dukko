import 'package:flutter/foundation.dart';

import '../data/models/dashboard_snapshot.dart';
import '../services/dashboard_service.dart';

class DashboardProvider with ChangeNotifier {
  DashboardProvider({DashboardService? service})
      : _service = service ?? DashboardService();

  final DashboardService _service;

  DashboardSnapshot? _snapshot;
  bool _isLoading = false;
  String? _error;

  DashboardSnapshot? get snapshot => _snapshot;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _snapshot = await _service.load();
    } catch (error) {
      _error = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
