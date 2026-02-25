import 'package:flutter/material.dart';
import '../../auth/services/auth_service.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('HIMA Attendance'),
        actions: [
          IconButton(
            tooltip: 'Test Biometric Lock',
            icon: const Icon(Icons.fingerprint),
            onPressed: () {
              Navigator.of(context).pushReplacementNamed('/login');
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService().signOut();
              if (context.mounted) {
                Navigator.of(context).pushReplacementNamed('/login');
              }
            },
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Welcome, ${user?.email ?? 'Member'}!'),
            const SizedBox(height: 20),
            const Text('Attendance Features Coming Soon...'),
          ],
        ),
      ),
    );
  }
}
