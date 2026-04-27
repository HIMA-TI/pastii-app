// dart:convert not needed
import 'package:flutter/material.dart';
// no rich editor — using plain TextField
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
// supabase used via DivisionService
import '../../../../core/theme/theme.dart';
import '../../../../core/theme/tech_pattern_painter.dart';
import '../services/division_service.dart';
import 'division_members_screen.dart';

// ─── Models ─────────────────────────────────────────────────────────────────

enum NoteType { notulensi, todo, ide }

class DivisionNote {
  final String id;
  String title;
  String content; // JSON string for Quill delta (notulensi), or plain text
  NoteType type;
  bool isDone;
  final DateTime createdAt;

  DivisionNote({
    required this.id,
    required this.title,
    required this.content,
    required this.type,
    this.isDone = false,
    required this.createdAt,
  });

  factory DivisionNote.fromMap(Map<String, dynamic> m) => DivisionNote(
        id: m['id'].toString(),
        title: m['title'] ?? '',
        content: m['content'] ?? '',
        type: NoteType.values[m['type'] ?? 0],
        isDone: m['is_done'] ?? false,
        createdAt: DateTime.parse(m['created_at']),
      );
}

enum KasType { masuk, keluar }

class KasEntry {
  final String id;
  String label;
  double amount;
  KasType type;
  final DateTime date;

  KasEntry({
    required this.id,
    required this.label,
    required this.amount,
    required this.type,
    required this.date,
  });

  factory KasEntry.fromMap(Map<String, dynamic> m) => KasEntry(
        id: m['id'].toString(),
        label: m['label'] ?? '',
        amount: (m['amount'] as num).toDouble(),
        type: KasType.values[m['type'] ?? 0],
        date: DateTime.parse(m['date']),
      );
}

// ─── Screen ──────────────────────────────────────────────────────────────────

class DivisionCommunityScreen extends StatefulWidget {
  const DivisionCommunityScreen({super.key});

  @override
  State<DivisionCommunityScreen> createState() =>
      _DivisionCommunityScreenState();
}

