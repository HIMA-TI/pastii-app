import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

/// Service untuk fitur Rekap Absensi (admin-only).
/// Semua kalkulasi dilakukan server-side via Supabase RPC.
class RecapService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Rekap kehadiran per event (diurutkan terbaru dulu).
  Future<List<Map<String, dynamic>>> getRecapPerEvent() async {
    try {
      final data = await _supabase.rpc('rpc_recap_per_event');
      return List<Map<String, dynamic>>.from(data as List);
    } catch (e) {
      debugPrint('RecapService.getRecapPerEvent error: $e');
      rethrow;
    }
  }

  /// Rekap kehadiran per divisi (diurutkan berdasarkan attendance rate).
  Future<List<Map<String, dynamic>>> getRecapPerDivision() async {
    try {
      final data = await _supabase.rpc('rpc_recap_per_division');
      return List<Map<String, dynamic>>.from(data as List);
    } catch (e) {
      debugPrint('RecapService.getRecapPerDivision error: $e');
      rethrow;
    }
  }

  /// Rekap kehadiran per anggota (diurutkan berdasarkan attendance rate).
  Future<List<Map<String, dynamic>>> getRecapPerUser() async {
    try {
      final data = await _supabase.rpc('rpc_recap_per_user');
      return List<Map<String, dynamic>>.from(data as List);
    } catch (e) {
      debugPrint('RecapService.getRecapPerUser error: $e');
      rethrow;
    }
  }

  // ── Detail RPCs ────────────────────────────────────────────────────────

  /// Detail kehadiran 1 event: semua member + status mereka (incl. ABSENT).
  Future<List<Map<String, dynamic>>> getEventAttendanceDetail(
      int eventId) async {
    try {
      final data = await _supabase
          .rpc('rpc_event_attendance_detail', params: {'p_event_id': eventId});
      return List<Map<String, dynamic>>.from(data as List);
    } catch (e) {
      debugPrint('RecapService.getEventAttendanceDetail error: $e');
      rethrow;
    }
  }

  /// Detail anggota 1 divisi: semua member + ringkasan pribadi mereka.
  Future<List<Map<String, dynamic>>> getDivisionMemberDetail(
      int divisionId) async {
    try {
      final data = await _supabase.rpc('rpc_division_member_detail',
          params: {'p_division_id': divisionId});
      return List<Map<String, dynamic>>.from(data as List);
    } catch (e) {
      debugPrint('RecapService.getDivisionMemberDetail error: $e');
      rethrow;
    }
  }

  /// Riwayat event 1 anggota: semua event + status kehadiran mereka.
  Future<List<Map<String, dynamic>>> getUserEventHistory(
      String userId) async {
    try {
      final data = await _supabase
          .rpc('rpc_user_event_history', params: {'p_user_id': userId});
      return List<Map<String, dynamic>>.from(data as List);
    } catch (e) {
      debugPrint('RecapService.getUserEventHistory error: $e');
      rethrow;
    }
  }
}
