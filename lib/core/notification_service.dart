import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'constants.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  /// 🔥 MUST CALL IN main()
  Future<void> init() async {
    // Initialize timezone
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Karachi'));

    // Create Android notification channel with ALARM audio attributes
    const AndroidNotificationChannel alarmChannel = AndroidNotificationChannel(
      'med_alarm_channel',
      'Medication Alarms',
      description: 'Loud alarms for medication reminders',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      enableLights: true,
      showBadge: true,
      // This makes it use ALARM stream instead of NOTIFICATION stream
      audioAttributesUsage: AudioAttributesUsage.alarm,
    );

    // Create the channel on the device
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(alarmChannel);

    // Android + iOS initialization
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    print('[NOTIF] ✅ Notification service initialized with ALARM channel');
  }

  /// Handle notification actions
  Future<void> _onNotificationTap(NotificationResponse response) async {
    print('[NOTIF] Notification tapped: actionId=${response.actionId}, payload=${response.payload}');
    final payload = response.payload;
    if (payload == null) return;

    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) return;

    final today = DateTime.now().toIso8601String().split('T')[0];

    if (response.actionId == 'taken') {
      await supabase.from('medication_history').insert({
        'medication_id': payload,
        'user_id': user.id,
        'status': 'taken',
        'date': today,
      });
    }

    if (response.actionId == 'snooze') {
      await supabase.from('medication_history').insert({
        'medication_id': payload,
        'user_id': user.id,
        'status': 'snoozed',
        'date': today,
      });

      // Reschedule snoozed alarm using constant snooze duration
      final snoozeTime = tz.TZDateTime.now(tz.local).add(AppConstants.snoozeDuration);
      await _scheduleExact(
        id: payload,
        title: '⏰ Snoozed Reminder',
        time: snoozeTime,
      );
    }
  }

  /// Core exact alarm scheduler
  Future<void> _scheduleExact({
    required String id,
    required String title,
    required tz.TZDateTime time,
  }) async {
    print('[NOTIF] Scheduling ALARM: id=$id, title=$title, time=$time');

    // Create alarm notification with ALARM audio stream
    final androidDetails = AndroidNotificationDetails(
      'med_alarm_channel', // Must match the channel created in init()
      'Medication Alarms',
      channelDescription: 'Loud alarms for medication reminders',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      // No custom sound - uses channel default (set to alarm in init)
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 1000, 500, 1000, 500, 1000]),
      enableLights: true,
      ledColor: const Color(0xFFFF0000),
      ledOnMs: 1000,
      ledOffMs: 500,
      ticker: '🔔 MEDICATION TIME!',
      channelShowBadge: true,
      showWhen: true,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      autoCancel: false,
      ongoing: false,
      fullScreenIntent: true,
      // Use ALARM audio attributes - this is KEY for loud sound!
      audioAttributesUsage: AudioAttributesUsage.alarm,
      styleInformation: const BigTextStyleInformation(
        '🚨 TIME TO TAKE YOUR MEDICATION! 🚨\n\nTap to open app or use the buttons below.',
        htmlFormatBigText: true,
        contentTitle: '🔔 MEDICATION ALARM',
        htmlFormatContentTitle: true,
        summaryText: 'Medication Reminder',
      ),
      actions: const <AndroidNotificationAction>[
        AndroidNotificationAction(
          'taken',
          '✅ Mark as Taken',
          showsUserInterface: true,
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          'snooze',
          '⏰ Snooze 10 min',
          cancelNotification: true,
        ),
      ],
    );

    final details = NotificationDetails(android: androidDetails);

    await _plugin.zonedSchedule(
      id.hashCode & 0x7FFFFFFF,
      '🔔 MEDICATION ALARM: $title',
      '🚨 Time to take your medicine! Tap here to open app.',
      time,
      details,
      payload: id,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    print('[NOTIF] ✅ ALARM scheduled successfully for: ${time.toString()}');
  }

  /// Public API: Schedule daily medication
  Future<void> scheduleDailyNotification(
      String id, String title, TimeOfDay time) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledTime = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    // If time already passed today, schedule for tomorrow
    if (scheduledTime.isBefore(now)) {
      scheduledTime = scheduledTime.add(const Duration(days: 1));
      print('[NOTIF] ⏭️ Time passed today, scheduling for tomorrow');
    }

    print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    print('[NOTIF] 📅 SCHEDULING NOTIFICATION');
    print('[NOTIF] 🆔 ID: $id');
    print('[NOTIF] 💊 Title: $title');
    print('[NOTIF] ⏰ Scheduled for: $scheduledTime');
    print('[NOTIF] 🕐 Current time: $now');
    print('[NOTIF] ⏱️ Time until notification: ${scheduledTime.difference(now)}');
    print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

    try {
      await _scheduleExact(
        id: id,
        title: title,
        time: scheduledTime,
      );

      // Verify it was scheduled
      final pending = await _plugin.pendingNotificationRequests();
      print('[NOTIF] ✅ Total pending notifications: ${pending.length}');

      for (var p in pending) {
        print('[NOTIF]    - ID: ${p.id}, Title: ${p.title}, Body: ${p.body}');
      }

    } catch (e) {
      print('[NOTIF] ❌ ERROR scheduling notification: $e');
      rethrow;
    }
  }

  /// DEBUG: Instant notification with alarm sound
  Future<void> showInstantTest() async {
    await _plugin.show(
      9999,
      '🔔 TEST ALARM - Medication Reminder',
      '🚨 This is how your medication alarm will sound! Loud and clear! 🎵',
      NotificationDetails(
        android: AndroidNotificationDetails(
          'test_alarm_channel',
          'Test Alarms',
          channelDescription: 'Test channel for alarm sounds',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 1000, 500, 1000]),
          enableLights: true,
          category: AndroidNotificationCategory.alarm,
          visibility: NotificationVisibility.public,
          styleInformation: const BigTextStyleInformation(
            '🎵 This alarm will ring when your medication time arrives!\n\nYou can hear it even if the app is closed.',
            contentTitle: '🔔 TEST ALARM',
          ),
        ),
      ),
    );
    print('[NOTIF] ✅ Test ALARM notification shown!');
  }

  /// Get all pending notifications
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _plugin.pendingNotificationRequests();
  }

  /// Cancel a specific notification
  Future<void> cancelNotification(int id) async {
    await _plugin.cancel(id);
    print('[NOTIF] ❌ Cancelled notification: $id');
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _plugin.cancelAll();
    print('[NOTIF] ❌ Cancelled all notifications');
  }
}
