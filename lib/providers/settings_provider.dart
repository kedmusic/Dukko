import 'package:flutter/foundation.dart';

import '../core/utils/currency_formatter.dart';
import '../data/models/app_settings_model.dart';
import '../services/settings_service.dart';

class SettingsProvider with ChangeNotifier {
  SettingsProvider({SettingsService? service})
      : _service = service ?? SettingsService();

  final SettingsService _service;

  AppSettingsModel _settings = AppSettingsModel.defaults;
  bool _isLoading = false;
  bool _isLoaded = false;
  String? _error;

  AppSettingsModel get settings => _settings;
  bool get isLoading => _isLoading;
  bool get isLoaded => _isLoaded;
  String? get error => _error;

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _settings = await _service.load();
      CurrencyFormatter.currencySymbol = _settings.currencySymbol.isEmpty
          ? '₹'
          : _settings.currencySymbol;
      _isLoaded = true;
    } catch (error) {
      _error = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> save({
    required String shopName,
    required String currencySymbol,
    bool notificationsEnabled = true,
    bool isFirstLaunch = false,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _settings = await _service.save(
        shopName: shopName,
        currencySymbol: currencySymbol,
        notificationsEnabled: notificationsEnabled,
        isFirstLaunch: isFirstLaunch,
      );
      CurrencyFormatter.currencySymbol = _settings.currencySymbol.isEmpty
          ? '₹'
          : _settings.currencySymbol;
      _isLoaded = true;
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
