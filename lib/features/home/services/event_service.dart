import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EventService {
  final SupabaseClient _supabase = Supabase.instance.client;
  static const String _offlineQueueKey = 'offline_checkins';
  
  User? get currentUser => _supabase.auth.currentUser;

  /// Fetch events for the current day
  Future<List<Map<String, dynamic>>> getTodayEvents() async {
    final now = DateTime.now();
    
    // Start of local day (00:00:00) converted to UTC
    final startodDay = DateTime(now.year, now.month, now.day).toUtc().toIso8601String();
    
    // End of local day (23:59:59) converted to UTC
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59).toUtc().toIso8601String();

    try {
      final List<dynamic> data = await _supabase
          .from('events')
          .select('*, locations(*), attendance(*)')
          // Filter events that start today OR are currently ongoing
          .or('start_time.gte.$startodDay,and(start_time.lte.$endOfDay)')
          .eq('is_active', true) // Only active events
          .order('start_time', ascending: true);
      
      // Merge with local offline check-ins
      final user = _supabase.auth.currentUser;
      final prefs = await SharedPreferences.getInstance();
      List<String> queue = prefs.getStringList(_offlineQueueKey) ?? [];
      
      List<Map<String, dynamic>> events = List<Map<String, dynamic>>.from(data);

      // Custom Sort: Upcoming/Active first, Finished last. Both groups sorted by start_time ASC.
      events.sort((a, b) {
         final endA = DateTime.parse(a['end_time']).toLocal();
         final endB = DateTime.parse(b['end_time']).toLocal();
         final startA = DateTime.parse(a['start_time']).toLocal();
         final startB = DateTime.parse(b['start_time']).toLocal();

         final isAFinished = endA.isBefore(now);
         final isBFinished = endB.isBefore(now);

         if (isAFinished && !isBFinished) return 1; // A finished, B active -> B first
         if (!isAFinished && isBFinished) return -1; // A active, B finished -> A first
         
         return startA.compareTo(startB);
      });

      if (user != null && queue.isNotEmpty) {
        for (var event in events) {
          int eventId = event['id'];
          // Check if this event has a pending check-in in the queue
          for (String item in queue) {
             final Map<String, dynamic> offlineData = jsonDecode(item);
             if (offlineData['event_id'] == eventId && offlineData['user_id'] == user.id) {
                // Determine if we need to add to 'attendance' list
                List<dynamic> attendance = event['attendance'] ?? [];
                if (attendance.isEmpty) {
                   attendance.add({
                     ...offlineData,
                     'is_pending': true,
                   });
                   event['attendance'] = attendance;
                }
             }
          }
        }
      }
      
      return events;
    } catch (e) {
      throw Exception('Failed to load events: $e');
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
      print('Error fetching calendar events: $e');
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

    final payload = {
      'check_out_time': DateTime.now().toIso8601String(),
      // Optional: Store location of check out if schema supports it, 
      // but for now we basically just timestamp it.
    };

    try {
      // Update the existing record where user_id and event_id match
      await _supabase
          .from('attendance')
          .update(payload)
          .eq('user_id', user.id)
          .eq('event_id', eventId);
      
      return 'SUCCESS';
    } catch (e) {
      final errorStr = e.toString().toLowerCase();
       if (errorStr.contains('socketexception') || 
          errorStr.contains('timeout') || 
          errorStr.contains('network')) {
        // Save offline checkout action? 
        // Logic for offline checkout is trickier (update vs insert). 
        // For simplicity: We can queue an "update" action.
        // But for now let's just throw error or handle simple offline.
        return 'OFFLINE_ERROR'; // Or handle better
      }
      throw Exception('Failed to check out: $e');
    }
  }

  Future<String> checkIn({
    required int eventId, 
    required String status, 
    double? latitude, 
    double? longitude,
    String? notes, // Reason for LATE or PERMIT
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    final payload = {
      'user_id': user.id,
      'event_id': eventId,
      'status': status,
      'check_in_time': DateTime.now().toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'notes': notes,
    };

    try {
      await _supabase.from('attendance').insert(payload);
      return 'SUCCESS';
    } catch (e) {
      if (e.toString().contains('duplicate key')) {
        throw Exception('You have already checked in!');
      }

      // Check for network/connection errors
      // Supabase/Client errors often contain these keywords
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('socketexception') || 
          errorStr.contains('timeout') || 
          errorStr.contains('network') ||
          errorStr.contains('connection')) {
        
        // Save offline
        await _saveOfflineCheckIn(payload);
        return 'OFFLINE';
      }
      
      throw Exception('Failed to check in: $e');
    }
  }

  Future<void> _saveOfflineCheckIn(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> queue = prefs.getStringList(_offlineQueueKey) ?? [];
    queue.add(jsonEncode(data));
    await prefs.setStringList(_offlineQueueKey, queue);
  }

  Future<void> syncPendingCheckIns() async {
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
        // If still network error, keep it. 
        // If duplicate, it means it synced already, so we drop it.
        final errorStr = e.toString().toLowerCase();
        if (errorStr.contains('duplicate key')) {
           // Already synced, drop
        } else if (errorStr.contains('socketexception') || 
                   errorStr.contains('timeout') || 
                   errorStr.contains('network')) {
           remaining.add(item); // Keep for next retry
        } else {
           // Unknown error? Maybe drop to avoid blocking queue, or keep? 
           // For now, let's keep valid types only? 
           // Let's assume generic errors are permanent failures and drop them, 
           // BUT better to lose one checkin than block all? 
           // Let's keep network errors only.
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
      throw Exception('Failed to fetch locations: $e');
    }
  }

  Future<void> createLocation(Map<String, dynamic> data) async {
    try {
      await _supabase.from('locations').insert(data);
    } catch (e) {
      throw Exception('Failed to create location: $e');
    }
  }

  Future<void> updateLocation(int id, Map<String, dynamic> data) async {
    try {
      final response = await _supabase.from('locations').update(data).eq('id', id).select();
      if (response.isEmpty) {
        throw Exception('Location ID $id not found or permission denied');
      }
    } catch (e) {
      throw Exception('Failed to update location: $e');
    }
  }

  Future<void> deleteLocation(int id) async {
    try {
      await _supabase.from('locations').delete().eq('id', id);
    } catch (e) {
      throw Exception('Failed to delete location: $e'); // Handle FK constraint errors in UI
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
      throw Exception('Failed to fetch events: $e');
    }
  }

  Future<void> createEvent(Map<String, dynamic> eventData) async {
    try {
      // eventData should contain: title, description, start_time, end_time, type, is_active, location_id (optional)
      await _supabase.from('events').insert(eventData);
    } catch (e) {
      throw Exception('Failed to create event: $e');
    }
  }

  Future<void> updateEvent(int id, Map<String, dynamic> eventData) async {
    try {
      final response = await _supabase.from('events').update(eventData).eq('id', id).select();
      if (response.isEmpty) {
        throw Exception('Event ID $id not found or permission denied');
      }
    } catch (e) {
      throw Exception('Failed to update event: $e');
    }
  }

  Future<void> deleteEvent(int id) async {
    try {
      await _supabase.from('events').delete().eq('id', id);
    } catch (e) {
      throw Exception('Failed to delete event: $e');
    }
  }
}
