import 'package:hima_ti_uniku/core/utils/error_helper.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/theme/tech_pattern_painter.dart';
import '../../../../core/widgets/admin_guard.dart';
import '../services/recap_service.dart';
import 'recap_detail_screen.dart';

class RecapScreen extends StatelessWidget {
  const RecapScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      AdminGuard(child: const _RecapView());
}

class _RecapView extends StatefulWidget {
  const _RecapView();

  @override
  State<_RecapView> createState() => _RecapViewState();
}

class _RecapViewState extends State<_RecapView>
    with SingleTickerProviderStateMixin {
  final RecapService _recapService = RecapService();
  late TabController _tabController;

  bool _loadingEvent = true;
  bool _loadingDivision = true;
  bool _loadingUser = true;

  String? _errorEvent;
  String? _errorDivision;
  String? _errorUser;

  List<Map<String, dynamic>> _eventData = [];
  List<Map<String, dynamic>> _divisionData = [];
  List<Map<String, dynamic>> _userData = [];

  // Search for Anggota tab
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAll();
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.toLowerCase());
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    _loadEvent();
    _loadDivision();
    _loadUser();
  }

  Future<void> _loadEvent() async {
    setState(() { _loadingEvent = true; _errorEvent = null; });
    try {
      final data = await _recapService.getRecapPerEvent();
      if (mounted) setState(() { _eventData = data; _loadingEvent = false; });
    } catch (e) {
      if (mounted) setState(() { _errorEvent = ErrorHelper.getFriendlyMessage(e); _loadingEvent = false; });
    }
  }

  Future<void> _loadDivision() async {
    setState(() { _loadingDivision = true; _errorDivision = null; });
    try {
      final data = await _recapService.getRecapPerDivision();
      if (mounted) setState(() { _divisionData = data; _loadingDivision = false; });
    } catch (e) {
      if (mounted) setState(() { _errorDivision = ErrorHelper.getFriendlyMessage(e); _loadingDivision = false; });
    }
  }

  Future<void> _loadUser() async {
    setState(() { _loadingUser = true; _errorUser = null; });
    try {
      final data = await _recapService.getRecapPerUser();
      if (mounted) setState(() { _userData = data; _loadingUser = false; });
    } catch (e) {
      if (mounted) setState(() { _errorUser = ErrorHelper.getFriendlyMessage(e); _loadingUser = false; });
    }
  }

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
                // ── Header ────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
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
                          child: const Icon(Icons.arrow_back_ios_new_rounded,
                              color: Colors.white, size: 18),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Dashboard',
                                style: GoogleFonts.poppins(
                                    color: Colors.white.withValues(alpha: 0.75),
                                    fontSize: 12)),
                            Text('Rekap Absensi',
                                style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: _loadAll,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.refresh_rounded,
                              color: Colors.white, size: 20),
                        ),
                      ),
                    ],
                  ),
                ),

                // ── TabBar ────────────────────────────────────────────
                const SizedBox(height: 16),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicator: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    labelColor: AppTheme.primaryColor,
                    unselectedLabelColor: Colors.white.withValues(alpha: 0.8),
                    labelStyle: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold, fontSize: 13),
                    unselectedLabelStyle: GoogleFonts.poppins(fontSize: 13),
                    tabs: const [
                      Tab(text: 'Event'),
                      Tab(text: 'Divisi'),
                      Tab(text: 'Anggota'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ── Body Sheet ────────────────────────────────────────
                Expanded(
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF0F4F8),
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(28)),
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildEventTab(),
                          _buildDivisionTab(),
                          _buildUserTab(),
                        ],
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

  // ── TAB 1: Event ──────────────────────────────────────────────────────────
  Widget _buildEventTab() {
    if (_loadingEvent) return _buildLoader();
    if (_errorEvent != null) return _buildError(_errorEvent!, _loadEvent);
    if (_eventData.isEmpty) return _buildEmpty('Belum ada data event');

    return RefreshIndicator(
      color: AppTheme.primaryColor,
      onRefresh: _loadEvent,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
        itemCount: _eventData.length,
        itemBuilder: (context, i) {
          final e = _eventData[i];
          final rate = (e['attendance_rate'] as num?)?.toDouble() ?? 0;
          final present = e['total_present'] ?? 0;
          final late = e['total_late'] ?? 0;
          final excused = e['total_excused'] ?? 0;
          final total = e['total_records'] ?? 0;

          String dateStr = '';
          try {
            final d = DateTime.parse(e['event_date'].toString());
            dateStr = DateFormat('d MMM yyyy', 'id').format(d);
          } catch (_) {}

          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RecapDetailScreen(
                  type: RecapDetailType.event,
                  title: e['event_name']?.toString() ?? 'Detail Event',
                  subtitle: dateStr,
                  id: e['event_id'].toString(),
                ),
              ),
            ),
            child: _buildCard(
              margin: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.event_rounded,
                            size: 18, color: AppTheme.primaryColor),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e['event_name']?.toString() ?? '-',
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: const Color(0xFF1A1F36)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(dateStr,
                                style: GoogleFonts.poppins(
                                    fontSize: 12, color: const Color(0xFF8F95B2))),
                          ],
                        ),
                      ),
                      _rateBadge(rate),
                      const SizedBox(width: 6),
                      Icon(Icons.chevron_right_rounded,
                          color: Colors.grey[350], size: 20),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _attendanceBar(rate),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _statChip('Hadir', present, Colors.green),
                      const SizedBox(width: 6),
                      _statChip('Telat', late, Colors.orange),
                      const SizedBox(width: 6),
                      _statChip('Izin', excused, Colors.blue),
                      const Spacer(),
                      Text('$total peserta',
                          style: GoogleFonts.poppins(
                              fontSize: 11, color: const Color(0xFF8F95B2))),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── TAB 2: Division ───────────────────────────────────────────────────────
  Widget _buildDivisionTab() {
    if (_loadingDivision) return _buildLoader();
    if (_errorDivision != null) return _buildError(_errorDivision!, _loadDivision);
    if (_divisionData.isEmpty) return _buildEmpty('Belum ada data divisi');

    return RefreshIndicator(
      color: AppTheme.primaryColor,
      onRefresh: _loadDivision,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
        itemCount: _divisionData.length,
        itemBuilder: (context, i) {
          final d = _divisionData[i];
          final rate = (d['attendance_rate'] as num?)?.toDouble() ?? 0;
          final members = d['total_members'] ?? 0;
          final present = d['total_present'] ?? 0;
          final late = d['total_late'] ?? 0;
          final excused = d['total_excused'] ?? 0;

          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RecapDetailScreen(
                  type: RecapDetailType.division,
                  title: d['division_name']?.toString() ?? 'Detail Divisi',
                  subtitle: '$members anggota',
                  id: d['division_id'].toString(),
                ),
              ),
            ),
            child: _buildCard(
              margin: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: Colors.deepPurple.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.groups_rounded,
                            size: 18, color: Colors.deepPurple),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d['division_name']?.toString() ?? '-',
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: const Color(0xFF1A1F36)),
                            ),
                            Text('$members anggota',
                                style: GoogleFonts.poppins(
                                    fontSize: 12, color: const Color(0xFF8F95B2))),
                          ],
                        ),
                      ),
                      _rateBadge(rate),
                      const SizedBox(width: 6),
                      Icon(Icons.chevron_right_rounded,
                          color: Colors.grey[350], size: 20),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _attendanceBar(rate),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _statChip('Hadir', present, Colors.green),
                      const SizedBox(width: 6),
                      _statChip('Telat', late, Colors.orange),
                      const SizedBox(width: 6),
                      _statChip('Izin', excused, Colors.blue),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── TAB 3: User (with search) ─────────────────────────────────────────────
  Widget _buildUserTab() {
    if (_loadingUser) return _buildLoader();
    if (_errorUser != null) return _buildError(_errorUser!, _loadUser);
    if (_userData.isEmpty) return _buildEmpty('Belum ada data anggota');

    final filtered = _searchQuery.isEmpty
        ? _userData
        : _userData.where((u) {
            final name = u['user_name']?.toString().toLowerCase() ?? '';
            final division = u['division_name']?.toString().toLowerCase() ?? '';
            return name.contains(_searchQuery) || division.contains(_searchQuery);
          }).toList();

    return Column(
      children: [
        // ── Search bar ─────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              style: GoogleFonts.poppins(fontSize: 14, color: const Color(0xFF1A1F36)),
              decoration: InputDecoration(
                hintText: 'Cari nama atau divisi...',
                hintStyle: GoogleFonts.poppins(
                    fontSize: 13, color: const Color(0xFF8F95B2)),
                prefixIcon: Icon(Icons.search_rounded,
                    color: AppTheme.primaryColor, size: 22),
                suffixIcon: _searchQuery.isNotEmpty
                    ? GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          FocusScope.of(context).unfocus();
                        },
                        child: Icon(Icons.close_rounded,
                            color: Colors.grey[400], size: 20),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
              ),
            ),
          ),
        ),

        // ── Result count ───────────────────────────────────────────
        if (_searchQuery.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Row(
              children: [
                Text(
                  '${filtered.length} anggota ditemukan',
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: const Color(0xFF8F95B2)),
                ),
              ],
            ),
          ),

        // ── List ───────────────────────────────────────────────────
        Expanded(
          child: filtered.isEmpty
              ? _buildEmpty('Tidak ada hasil untuk "$_searchQuery"')
              : RefreshIndicator(
                  color: AppTheme.primaryColor,
                  onRefresh: _loadUser,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
                    itemCount: filtered.length,
                    itemBuilder: (context, i) {
                      final u = filtered[i];
                      // Use original index for rank color when not searching
                      final rankIdx = _searchQuery.isEmpty
                          ? i
                          : _userData.indexOf(u);
                      final rate =
                          (u['attendance_rate'] as num?)?.toDouble() ?? 0;
                      final present = u['total_present'] ?? 0;
                      final late = u['total_late'] ?? 0;
                      final excused = u['total_excused'] ?? 0;

                      return GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RecapDetailScreen(
                              type: RecapDetailType.user,
                              title: u['user_name']?.toString() ?? 'Detail Anggota',
                              subtitle: u['division_name']?.toString() ?? 'Tanpa Divisi',
                              id: u['user_id'].toString(),
                            ),
                          ),
                        ),
                        child: _buildCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              // Rank/number badge
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: _rankColor(rankIdx).withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text('${rankIdx + 1}',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: _rankColor(rankIdx))),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      u['user_name']?.toString() ?? '-',
                                      style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: const Color(0xFF1A1F36)),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      u['division_name']?.toString() ?? 'Tanpa Divisi',
                                      style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          color: const Color(0xFF8F95B2)),
                                    ),
                                    const SizedBox(height: 6),
                                    _attendanceBar(rate, compact: true),
                                    const SizedBox(height: 5),
                                    Row(
                                      children: [
                                        _miniStat(Icons.check_circle_outline_rounded,
                                            present, Colors.green),
                                        const SizedBox(width: 10),
                                        _miniStat(Icons.schedule_rounded,
                                            late, Colors.orange),
                                        const SizedBox(width: 10),
                                        _miniStat(Icons.assignment_outlined,
                                            excused, Colors.blue),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              _rateBadge(rate),
                              const SizedBox(width: 4),
                              Icon(Icons.chevron_right_rounded,
                                  color: Colors.grey[350], size: 20),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  // ── Shared Widgets ────────────────────────────────────────────────────────
  Widget _buildCard({required Widget child, EdgeInsets? margin}) {
    return Container(
      margin: margin,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: child,
    );
  }

  Widget _attendanceBar(double rate, {bool compact = false}) {
    final color = rate >= 80
        ? Colors.green
        : rate >= 60
            ? Colors.orange
            : Colors.red;

    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(
        value: (rate / 100).clamp(0.0, 1.0),
        backgroundColor: Colors.grey[100],
        valueColor: AlwaysStoppedAnimation<Color>(color),
        minHeight: compact ? 5 : 7,
      ),
    );
  }

  Widget _rateBadge(double rate) {
    final color = rate >= 80
        ? Colors.green
        : rate >= 60
            ? Colors.orange
            : Colors.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text('${rate.toStringAsFixed(0)}%',
          style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold, fontSize: 12, color: color)),
    );
  }

  Widget _statChip(String label, int value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text('$label $value',
          style: GoogleFonts.poppins(
              fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    );
  }

  Widget _miniStat(IconData icon, int value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 3),
        Text('$value',
            style: GoogleFonts.poppins(
                fontSize: 11,
                color: const Color(0xFF8F95B2),
                fontWeight: FontWeight.w500)),
      ],
    );
  }

  Color _rankColor(int index) {
    if (index == 0) return Colors.amber[700]!;
    if (index == 1) return Colors.blueGrey[400]!;
    if (index == 2) return Colors.brown[400]!;
    return AppTheme.primaryColor;
  }

  Widget _buildLoader() => const Center(
      child: CircularProgressIndicator(color: AppTheme.primaryColor));

  Widget _buildEmpty(String msg) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 52, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text(msg,
                style: GoogleFonts.poppins(
                    color: Colors.grey[400], fontSize: 13),
                textAlign: TextAlign.center),
          ],
        ),
      );

  Widget _buildError(String error, VoidCallback retry) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.wifi_off_rounded, size: 48, color: Colors.grey[300]),
              const SizedBox(height: 12),
              Text('Gagal memuat data',
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: const Color(0xFF1A1F36))),
              const SizedBox(height: 6),
              Text(error,
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: const Color(0xFF8F95B2)),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: retry,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Coba Lagi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
}
