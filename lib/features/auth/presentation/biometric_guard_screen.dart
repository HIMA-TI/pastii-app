import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import '../services/auth_service.dart';

class BiometricGuardScreen extends StatefulWidget {
  const BiometricGuardScreen({super.key});

  @override
  State<BiometricGuardScreen> createState() => _BiometricGuardScreenState();
}

class _BiometricGuardScreenState extends State<BiometricGuardScreen> {
  final LocalAuthentication auth = LocalAuthentication();
  bool _isAuthenticating = false;
  String _authStatus = 'Checking identity...';

  @override
  void initState() {
    super.initState();
    _authenticate();
  }

  Future<void> _authenticate() async {
    bool authenticated = false;
    setState(() {
      _isAuthenticating = true;
      _authStatus = 'Verifying identity...';
    });
    
    try {
      // Check if device is supported first
      final bool isSupported = await auth.isDeviceSupported();
      if (!isSupported) {
        // Fallback for devices without secure hardware (e.g., emulators without setup)
        // In production, you might want to force PIN or Pattern via other means,
        // but local_auth depends on OS capabilities.
        // For now, if not supported, we might have to allow or block. 
        // Given strict requirement: "Local Guard... every time app opens", blocking is safer.
        // But for development, let's treat as success or show error.
        setState(() {
          _authStatus = 'Device secure storage not supported.';
        });
        return;
      }

      authenticated = await auth.authenticate(
        localizedReason: 'Please authenticate to access HIMA APP',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false, // Allow PIN/Pattern
        ),
      );
    } on PlatformException catch (e) {
      if (e.code == auth_error.notAvailable) {
         _authStatus = 'Security features not available.';
      } else if (e.code == auth_error.notEnrolled) {
         _authStatus = 'No biometrics/PIN enrolled on device.';
      } else {
         _authStatus = 'Authentication Error: ${e.message}';
      }
      return;
    } finally {
      if (mounted) {
        setState(() {
          _isAuthenticating = false;
        });
      }
    }

    if (authenticated) {
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/home');
      }
    } else {
      if (mounted) {
        setState(() {
          _authStatus = 'Authentication Failed';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 80,
                color: Colors.blueAccent,
              ),
              const SizedBox(height: 24),
              Text(
                'Security Check',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              Text(
                _authStatus,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 32),
              if (!_isAuthenticating) ...[
                ElevatedButton.icon(
                  onPressed: _authenticate,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Try Again'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () async {
                    await AuthService().signOut();
                    if (context.mounted) {
                      Navigator.of(context).pushReplacementNamed('/login');
                    }
                  },
                  child: const Text('Logout'),
                ),
              ] else
                const CircularProgressIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}




