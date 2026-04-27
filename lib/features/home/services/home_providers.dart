import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'division_service.dart';
import 'event_service.dart';

// --- Services Dependency Injection ---
final divisionServiceProvider = Provider<DivisionService>((ref) {
  return DivisionService();
});

final eventServiceProvider = Provider<EventService>((ref) {
  return EventService();
});

// --- Future Providers for State Management ---
// Provides the current user's division ID
final userDivisionProvider = FutureProvider.autoDispose<int?>((ref) {
  final service = ref.watch(divisionServiceProvider);
  return service.getUserDivision();
});

// Provides today's events from the EventService
final todayEventsProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final service = ref.watch(eventServiceProvider);
  return service.getTodayEventsStream();
});

// Provides the user's recent activity feed
final recentActivityProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final service = ref.watch(eventServiceProvider);
  return service.getRecentActivity();
});
