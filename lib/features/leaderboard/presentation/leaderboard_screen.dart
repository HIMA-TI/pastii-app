import 'package:hima_ti_uniku/core/utils/error_helper.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/theme/tech_pattern_painter.dart';
import '../data/leaderboard_service.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen>
    with SingleTickerProviderStateMixin {
  final LeaderboardService _svc = LeaderboardService();
  late AnimationController _shimmerCtrl;

  bool _loading = true;
  String? _error;
  LeaderboardResult? _result;

  @override
  void initState() {
    super.initState();
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _load();
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await _svc.loadAll();
      if (mounted) setState(() { _result = result; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = ErrorHelper.getFriendlyMessage(e); _loading = false; });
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
                _buildHeader(),
                const SizedBox(height: 12),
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
                      child: _loading
                          ? _buildSkeletonLoader()
                          : _error != null
                              ? _buildError()
                              : _buildContent(),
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

  // ── Header ─────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Padding(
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
                Text('Hall of Fame & Shame',
                    style: GoogleFonts.poppins(
                        color: Colors.white.withValues(alpha: 0.75), fontSize: 12)),
                Text('Leaderboard',
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          GestureDetector(
            onTap: _load,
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
    );
  }

  // ── Main Content ────────────────────────────────────────────────────────
  Widget _buildContent() {
    if (_result == null) return const SizedBox.shrink();
    final r = _result!;
    final full = r.fullList;

    return RefreshIndicator(
      color: AppTheme.primaryColor,
      onRefresh: _load,
      child: CustomScrollView(
        slivers: [
          // ── Section label ──────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
              child: Text('🏅 Badge Khusus',
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: const Color(0xFF1A1F36))),
            ),
          ),

          // ── Badge row (horizontal scroll) ─────────────────────────
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Row(
                children: [
                  _buildBadgeCard(
                    emoji: '👑',
                    title: 'Si Paling Rajin',
                    accentColor: const Color(0xFFFFBF00),
                    icon: Icons.emoji_events_rounded,
                    user: r.topRajin,
                    statLabel: r.topRajin == null
                        ? 'Belum ada kandidat'
                        : 'Hadir ${r.topRajin!['total_present'] ?? 0}×',
                  ),
                  const SizedBox(width: 12),
                  _buildBadgeCard(
                    emoji: '🐌',
                    title: 'Si Paling Ngaret',
                    accentColor: const Color(0xFFFF6D00),
                    icon: Icons.snooze_rounded,
                    user: r.topNgaret,
                    statLabel: r.topNgaret == null
                        ? 'Belum ada kandidat'
                        : 'Ngaret ${r.topNgaret!['total_late'] ?? 0}×',
                  ),
                  const SizedBox(width: 12),
                  _buildBadgeCard(
                    emoji: '👻',
                    title: 'Si AFK',
                    accentColor: const Color(0xFF5E35B1),
                    icon: Icons.bedtime_rounded,
                    user: r.topAFK,
                    statLabel: () {
                      if (r.topAFK == null) return 'Belum ada kandidat';
                      final rate =
                          (r.topAFK!['attendance_rate'] as num?)?.toDouble() ??
                              0;
                      return '${rate.toStringAsFixed(0)}% hadir';
                    }(),
                  ),
                ],
              ),
            ),
          ),

          // ── Ranking label ──────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
              child: Row(
                children: [
                  Text('🏆 Peringkat Kehadiran',
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: const Color(0xFF1A1F36))),
                  const Spacer(),
                  Text('${full.length} anggota',
                      style: GoogleFonts.poppins(
                          fontSize: 12, color: const Color(0xFF8F95B2))),
                ],
              ),
            ),
          ),

          // ── Top 3 Podium ───────────────────────────────────────────
          if (full.isNotEmpty)
            SliverToBoxAdapter(child: _buildPodium(full)),

          const SliverToBoxAdapter(child: SizedBox(height: 12)),

          // ── Rank 4+ list ───────────────────────────────────────────
          if (full.length > 3)
            SliverList.builder(
              itemCount: full.length - 3,
              itemBuilder: (_, i) =>
                  _buildRankRow(rank: i + 4, user: full[i + 3]),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  // ── Badge Card (clean white, accent-only) ───────────────────────────────
  Widget _buildBadgeCard({
    required String emoji,
    required String title,
    required Color accentColor,
    required IconData icon,
    required Map<String, dynamic>? user,
    required String statLabel,
  }) {
    final name = user?['user_name']?.toString() ?? '—';
    final empty = user == null;

    return Container(
      width: 162,
      height: 175,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            spreadRadius: 0,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Row: accent icon + emoji ──────────────────────────
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 18),
              ),
              const Spacer(),
              Text(emoji, style: const TextStyle(fontSize: 20)),
            ],
          ),
          const SizedBox(height: 10),

          // ── Badge title (accent color) ────────────────────────
          Text(title,
              style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                  letterSpacing: 0.2)),
          const SizedBox(height: 5),

          // ── Name ─────────────────────────────────────────────
          Text(
            empty ? 'Belum ada' : name,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: empty
                  ? const Color(0xFF8F95B2)
                  : const Color(0xFF1A1F36),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          const Spacer(),

          // ── Stat chip (accent) ────────────────────────────────
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(9),
              border:
                  Border.all(color: accentColor.withValues(alpha: 0.2), width: 1),
            ),
            child: Text(
              statLabel,
              style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: accentColor),
            ),
          ),
        ],
      ),
    );
  }

  // ── Podium (Top 3) ──────────────────────────────────────────────────────
  Widget _buildPodium(List<Map<String, dynamic>> full) {
    final entries = [
      if (full.length > 1) _PodiumEntry(full[1], 2),
      _PodiumEntry(full[0], 1),
      if (full.length > 2) _PodiumEntry(full[2], 3),
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primaryColor.withValues(alpha: 0.06), Colors.white],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: entries.map((entry) {
          final isFirst = entry.rank == 1;
          final color = _podiumColor(entry.rank);
          final name = entry.user['user_name']?.toString() ?? '-';
          final rate =
              (entry.user['attendance_rate'] as num?)?.toDouble() ?? 0;

          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (isFirst)
                  const Text('👑',
                      style: TextStyle(fontSize: 22),
                      textAlign: TextAlign.center),
                const SizedBox(height: 4),
                Container(
                  width: isFirst ? 62 : 50,
                  height: isFirst ? 62 : 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: 2.5),
                    color: color.withValues(alpha: 0.1),
                    boxShadow: [
                      BoxShadow(
                          color: color.withValues(alpha: 0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: TextStyle(
                          fontSize: isFirst ? 24 : 18,
                          fontWeight: FontWeight.bold,
                          color: color),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  name.split(' ').first,
                  style: GoogleFonts.poppins(
                      fontWeight:
                          isFirst ? FontWeight.bold : FontWeight.w600,
                      fontSize: isFirst ? 13 : 12,
                      color: const Color(0xFF1A1F36)),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text('${rate.toStringAsFixed(0)}%',
                    style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: color),
                    textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Container(
                  height: isFirst ? 80 : 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color, color.withValues(alpha: 0.7)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(10)),
                  ),
                  child: Center(
                    child: Text('#${entry.rank}',
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                            fontSize: isFirst ? 22 : 18,
                            color: Colors.white)),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Rank Row (4+) ───────────────────────────────────────────────────────
  Widget _buildRankRow(
      {required int rank, required Map<String, dynamic> user}) {
    final name = user['user_name']?.toString() ?? '-';
    final division = user['division_name']?.toString() ?? '';
    final rate = (user['attendance_rate'] as num?)?.toDouble() ?? 0;
    final present = user['total_present'] ?? 0;
    final late = user['total_late'] ?? 0;
    final color = _rateColor(rate);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text('#$rank',
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.grey[400]),
                textAlign: TextAlign.center),
          ),
          const SizedBox(width: 10),
          _miniAvatar(name, AppTheme.primaryColor, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: const Color(0xFF1A1F36)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text(division,
                    style: GoogleFonts.poppins(
                        fontSize: 11, color: const Color(0xFF8F95B2))),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: color.withValues(alpha: 0.25)),
                ),
                child: Text('${rate.toStringAsFixed(0)}%',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: color)),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.check_circle_outline_rounded,
                      size: 11, color: Colors.green[600]),
                  const SizedBox(width: 2),
                  Text('$present',
                      style: GoogleFonts.poppins(
                          fontSize: 10, color: const Color(0xFF8F95B2))),
                  const SizedBox(width: 6),
                  Icon(Icons.schedule_rounded,
                      size: 11, color: Colors.orange[600]),
                  const SizedBox(width: 2),
                  Text('$late',
                      style: GoogleFonts.poppins(
                          fontSize: 10, color: const Color(0xFF8F95B2))),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Skeleton Loader ─────────────────────────────────────────────────────
  Widget _buildSkeletonLoader() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SizedBox(height: 22),
        _skeletonLine(120, 16),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          child: Row(
            children: List.generate(
              3,
              (_) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: AnimatedBuilder(
                  animation: _shimmerCtrl,
                  builder: (context, child) => Container(
                    width: 162,
                    height: 180,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.grey[200]!,
                          Colors.grey[100]!,
                          Colors.grey[200]!,
                        ],
                        stops: [
                          max(0.0, _shimmerCtrl.value - 0.3),
                          _shimmerCtrl.value,
                          min(1.0, _shimmerCtrl.value + 0.3),
                        ],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        _skeletonLine(180, 16),
        const SizedBox(height: 14),
        for (var i = 0; i < 5; i++)
          AnimatedBuilder(
            animation: _shimmerCtrl,
            builder: (context, child) => Container(
              height: 64,
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.grey[200]!,
                    Colors.grey[100]!,
                    Colors.grey[200]!,
                  ],
                  stops: [
                    max(0.0, _shimmerCtrl.value - 0.3),
                    _shimmerCtrl.value,
                    min(1.0, _shimmerCtrl.value + 0.3),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
      ],
    );
  }

  Widget _skeletonLine(double width, double height) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(8),
        ),
      );

  // ── Error ───────────────────────────────────────────────────────────────
  Widget _buildError() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.wifi_off_rounded, size: 52, color: Colors.grey[300]),
              const SizedBox(height: 14),
              Text('Gagal memuat leaderboard',
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: const Color(0xFF1A1F36))),
              const SizedBox(height: 6),
              Text(_error ?? '',
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: Colors.grey[400]),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Coba Lagi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                ),
              ),
            ],
          ),
        ),
      );

  // ── Helpers ─────────────────────────────────────────────────────────────
  Widget _miniAvatar(String name, Color color, {double size = 36}) =>
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: TextStyle(
                fontSize: size * 0.42,
                fontWeight: FontWeight.bold,
                color: color),
          ),
        ),
      );

  Color _podiumColor(int rank) {
    if (rank == 1) return Colors.amber[700]!;
    if (rank == 2) return Colors.blueGrey[400]!;
    return Colors.brown[400]!;
  }

  Color _rateColor(double rate) =>
      rate >= 80 ? Colors.green : rate >= 60 ? Colors.orange : Colors.red;
}

class _PodiumEntry {
  final Map<String, dynamic> user;
  final int rank;
  const _PodiumEntry(this.user, this.rank);
}
