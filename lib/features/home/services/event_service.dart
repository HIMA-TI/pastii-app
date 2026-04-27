import 'package:hima_ti_uniku/core/utils/error_helper.dart';
import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class EventService {
  final SupabaseClient _supabase = Supabase.instance.client;
  static const String _offlineQueueKey = 'offline_checkins';
  
  User? get currentUser => _supabase.auth.currentUser;

  /// Fetch events for the current day with Cache-Then-Network approach
  Stream<List<Map<String, dynamic>>> getTodayEventsStream() async* {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day).toUtc().toIso8601String();
    final endOfNext7Days = DateTime(now.year, now.month, now.day + 7, 23, 59, 59).toUtc().toIso8601String();

    final prefs = await SharedPreferences.getInstance();
    List<String> queue = prefs.getStringList(_offlineQueueKey) ?? [];
    final user = _supabase.auth.currentUser;

    // 1. YIELD CACHE FIRST
    final String? cachedAgenda = prefs.getString('offline_agenda');
    if (cachedAgenda != null) {
      try {
        final List<dynamic> decoded = jsonDecode(cachedAgenda);
        List<Map<String, dynamic>> cachedEvents = List<Map<String, dynamic>>.from(decoded);
        
        if (user != null && queue.isNotEmpty) {
          _mergeQueueWithEvents(cachedEvents, queue, user.id);
        }
        yield cachedEvents;
      } catch (e) {
        debugPrint('Error parsing cached agenda: $e');
      }
    } else {
      yield []; // Provide empty so UI doesn't hang if no cache
    }

    // 2. FETCH FROM NETWORK
    try {
      final List<dynamic> data = await _supabase
          .from('events')
          .select('*, locations(*), attendance(*)')
          .or('start_time.gte.$startOfToday,and(start_time.lte.$endOfNext7Days)')
          .eq('is_active', true)
          .order('start_time', ascending: true);
      
      List<Map<String, dynamic>> events = List<Map<String, dynamic>>.from(data);

      events.removeWhere((event) {
        final endTime = DateTime.parse(event['end_time']).toLocal();
        return endTime.isBefore(now);
      });

      events.sort((a, b) {
         final startA = DateTime.parse(a['start_time']).toLocal();
         final startB = DateTime.parse(b['start_time']).toLocal();
         return startA.compareTo(startB);
      });

      if (events.isNotEmpty) {
        await prefs.setString('offline_agenda', jsonEncode(events));
      }

      if (user != null && queue.isNotEmpty) {
        _mergeQueueWithEvents(events, queue, user.id);
      }
      
      yield events;
    } catch (e) {
      if (e is SocketException || e is TimeoutException) {
         debugPrint('Network offline, using cache for events.');
      } else {
         debugPrint('Error fetching events from network: $e');
      }
    }
  }

  void _mergeQueueWithEvents(List<Map<String, dynamic>> events, List<String> queue, String userId) {
    for (var event in events) {
      int eventId = event['id'];
      for (String item in queue) {
         try {
           final Map<String, dynamic> offlineData = jsonDecode(item);
           if (offlineData['event_id'] == eventId && offlineData['user_id'] == userId) {
              List<dynamic> attendance = event['attendance'] ?? [];
              if (attendance.isEmpty) {
                 attendance.add({
                   ...offlineData,
                   'is_pending': true,
                 });
                 event['attendance'] = attendance;
              }
           }
         } catch (e) {
           continue;
         }
      }
    }
  }

  /// Fetch events within a date range (inclusive)
  Future<List<Map<String, dynamic>>> getEventsRange(DateTime start, DateTime end) async {
    // Ensure proper IS08601 formatting for Supabase
    final startStr = start.toUtc().toIso8601String();
    final endStr = end.toUtc().toIso8601String();

    try {
      final List<dynamic> data = await _supabase
          .from('events')
          .select('*, locations(*)')
          // We want events that START within range OR END within range OR SPAN the range
          // Simplifying to: start_time <= endQuery AND end_time >= startQuery
          .lte('start_time', endStr) // Starts before range ends
          .gte('end_time', startStr) // Ends after range starts
          .eq('is_active', true)
          .order('start_time', ascending: true);
      
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      // Return empty list instead of throwing to prevent UI crash on month change
      debugPrint('Error fetching calendar events: $e');
      return [];
    }
  }

  Future<String> checkOut({
    required int eventId, 
    double? latitude, 
    double? longitude,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    try {
      final response = await _supabase.rpc('secure_checkout', params: {
        'p_event_id': eventId,
      });
      return response.toString();
    } catch (e) {
      if (e is PostgrestException) {
        if (e.code == 'P0001') {
          throw Exception(ErrorHelper.getFriendlyMessage(e));
        }
        throw Exception(ErrorHelper.getFriendlyMessage(e));
      }
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  Future<String> checkIn({
    required int eventId, 
    required String status, 
    double? latitude, 
    double? longitude,
    String? notes,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      bool isOffline = connectivityResult.contains(ConnectivityResult.none);

      if (isOffline) {
        final payload = {
          'user_id': user.id,
          'event_id': eventId,
          'status': status,
          'check_in_time': DateTime.now().toIso8601String(), // fallback time
          'latitude': latitude,
          'longitude': longitude,
          'notes': notes,
        };
        await _saveOfflineCheckIn(payload);
        return 'OFFLINE';
      }

      // Panggil RPC Server-Side Validation (Anti-Spoofing & Waktu)
      final response = await _supabase.rpc('secure_checkin', params: {
        'p_event_id': eventId,
        'p_user_lat': latitude,
        'p_user_long': longitude,
        'p_notes': notes,
        'p_status': status,
      });
      // Return: SUCCESS_PRESENT, SUCCESS_LATE, SUCCESS_PERMIT
      return response.toString();
    } catch (e) {
      if (e is PostgrestException) {
        if (e.code == 'P0001') {
          // P0001 is standard Postgres RAISE EXCEPTION code
          throw Exception(ErrorHelper.getFriendlyMessage(e));
        } else if (e.code == '23505' || e.message.contains('duplicate key')) {
          throw Exception('You have already checked in!');
        }
        throw Exception(ErrorHelper.getFriendlyMessage(e));
      } else if (e is SocketException || e is TimeoutException) {
        // Fallback simpan offline (Meskipun RPC gagal eksekusi offline, data disimpan untuk di-sync)
        final payload = {
          'user_id': user.id,
          'event_id': eventId,
          'status': status,
          'check_in_time': DateTime.now().toIso8601String(), // fallback time
          'latitude': latitude,
          'longitude': longitude,
          'notes': notes,
        };
        await _saveOfflineCheckIn(payload);
        return 'OFFLINE';
      }
      
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  Future<void> _saveOfflineCheckIn(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> queue = prefs.getStringList(_offlineQueueKey) ?? [];
    queue.add(jsonEncode(data));
    await prefs.setStringList(_offlineQueueKey, queue);
  }

  Future<void> syncPendingCheckIns() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    bool isOffline = connectivityResult.contains(ConnectivityResult.none);
    if (isOffline) return;

    final prefs = await SharedPreferences.getInstance();
    List<String> queue = prefs.getStringList(_offlineQueueKey) ?? [];
    if (queue.isEmpty) return;

    List<String> remaining = [];
    
    for (String item in queue) {
      try {
        final Map<String, dynamic> data = jsonDecode(item);
        // Try insert again
        await _supabase.from('attendance').insert(data);
      } catch (e) {
        if (e is PostgrestException) {
           if (e.code == '23505' || e.message.contains('duplicate key')) {
             // Already synced, drop
           } else {
             remaining.add(item); 
           }
        } else if (e is SocketException || e is TimeoutException) {
           remaining.add(item); // Keep for next retry
        } else {
           // Unknown error? Keep remaining just in case
           remaining.add(item); 
        }
      }
    }

    await prefs.setStringList(_offlineQueueKey, remaining);
  }

  Future<Map<String, dynamic>?> getCheckInStatus(int eventId) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    try {
      final data = await _supabase
          .from('attendance')
          .select()
          .eq('user_id', user.id)
          .eq('event_id', eventId)
          .maybeSingle();
      
      return data; // Returns null if no record found
    } catch (e) {
      // If network error, check offline queue?
      return await _checkLocalQueue(eventId);
    }
  }

  Future<Map<String, dynamic>?> _checkLocalQueue(int eventId) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> queue = prefs.getStringList(_offlineQueueKey) ?? [];
    
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    for (String item in queue) {
      final Map<String, dynamic> data = jsonDecode(item);
      if (data['event_id'] == eventId && data['user_id'] == user.id) {
         // Found local pending checkin
         return {
           ...data,
           'is_pending': true,
         };
      }
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> getRecentActivity({int limit = 5}) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return [];

    try {
      // 1. Fetch from Supabase
      final List<dynamic> data = await _supabase
          .from('attendance')
          .select('*, events(*)')
          .eq('user_id', user.id)
          .order('check_in_time', ascending: false)
          .limit(limit);

      List<Map<String, dynamic>> activity = List<Map<String, dynamic>>.from(data);

      // 2. Fetch Pending Offline Items
      final prefs = await SharedPreferences.getInstance();
      List<String> queue = prefs.getStringList(_offlineQueueKey) ?? [];
      
      // Prepend pending items
      for (String item in queue.reversed) { // reversed so newest added is first? actually queue is appended, so last is newest? 
         // Logic: Queue is usually FIFO for sync, but for display "Recent", we want newest time.
         // Let's just add all and sort?
         final Map<String, dynamic> offlineData = jsonDecode(item);
         if (offlineData['user_id'] == user.id) {
            // we need event details for these too.
            // Offline items might not have event details if we only stored ID.
            // We might need to fetch event details separately or just show basic info if offline.
            // For now, let's try to fetch event info if possible or use a placeholder title.
            // Actually, we can fetch event details for these IDs in a separate query if needed, 
            // OR we can assume the UI handles missing event data gracefully.
            
            // Let's try to find the event title from the 'events' table if possible, 
            // but checking one by one is slow.
            // Maybe just set a flag and handle in UI? 
            
            // Ideally we should have cached event title in offline data, but we didn't.
            // We can fetch the specific event for this ID.
             final eventData = await _supabase
              .from('events')
              .select('title, type') // Minimal fields
              .eq('id', offlineData['event_id'])
              .maybeSingle();

            activity.insert(0, {
              ...offlineData,
              'is_pending': true,
              'events': eventData ?? {'title': 'Offline Event', 'type': 'EVENT'}, 
            });
         }
      }
      
      // Optional: Re-sort if needed, but prepending pending (usually newer) is likely enough.
      return activity;

    } catch (e) {
      return [];
    }
  }

  // --- CRUD Management ---

  Future<List<Map<String, dynamic>>> getAllLocations() async {
    try {
      final List<dynamic> data = await _supabase
          .from('locations')
          .select()
          .order('name', ascending: true);
      
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  Future<void> createLocation(Map<String, dynamic> data) async {
    try {
      await _supabase.from('locations').insert(data);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  Future<void> updateLocation(int id, Map<String, dynamic> data) async {
    try {
      final response = await _supabase.from('locations').update(data).eq('id', id).select();
      if (response.isEmpty) {
        throw Exception('Location ID $id not found or permission denied');
      }
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  Future<void> deleteLocation(int id) async {
    try {
      await _supabase.from('locations').delete().eq('id', id);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e)); // Handle FK constraint errors in UI
    }
  }

  Future<List<Map<String, dynamic>>> getAllEvents({int page = 1, int pageSize = 10}) async {
    try {
      final int from = (page - 1) * pageSize;
      final int to = from + pageSize - 1;

      final List<dynamic> data = await _supabase
          .from('events')
          .select('*, locations(*)')
          .order('start_time', ascending: false) // 'Terdekat' logic usually implies upcoming/recent. DESC puts future/newest first. 
          .range(from, to);
      
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  Future<void> createEvent(Map<String, dynamic> eventData) async {
    try {
      // eventData should contain: title, description, start_time, end_time, type, is_active, location_id (optional)
      await _supabase.from('events').insert(eventData);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  Future<void> updateEvent(int id, Map<String, dynamic> eventData) async {
    try {
      final response = await _supabase.from('events').update(eventData).eq('id', id).select();
      if (response.isEmpty) {
        throw Exception('Event ID $id not found or permission denied');
      }
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }

  Future<void> deleteEvent(int id) async {
    try {
      await _supabase.from('events').delete().eq('id', id);
    } catch (e) {
      throw Exception(ErrorHelper.getFriendlyMessage(e));
    }
  }
}
