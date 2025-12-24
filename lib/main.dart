import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'auth/home_screen.dart';
import 'auth/login_screen.dart';
import 'core/constants.dart';
import 'core/notification_service.dart';
import 'core/permission_service.dart';
import 'core/theme.dart';
import 'features/profile/profile_screen.dart';
import 'features/medication/medication_list_screen.dart';
import 'features/history/history_screen.dart';
import 'features/medication/add_medication_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1️⃣ Load environment variables
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    print('[MAIN] Warning: Could not load .env file: $e');
  }

  // 2️⃣ Initialize timezone database
  tz.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation(AppConstants.defaultTimezone));

  // 3️⃣ Initialize Supabase (use .env if available, fallback to hardcoded)
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] ?? 'https://iasnsuhnvimfrhfkgpeg.supabase.co',
    anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? 'sb_publishable_cgUscDJ4RV4vbELWtB4TPA_LRogiXia',
  );

  // 4️⃣ Initialize local notifications
  await NotificationService().init();

  // 5️⃣ Request all necessary permissions
  await PermissionService.requestAllPermissions();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Check if user is logged in
    final session = Supabase.instance.client.auth.currentSession;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: AppConstants.appName,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      initialRoute: session == null ? AppConstants.routeLogin : AppConstants.routeHome,
      routes: {
        AppConstants.routeLogin: (context) => const LoginScreen(),
        AppConstants.routeHome: (context) => const HomeScreen(),
        AppConstants.routeProfile: (context) => const ProfileScreen(),
        AppConstants.routeMedications: (context) => const MedicationListScreen(),
        AppConstants.routeHistory: (context) => const HistoryScreen(),
        AppConstants.routeAddMedication: (context) => const AddMedicationScreen(),
      },
    );
  }
}
