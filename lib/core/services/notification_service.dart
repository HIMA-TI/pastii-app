import 'dart:math';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  // Stubbed implementation - Notifications disabled for now
  
  Future<void> initialize() async {
    // No-op
    print("NotificationService: Initialized (Disabled)");
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    // No-op
    print("NotificationService: showNotification called but disabled");
  }

  Future<void> scheduleDailyFunNotification() async {
    // No-op
  }

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
  }) async {
    // No-op
  }

  Future<void> cancelAll() async {
    // No-op
  }
}
