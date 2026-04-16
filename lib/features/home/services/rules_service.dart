import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

/// Service untuk fitur Peraturan Organisasi.
/// Read untuk semua user, CRUD hanya untuk admin.
class RulesService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Fetch semua peraturan, diurutkan berdasarkan order_index ascending.
  Future<List<Map<String, dynamic>>> getAllRules() async {
    try {
      final List<dynamic> data = await _supabase
          .from('organization_rules')
          .select()
          .order('order_index', ascending: true);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint('RulesService.getAllRules error: $e');
      return [];
    }
  }

  /// Tambah peraturan baru. Hanya admin.
  Future<void> createRule({
    required String title,
    required String content,
    required int orderIndex,
  }) async {
    await _supabase.from('organization_rules').insert({
      'title': title,
      'content': content,
      'order_index': orderIndex,
    });
  }

  /// Update peraturan yang sudah ada. Hanya admin.
  Future<void> updateRule({
    required String id,
    required String title,
    required String content,
    required int orderIndex,
  }) async {
    await _supabase.from('organization_rules').update({
      'title': title,
      'content': content,
      'order_index': orderIndex,
    }).eq('id', id);
  }

  /// Hapus peraturan berdasarkan id. Hanya admin.
  Future<void> deleteRule(String id) async {
    await _supabase.from('organization_rules').delete().eq('id', id);
  }
}
