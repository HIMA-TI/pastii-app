import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class SuspendedScreen extends StatelessWidget {
  const SuspendedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.block, size: 80, color: Colors.red),
              const SizedBox(height: 24),
              Text('Akun Ditangguhkan', 
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)
              ),
              const SizedBox(height: 16),
              const Text(
                'Akses Anda telah dicabut.\nHubungi pengurus HIMA TI jika ini sebuah kesalahan.', 
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16)
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () async {
                  await AuthService().signOut();
                  if (context.mounted) Navigator.of(context).pushReplacementNamed('/login');
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Kembali ke Login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
