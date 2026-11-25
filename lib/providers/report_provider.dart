import 'package:flutter/foundation.dart';

import '../data/models/profit_loss_model.dart';
import '../services/profit_loss_service.dart';

enum ReportPeriod { today, currentMonth, lastMonth, custom }

class ReportProvider with ChangeNotifier {
  ReportProvider({
    ProfitLossService? service,
    DateTime Function()? clock,
  })  : _service = service ?? ProfitLossService(),
        _clock = clock ?? DateTime.now {
    final now = _clock();
    _startDate = now.subtract(const Duration(days: 30));
    _endDate = now;
  }

  final ProfitLossService _service;
  final DateTime Function() _clock;

  ProfitLossModel? _profitLoss;
  bool _isLoading = false;
  String? _error;
  late DateTime _startDate;
  late DateTime _endDate;
  ReportPeriod _selectedPeriod = ReportPeriod.currentMonth;

  ProfitLossModel? get profitLoss => _profitLoss;
  bool get isLoading => _isLoading;
  String? get error => _error;
  DateTime get startDate => _startDate;
  DateTime get endDate => _endDate;
  ReportPeriod get selectedPeriod => _selectedPeriod;

  Future<void> calculateReport({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (startDate != null) _startDate = startDate;
    if (endDate != null) _endDate = endDate;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _profitLoss = await _service.calculateProfitLoss(
        startDate: _startDate,
        endDate: _endDate,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setPeriodToday() {
    _selectedPeriod = ReportPeriod.today;
    final now = _clock();
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
    calculateReport(startDate: start, endDate: end);
  }

  void setPeriodThisMonth() {
    _selectedPeriod = ReportPeriod.currentMonth;
    final now = _clock();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    calculateReport(startDate: start, endDate: end);
  }

  void setPeriodLastMonth() {
    _selectedPeriod = ReportPeriod.lastMonth;
    final now = _clock();
    final start = DateTime(now.year, now.month - 1, 1);
    final end = DateTime(now.year, now.month, 0, 23, 59, 59);
    calculateReport(startDate: start, endDate: end);
  }
}
