import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    // Add a slight delay for better UX (so splash doesn't flash)
    await Future.delayed(const Duration(seconds: 2));

    final session = AuthService().currentSession;
    
    if (mounted) {
      if (session != null) {
        // Check profile status
        try {
          final email = session.user.email ?? '';
          final status = await AuthService().getUserStatus(session.user.id, email);
          if (!mounted) return;

          if (status == 'PENDING') {
            Navigator.of(context).pushReplacementNamed('/pending');
          } else if (status == 'SUSPENDED') {
            Navigator.of(context).pushReplacementNamed('/suspended');
          } else {
            // ACTIVE -> verify identity locally
            Navigator.of(context).pushReplacementNamed('/login');
          }
        } catch (e) {
          if (!mounted) return;
          // Fatal error or no connection with missing cache
          await AuthService().signOut();
          Navigator.of(context).pushReplacementNamed('/login');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tidak dapat memuat sesi. Pastikan Anda memiliki koneksi internet atau login kembali.')),
          );
        }
      } else {
        // Check if first time
        final prefs = await SharedPreferences.getInstance();
        final isFirstTime = prefs.getBool('is_first_time') ?? true;

        if (!mounted) return;

        if (isFirstTime) {
          Navigator.of(context).pushReplacementNamed('/onboarding');
        } else {
          Navigator.of(context).pushReplacementNamed('/login');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Assuming asset logo exists based on pubspec
            Image(
                image: AssetImage('assets/icons/pastii-logo.png'), 
                width: 120, 
                height: 120,
            ),
             SizedBox(height: 24),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
