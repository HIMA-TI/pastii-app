import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import '../../auth/services/auth_service.dart';
import '../services/event_service.dart';
import '../services/division_service.dart';
import 'terms_conditions_screen.dart';
import 'settings_screen.dart';
import 'my_profile_screen.dart';
import 'id_card_screen.dart';
import 'activity_history_screen.dart';
import 'division_community_screen.dart';
import 'package:google_fonts/google_fonts.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _userName;
  String? _userEmail;
  String? _userAvatarUrl;
  String? _divisionName;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final user = EventService().currentUser;
      if (user != null) {
        // Run independently to not block the UI completely if one fails?
        // But we need to set state once.
        final divisionName = await DivisionService().getUserDivisionName();

        if (mounted) {
          setState(() {
            _userEmail = user.email;
            _userName = user.userMetadata?['full_name'] ?? user.userMetadata?['name'] ?? 'Mahasiswa HIMA';
            _userAvatarUrl = user.userMetadata?['avatar_url'] ?? user.userMetadata?['picture'];
            _divisionName = divisionName;
          });
        }
      }
    } catch (e) {
      debugPrint("Error loading profile: $e");
      // Optional: show snackbar
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _handleLogout() async {
    await AuthService().signOut();
    if (mounted) {
       Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50], // Slightly off-white background
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadUserProfile,
          color: AppTheme.primaryColor,
          child: _isLoading 
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: Column(
                    children: [
                      // --- Header Section (Avatar & Name) ---
                      const SizedBox(height: 20),
                      Stack(
                        children: [
                          Container(
                            width: 110,
                            height: 110,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 4),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                              image: DecorationImage(
                                image: _userAvatarUrl != null 
                                    ? NetworkImage(_userAvatarUrl!) 
                                    : const AssetImage('assets/images/placeholder_avatar.png') as ImageProvider, 
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: InkWell(
                              onTap: () {
                                 Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const MyProfileScreen()),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: AppTheme.primaryColor,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.edit, color: Colors.white, size: 16),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _userName ?? 'Mahasiswa',
                        style: GoogleFonts.poppins(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _divisionName != null ? 'Anggota Divisi $_divisionName' : 'Anggota HIMA TI',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 40),

                      // --- Quick Access Grid ---
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'MY ACCOUNT',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[500],
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 3, // 3 Columns
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 1.0, // Square items
                        children: [
                          _buildGridItem(
                            icon: Icons.badge_outlined,
                            label: 'ID Card',
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IDCardScreen())),
                          ),
                          _buildGridItem(
                            icon: Icons.person_outline_rounded,
                            label: 'My Profile',
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyProfileScreen())),
                          ),
                          _buildGridItem(
                            icon: Icons.history_rounded,
                            label: 'Activity',
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ActivityHistoryScreen())),
                          ),
                          _buildGridItem(
                            icon: Icons.groups_outlined,
                            label: 'Division',
                             // Note: DivisionCommunityScreen might need args or be main screen tab. 
                             // For now linking to it directly or we could link to ManageDivisions if admin.
                             // Let's link to DivisionCommunityScreen as "Community" info.
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DivisionCommunityScreen())),
                          ),
                          _buildGridItem(
                            icon: Icons.settings_outlined,
                            label: 'Settings',
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                          ),
                           _buildGridItem(
                            icon: Icons.info_outline_rounded,
                            label: 'About',
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TermsConditionsScreen())),
                          ),
                        ],
                      ),

                      const SizedBox(height: 40),

                      // --- Logout Button ---
                       SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          onPressed: _handleLogout,
                          icon: const Icon(Icons.logout_rounded, color: Colors.red),
                          label: Text(
                            'Log out',
                            style: GoogleFonts.poppins(
                              color: Colors.red,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            backgroundColor: Colors.red.withOpacity(0.05),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
            ),
        ),
      ),
    );
  }

  Widget _buildGridItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 0,
       // Use InkWell for ripple effect
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.withOpacity(0.1)),
             boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 28, color: AppTheme.primaryColor),
              const SizedBox(height: 8),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
