import 'package:hima_ti_uniku/core/utils/error_helper.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/theme.dart';
import '../services/recap_service.dart';

enum RecapDetailType { event, division, user }

class RecapDetailScreen extends StatefulWidget {
  final RecapDetailType type;
  final String title;
  final String subtitle;

  /// For event detail: eventId (int as String).
  /// For division detail: divisionId (uuid String).
  /// For user detail: userId (uuid String).
  final String id;

  const RecapDetailScreen({
    super.key,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.id,
  });

  @override
  State<RecapDetailScreen> createState() => _RecapDetailScreenState();
}

class _RecapDetailScreenState extends State<RecapDetailScreen> {
  final RecapService _svc = RecapService();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _data = [];

  String _filter = 'ALL';

  // Search for division detail
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _load();
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      List<Map<String, dynamic>> data;
      switch (widget.type) {
        case RecapDetailType.event:
          data = await _svc.getEventAttendanceDetail(int.parse(widget.id));
          break;
        case RecapDetailType.division:
          data = await _svc.getDivisionMemberDetail(int.parse(widget.id));
          break;
        case RecapDetailType.user:
          data = await _svc.getUserEventHistory(widget.id);
          break;
      }
      if (mounted) setState(() { _data = data; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = ErrorHelper.getFriendlyMessage(e); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 18),
        ),
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title,
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.white),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            Text(widget.subtitle,
                style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.75))),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0),
          child: Container(height: 0),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : _error != null
              ? _buildError()
              : _data.isEmpty
                  ? _buildEmpty()
                  : _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (widget.type) {
      case RecapDetailType.event:
        return _buildEventDetail();
      case RecapDetailType.division:
        return _buildDivisionDetail();
      case RecapDetailType.user:
        return _buildUserDetail();
    }
  }

  // ── EVENT DETAIL ─────────────────────────────────────────────────────────
  Widget _buildEventDetail() {
    final statuses = ['ALL', 'PRESENT', 'LATE', 'PERMIT', 'ABSENT'];
    final filtered = _filter == 'ALL'
        ? _data
        : _data.where((e) => e['status'] == _filter).toList();

    final counts = {
      'PRESENT': _data.where((e) => e['status'] == 'PRESENT').length,
      'LATE': _data.where((e) => e['status'] == 'LATE').length,
      'PERMIT': _data.where((e) => e['status'] == 'PERMIT').length,
      'ABSENT': _data.where((e) => e['status'] == 'ABSENT').length,
    };

    return Column(
      children: [
        // ── Summary filter chips ──────────────────────────────────
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: statuses.map((s) {
                final isActive = _filter == s;
                final count = s == 'ALL' ? _data.length : (counts[s] ?? 0);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _filter = s),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: isActive
                            ? _statusColor(s)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: isActive
                              ? _statusColor(s)
                              : Colors.grey[200]!,
                          width: isActive ? 1.5 : 1,
                        ),
                        boxShadow: isActive
                            ? [
                                BoxShadow(
                                    color: _statusColor(s).withValues(alpha: 0.25),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3))
                              ]
                            : [],
                      ),
                      child: Text(
                        '${_statusLabel(s)} $count',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isActive ? Colors.white : Colors.grey[600],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        // ── Divider ───────────────────────────────────────────────
        Container(height: 1, color: Colors.grey[100]),

        // ── List ─────────────────────────────────────────────────
        Expanded(
          child: filtered.isEmpty
              ? _buildEmpty()
              : RefreshIndicator(
                  color: AppTheme.primaryColor,
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final m = filtered[i];
                      final status = m['status'] as String;
                      final checkIn = m['check_in_time'];
                      String timeStr = '';
                      if (checkIn != null) {
                        try {
                          timeStr = DateFormat('HH:mm')
                              .format(DateTime.parse(checkIn.toString()).toLocal());
                        } catch (_) {}
                      }
                      return _memberRow(
                        name: m['user_name'] as String,
                        sub: m['division_name'] as String? ?? '',
                        status: status,
                        trailing: status == 'ABSENT'
                            ? 'Tidak hadir'
                            : timeStr.isNotEmpty
                                ? 'Check-in $timeStr'
                                : '',
                        notes: m['notes'] as String?,
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  // ── DIVISION DETAIL ───────────────────────────────────────────────────────
  Widget _buildDivisionDetail() {
    final filtered = _searchQuery.isEmpty
        ? _data
        : _data.where((u) {
            final name = u['user_name']?.toString().toLowerCase() ?? '';
            return name.contains(_searchQuery);
          }).toList();

    return Column(
      children: [
        // ── Search bar ────────────────────────────────────────────
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: TextField(
            controller: _searchController,
            style: GoogleFonts.poppins(
                fontSize: 13, color: const Color(0xFF1A1F36)),
            decoration: InputDecoration(
              hintText: 'Cari anggota...',
              hintStyle: GoogleFonts.poppins(
                  fontSize: 13, color: const Color(0xFF8F95B2)),
              prefixIcon: Icon(Icons.search_rounded,
                  color: AppTheme.primaryColor, size: 20),
              suffixIcon: _searchQuery.isNotEmpty
                  ? GestureDetector(
                      onTap: () => _searchController.clear(),
                      child:
                          Icon(Icons.close_rounded, color: Colors.grey[400], size: 18),
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF0F4F8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ),

        Container(height: 1, color: Colors.grey[100]),

        Expanded(
          child: filtered.isEmpty
              ? _buildEmpty()
              : RefreshIndicator(
                  color: AppTheme.primaryColor,
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final u = filtered[i];
                      final realIdx = _data.indexOf(u);
                      final rate =
                          (u['attendance_rate'] as num?)?.toDouble() ?? 0;
                      final present = u['total_present'] ?? 0;
                      final late = u['total_late'] ?? 0;
                      final excused = u['total_excused'] ?? 0;
                      final total = u['total_records'] ?? 0;

                      return _buildCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Rank badge
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: _rankColor(realIdx).withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text('${realIdx + 1}',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: _rankColor(realIdx))),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(u['user_name'] as String,
                                      style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: const Color(0xFF1A1F36)),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: (rate / 100).clamp(0.0, 1.0),
                                      backgroundColor: Colors.grey[100],
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                          _rateColor(rate)),
                                      minHeight: 6,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(children: [
                                    _miniChip(Icons.check_circle_outline_rounded,
                                        '$present', Colors.green),
                                    const SizedBox(width: 6),
                                    _miniChip(Icons.schedule_rounded,
                                        '$late', Colors.orange),
                                    const SizedBox(width: 6),
                                    _miniChip(Icons.assignment_outlined,
                                        '$excused', Colors.blue),
                                    const Spacer(),
                                    Text('$total kegiatan',
                                        style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            color: const Color(0xFF8F95B2))),
                                  ]),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            _rateBadge(rate),
                          ],
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  // ── USER DETAIL ───────────────────────────────────────────────────────────
  Widget _buildUserDetail() {
    // Summary stats
    final totalEvents = _data.length;
    final totalPresent = _data.where((e) => e['status'] == 'PRESENT').length;
    final totalLate = _data.where((e) => e['status'] == 'LATE').length;
    final totalPermit = _data.where((e) => e['status'] == 'PERMIT').length;
    final totalAbsent = _data.where((e) => e['status'] == 'ABSENT').length;
    final attendRate = totalEvents > 0
        ? ((totalPresent + totalLate) / totalEvents * 100)
        : 0.0;

    return Column(
      children: [
        // ── Summary card ──────────────────────────────────────────
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Ringkasan Kehadiran',
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: const Color(0xFF1A1F36))),
                  ),
                  _rateBadge(attendRate.toDouble()),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (attendRate / 100).clamp(0.0, 1.0),
                  backgroundColor: Colors.grey[100],
                  valueColor: AlwaysStoppedAnimation<Color>(
                      _rateColor(attendRate.toDouble())),
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _summaryChip('Hadir', totalPresent, Colors.green),
                  const SizedBox(width: 6),
                  _summaryChip('Telat', totalLate, Colors.orange),
                  const SizedBox(width: 6),
                  _summaryChip('Izin', totalPermit, Colors.blue),
                  const SizedBox(width: 6),
                  _summaryChip('Absen', totalAbsent, Colors.red),
                ],
              ),
            ],
          ),
        ),
        Container(height: 1, color: Colors.grey[100]),

        // ── History list ──────────────────────────────────────────
        Expanded(
          child: RefreshIndicator(
            color: AppTheme.primaryColor,
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
              itemCount: _data.length,
              itemBuilder: (_, i) {
                final e = _data[i];
                final status = e['status'] as String;
                final checkIn = e['check_in_time'];
                String timeStr = '';
                if (checkIn != null) {
                  try {
                    timeStr = DateFormat('HH:mm')
                        .format(DateTime.parse(checkIn.toString()).toLocal());
                  } catch (_) {}
                }

                String dateStr = '';
                try {
                  final d = DateTime.parse(e['event_date'].toString());
                  dateStr = DateFormat('d MMM yyyy', 'id').format(d);
                } catch (_) {}

                return _memberRow(
                  name: e['event_name'] as String,
                  sub: dateStr,
                  status: status,
                  trailing: status == 'ABSENT'
                      ? 'Tidak hadir'
                      : timeStr.isNotEmpty
                          ? 'Check-in $timeStr'
                          : '',
                  notes: e['notes'] as String?,
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // ── Shared Widgets ────────────────────────────────────────────────────────
  Widget _memberRow({
    required String name,
    required String sub,
    required String status,
    String trailing = '',
    String? notes,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          // Status icon circle
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _statusColor(status).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(_statusIcon(status),
                  color: _statusColor(status), size: 20),
            ),
          ),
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
                Text(sub,
                    style: GoogleFonts.poppins(
                        fontSize: 11, color: const Color(0xFF8F95B2))),
                if (notes != null && notes.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(Icons.notes_rounded,
                          size: 11, color: Colors.grey[400]),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(notes,
                            style: GoogleFonts.poppins(
                                fontSize: 11, color: Colors.grey[400]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _statusBadge(status),
              if (trailing.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(trailing,
                    style: GoogleFonts.poppins(
                        fontSize: 10, color: const Color(0xFF8F95B2))),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: _statusColor(status).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _statusColor(status).withValues(alpha: 0.25)),
      ),
      child: Text(
        _statusLabel(status),
        style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: _statusColor(status)),
      ),
    );
  }

  Widget _summaryChip(String label, int value, Color color) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$value',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: color)),
              Text(label,
                  style: GoogleFonts.poppins(
                      fontSize: 10, color: color.withValues(alpha: 0.8))),
            ],
          ),
        ),
      );

  Widget _buildCard({required Widget child, EdgeInsets? margin}) =>
      Container(
        margin: margin,
        padding: const EdgeInsets.all(14),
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
        child: child,
      );

  Widget _miniChip(IconData icon, String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 3),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    color: color,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _rateBadge(double rate) {
    final color = _rateColor(rate);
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

  Widget _buildError() => Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.wifi_off_rounded, size: 48, color: Colors.grey[300]),
          const SizedBox(height: 12),
          Text('Gagal memuat data',
              style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: const Color(0xFF1A1F36))),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Coba Lagi'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ]),
      );

  Widget _buildEmpty() => Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.search_off_rounded, size: 52, color: Colors.grey[300]),
          const SizedBox(height: 12),
          Text('Belum ada data',
              style: GoogleFonts.poppins(
                  color: Colors.grey[400], fontSize: 13)),
        ]),
      );

  // ── Helpers ───────────────────────────────────────────────────────────────
  Color _statusColor(String status) {
    switch (status) {
      case 'PRESENT': return Colors.green;
      case 'LATE':    return Colors.orange;
      case 'PERMIT':  return Colors.blue;
      case 'ABSENT':  return Colors.red;
      default:        return Colors.grey;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'PRESENT': return Icons.check_circle_rounded;
      case 'LATE':    return Icons.schedule_rounded;
      case 'PERMIT':  return Icons.assignment_rounded;
      case 'ABSENT':  return Icons.cancel_rounded;
      default:        return Icons.help_outline_rounded;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'PRESENT': return 'Tepat Waktu';
      case 'LATE':    return 'Telat';
      case 'PERMIT':  return 'Izin/Sakit';
      case 'ABSENT':  return 'Tidak Hadir';
      case 'ALL':     return 'Semua';
      default:        return status;
    }
  }

  Color _rateColor(double rate) =>
      rate >= 80 ? Colors.green : rate >= 60 ? Colors.orange : Colors.red;

  Color _rankColor(int i) {
    if (i == 0) return Colors.amber[700]!;
    if (i == 1) return Colors.blueGrey[400]!;
    if (i == 2) return Colors.brown[400]!;
    return AppTheme.primaryColor;
  }
}
