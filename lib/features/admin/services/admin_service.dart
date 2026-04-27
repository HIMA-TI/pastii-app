import 'package:hima_ti_uniku/core/utils/error_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminService {
  static final AdminService _instance = AdminService._internal();
  factory AdminService() => _instance;
  AdminService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> getMembers() async {
    try {
      final List<dynamic> data = await _supabase
          .from('profiles')
          .select('*')
          .order('full_name', ascending: true);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  /// Update status anggota menggunakan 4-status system.
  /// [status] harus bernilai salah satu dari: 'pending', 'active', 'suspended', 'rejected'
  Future<void> updateMemberStatus(String userId, String status) async {
    try {
      await _supabase.rpc('admin_update_member_status', params: {
        'p_user_id': userId,
        'p_status': status,
      });
    } catch (e) {
      if (e is PostgrestException) {
        throw Exception(ErrorHelper.getFriendlyMessage(e));
      }
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  // Legacy method dipertahankan untuk kompatibilitas mundur jika perlu
  @Deprecated('Gunakan updateMemberStatus(userId, status) dengan 4-status string')
  Future<void> updateMemberStatusLegacy(
      String userId, bool isValidated, bool isActive) async {
    final mapped = isActive && isValidated
        ? 'active'
        : isActive
            ? 'pending'
            : 'suspended';
    await updateMemberStatus(userId, mapped);
  }
}
