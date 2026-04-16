import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/theme.dart';
import 'piket_screen.dart';
import 'about_screen.dart';
import 'rules_screen.dart';
import '../../leaderboard/presentation/leaderboard_screen.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  static const _comingSoon = [
    {'title': 'Berita', 'icon': Icons.newspaper_rounded, 'color': Color(0xFF1565C0)},
    {'title': 'Galeri', 'icon': Icons.photo_library_rounded, 'color': Color(0xFF6A1B9A)},
    {'title': 'Struktur', 'icon': Icons.account_tree_rounded, 'color': Color(0xFFE65100)},
    {'title': 'Proker', 'icon': Icons.task_alt_rounded, 'color': Color(0xFF2E7D32)},
    {'title': 'Oprec', 'icon': Icons.person_add_alt_1_rounded, 'color': Color(0xFFC62828)},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: Text(
          'Menu Lainnya',
          style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold, color: Colors.black87, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey[200], height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Tersedia ─────────────────────────────────────────────
            Text(
              'Tersedia',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.grey[500],
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 10),

            // Featured cards — Piket, Peraturan & Tentang
            _buildFeaturedCard(
              context,
              icon: Icons.cleaning_services_rounded,
              title: 'Jadwal Piket',
              subtitle: 'Cek jadwal piket sekretariat bulan ini',
              screen: const PiketScreen(),
            ),
            const SizedBox(height: 12),
            _buildFeaturedCard(
              context,
              icon: Icons.gavel_rounded,
              title: 'Peraturan Organisasi',
              subtitle: 'Pedoman dan tata tertib anggota HIMA-TI',
              screen: const RulesScreen(),
            ),
            const SizedBox(height: 12),
            _buildFeaturedCard(
              context,
              icon: Icons.emoji_events_rounded,
              title: 'Leaderboard',
              subtitle: 'Peringkat kedisiplinan & hall of shame anggota',
              screen: const LeaderboardScreen(),
            ),
            const SizedBox(height: 12),
            _buildFeaturedCard(
              context,
              icon: Icons.info_outline_rounded,
              title: 'Tentang PASTII',
              subtitle: 'Informasi aplikasi, fitur, dan tech stack',
              screen: const AboutScreen(),
            ),

            const SizedBox(height: 28),

            // ── Segera Hadir ──────────────────────────────────────────
            Text(
              'Segera Hadir',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.grey[500],
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 10),

            GridView.builder(
              itemCount: _comingSoon.length,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.95,
              ),
              itemBuilder: (context, index) =>
                  _buildComingSoonCard(_comingSoon[index]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturedCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget screen,
  }) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => screen),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryColor,
              AppTheme.primaryColor.withValues(alpha: 0.75),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white,
                size: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComingSoonCard(Map<String, Object> item) {
    final color = item['color'] as Color;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              shape: BoxShape.circle,
            ),
            child: Icon(
              item['icon'] as IconData,
              color: color.withValues(alpha: 0.3),
              size: 24,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item['title'] as String,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey[400],
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'Segera',
              style: GoogleFonts.poppins(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Colors.grey[400],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
