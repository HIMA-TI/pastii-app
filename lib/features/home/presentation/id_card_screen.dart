import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import '../services/event_service.dart';
import '../services/division_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class IDCardScreen extends StatefulWidget {
  const IDCardScreen({super.key});

  @override
  State<IDCardScreen> createState() => _IDCardScreenState();
}

class _IDCardScreenState extends State<IDCardScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _userData;
  String? _divisionName;
  final ScreenshotController _screenshotController = ScreenshotController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = EventService().currentUser;
    if (user != null) {
      final division = await DivisionService().getUserDivisionName();
      
      setState(() {
        _userData = {
          'name': user.userMetadata?['full_name'] ?? user.userMetadata?['name'] ?? 'Mahasiswa',
          'email': user.email,
          'avatar_url': user.userMetadata?['avatar_url'] ?? user.userMetadata?['picture'],
          // Extract NIM from email if possible (202x081...)
          'nim': _extractNim(user.email),
          'angkatan': _extractAngkatan(user.email),
        };
        _divisionName = division;
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  String _extractNim(String? email) {
    if (email == null) return '-';
    // Simple regex for NIM pattern if available, or just split
    final parts = email.split('@');
    if (parts.isNotEmpty && RegExp(r'^\d+$').hasMatch(parts[0])) {
      return parts[0];
    }
    return '-'; // Return placeholder if not a standard NIM email
  }

  String _extractAngkatan(String? email) {
    if (email == null) return '-';
    if (email.startsWith('2024')) return '2024';
    if (email.startsWith('2025')) return '2025';
    return '-';
  }

  Future<void> _captureAndSave() async {
    try {
      // Check permission via Gal (handles it gracefully on most platforms)
      if (!await Gal.hasAccess()) {
        await Gal.requestAccess();
      }

      final image = await _screenshotController.capture();
      if (image == null) return;

      // Save to gallery
      await Gal.putImageBytes(image, name: "hima_id_card_${_userData?['nim']}");
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Berhasil disimpan ke Galeri! ✅'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _captureAndShare() async {
    try {
      final image = await _screenshotController.capture();
      if (image == null) return;

      final directory = await getTemporaryDirectory();
      final imagePath = await File('${directory.path}/id_card.png').create();
      await imagePath.writeAsBytes(image);

      await Share.shareXFiles([XFile(imagePath.path)], text: 'Kartu Anggota HIMA TI Saya 🆔');
    } catch (e) {
       if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal membagikan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('ID Card', style: TextStyle(color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black87),
        centerTitle: true,
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // ID Card Container (Wrapped in Screenshot)
                  Screenshot(
                    controller: _screenshotController,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          // Photo
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppTheme.primaryColor, width: 3),
                              image: DecorationImage(
                                image: _userData?['avatar_url'] != null
                                    ? NetworkImage(_userData!['avatar_url'])
                                    : const AssetImage('assets/images/placeholder_avatar.png') as ImageProvider,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          
                          // Name
                          Text(
                            _userData?['name'] ?? 'User Name',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Role
                          Text(
                            _divisionName != null ? 'Anggota $_divisionName' : 'Anggota HIMA TI',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                          
                          const SizedBox(height: 32),
                          const Divider(),
                          const SizedBox(height: 32),
                          
                          // Details
                          _buildDetailRow('NIM', _userData?['nim'] ?? '-'),
                          _buildDetailRow('Angkatan', _userData?['angkatan'] ?? '-'),
                          _buildDetailRow('Prodi', 'Teknik Informatika'),
                          _buildDetailRow('Email', _userData?['email'] ?? '-'),
                          
                          const SizedBox(height: 40),
                          
                          // Logo at bottom
                          Image.asset(
                            'assets/icons/logo.png', // Assuming this exists
                            height: 40,
                            errorBuilder: (c,o,s) => const Icon(Icons.school, size: 40, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _captureAndSave,
                          icon: const Icon(Icons.download_rounded),
                          label: const Text('Download'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isLoading ? null : _captureAndShare,
                          icon: const Icon(Icons.share_rounded),
                          label: const Text('Share'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.primaryColor,
                            side: const BorderSide(color: AppTheme.primaryColor),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.black87,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
