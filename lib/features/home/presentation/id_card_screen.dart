import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/event_service.dart';
import '../services/division_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';

// ─── Colours ─────────────────────────────────────────────────────────────────
const _cDark = Color(0xFF0F1711); // Deeper dark for premium feel
const _cMid = Color(0xFF2E7D32);
const _cAccent = Color(0xFF4CAF50); // Vibrant accent

class IDCardScreen extends StatefulWidget {
  const IDCardScreen({super.key});
  @override
  State<IDCardScreen> createState() => _IDCardScreenState();
}

class _IDCardScreenState extends State<IDCardScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _userData;
  String? _divisionName;
  final _sc = ScreenshotController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = EventService().currentUser;
    if (user != null) {
      final div = await DivisionService().getUserDivisionName();
      setState(() {
        _userData = {
          'name':
              user.userMetadata?['full_name'] ??
              user.userMetadata?['name'] ??
              'Mahasiswa',
          'email': user.email ?? '-',
          'avatar_url':
              user.userMetadata?['avatar_url'] ?? user.userMetadata?['picture'],
          'nim': _nim(user.email),
          'angkatan': _angkatan(user.email),
        };
        _divisionName = div;
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  String _nim(String? e) {
    if (e == null) return '-';
    final p = e.split('@');
    return (p.isNotEmpty && RegExp(r'^\d+$').hasMatch(p[0])) ? p[0] : '-';
  }

  String _angkatan(String? e) {
    if (e == null) return '-';
    for (final y in ['2024', '2025', '2023']) {
      if (e.startsWith(y)) return y;
    }
    return '-';
  }

  Future<void> _save() async {
    try {
      if (!await Gal.hasAccess()) await Gal.requestAccess();
      final img = await _sc.capture(pixelRatio: 3.0);
      if (img == null) return;
      await Gal.putImageBytes(img, name: 'hima_id_${_userData?['nim']}');
      if (mounted) _snack('Tersimpan ke galeri ✅', _cMid);
    } catch (e) {
      if (mounted) _snack('Gagal: $e', Colors.red);
    }
  }

  Future<void> _share() async {
    try {
      final img = await _sc.capture(pixelRatio: 3.0);
      if (img == null) return;
      final dir = await getTemporaryDirectory();
      final file = await File('${dir.path}/id_card.png').create();
      await file.writeAsBytes(img);
      await Share.shareXFiles([
        XFile(file.path),
      ], text: 'ID Card HIMA TI Uniku 🆔');
    } catch (e) {
      if (mounted) _snack('Gagal: $e', Colors.red);
    }
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECF2EC),
      appBar: AppBar(
        title: Text(
          'ID Card',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: Colors.black87,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: const BackButton(color: Colors.black87),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _cMid))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
              child: Column(
                children: [
                  Screenshot(
                    controller: _sc,
                    child: _LanyardCard(
                      name: _userData?['name'] ?? 'User',
                      nim: _userData?['nim'] ?? '-',
                      angkatan: _userData?['angkatan'] ?? '-',
                      email: _userData?['email'] ?? '-',
                      divisionName: _divisionName,
                      avatarUrl: _userData?['avatar_url'],
                    ),
                  ),
                  const SizedBox(height: 32),
                  _ActionButtons(onSave: _save, onShare: _share),
                ],
              ),
            ),
    );
  }
}

// ─── Lanyard Card ─────────────────────────────────────────────────────────────

// ─── Lanyard Card ─────────────────────────────────────────────────────────────

class _LanyardCard extends StatelessWidget {
  const _LanyardCard({
    required this.name,
    required this.nim,
    required this.angkatan,
    required this.email,
    required this.divisionName,
    required this.avatarUrl,
  });

  final String name, nim, angkatan, email;
  final String? divisionName, avatarUrl;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 0.65, // Standard vertical ID card proportion
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 40,
              offset: const Offset(0, 20),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // Dark Background
            Positioned.fill(child: Container(color: _cDark)),

            // Abstract Pattern Layer
            Positioned.fill(child: CustomPaint(painter: _AbstractPattern())),

