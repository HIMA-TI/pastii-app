import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import '../services/division_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'division_members_screen.dart';
import 'widgets/division_chat_section.dart';

class DivisionCommunityScreen extends StatefulWidget {
  const DivisionCommunityScreen({super.key});

  @override
  State<DivisionCommunityScreen> createState() => _DivisionCommunityScreenState();
}

class _DivisionCommunityScreenState extends State<DivisionCommunityScreen> with SingleTickerProviderStateMixin {
  String? _divisionName;
  int? _divisionId;
  List<Map<String, dynamic>> _members = [];
  bool _isLoading = true;
  final DivisionService _divisionService = DivisionService();
  late TabController _tabController;
  final _supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchDivisionInfo();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchDivisionInfo() async {
    final name = await _divisionService.getUserDivisionName();
    final divisionId = await _divisionService.getUserDivision();
    
    if (divisionId != null) {
      final members = await _divisionService.getDivisionMembers(divisionId);
      
      if (mounted) {
        setState(() {
          _divisionName = name;
          _divisionId = divisionId;
          _members = members;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_divisionName == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Komunitas Divisi")),
        body: const Center(child: Text('Kamu belum masuk divisi manapun.')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(_divisionName!, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black87),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppTheme.primaryColor,
          tabs: const [
            Tab(text: 'Diskusi / Chat', icon: Icon(Icons.chat_bubble_outline)),
            Tab(text: 'Info & Anggota', icon: Icon(Icons.info_outline)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // --- Tab 1: Chat Forum ---
          DivisionChatSection(
            divisionId: _divisionId!,
            divisionName: _divisionName!,
          ),

          // --- Tab 2: Valid Info & Members ---
          CustomScrollView(
            slivers: [
               SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionHeader('Pengumuman'),
                      const SizedBox(height: 12),
                      _buildAnnouncementCard(
                        'Selamat Datang!',
                        'Selamat datang di forum diskusi $_divisionName. Gunakan wadah ini untuk koordinasi.',
                        'Admin',
                      ),
                       const SizedBox(height: 24),
                      _buildSectionHeader(
                        'Anggota Divisi (${_members.length})',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DivisionMembersScreen(
                                divisionName: _divisionName ?? 'Divisi',
                                members: _members,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      
                       _members.isEmpty 
                        ? const Center(child: Text("Belum ada anggota lain.", style: TextStyle(color: Colors.grey)))
                        : GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              childAspectRatio: 0.8,
                            ),
                            itemCount: _members.length,
                            itemBuilder: (context, index) {
                              final member = _members[index];
                              return Column(
                                children: [
                                  CircleAvatar(
                                    radius: 24,
                                    backgroundImage: member['avatar_url'] != null 
                                       ? NetworkImage(member['avatar_url']) 
                                       : const AssetImage('assets/images/placeholder_avatar.png') as ImageProvider,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    member['full_name'] ?? 'Member',
                                    style: const TextStyle(fontSize: 10),
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              );
                            },
                          ),
                    ],
                  ),
                ),
               ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, {VoidCallback? onTap}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title, 
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        if (onTap != null)
          InkWell(
            onTap: onTap,
            child: Text(
              'Lihat Semua',
              style: TextStyle(fontSize: 12, color: AppTheme.primaryColor, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }

  Widget _buildAnnouncementCard(String title, String content, String time) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1), // Light Yellow for warning/info
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFECB3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.campaign_rounded, color: Colors.orange, size: 20),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87)),
            ],
          ),
          const SizedBox(height: 8),
          Text(content, style: TextStyle(color: Colors.black87.withOpacity(0.8), fontSize: 13, height: 1.4)),
        ],
      ),
    );
  }
}

