import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/theme.dart';
import '../../core/notification_service.dart';
import '../../core/permission_service.dart';
import 'dart:io';

class NotificationTestScreen extends StatefulWidget {
  const NotificationTestScreen({super.key});

  @override
  State<NotificationTestScreen> createState() => _NotificationTestScreenState();
}

class _NotificationTestScreenState extends State<NotificationTestScreen> {
  bool _notificationPermission = false;
  bool _testPassed = false;
  int _pendingNotifications = 0;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final status = await Permission.notification.isGranted;
    final pending = await NotificationService().getPendingNotifications();

    setState(() {
      _notificationPermission = status;
      _pendingNotifications = pending.length;
    });
  }

  Future<void> _testNotification() async {
    await NotificationService().showInstantTest();
    setState(() {
      _testPassed = true;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Test notification sent! Check your notification bar.'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _scheduleTestIn2Minutes() async {
    final now = DateTime.now();
    final testTime = now.add(const Duration(minutes: 2));
    final timeOfDay = TimeOfDay(hour: testTime.hour, minute: testTime.minute);

    await NotificationService().scheduleDailyNotification(
      'test_${now.millisecondsSinceEpoch}',
      'Test Medication',
      timeOfDay,
    );

    await _checkPermissions();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '⏰ Scheduled for ${timeOfDay.format(context)} (2 minutes from now)\n'
            'Close the app and wait!',
          ),
          backgroundColor: AppColors.info,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Diagnostics'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.info.withValues(alpha: 0.2),
                    AppColors.info.withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                children: [
                  Icon(Icons.bug_report, size: 48, color: AppColors.info),
                  SizedBox(height: 12),
                  Text(
                    'Notification Test Center',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Test and diagnose notification issues',
                    style: TextStyle(color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Permission Status
            _buildStatusCard(
              'Notification Permission',
              _notificationPermission ? 'Granted ✅' : 'Not Granted ❌',
              _notificationPermission ? AppColors.success : AppColors.error,
              icon: Icons.notifications_active,
            ),
            const SizedBox(height: 12),

            _buildStatusCard(
              'Pending Notifications',
              '$_pendingNotifications scheduled',
              _pendingNotifications > 0 ? AppColors.info : AppColors.textSecondary,
              icon: Icons.schedule,
            ),
            const SizedBox(height: 12),

            _buildStatusCard(
              'Test Notification',
              _testPassed ? 'Passed ✅' : 'Not tested',
              _testPassed ? AppColors.success : AppColors.warning,
              icon: Icons.check_circle,
            ),
            const SizedBox(height: 24),

            // Test Buttons
            ElevatedButton.icon(
              onPressed: _testNotification,
              icon: const Icon(Icons.notifications),
              label: const Text('Test Instant Notification'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                padding: const EdgeInsets.all(16),
              ),
            ),
            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: _scheduleTestIn2Minutes,
              icon: const Icon(Icons.alarm_add),
              label: const Text('Schedule Test (2 min from now)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentGreen,
                padding: const EdgeInsets.all(16),
              ),
            ),
            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: _checkPermissions,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh Status'),
            ),
            const SizedBox(height: 24),

            // Instructions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.warning),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.warning_amber, color: AppColors.warning),
                      SizedBox(width: 8),
                      Text(
                        'Important Steps',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (Platform.isAndroid) ...[
                    const Text('1. Enable "Alarms & reminders" permission:'),
                    const SizedBox(height: 4),
                    const Text(
                      '   Settings → Apps → Medication Reminder → Alarms & reminders',
                      style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                    ),
                    const SizedBox(height: 8),
                    const Text('2. Disable battery optimization:'),
                    const SizedBox(height: 4),
                    const Text(
                      '   Settings → Apps → Medication Reminder → Battery → Unrestricted',
                      style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () {
                        PermissionService.openExactAlarmSettings();
                      },
                      icon: const Icon(Icons.settings, size: 18),
                      label: const Text('Open Alarm Settings'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.warning,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Test Instructions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.info.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.info),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline, color: AppColors.info),
                      SizedBox(width: 8),
                      Text(
                        'How to Test',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  Text('1. Tap "Test Instant Notification" - should appear immediately'),
                  SizedBox(height: 4),
                  Text('2. If it works, tap "Schedule Test (2 min)"'),
                  SizedBox(height: 4),
                  Text('3. CLOSE the app completely (swipe away)'),
                  SizedBox(height: 4),
                  Text('4. Wait 2 minutes'),
                  SizedBox(height: 4),
                  Text('5. Notification should appear!'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard(String title, String status, Color color, {required IconData icon}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  status,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

