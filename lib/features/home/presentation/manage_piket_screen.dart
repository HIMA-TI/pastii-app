import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/admin_guard.dart';

class ManagePiketScreen extends StatelessWidget {
  const ManagePiketScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      AdminGuard(child: const _ManagePiketView());
}

// ─── Main View ───────────────────────────────────────────────────────────────

class _ManagePiketView extends StatefulWidget {
  const _ManagePiketView();

  @override
  State<_ManagePiketView> createState() => _ManagePiketViewState();
}

class _ManagePiketViewState extends State<_ManagePiketView> {
  final _supabase = Supabase.instance.client;

  bool _isLoading = true;
  List<Map<String, dynamic>> _schedules = [];
  List<Map<String, dynamic>> _divisions = [];

  // Selected month/year filter (defaults to current month)
  late DateTime _selectedMonth;

  @override
  void initState() {
    super.initState();
    _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final start = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
      final end = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0);

      final results = await Future.wait([
        _supabase
            .from('piket_schedules')
            .select('id, division_id, date, created_at, divisions(id, name)')
            .gte('date', start.toIso8601String().split('T')[0])
            .lte('date', end.toIso8601String().split('T')[0])
            .order('date'),
        _supabase.from('divisions').select('id, name').order('name'),
      ]);

      if (mounted) {
        setState(() {
          _schedules =
              (results[0] as List).map((e) => Map<String, dynamic>.from(e)).toList();
          _divisions =
              (results[1] as List).map((e) => Map<String, dynamic>.from(e)).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error memuat data: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteSchedule(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Jadwal?', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Jadwal piket ini akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _supabase.from('piket_schedules').delete().eq('id', id);
        _loadData();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal hapus: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _showAddEditDialog({Map<String, dynamic>? existing}) async {
    if (_divisions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada divisi terdaftar.')),
      );
      return;
    }

    Map<String, dynamic>? selectedDivision = existing != null
        ? _divisions.firstWhere(
            (d) => d['id'].toString() == existing['division_id'].toString(),
            orElse: () => _divisions.first,
          )
        : null;

    DateTime selectedDate = existing != null
        ? DateTime.parse(existing['date'])
        : DateTime(_selectedMonth.year, _selectedMonth.month, 1);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _PiketFormSheet(
        divisions: _divisions,
        initialDivision: selectedDivision,
        initialDate: selectedDate,
        isEditing: existing != null,
        onSave: (divisionId, date) async {
          final dateStr = date.toIso8601String().split('T')[0];
          try {
            if (existing != null) {
              await _supabase.from('piket_schedules').update({
                'division_id': divisionId,
                'date': dateStr,
              }).eq('id', existing['id']);
            } else {
              await _supabase.from('piket_schedules').insert({
                'division_id': divisionId,
                'date': dateStr,
              });
            }
            if (ctx.mounted) Navigator.pop(ctx);
            _loadData();
          } catch (e) {
            if (ctx.mounted) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                SnackBar(
                  content: Text(e.toString().contains('duplicate') ||
                          e.toString().contains('unique')
                      ? 'Divisi ini sudah punya jadwal di tanggal tersebut!'
                      : 'Error: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
      ),
    );
  }

  Future<void> _prevMonth() async {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    });
    await _loadData();
  }

  Future<void> _nextMonth() async {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    });
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Kelola Piket',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black87),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(),
        backgroundColor: AppTheme.primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // ── Month Selector ──────────────────────────────────────────
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: _prevMonth,
                  icon: const Icon(Icons.chevron_left_rounded),
                  color: Colors.black87,
                ),
                Text(
                  DateFormat('MMMM yyyy').format(_selectedMonth),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: Colors.black87,
                  ),
                ),
                IconButton(
                  onPressed: _nextMonth,
                  icon: const Icon(Icons.chevron_right_rounded),
                  color: Colors.black87,
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // ── Schedule List ───────────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppTheme.primaryColor))
                : _schedules.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        color: AppTheme.primaryColor,
                        onRefresh: _loadData,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _schedules.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 10),
                          itemBuilder: (context, index) =>
                              _buildScheduleCard(_schedules[index]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cleaning_services_rounded, size: 56, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'Belum ada jadwal piket\n${DateFormat('MMMM yyyy').format(_selectedMonth)}',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[500], fontSize: 15, height: 1.6),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => _showAddEditDialog(),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Tambah Jadwal'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleCard(Map<String, dynamic> schedule) {
    final date = DateTime.parse(schedule['date']);
    final divisionName =
        schedule['divisions']?['name']?.toString() ?? 'Divisi';
    final isToday = _isSameDay(date, DateTime.now());
    final isPast = date.isBefore(DateTime.now()) && !isToday;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isToday
              ? AppTheme.primaryColor.withValues(alpha: 0.4)
              : Colors.grey[200]!,
        ),
      ),
      color: isToday ? AppTheme.primaryColor.withValues(alpha: 0.04) : Colors.white,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        isThreeLine: true,
        leading: Container(
          width: 50,
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: isToday
                ? AppTheme.primaryColor
                : isPast
                    ? Colors.grey[200]
                    : AppTheme.primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                DateFormat('d').format(date),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: isToday
                      ? Colors.white
                      : isPast
                          ? Colors.grey[500]
                          : AppTheme.primaryColor,
                ),
              ),
              Text(
                DateFormat('MMM').format(date),
                style: TextStyle(
                  fontSize: 10,
                  color: isToday
                      ? Colors.white.withValues(alpha: 0.85)
                      : isPast
                          ? Colors.grey[400]
                          : AppTheme.primaryColor,
                ),
              ),
            ],
          ),
        ),
        title: Text(
          'Divisi $divisionName',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: isPast ? Colors.grey[600] : Colors.black87,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 3),
            Text(
              DateFormat('EEEE', 'id').format(date),
              style: TextStyle(color: Colors.grey[500], fontSize: 13),
            ),
            if (isToday)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Hari ini',
                    style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Colors.grey),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          onSelected: (value) {
            if (value == 'edit') _showAddEditDialog(existing: schedule);
            if (value == 'delete') _deleteSchedule(schedule['id'] as String);
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'edit',
              child: Row(children: [
                Icon(Icons.edit_outlined, size: 18),
                SizedBox(width: 10),
                Text('Edit'),
              ]),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(children: [
                Icon(Icons.delete_outline_rounded, size: 18, color: Colors.red),
                SizedBox(width: 10),
                Text('Hapus', style: TextStyle(color: Colors.red)),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

// ─── Form Bottom Sheet ────────────────────────────────────────────────────────

class _PiketFormSheet extends StatefulWidget {
  final List<Map<String, dynamic>> divisions;
  final Map<String, dynamic>? initialDivision;
  final DateTime initialDate;
  final bool isEditing;
  final Future<void> Function(int divisionId, DateTime date) onSave;

  const _PiketFormSheet({
    required this.divisions,
    required this.initialDivision,
    required this.initialDate,
    required this.isEditing,
    required this.onSave,
  });

  @override
  State<_PiketFormSheet> createState() => _PiketFormSheetState();
}

class _PiketFormSheetState extends State<_PiketFormSheet> {
  late Map<String, dynamic>? _selectedDivision;
  late DateTime _selectedDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedDivision = widget.initialDivision ?? widget.divisions.first;
    _selectedDate = widget.initialDate;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030, 12, 31),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.light(primary: AppTheme.primaryColor),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottomPadding),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          Text(
            widget.isEditing ? 'Edit Jadwal Piket' : 'Tambah Jadwal Piket',
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87),
          ),
          const SizedBox(height: 20),

          // ── Division Dropdown ──────────────────────────────────────
          const Text('Divisi',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black54)),
          const SizedBox(height: 8),
          DropdownButtonFormField<Map<String, dynamic>>(
            initialValue: _selectedDivision,
            items: widget.divisions.map((d) {
              return DropdownMenuItem(
                value: d,
                child: Text(d['name'].toString()),
              );
            }).toList(),
            onChanged: (val) => setState(() => _selectedDivision = val),
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.primaryColor, width: 1.5),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
          ),
          const SizedBox(height: 16),

          // ── Date Picker ────────────────────────────────────────────
          const Text('Tanggal',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black54)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _pickDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today_rounded,
                      size: 18, color: AppTheme.primaryColor),
                  const SizedBox(width: 10),
                  Text(
                    DateFormat('EEEE, d MMMM yyyy', 'id').format(_selectedDate),
                    style: const TextStyle(fontSize: 15, color: Colors.black87),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),

          // ── Save Button ────────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving || _selectedDivision == null
                  ? null
                  : () async {
                      setState(() => _isSaving = true);
                      await widget.onSave(
                        _selectedDivision!['id'] as int,
                        _selectedDate,
                      );
                      if (mounted) setState(() => _isSaving = false);
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Text(
                      widget.isEditing ? 'Simpan Perubahan' : 'Tambah Jadwal',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