            // Glass Surface
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30), // Increased blur
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.15),
                          Colors.white.withValues(alpha: 0.05), // Subtler
                        ],
                      ),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2), // More visible border
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // --- Header ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Image.asset(
                          'assets/icons/logo.png',
                          height: 48,
                          errorBuilder: (context, error, stackTrace) => const Icon(
                            Icons.school_rounded,
                            color: Colors.white,
                            size: 48,
                          ),
                        ),
                      ),
                      Text(
                        'ID CARD',
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white.withValues(alpha: 0.95),
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 36),

                  // --- Organization Info ---
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PROUD MEMBER OF',
                        style: GoogleFonts.plusJakartaSans(
                          color: _cAccent.withValues(alpha: 0.9),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'HIMA TEKNIK INFORMATIKA',
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'UNIVERSITAS KUNINGAN',
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),

                  // --- Profile Section ---
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Avatar
                      Container(
                        width: 115,
                        height: 115,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 3.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _cAccent.withValues(alpha: 0.25),
                              blurRadius: 24,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: avatarUrl != null
                              ? Image.network(
                                  avatarUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      _AvatarPlaceholder(),
                                )
                              : _AvatarPlaceholder(),
                        ),
                      ),
                      const SizedBox(width: 24),

                      // Details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              name,
                              style: GoogleFonts.plusJakartaSans(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _ModernInfoLabel(label: 'NIM', value: nim),
                            _ModernInfoLabel(
                              label: 'DIVISI',
                              value: divisionName?.toUpperCase() ?? 'ANGGOTA',
                            ),
                            _ModernInfoLabel(
                              label: 'PRODI',
                              value: 'Teknik Informatika',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Spacer(flex: 2),

                  // --- Footer ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PASTII.',
                            style: GoogleFonts.plusJakartaSans(
                              color: _cAccent,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            'Attendance Platform',
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.white.withValues(alpha: 0.5),
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'VALID UNTIL',
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '2026',
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModernInfoLabel extends StatelessWidget {
  const _ModernInfoLabel({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label : ',
            style: GoogleFonts.plusJakartaSans(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          Expanded(
            child: Text(
              value,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white.withValues(alpha: 0.95),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        color: Colors.white.withValues(alpha: 0.1),
        child: Icon(Icons.person, size: 48, color: Colors.white.withValues(alpha: 0.5)),
      );
}

// ─── Action buttons ───────────────────────────────────────────────────────────

class _ActionButtons extends StatelessWidget {
  const _ActionButtons({required this.onSave, required this.onShare});
  final VoidCallback onSave, onShare;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: onSave,
              icon: const Icon(Icons.download_rounded, size: 18),
              label: Text(
                'Simpan',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _cMid,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onShare,
              icon: const Icon(Icons.share_rounded, size: 18),
              label: Text(
                'Bagikan',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _cMid,
                side: const BorderSide(color: _cMid, width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      );
}

// ─── Abstract pattern painter ──────────────────────────────────────────────────

class _AbstractPattern extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _cAccent.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    final path1 = Path();
    path1.moveTo(0, size.height * 0.7);
    path1.quadraticBezierTo(
      size.width * 0.4,
      size.height * 0.85,
      size.width,
      size.height * 0.65,
    );
    path1.lineTo(size.width, size.height);
    path1.lineTo(0, size.height);
    path1.close();
    canvas.drawPath(path1, paint);

    final paint2 = Paint()
      ..color = _cAccent.withValues(alpha: 0.05)
      ..style = PaintingStyle.fill;

    final path2 = Path();
    path2.moveTo(size.width, size.height * 0.25);
    path2.quadraticBezierTo(
      size.width * 0.5,
      size.height * 0.15,
      0,
      size.height * 0.35,
    );
    path2.lineTo(0, 0);
    path2.lineTo(size.width, 0);
    path2.close();
    canvas.drawPath(path2, paint2);

    // Subtle floating circles
    canvas.drawCircle(Offset(size.width * 0.15, size.height * 0.45), 50, paint2);
    canvas.drawCircle(Offset(size.width * 0.8, size.height * 0.15), 80, paint);
  }

  @override
  bool shouldRepaint(_AbstractPattern oldDelegate) => false;
}
