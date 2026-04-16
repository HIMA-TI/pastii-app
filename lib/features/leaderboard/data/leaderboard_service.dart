import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Hasil komputasi badge dari satu kali fetch.
class LeaderboardResult {
  final List<Map<String, dynamic>> fullList;
  final Map<String, dynamic>? topRajin;
  final Map<String, dynamic>? topNgaret;
  final Map<String, dynamic>? topAFK;

  const LeaderboardResult({
    required this.fullList,
    this.topRajin,
    this.topNgaret,
    this.topAFK,
  });
}

/// Service untuk fitur Leaderboard — single fetch, filter di Dart.
///
/// Logika badge:
///   👑 Si Paling Rajin  : total_late == 0 && total_present > 0, sort presentDESC
///   🐌 Si Paling Ngaret : total_late > 0, sort lateDESC
///   👻 Si AFK           : attendance_rate terendah (sort rateASC)
class LeaderboardService {
  final SupabaseClient _db = Supabase.instance.client;

  /// Fetch semua user SEKALI, kemudian compute badge di Dart.
  Future<LeaderboardResult> loadAll() async {
    try {
      final raw = await _db.from('view_recap_per_user').select();
      final all = List<Map<String, dynamic>>.from(raw as List);

      // ── Full list: sort by attendance_rate DESC, total_present DESC ──
      final fullList = List<Map<String, dynamic>>.from(all)
        ..sort((a, b) {
          final rA = (a['attendance_rate'] as num?)?.toDouble() ?? 0;
          final rB = (b['attendance_rate'] as num?)?.toDouble() ?? 0;
          if (rB != rA) return rB.compareTo(rA);
          final pA = (a['total_present'] as num?)?.toInt() ?? 0;
          final pB = (b['total_present'] as num?)?.toInt() ?? 0;
          return pB.compareTo(pA);
        });

      // ── 👑 Si Paling Rajin: tidak pernah telat & pernah hadir ──────
      final rajinCandidates = all
          .where((u) =>
              ((u['total_late'] as num?)?.toInt() ?? 0) == 0 &&
              ((u['total_present'] as num?)?.toInt() ?? 0) > 0)
          .toList()
        ..sort((a, b) {
          final pA = (a['total_present'] as num?)?.toInt() ?? 0;
          final pB = (b['total_present'] as num?)?.toInt() ?? 0;
          return pB.compareTo(pA);
        });
      final topRajin = rajinCandidates.firstOrNull;

      // ── 🐌 Si Paling Ngaret: paling banyak telat ───────────────────
      final ngaretCandidates = all
          .where((u) => ((u['total_late'] as num?)?.toInt() ?? 0) > 0)
          .toList()
        ..sort((a, b) {
          final lA = (a['total_late'] as num?)?.toInt() ?? 0;
          final lB = (b['total_late'] as num?)?.toInt() ?? 0;
          return lB.compareTo(lA);
        });
      final topNgaret = ngaretCandidates.firstOrNull;

      // ── 👻 Si AFK: attendance_rate paling rendah ───────────────────
      final afkCandidates = List<Map<String, dynamic>>.from(all)
        ..sort((a, b) {
          final rA = (a['attendance_rate'] as num?)?.toDouble() ?? 0;
          final rB = (b['attendance_rate'] as num?)?.toDouble() ?? 0;
          return rA.compareTo(rB); // ascending → terendah = AFK
        });
      final topAFK = afkCandidates.firstOrNull;

      return LeaderboardResult(
        fullList: fullList,
        topRajin: topRajin,
        topNgaret: topNgaret,
        topAFK: topAFK,
      );
    } catch (e) {
      debugPrint('LeaderboardService.loadAll error: $e');
      rethrow;
    }
  }
}
