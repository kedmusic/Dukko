import '../data/models/app_settings_model.dart';
import '../data/repositories/settings_repository.dart';

class SettingsService {
  SettingsService({SettingsRepository? repository})
      : _repository = repository ?? SettingsRepository();

  final SettingsRepository _repository;

  Future<AppSettingsModel> load() => _repository.getSettings();

  Future<AppSettingsModel> save({
    required String shopName,
    required String currencySymbol,
    bool notificationsEnabled = true,
    bool isFirstLaunch = false,
  }) async {
    final String normalizedName = shopName.trim();
    final String normalizedSymbol = currencySymbol.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError('Shop name is required.');
    }
    if (normalizedSymbol.isEmpty || normalizedSymbol.runes.length > 4) {
      throw ArgumentError('Enter a currency symbol of 1 to 4 characters.');
    }

    final settings = AppSettingsModel(
      shopName: normalizedName,
      currencySymbol: normalizedSymbol,
      notificationsEnabled: notificationsEnabled,
      isFirstLaunch: isFirstLaunch,
    );
    await _repository.save(settings);
    return settings;
  }
}
