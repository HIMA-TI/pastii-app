import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/theme/theme.dart';
import 'features/auth/presentation/splash_screen.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/onboarding_screen.dart';
import 'features/auth/presentation/pending_approval_screen.dart';
import 'features/auth/presentation/suspended_screen.dart';
import 'features/home/presentation/main_screen.dart';
import 'core/services/notification_service.dart';
import 'features/home/services/event_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables
  await dotenv.load(fileName: ".env");

  await initializeDateFormatting('id', null);
  
  // Initialize Firebase (Requires google-services.json / GoogleService-Info.plist)
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    
    // Initialize NotificationService non-blocking
    Future.microtask(() {
      NotificationService().initialize().catchError((e) {
        debugPrint("NotificationService initialization failed: $e");
      });
    });
  } catch (e) {
    debugPrint("Firebase initialization failed: $e. Make sure you have configured Firebase.");
  }

  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] ?? '',
    anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? '',
  );

  // Background Sync Mechanism for Offline-First Architecture
  Connectivity().onConnectivityChanged.listen((dynamic result) {
    bool isOffline = false;
    if (result is List) {
       isOffline = (result as List).contains(ConnectivityResult.none);
    } else {
       isOffline = result == ConnectivityResult.none;
    }
    
    if (!isOffline) {
      EventService().syncPendingCheckIns().catchError((e) {
        debugPrint("Background sync failed: $e");
      });
    }
  });

  runApp(const ProviderScope(child: HimaTiApp()));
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
        '/pending': (context) => const PendingApprovalScreen(),
        '/suspended': (context) => const SuspendedScreen(),
        '/home': (context) => const MainScreen(),
      },
    );
  }
}
