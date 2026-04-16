import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/theme/tech_pattern_painter.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.primaryColor,
      child: CustomPaint(
        painter: TechPatternPainter(color: Colors.white.withValues(alpha: 0.05)),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // ── Header ─────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tentang Aplikasi',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 13,
                            ),
                          ),
                          const Text(
                            'PASTII',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ── Body Sheet ──────────────────────────────────────────
                Expanded(
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF0F4F8),
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 28, 20, 40),
                        child: Column(
                          children: [
                            // Logo + App Name
                            _buildAppHeader(),
                            const SizedBox(height: 28),

                            // About card
                            _buildCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _sectionTitle('Tentang PASTII'),
                                  const SizedBox(height: 10),
                                  Text(
                                    'PASTII (Platform Absensi HIMA-TI) adalah aplikasi kehadiran '
                                    'modern yang dikembangkan khusus untuk HIMA-TI UNIKU. '
                                    'Dirancang untuk mencegah kecurangan "titip absen" melalui '
                                    'validasi GPS, autentikasi biometrik, dan cloud database real-time.',
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      color: Colors.black54,
                                      height: 1.65,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Features
                            _buildCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _sectionTitle('Fitur Unggulan'),
                                  const SizedBox(height: 12),
                                  _featureRow(
                                    Icons.location_on_rounded,
                                    'Validasi Lokasi (Geofencing GPS)',
                                    Colors.red,
                                  ),
                                  _featureRow(
                                    Icons.map_rounded,
                                    'Peta Live Tracking & Readonly',
                                    Colors.blue,
                                  ),
                                  _featureRow(
                                    Icons.notifications_rounded,
                                    'Notifikasi Push Real-Time (FCM)',
                                    Colors.orange,
                                  ),
                                  _featureRow(
                                    Icons.fingerprint_rounded,
                                    'Biometric Guard & Google Auth',
                                    Colors.purple,
                                  ),
                                  _featureRow(
                                    Icons.event_note_rounded,
                                    'Manajemen Event & Divisi',
                                    Colors.green,
                                  ),
                                  _featureRow(
                                    Icons.cleaning_services_rounded,
                                    'Jadwal Piket Divisi',
                                    Colors.teal,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Tech stack
                            _buildCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _sectionTitle('Tech Stack'),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      'Flutter',
                                      'Supabase',
                                      'PostgreSQL',
                                      'Firebase FCM',
                                      'Deno Edge Functions',
                                      'Riverpod',
                                      'Geolocator',
                                    ].map((tech) => _techChip(tech)).toList(),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Version info
                            _buildCard(
                              child: Column(
                                children: [
                                  _infoRow(
                                    Icons.tag_rounded,
                                    'Versi',
                                    '1.0.0 Beta',
                                  ),
                                  const Divider(height: 20),
                                  _infoRow(
                                    Icons.school_rounded,
                                    'Organisasi',
                                    'HIMA-TI UNIKU',
                                  ),
                                  const Divider(height: 20),
                                  _infoRow(
                                    Icons.code_rounded,
                                    'Platform',
                                    'Android',
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 28),
                            Text(
                              'Dibuat dengan ❤️ oleh Divisi IPTEK HIMA-TI UNIKU',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: Colors.grey[400],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Subwidgets ────────────────────────────────────────────────────────────

  Widget _buildAppHeader() {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset(
              'assets/icons/pastii-logo.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => Icon(
                Icons.verified_rounded,
                size: 40,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'PASTII',
          style: GoogleFonts.poppins(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Platform Absensi HIMA-TI UNIKU',
          style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[500]),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            'Beta Release',
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
    );
  }

  Widget _featureRow(IconData icon, String label, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.poppins(fontSize: 13, color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }

  Widget _techChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppTheme.primaryColor,
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey[400]),
        const SizedBox(width: 12),
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[500]),
        ),
        const Spacer(),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}
