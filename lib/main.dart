import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme/theme.dart';
import 'features/auth/presentation/splash_screen.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/onboarding_screen.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/home/presentation/main_screen.dart';
import 'core/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id', null);
  await NotificationService().initialize();

  // TODO: Replace with your actual Supabase URL and Anon Key
  await Supabase.initialize(
    url: 'https://obqmlpwuvkdedovfoeqt.supabase.co',
    anonKey: 'sb_publishable_jEQmqfBq6WkY2irZnp1EqA_mSSMA0pO',
  );

  runApp(const HimaTiApp());
}

class HimaTiApp extends StatelessWidget {
  const HimaTiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Absensi HIMA-TI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // Define routes
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/onboarding': (context) => const OnboardingScreen(),
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const MainScreen(),
      },
    );
  }
}
