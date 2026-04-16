import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLoading = false;
  final LocalAuthentication auth = LocalAuthentication();

  @override
  void initState() {
    super.initState();
    // Check if user is already logged in, if so, trigger biometric
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkExistingSession();
    });
  }

  Future<void> _checkExistingSession() async {
    final session = AuthService().currentSession;
    if (session != null) {
      final status = await AuthService().getUserStatus(session.user.id, session.user.email ?? '');
      if (!mounted) return;

      if (status == 'PENDING') {
        Navigator.of(context).pushReplacementNamed('/pending');
      } else if (status == 'SUSPENDED') {
        Navigator.of(context).pushReplacementNamed('/suspended');
      } else {
        _showBiometricModal();
      }
    }
  }

  Future<void> _showBiometricModal() async {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
          builder: (modalContext) => PopScope(
        canPop: false, // Prevent closing by back button
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 48), // Check bottom safe area
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
              const Icon(
                Icons.fingerprint,
                size: 64,
                color: Colors.blueAccent,
              ),
              const SizedBox(height: 16),
              const Text(
                'Security Check',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Please authenticate to proceed',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _authenticate,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Touch ID Sensor'),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () async {
                  // Logout logic if they can't auth
                  await AuthService().signOut();
                  if (modalContext.mounted) {
                    Navigator.of(modalContext).pop(); // Close modal using modal's context
                  }
                },
                child: const Text('Logout / Switch Account'),
              ),
            ],
          ),
          ),
        ),
      ),
    );
     // Trigger auth immediately after showing modal
     // Use a small delay to ensure modal transition finishes or just call it
    Future.delayed(const Duration(milliseconds: 500), _authenticate);
  }

  Future<void> _authenticate() async {
    if (kIsWeb) {
      if (mounted) {
        Navigator.of(context).pop(); // Close modal
        Navigator.of(context).pushReplacementNamed('/home');
      }
      return;
    }

    bool authenticated = false;
    try {
      final bool isSupported = await auth.isDeviceSupported();
      if (!isSupported) {
        // Fallback or bypass for emulator/unsupported
        // For now, allow proceed if unsupported to avoid lock out in dev
        // In prod, handle strictly
        authenticated = true; 
      } else {
        authenticated = await auth.authenticate(
          localizedReason: 'Scan your fingerprint to authenticate',
          options: const AuthenticationOptions(
            stickyAuth: true,
            biometricOnly: false,
          ),
        );
      }
    } catch (e) {
      // Handle error
      debugPrint("Auth Error: $e");
    }

    if (authenticated && mounted) {
      // Replace only passing root navigator to ensure we clear modal
      // But we are in modal context?
      // Navigator.of(context).pushReplacementNamed('/home');
      // Using pushReplacementNamed on the context of the modal might just replace the modal in the stack
      // We need to pop modal then replace route on main navigator
      Navigator.of(context).pop(); // Close modal
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }


  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final response = await AuthService().signInWithGoogle();
      
      if (response == null) {
        // User membatalkan login
        return;
      }
      
      final email = response.user?.email ?? '';
      final status = await AuthService().getUserStatus(response.user!.id, email);
      if (!mounted) return;

      if (status == 'PENDING') {
        Navigator.of(context).pushReplacementNamed('/pending');
      } else if (status == 'SUSPENDED') {
        Navigator.of(context).pushReplacementNamed('/suspended');
      } else {
        // ACTIVE -> do biometric auth before proceeding
        _showBiometricModal();
      }
    } catch (e) {
      if (mounted) {
        String title = "Ups, Gagal Masuk!";
        String message = e.toString().replaceAll('Exception: ', '').replaceAll('AuthException: ', '');

        // Determine specific slang messages based on error content
        if (message.contains('Access Restricted') || message.contains('Format')) {
          title = "Hayo Ngapain?";
          message = "Pake email kampus @uniku.ac.id ya, dan khusus angkatan 2024 & 2025 aja nih. Kamu nyasar ya?";
        } else if (message.contains('not registered') || message.contains('Whitelist')) {
          title = "Waduh Belum Terdaftar";
          message = "Email kamu bener anak Uniku, tapi kok belum ada di data kita ya? tanya anak IPTEK dulu gih!";
        } else if (message.contains('Access Denied')) {
          title = "Eits Gak Bisa Masuk";
          message = "Akun kamu kayaknya lagi bermasalah atau bukan anggota aktif nih. Coba tanya anak IPTEK dulu.";
        } else if (message.contains('canceled')) {
          title = "Yah Dicancel";
          message = "Kok gajadi login? Takut ya? Santai aja kali, masuk dulu sini.";
        }

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon(Icons.warning_amber_rounded, size: 60, color: Colors.orange), // Simple icon fallback
                const Text("😬", style: TextStyle(fontSize: 48)),
                const SizedBox(height: 16),
                Text(message, textAlign: TextAlign.center),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Oke Paham", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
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
              // Logo
              const Image(
                image: AssetImage('assets/icons/pastii-logo.png'), 
                height: 100,
              ),
              const SizedBox(height: 48),
              
              Text(
                'HIMA-TI UNIKU',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Member Check-In',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 64),

              if (_isLoading)
                const CircularProgressIndicator()
              else
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: _handleGoogleSignIn,
                    icon: Image.network(
                      'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/768px-Google_%22G%22_logo.svg.png',
                      height: 24,
                      errorBuilder: (context, error, stackTrace) => const Icon(Icons.login),
                    ), 
                    label: const Text(
                      'Sign in with Google',
                      style: TextStyle(fontSize: 16),
                    ),
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                
              const SizedBox(height: 24),
              const Text(
                'Restricted to Hima TI Members (2024 & 2025)',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}