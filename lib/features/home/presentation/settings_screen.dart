import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'manage_events_screen.dart';
import 'manage_locations_screen.dart';
import 'manage_divisions_screen.dart';
import 'manage_piket_screen.dart';
import 'manage_rules_screen.dart';
import 'recap_screen.dart';
import 'id_card_screen.dart';
import '../../admin/presentation/admin_user_management_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkAdminRole();
  }

  Future<void> _checkAdminRole() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final data = await Supabase.instance.client
          .from('profiles')
          .select('role')
          .eq('id', user.id)
          .maybeSingle();

      if (mounted) {
        setState(() {
          _isAdmin = data != null && data['role'] == 'ADMIN';
        });
      }
    } catch (e) {
      // Log error agar developer bisa tahu error RLS 42P17 yang tersembunyi.
      // Jika muncul di sini, jalankan 20260413_fix_profiles_rls.sql di Supabase.
      debugPrint('[Settings] Gagal cek role dari profiles: $e');

      // Fallback: baca role dari user_metadata / JWT custom claims
      final user = Supabase.instance.client.auth.currentUser;
      final metaRole = user?.userMetadata?['role'] as String?;
      if (mounted && metaRole == 'ADMIN') {
        setState(() => _isAdmin = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black87),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _buildSettingsItem(
            context,
            icon: Icons.badge_outlined,
            title: 'Digital ID Card',
            subtitle: 'View your member card',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const IDCardScreen()),
              );
            },
          ),
          // ─── Admin-only Section ───────────────────────────────
          if (_isAdmin) ...[
            const Padding(
              padding: EdgeInsets.only(top: 16, bottom: 4),
              child: Text(
                'ADMIN',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: Colors.grey,
                ),
              ),
            ),
            _buildSettingsItem(
              context,
              icon: Icons.event_note,
              title: 'Kelola Event',
              subtitle: 'Add, edit, or delete events',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ManageEventsScreen())),
            ),
            _buildSettingsItem(
              context,
              icon: Icons.location_on_outlined,
              title: 'Kelola Lokasi',
              subtitle: 'Add, edit, or delete locations',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ManageLocationsScreen())),
            ),
            _buildSettingsItem(
              context,
              icon: Icons.group_outlined,
              title: 'Kelola Divisi',
              subtitle: 'Add, edit, or delete divisions',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ManageDivisionsScreen())),
            ),
            _buildSettingsItem(
              context,
              icon: Icons.cleaning_services_rounded,
              title: 'Kelola Jadwal Piket',
              subtitle: 'Atur jadwal piket bulanan divisi',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ManagePiketScreen())),
            ),
            _buildSettingsItem(
              context,
              icon: Icons.gavel_rounded,
              title: 'Kelola Peraturan',
              subtitle: 'Add, edit, or delete organization rules',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ManageRulesScreen())),
            ),
            _buildSettingsItem(
              context,
              icon: Icons.admin_panel_settings_outlined,
              title: 'Kelola Anggota',
              subtitle: 'Aktivasi & Validasi User',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AdminUserManagementScreen())),
            ),
            _buildSettingsItem(
              context,
              icon: Icons.analytics_rounded,
              title: 'Rekap Absensi',
              subtitle: 'Lihat laporan kehadiran event & divisi',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const RecapScreen())),
            ),
            const Divider(height: 24),
          ],
          // ─────────────────────────────────────────────────────

          // Placeholder for other settings
          _buildSettingsItem(
            context,
            icon: Icons.notifications_none_rounded,
            title: 'Notifications',
            subtitle: 'Manage app notifications',
            onTap: () {},
          ),
          _buildSettingsItem(
            context,
            icon: Icons.lock_outline_rounded,
            title: 'Security',
            subtitle: 'Password and authentication',
            onTap: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.black87),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
      subtitle: subtitle != null ? Text(subtitle, style: TextStyle(color: Colors.grey[600])) : null,
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey),
      onTap: onTap,
    );
  }
}
