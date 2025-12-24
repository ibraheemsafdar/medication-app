import 'package:android_intent_plus/android_intent.dart';
import 'dart:io';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  static Future<void> requestNotificationPermission() async {
    final status = await Permission.notification.status;
    if (!status.isGranted) {
      await Permission.notification.request();
    }
  }

  static Future<bool> hasNotificationPermission() async {
    return await Permission.notification.isGranted;
  }

  static Future<void> openNotificationSettings() async {
    await openAppSettings();
  }

  static Future<void> openExactAlarmSettings() async {
    if (Platform.isAndroid) {
      try {
        const intent = AndroidIntent(
          action: 'android.settings.REQUEST_SCHEDULE_EXACT_ALARM',
        );
        await intent.launch();
      } catch (e) {
        // Fallback to general alarm settings
        const intent = AndroidIntent(
          action: 'android.settings.ALARM_SETTINGS',
        );
        await intent.launch();
      }
    }
  }

  static Future<void> requestAllPermissions() async {
    // Request notification permission
    await requestNotificationPermission();

    // For Android 12+ users, guide them to enable exact alarms
    if (Platform.isAndroid) {
      // Note: We can't programmatically request exact alarm permission
      // User must enable it manually in settings
      print('[PERMISSION] Please ensure "Alarms & reminders" is enabled in app settings');
    }
  }
}
