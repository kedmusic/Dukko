import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/app_settings_model.dart';

class SettingsRepository {
  SettingsRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<AppSettingsModel> getSettings() async {
    final database = await _databaseHelper.database;
    final rows = await database.query('app_settings');
    final Map<String, String> values = {
      for (final row in rows)
        row['setting_key'] as String: row['setting_value'] as String,
    };
    final String shopName = values['shop_name'] ?? AppSettingsModel.defaults.shopName;
    final String currencySymbol =
        values['currency_symbol'] ?? AppSettingsModel.defaults.currencySymbol;
    final bool notificationsEnabled =
        (values['notifications_enabled'] ?? '1') == '1';
    final bool isFirstLaunch =
        values['is_first_launch'] == null ? (shopName.isEmpty) : (values['is_first_launch'] == '1');

    return AppSettingsModel(
      shopName: shopName,
      currencySymbol: currencySymbol,
      notificationsEnabled: notificationsEnabled,
      isFirstLaunch: isFirstLaunch,
    );
  }

  Future<void> save(AppSettingsModel settings) {
    return _databaseHelper.transaction((txn) async {
      await txn.insert(
        'app_settings',
        {'setting_key': 'shop_name', 'setting_value': settings.shopName},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'app_settings',
        {
          'setting_key': 'currency_symbol',
          'setting_value': settings.currencySymbol,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'app_settings',
        {
          'setting_key': 'notifications_enabled',
          'setting_value': settings.notificationsEnabled ? '1' : '0',
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'app_settings',
        {
          'setting_key': 'is_first_launch',
          'setting_value': settings.isFirstLaunch ? '1' : '0',
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }
}
