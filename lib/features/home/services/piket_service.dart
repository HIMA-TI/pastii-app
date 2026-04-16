import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

/// Service untuk fitur Jadwal Piket Divisi.
/// Read-only: hanya menyediakan data jadwal untuk ditampilkan.
class PiketService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Fetch jadwal piket untuk hari ini (beserta nama divisi).
  /// Returns null jika tidak ada jadwal hari ini.
  Future<Map<String, dynamic>?> getTodaySchedule() async {
    try {
      final today = DateTime.now();
      final todayStr =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      final data = await _supabase
          .from('piket_schedules')
          .select('*, divisions(id, name)')
          .eq('date', todayStr)
          .maybeSingle();

      return data;
    } catch (e) {
      debugPrint('PiketService.getTodaySchedule error: $e');
      return null;
    }
  }

  /// Fetch semua jadwal piket dalam satu bulan (untuk kalender & list halaman piket).
  Future<List<Map<String, dynamic>>> getSchedulesForMonth(DateTime month) async {
    try {
      final start =
          '${month.year}-${month.month.toString().padLeft(2, '0')}-01';
      final lastDay = DateTime(month.year, month.month + 1, 0).day;
      final end =
          '${month.year}-${month.month.toString().padLeft(2, '0')}-${lastDay.toString().padLeft(2, '0')}';

      final List<dynamic> data = await _supabase
          .from('piket_schedules')
          .select('*, divisions(id, name)')
          .gte('date', start)
          .lte('date', end)
          .order('date', ascending: true);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint('PiketService.getSchedulesForMonth error: $e');
      return [];
    }
  }
}
