class AppConstants {
  // App Info
  static const String appName = 'MediReminder';
  static const String appVersion = '1.0.0';

  // Notification Settings
  static const Duration snoozeDuration = Duration(minutes: 10);
  static const Duration reminderBeforeDuration = Duration(minutes: 15);
  static const String defaultTimezone = 'Asia/Karachi';

  // Notification Channel
  static const String notificationChannelId = 'med_channel';
  static const String notificationChannelName = 'Medication Reminders';
  static const String notificationChannelDescription = 'Medication alerts and reminders';

  // Database
  static const String medicationsTable = 'medications';
  static const String historyTable = 'medication_history';
  static const String profilesTable = 'profiles';

  // Frequencies
  static const List<String> frequencies = ['Daily', 'Weekly', 'Monthly', 'Custom'];

  // Status
  static const String statusTaken = 'taken';
  static const String statusMissed = 'missed';
  static const String statusSnoozed = 'snoozed';
  static const String statusPending = 'pending';

  // Routes
  static const String routeLogin = '/login';
  static const String routeHome = '/home';
  static const String routeProfile = '/profile';
  static const String routeMedications = '/medications';
  static const String routeHistory = '/history';
  static const String routeAddMedication = '/add_medication';
}

