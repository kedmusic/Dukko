import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._internal();
  NotificationService._internal({
    FlutterLocalNotificationsPlugin? plugin,
    Future<int> Function()? sdkIntProvider,
    Future<PermissionStatus> Function()? permissionStatusProvider,
    Future<PermissionStatus> Function()? permissionRequestProvider,
    Future<void> Function()? settingsOpener,
  })  : flutterLocalNotificationsPlugin =
            plugin ?? FlutterLocalNotificationsPlugin(),
        _sdkIntProvider = sdkIntProvider,
        _permissionStatusProvider =
            permissionStatusProvider ?? (() => Permission.notification.status),
        _permissionRequestProvider =
            permissionRequestProvider ?? (() => Permission.notification.request()),
        _settingsOpener = settingsOpener ??
            (() async {
              await openAppSettings();
            });

  @visibleForTesting
  NotificationService.forTesting({
    required FlutterLocalNotificationsPlugin plugin,
    required Future<int> Function() sdkIntProvider,
    required Future<PermissionStatus> Function() permissionStatusProvider,
    required Future<PermissionStatus> Function() permissionRequestProvider,
    required Future<void> Function() settingsOpener,
  }) : this._internal(
          plugin: plugin,
          sdkIntProvider: sdkIntProvider,
          permissionStatusProvider: permissionStatusProvider,
          permissionRequestProvider: permissionRequestProvider,
          settingsOpener: settingsOpener,
        );

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin;
  final Future<int> Function()? _sdkIntProvider;
  final Future<PermissionStatus> Function() _permissionStatusProvider;
  final Future<PermissionStatus> Function() _permissionRequestProvider;
  final Future<void> Function() _settingsOpener;

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {},
    );

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'low_stock_channel',
      'Low Stock Alerts',
      description: 'Notifications when product stock falls below minimum level',
      importance: Importance.high,
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    _initialized = true;
  }

  Future<int> sdkInt() async {
    try {
      final sdkIntProvider = _sdkIntProvider;
      if (sdkIntProvider != null) return await sdkIntProvider();
      final deviceInfo = DeviceInfoPlugin();
      final androidInfo = await deviceInfo.androidInfo;
      return androidInfo.version.sdkInt;
    } catch (_) {
      return 33;
    }
  }

  Future<bool> isAllowed() async {
    final status = await _permissionStatusProvider();
    return status.isGranted;
  }

  Future<bool> requestPermission() async {
    final sdk = await sdkInt();
    if (sdk >= 33) {
      final status = await _permissionRequestProvider();
      return status.isGranted;
    } else {
      // API 29-32: no runtime prompt, on by default unless turned off in settings
      return await isAllowed();
    }
  }

  Future<void> openSettings() async {
    await _settingsOpener();
  }

  Future<void> showLowStock({
    required String itemName,
    required double currentQty,
    required double minQty,
    required String unit,
  }) async {
    final allowed = await isAllowed();
    if (!allowed) return;

    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'low_stock_channel',
      'Low Stock Alerts',
      channelDescription: 'Notifications when product stock falls below minimum level',
      importance: Importance.high,
      priority: Priority.high,
    );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    final notificationId = itemName.hashCode.abs() % 100000;

    try {
      await flutterLocalNotificationsPlugin.show(
        id: notificationId,
        title: 'Low Stock Alert: $itemName',
        body: 'Current stock ($currentQty $unit) is at or below minimum limit ($minQty $unit).',
        notificationDetails: platformChannelSpecifics,
      );
    } catch (_) {}
  }
}