class _DivisionCommunityScreenState extends State<DivisionCommunityScreen>
    with SingleTickerProviderStateMixin {
  final _svc = DivisionService();

  String? _divisionName;
  int? _divisionId;
  List<Map<String, dynamic>> _members = [];
  bool _isLoading = true;
  bool _notesLoading = false;
  bool _kasLoading = false;

  List<DivisionNote> _notes = [];
  List<KasEntry> _kas = [];

  late TabController _tabController;

  // ── Lifecycle ────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _init();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    await _fetchDivisionInfo();
    if (_divisionId != null) {
      _fetchNotes();
      _fetchKas();
    }
  }

  Future<void> _fetchDivisionInfo() async {
    final name = await _svc.getUserDivisionName();
    final divisionId = await _svc.getUserDivision();
    if (divisionId != null) {
      final members = await _svc.getDivisionMembers(divisionId);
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

  // ── Data ────────────────────────────────────────────────────────────────

  Future<void> _fetchNotes() async {
    if (_divisionId == null) return;
    setState(() => _notesLoading = true);
    final data = await _svc.getNotes(_divisionId!);
    if (mounted) {
      setState(() {
        _notes = data.map(DivisionNote.fromMap).toList();
        _notesLoading = false;
      });
    }
  }

  Future<void> _fetchKas() async {
    if (_divisionId == null) return;
    setState(() => _kasLoading = true);
    final data = await _svc.getKas(_divisionId!);
    if (mounted) {
      setState(() {
        _kas = data.map(KasEntry.fromMap).toList();
        _kasLoading = false;
      });
    }
  }

  // ── Note CRUD ───────────────────────────────────────────────────────────

  Future<void> _showNoteDialog({DivisionNote? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final contentCtrl = TextEditingController(text: existing?.content ?? '');
    NoteType type = existing?.type ?? NoteType.notulensi;
    bool isSaving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) =>
          StatefulBuilder(builder: (ctx, setModal) {
        return Container(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 14),
              Text(existing == null ? 'Catatan Baru' : 'Edit Catatan',
                  style: GoogleFonts.poppins(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),

              // Type selector — only when creating
              if (existing == null)
                Row(
                  children: NoteType.values.map((t) {
                    final labels = ['Notulensi', 'Todo', 'Ide'];
                    final icons = [
                      Icons.notes_rounded,
                      Icons.check_box_outline_blank_rounded,
                      Icons.lightbulb_outline_rounded,
                    ];
                    final isSelected = type == t;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setModal(() => type = t),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primaryColor.withValues(alpha: 0.12)
                                : Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primaryColor
                                  : Colors.transparent,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(icons[t.index],
                                  color: isSelected
                                      ? AppTheme.primaryColor
                                      : Colors.grey,
                                  size: 18),
                              const SizedBox(height: 2),
                              Text(labels[t.index],
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: isSelected
                                          ? AppTheme.primaryColor
                                          : Colors.grey,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal)),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: 'Judul',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 10),

              // Content field (plain text for all types)
              Expanded(
                child: TextField(
                  controller: contentCtrl,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: InputDecoration(
                    labelText: type == NoteType.notulensi
                        ? 'Isi notulensi rapat'
                        : type == NoteType.todo
                            ? 'Deskripsi tugas'
                            : 'Tulis ide kamu...',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                  ),
                ),
              ),

              const SizedBox(height: 14),
              Row(
                children: [
                  if (existing != null)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isSaving ? null : () async {
                          setModal(() => isSaving = true);
                          await _svc.deleteNote(existing.id);
                          await _fetchNotes();
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.red),
                        label: const Text('Hapus',
                            style: TextStyle(color: Colors.red)),
                        style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.red),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12))),
                      ),
                    ),
                  if (existing != null) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: isSaving ? null : () async {
                        if (titleCtrl.text.trim().isEmpty) return;
                        setModal(() => isSaving = true);

                        final contentToSave = contentCtrl.text.trim();
                        if (existing == null) {
                          await _svc.createNote(
                            divisionId: _divisionId!,
                            title: titleCtrl.text.trim(),
                            content: contentToSave,
                            type: type.index,
                          );
                        } else {
                          await _svc.updateNote(
                            existing.id,
                            title: titleCtrl.text.trim(),
                            content: contentToSave,
                          );
                        }
                        await _fetchNotes();
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: isSaving
                          ? const SizedBox(
                              width: 20, height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white))
                          : Text(
                              existing == null ? 'Simpan' : 'Update',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }),
    );

    titleCtrl.dispose();
    contentCtrl.dispose();
  }

  // ── Kas CRUD ────────────────────────────────────────────────────────────

  Future<void> _showKasDialog({KasEntry? existing}) async {
    final labelCtrl = TextEditingController(text: existing?.label ?? '');
    final amtCtrl = TextEditingController(
        text: existing != null ? existing.amount.toStringAsFixed(0) : '');
    KasType type = existing?.type ?? KasType.masuk;
    bool isSaving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setModal) {
        return Container(
          padding: EdgeInsets.only(
            left: 24, right: 24, top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 16),
              Text(
                existing == null ? 'Tambah Kas' : 'Edit Kas',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Row(
                children: [KasType.masuk, KasType.keluar].map((t) {
                  final isSelected = type == t;
                  final color =
                      t == KasType.masuk ? AppTheme.primaryColor : Colors.red;
                  final label = t == KasType.masuk ? 'Pemasukan' : 'Pengeluaran';
                  final icon = t == KasType.masuk
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setModal(() => type = t),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: EdgeInsets.only(
                            right: t == KasType.masuk ? 8 : 0),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? color.withValues(alpha: 0.12)
                              : Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: isSelected
                                  ? color
                                  : Colors.transparent),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(icon,
                                color: isSelected ? color : Colors.grey,
                                size: 16),
                            const SizedBox(width: 6),
                            Text(label,
                                style: TextStyle(
                                    color: isSelected ? color : Colors.grey,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: labelCtrl,
                decoration: InputDecoration(
                  labelText: 'Keterangan',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Nominal (Rp)',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  prefixText: 'Rp ',
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (existing != null)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isSaving ? null : () async {
                          setModal(() => isSaving = true);
                          await _svc.deleteKas(existing.id);
                          await _fetchKas();
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.red),
                        label: const Text('Hapus',
                            style: TextStyle(color: Colors.red)),
                        style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.red),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12))),
                      ),
                    ),
                  if (existing != null) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: isSaving ? null : () async {
                        if (labelCtrl.text.trim().isEmpty) return;
                        final amount =
                            double.tryParse(amtCtrl.text.trim()) ?? 0;
                        if (amount <= 0) return;
                        setModal(() => isSaving = true);
                        if (existing == null) {
                          await _svc.createKas(
                            divisionId: _divisionId!,
                            label: labelCtrl.text.trim(),
                            amount: amount,
                            type: type.index,
                          );
                        }
                        // Note: update kas not implemented in service yet
                        await _fetchKas();
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: isSaving
                          ? const SizedBox(
                              width: 20, height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : Text(existing == null ? 'Simpan' : 'Update',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }),
    );

    labelCtrl.dispose();
    amtCtrl.dispose();
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator()));
    }

    if (_divisionName == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Divisi Saya')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.group_off_rounded, size: 72, color: Colors.grey[300]),
              const SizedBox(height: 16),
              const Text('Kamu belum masuk divisi manapun.',
                  style: TextStyle(color: Colors.grey, fontSize: 16)),
            ],
          ),
        ),
      );
    }

    // Kas summary
    double totalMasuk = _kas
        .where((e) => e.type == KasType.masuk)
        .fold(0, (s, e) => s + e.amount);
    double totalKeluar = _kas
        .where((e) => e.type == KasType.keluar)
        .fold(0, (s, e) => s + e.amount);
    double saldo = totalMasuk - totalKeluar;

    return Container(
      color: AppTheme.primaryColor,
      child: CustomPaint(
        painter: TechPatternPainter(
          color: Colors.white.withValues(alpha: 0.05),
        ),
        child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ── Header ──
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Divisi Saya',
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontSize: 13)),
                          const SizedBox(height: 4),
                          Text(_divisionName!,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold)),
                          Text('${_members.length} Anggota',
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.65),
                                  fontSize: 12)),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DivisionMembersScreen(
                            divisionName: _divisionName ?? 'Divisi',
                            members: _members,
                          ),
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.people_outline_rounded,
                            color: Colors.white, size: 22),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Tab Bar ──
              const SizedBox(height: 12),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  labelColor: AppTheme.primaryColor,
                  unselectedLabelColor: Colors.white.withValues(alpha: 0.75),
                  labelStyle: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 12),
                  padding: const EdgeInsets.all(4),
                  tabs: const [
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.sticky_note_2_outlined, size: 15),
                          SizedBox(width: 5),
                          Text('Catatan', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.account_balance_wallet_outlined, size: 15),
                          SizedBox(width: 5),
                          Text('Kas', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.people_outline_rounded, size: 15),
                          SizedBox(width: 5),
                          Text('Anggota', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ── Tab Content ──
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF0F4F8),
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  child: ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(32)),
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildNotesTab(),
                        _buildKasTab(saldo, totalMasuk, totalKeluar),
                        _buildMembersTab(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // ── FAB ──
        floatingActionButton: AnimatedBuilder(
          animation: _tabController,
          builder: (_, _) {
            final idx = _tabController.index;
            if (idx == 2) return const SizedBox.shrink();
            return FloatingActionButton.extended(
              onPressed: idx == 0
                  ? () => _showNoteDialog()
                  : () => _showKasDialog(),
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: Text(idx == 0 ? 'Catatan' : 'Kas',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            );
          },
        ),
        ),
      ),
    );
  }

  // ── Notes Tab ─────────────────────────────────────────────────────────────

  Widget _buildNotesTab() {
    if (_notesLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final noteLabels = ['Notulensi', 'Todo', 'Ide'];
    final noteIcons = [
      Icons.notes_rounded,
      Icons.check_box_outline_blank_rounded,
      Icons.lightbulb_outline_rounded,
    ];

    // All shades of green for theme consistency
    final frontColors = [
      const Color(0xFF1B5E20), // notulensi — darkest
      const Color(0xFF2E7D32), // todo — mid green
      const Color(0xFF388E3C), // ide — lighter green
    ];
    final midColors = [
      const Color(0xFF2E7D32),
      const Color(0xFF388E3C),
      const Color(0xFF43A047),
    ];
    final backColors = [
      const Color(0xFF388E3C),
      const Color(0xFF43A047),
      const Color(0xFF66BB6A),
    ];

    if (_notes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sticky_note_2_outlined,
                size: 64, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text('Belum ada catatan divisi',
                style: TextStyle(color: Colors.grey[500])),
            const SizedBox(height: 6),
            Text('Tambah notulensi, todo rapat, atau ide!',
                style: TextStyle(color: Colors.grey[400], fontSize: 12)),
            const SizedBox(height: 100),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchNotes,
      color: AppTheme.primaryColor,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
        itemCount: _notes.length,
        itemBuilder: (ctx, i) {
          final note = _notes[i];
          final idx = note.type.index;
          final front = frontColors[idx];
          final mid = midColors[idx];
          final back = backColors[idx];

          return GestureDetector(
            onTap: () => _showNoteDialog(existing: note),
            child: Container(
              margin: const EdgeInsets.only(bottom: 32),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Back card
                  Positioned(
                    left: 16, right: 0, top: -10,
                    child: Container(
                      height: 150,
                      decoration: BoxDecoration(
                          color: back,
                          borderRadius: BorderRadius.circular(22)),
                    ),
                  ),
                  // Mid card
                  Positioned(
                    left: 8, right: 0, top: -5,
                    child: Container(
                      height: 155,
                      decoration: BoxDecoration(
                          color: mid,
                          borderRadius: BorderRadius.circular(22)),
                    ),
                  ),
                  // Front card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: front,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: front.withValues(alpha: 0.35),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(children: [
                              Icon(noteIcons[idx],
                                  color: Colors.white.withValues(alpha: 0.7),
                                  size: 13),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(noteLabels[idx],
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600)),
                              ),
                            ]),
                            // Todo checkbox / chevron
                            if (note.type == NoteType.todo)
                              GestureDetector(
                                onTap: () async {
                                  final newVal = !note.isDone;
                                  setState(() => note.isDone = newVal);
                                  await _svc.updateNote(note.id,
                                      isDone: newVal);
                                },
                                child: Container(
                                  width: 34, height: 34,
                                  decoration: BoxDecoration(
                                    color: note.isDone
                                        ? Colors.greenAccent[400]
                                        : Colors.white.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    note.isDone
                                        ? Icons.check_rounded
                                        : Icons.chevron_right_rounded,
                                    color: Colors.white, size: 18),
                                ),
                              )
                            else
                              Container(
                                width: 34, height: 34,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Colors.white, size: 18),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          note.title,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            height: 1.3,
                            decoration: (note.isDone &&
                                    note.type == NoteType.todo)
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: Colors.white54,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        // Preview content for non-quill types
                        if (note.type != NoteType.notulensi &&
                            note.content.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(note.content,
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.6),
                                  fontSize: 12,
                                  height: 1.4),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                        ],
                        if (note.type == NoteType.notulensi &&
                            note.content.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text('Ketuk untuk membaca notulensi',
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic)),
                        ],
                        const SizedBox(height: 14),
                        Row(children: [
                          Icon(Icons.calendar_today_rounded,
                              color: Colors.white.withValues(alpha: 0.5), size: 12),
                          const SizedBox(width: 5),
                          Text(
                            DateFormat('dd MMM yyyy').format(note.createdAt),
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 11),
                          ),
                          const SizedBox(width: 14),
                          Icon(Icons.access_time_rounded,
                              color: Colors.white.withValues(alpha: 0.5), size: 12),
                          const SizedBox(width: 5),
                          Text(
                            DateFormat('HH:mm').format(note.createdAt),
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 11),
                          ),
                        ]),
                        if (note.type == NoteType.todo) ...[
                          const SizedBox(height: 12),
                          Row(children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: note.isDone ? 1.0 : 0.0,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.15),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                          Colors.greenAccent),
                                  minHeight: 5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(note.isDone ? '100%' : '0%',
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.65),
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold)),
                          ]),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Kas Tab ─────────────────────────────────────────────────────────────

  Widget _buildKasTab(
      double saldo, double totalMasuk, double totalKeluar) {
    if (_kasLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: _fetchKas,
      color: AppTheme.primaryColor,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── ATM-style card ──
            Container(
              width: double.infinity,
              height: 190,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  colors: saldo >= 0
                      ? [
                          const Color(0xFF1B5E20),
                          const Color(0xFF2E7D32),
                          const Color(0xFF43A047),
                        ]
                      : [
                          Colors.red.shade900,
                          Colors.red.shade700,
                          Colors.red.shade500,
                        ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.4),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: -30, right: -30,
                    child: Container(
                      width: 130, height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -40, right: 40,
                    child: Container(
                      width: 160, height: 160,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 36, height: 26,
                              decoration: BoxDecoration(
                                color: Colors.amber[300],
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: const Icon(Icons.credit_card,
                                  size: 14, color: Colors.brown),
                            ),
                            Text(
                              _divisionName ?? 'Divisi',
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 13,
                                  letterSpacing: 1,
                                  fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Text('Saldo Kas',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.65),
                                fontSize: 11,
                                letterSpacing: 0.5)),
                        const SizedBox(height: 2),
                        Text(
                          _formatRp(saldo),
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(children: [
                          _atmStat('Pemasukan', _formatRp(totalMasuk),
                              Icons.arrow_downward_rounded,
                              Colors.greenAccent),
                          const SizedBox(width: 24),
                          _atmStat('Pengeluaran', _formatRp(totalKeluar),
                              Icons.arrow_upward_rounded,
                              Colors.redAccent[100]!),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            Text('Riwayat Transaksi',
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.black87)),
            const SizedBox(height: 12),

            if (_kas.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Icon(Icons.account_balance_wallet_outlined,
                        size: 48, color: Colors.grey[300]),
                    const SizedBox(height: 8),
                    Text('Belum ada transaksi',
                        style: TextStyle(color: Colors.grey[500])),
                  ],
                ),
              )
            else
              ...(_kas.map((e) {
                final isMasuk = e.type == KasType.masuk;
                return GestureDetector(
                  onLongPress: () => _showKasDialog(existing: e),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        )
                      ],
                    ),
                    child: Row(children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: (isMasuk
                                  ? AppTheme.primaryColor
                                  : Colors.red)
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          isMasuk
                              ? Icons.arrow_downward_rounded
                              : Icons.arrow_upward_rounded,
                          color: isMasuk
                              ? AppTheme.primaryColor
                              : Colors.red,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.label,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14)),
                            Text(
                              DateFormat('dd MMM yyyy').format(e.date),
                              style: TextStyle(
                                  color: Colors.grey[500], fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${isMasuk ? '+' : '-'}${_formatRp(e.amount)}',
                        style: TextStyle(
                          color: isMasuk
                              ? AppTheme.primaryColor
                              : Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ]),
                  ),
                );
              }).toList()),
          ],
        ),
      ),
    );
  }

  Widget _atmStat(String label, String value, IconData icon, Color color) =>
      Row(children: [
        Icon(icon, color: color, size: 14),
        const SizedBox(width: 4),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 10,
                  letterSpacing: 0.3)),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13)),
        ]),
      ]);

  // ── Members Tab ──────────────────────────────────────────────────────────

  Widget _buildMembersTab() {
    if (_members.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.people_outline_rounded, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 12),
          Text('Belum ada anggota',
              style: TextStyle(color: Colors.grey[500])),
          const SizedBox(height: 100),
        ]),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
      itemCount: _members.length,
      itemBuilder: (ctx, i) {
        final m = _members[i];
        final name = m['full_name'] ?? 'Anggota';
        final avatar = m['avatar_url'];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
              backgroundImage:
                  avatar != null ? NetworkImage(avatar) : null,
              onBackgroundImageError: (exception, stackTrace) {},
              child: avatar == null
                  ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.bold))
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14)),
            ),
          ]),
        );
      },
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────

  String _formatRp(double v) {
    final f = NumberFormat.currency(
        locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return f.format(v);
  }
}
