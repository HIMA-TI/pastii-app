import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/theme/tech_pattern_painter.dart';
import '../services/rules_service.dart';

class RulesScreen extends StatefulWidget {
  const RulesScreen({super.key});

  @override
  State<RulesScreen> createState() => _RulesScreenState();
}

class _RulesScreenState extends State<RulesScreen> {
  final RulesService _rulesService = RulesService();

  bool _isLoading = true;
  List<Map<String, dynamic>> _rules = [];

  // Track which expansion tiles are open
  final Set<int> _expanded = {};

  @override
  void initState() {
    super.initState();
    _loadRules();
  }

  Future<void> _loadRules() async {
    setState(() => _isLoading = true);
    final data = await _rulesService.getAllRules();
    if (mounted) {
      setState(() {
        _rules = data;
        _isLoading = false;
        // Auto-expand first item
        if (data.isNotEmpty) _expanded.add(0);
      });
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
                // ── Header ───────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
                              size: 18),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Peraturan Organisasi',
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 13),
                            ),
                            const Text(
                              'HIMA-TI UNIKU',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: _loadRules,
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

                // ── Body Sheet ────────────────────────────────────────
                Expanded(
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF0F4F8),
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(32)),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(32)),
                      child: _isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                  color: AppTheme.primaryColor))
                          : _rules.isEmpty
                              ? _buildEmpty()
                              : RefreshIndicator(
                                  color: AppTheme.primaryColor,
                                  onRefresh: _loadRules,
                                  child: ListView(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 24, 16, 40),
                                    children: [
                                      // Intro banner
                                      _buildIntroBanner(),
                                      const SizedBox(height: 20),

                                      // Rules list
                                      ...List.generate(
                                        _rules.length,
                                        (i) => Padding(
                                          padding: const EdgeInsets.only(
                                              bottom: 10),
                                          child: _buildRuleTile(i),
                                        ),
                                      ),

                                      const SizedBox(height: 16),
                                      Center(
                                        child: Text(
                                          '— Berlaku untuk seluruh anggota HIMA-TI UNIKU —',
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.poppins(
                                              fontSize: 11,
                                              color: Colors.grey[400],
                                              fontStyle: FontStyle.italic),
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

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.gavel_rounded, size: 56, color: Colors.grey[300]),
          const SizedBox(height: 14),
          Text('Belum ada peraturan',
              style: GoogleFonts.poppins(
                  color: Colors.grey[400], fontSize: 15)),
          const SizedBox(height: 8),
          Text('Hubungi admin untuk menambahkan',
              style: GoogleFonts.poppins(
                  color: Colors.grey[400], fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildIntroBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded,
              size: 20, color: AppTheme.primaryColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Semua anggota HIMA-TI UNIKU wajib membaca dan mematuhi seluruh peraturan yang tercantum di bawah ini.',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppTheme.primaryColor,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRuleTile(int index) {
    final rule = _rules[index];
    final isOpen = _expanded.contains(index);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOpen
              ? AppTheme.primaryColor.withValues(alpha: 0.3)
              : Colors.grey[200]!,
        ),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Theme(
          // Remove default ExpansionTile divider lines
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: index == 0,
            onExpansionChanged: (open) {
              setState(() {
                if (open) {
                  _expanded.add(index);
                } else {
                  _expanded.remove(index);
                }
              });
            },
            tilePadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isOpen
                    ? AppTheme.primaryColor
                    : AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  '${rule['order_index']}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isOpen ? Colors.white : AppTheme.primaryColor,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
            title: Text(
              rule['title'] as String,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Colors.black87,
              ),
            ),
            trailing: AnimatedRotation(
              turns: isOpen ? 0.5 : 0,
              duration: const Duration(milliseconds: 200),
              child: Icon(Icons.keyboard_arrow_down_rounded,
                  color: isOpen ? AppTheme.primaryColor : Colors.grey[400]),
            ),
            children: [
              const Divider(height: 1),
              const SizedBox(height: 12),
              Text(
                (rule['content'] as String).replaceAll('\\n', '\n'),
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: Colors.black54,
                  height: 1.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
