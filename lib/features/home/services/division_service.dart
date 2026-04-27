import 'package:hima_ti_uniku/core/utils/error_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DivisionService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Fetch all divisions from the database
  Future<List<Map<String, dynamic>>> getDivisions() async {
    try {
      final List<dynamic> data = await _supabase
          .from('divisions')
          .select('id, name, description, logo_url')
          .order('name');
      
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  /// Get current user's division ID
  Future<int?> getUserDivision() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    final prefs = await SharedPreferences.getInstance();
    const cacheKey = 'user_division_cache';

    try {
      final data = await _supabase
          .from('profiles')
          .select('division_id')
          .eq('id', user.id)
          .maybeSingle();
      
      final divisionId = data?['division_id'] as int?;
      if (divisionId != null) {
        await prefs.setInt(cacheKey, divisionId);
      }
      return divisionId;
    } catch (e) {
      if (e.toString().contains('SocketException') || 
          e.toString().contains('ClientException') || 
          e.toString().contains('TimeoutException') || 
          e.toString().contains('Failed host lookup')) {
        return prefs.getInt(cacheKey);
      }
      
      debugPrint('Error getting User Division ID: $e');
      return null;
    }
  }

  /// Update the user's division
  Future<void> updateUserDivision(int divisionId) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    try {
      await _supabase
          .from('profiles')
          .update({'division_id': divisionId})
          .eq('id', user.id);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  /// Get current user's division name
  Future<String?> getUserDivisionName() async {
    final divisionId = await getUserDivision();
    if (divisionId == null) return null;

    final prefs = await SharedPreferences.getInstance();
    const cacheKey = 'user_division_name_cache';

    try {
      final data = await _supabase
          .from('divisions')
          .select('name')
          .eq('id', divisionId)
          .maybeSingle();
      
      final name = data?['name'] as String?;
      if (name != null) {
        await prefs.setString(cacheKey, name);
      }
      return name;
    } catch (e) {
      if (e.toString().contains('SocketException') || 
          e.toString().contains('ClientException') || 
          e.toString().contains('TimeoutException') || 
          e.toString().contains('Failed host lookup')) {
        return prefs.getString(cacheKey);
      }
      return null;
    }
  }
  /// Create a new division
  Future<void> createDivision(Map<String, dynamic> data) async {
    try {
      await _supabase.from('divisions').insert(data);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  /// Update an existing division
  Future<void> updateDivision(int id, Map<String, dynamic> data) async {
    try {
      final response = await _supabase.from('divisions').update(data).eq('id', id).select();
      if (response.isEmpty) {
        throw Exception('Division ID $id not found or permission denied');
      }
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  /// Delete a division
  Future<void> deleteDivision(int id) async {
    try {
      // Note: This might fail if there are foreign key constraints (users linked to this division)
      // This is expected and should be handled in UI.
      await _supabase.from('divisions').delete().eq('id', id);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  /// Get members of a specific division
  Future<List<Map<String, dynamic>>> getDivisionMembers(int divisionId) async {
    try {
      final List<dynamic> data = await _supabase
          .from('profiles')
          .select('full_name, avatar_url')
          .eq('division_id', divisionId);
      
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      // Return empty list on error to avoid breaking UI
      return [];
    }
  }
  // --- Chat / Forum Features ---

  /// Fetch messages for a division
  Future<List<Map<String, dynamic>>> getDivisionMessages(int divisionId) async {
    try {
      final List<dynamic> data = await _supabase
          .from('division_messages')
          .select('*, profiles(full_name, avatar_url)')
          .eq('division_id', divisionId)
          .order('created_at', ascending: true); // Oldest first for chat history
      
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  /// Send a message to the division forum
  Future<Map<String, dynamic>> sendMessage(int divisionId, String content) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    try {
      final data = await _supabase.from('division_messages').insert({
        'division_id': divisionId,
        'user_id': user.id,
        'content': content,
      }).select().single();
      
      return data;
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  /// Subscribe to new messages (Real-time)
  RealtimeChannel subscribeToMessages(int divisionId, void Function(PostgresChangePayload) onMessageChange) {
    return _supabase
        .channel('public:division_messages')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'division_messages',
          callback: onMessageChange,
        )
        .subscribe();
  }

  // --- Enhanced Chat Features ---

  Future<void> editMessage(int messageId, String newContent) async {
    try {
      await _supabase.from('division_messages').update({
        'content': newContent,
        'edited_at': DateTime.now().toIso8601String(),
      }).eq('id', messageId);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  Future<void> deleteMessage(int messageId) async {
    try {
      await _supabase.from('division_messages').update({
        'is_deleted': true,
      }).eq('id', messageId);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  Future<void> markChatAsRead(int divisionId) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    try {
      await _supabase.from('division_chat_reads').upsert({
        'user_id': user.id,
        'division_id': divisionId,
        'last_read_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      // Fail silently for read receipts
      debugPrint("Failed to mark as read: $e");
    }
  }

  /// Get list of users who have read the message (last_read_at >= message_time)
  Future<List<Map<String, dynamic>>> getMessageReadBy(
      int divisionId, DateTime messageTime) async {
    try {
      final data = await _supabase
          .from('division_chat_reads')
          .select('user_id, last_read_at, profiles(full_name, avatar_url)')
          .eq('division_id', divisionId)
          .gte('last_read_at', messageTime.toIso8601String());
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      return [];
    }
  }

  // ─── Division Notes (Supabase) ──────────────────────────────────────────


  Future<List<Map<String, dynamic>>> getNotes(int divisionId) async {
    try {
      final data = await _supabase
          .from('division_notes')
          .select('*')
          .eq('division_id', divisionId)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint('getNotes error: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> createNote({
    required int divisionId,
    required String title,
    required String content,
    required int type, // 0=notulensi, 1=todo, 2=ide
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not logged in');
    try {
      final data = await _supabase.from('division_notes').insert({
        'division_id': divisionId,
        'created_by': user.id,
        'title': title,
        'content': content,
        'type': type,
        'is_done': false,
      }).select().single();
      return data;
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  Future<void> updateNote(
    String id, {
    String? title,
    String? content,
    bool? isDone,
  }) async {
    final updates = <String, dynamic>{};
    if (title != null) updates['title'] = title;
    if (content != null) updates['content'] = content;
    if (isDone != null) updates['is_done'] = isDone;
    try {
      await _supabase.from('division_notes').update(updates).eq('id', id);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  Future<void> deleteNote(String id) async {
    try {
      await _supabase.from('division_notes').delete().eq('id', id);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  // ─── Division Kas (Supabase) ─────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getKas(int divisionId) async {
    try {
      final data = await _supabase
          .from('division_kas')
          .select('*')
          .eq('division_id', divisionId)
          .order('date', ascending: false);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint('getKas error: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> createKas({
    required int divisionId,
    required String label,
    required double amount,
    required int type, // 0=masuk, 1=keluar
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not logged in');
    try {
      final data = await _supabase.from('division_kas').insert({
        'division_id': divisionId,
        'created_by': user.id,
        'label': label,
        'amount': amount,
        'type': type,
        'date': DateTime.now().toIso8601String(),
      }).select().single();
      return data;
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  Future<void> deleteKas(String id) async {
    try {
      await _supabase.from('division_kas').delete().eq('id', id);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }
}

