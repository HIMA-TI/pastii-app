import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'manage_events_screen.dart';
import 'manage_locations_screen.dart';
import 'manage_divisions_screen.dart';
import 'id_card_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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
          _buildSettingsItem(
            context,
            icon: Icons.event_note,
            title: 'Kelola Event',
            subtitle: 'Add, edit, or delete events',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ManageEventsScreen()),
              );
            },
          ),
          _buildSettingsItem(
            context,
            icon: Icons.location_on_outlined,
            title: 'Kelola Lokasi',
            subtitle: 'Add, edit, or delete locations',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ManageLocationsScreen()),
              );
            },
          ),
          _buildSettingsItem(
            context,
            icon: Icons.group_outlined,
            title: 'Kelola Divisi',
            subtitle: 'Add, edit, or delete divisions',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ManageDivisionsScreen()),
              );
            },
          ),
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
