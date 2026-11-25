class AppSettingsModel {
  const AppSettingsModel({
    required this.shopName,
    required this.currencySymbol,
    this.notificationsEnabled = true,
    this.isFirstLaunch = true,
  });

  static const AppSettingsModel defaults = AppSettingsModel(
    shopName: '',
    currencySymbol: '₹',
    notificationsEnabled: true,
    isFirstLaunch: true,
  );

  final String shopName;
  final String currencySymbol;
  final bool notificationsEnabled;
  final bool isFirstLaunch;

  AppSettingsModel copyWith({
    String? shopName,
    String? currencySymbol,
    bool? notificationsEnabled,
    bool? isFirstLaunch,
  }) {
    return AppSettingsModel(
      shopName: shopName ?? this.shopName,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      isFirstLaunch: isFirstLaunch ?? this.isFirstLaunch,
    );
  }
}
