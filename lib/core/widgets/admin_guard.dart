import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A reusable route guard widget.
///
/// Wraps any admin-only screen. If the current user is not an ADMIN,
/// it shows an "Access Denied" page instead of the protected content.
///
/// Usage:
/// ```dart
/// class ManageEventsScreen extends StatelessWidget {
///   @override
///   Widget build(BuildContext context) => AdminGuard(child: _ManageEventsBody());
/// }
/// ```
class AdminGuard extends StatefulWidget {
  final Widget child;

  const AdminGuard({super.key, required this.child});

  @override
  State<AdminGuard> createState() => _AdminGuardState();
}

class _AdminGuardState extends State<AdminGuard> {
  bool _isChecking = true;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    try {
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid == null) {
        if (mounted) setState(() => _isChecking = false);
        return;
      }
      final data = await Supabase.instance.client
          .from('profiles')
          .select('role')
          .eq('id', uid)
          .maybeSingle();

      if (mounted) {
        setState(() {
          _isAdmin = data != null && data['role'] == 'ADMIN';
          _isChecking = false;
        });
      }
    } catch (e) {
      debugPrint('[AdminGuard] role check failed: $e');
      if (mounted) setState(() => _isChecking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!_isAdmin) {
      return Scaffold(
        appBar: AppBar(
          leading: const BackButton(),
          backgroundColor: Colors.white,
          elevation: 0,
        ),
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline_rounded,
                  size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              const Text(
                'Akses Ditolak',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87),
              ),
              const SizedBox(height: 8),
              Text(
                'Halaman ini hanya dapat diakses oleh Admin.',
                style: TextStyle(color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              TextButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Kembali'),
              ),
            ],
          ),
        ),
      );
    }
    return widget.child;
  }
}
