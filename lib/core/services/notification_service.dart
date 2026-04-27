import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

/// Top-level background message handler
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Ensure Firebase is initialized if not already
  // No need to show local notification here as FCM does it automatically on Android/iOS when in background
  debugPrint("Handling a background message: ${message.messageId}");
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    // 1. Inisialisasi Local Notifications untuk Foreground
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings();
    
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        // Handle notification click here
      },
    );

    // 2. Request Permission
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('User granted notification permission');
    }

    // 3. Set Background Handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // 4. Handle Foreground Messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (notification != null && android != null && !kIsWeb) {
        _localNotifications.show(
          notification.hashCode,
          notification.title,
          notification.body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'hima_ti_notif_channel_v2', // PENTING: Gunakan ID baru agar settingan suara menimpa channel lama di HP user
              'Pengumuman HIMA-TI',
              channelDescription: 'Notifikasi resmi dan pengingat dari HIMA-TI UNIKU',
              importance: Importance.max,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
              sound: RawResourceAndroidNotificationSound('perkasa_notif'), // Tanpa ekstensi .mp3
              playSound: true,
            ),
            iOS: DarwinNotificationDetails(
              sound: 'perkasa_notif.mp3', // Dengan ekstensi .mp3
              presentSound: true,
            ),
          ),
        );
      }
    });

    // 5. Save/Update Token
    await saveFCMToken();
  }

  /// Mengambil token FCM dan menyimpannya ke profil user di Supabase
  Future<void> saveFCMToken() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      String? token = await _fcm.getToken();
      if (token != null) {
        await Supabase.instance.client.from('profiles').update({
          'fcm_token': token,
        }).eq('id', user.id);
        debugPrint('FCM Token cached and saved to Supabase');
      }
    } catch (e) {
      if (e.toString().contains('SocketException') || 
          e.toString().contains('ClientException') || 
          e.toString().contains('TimeoutException') || 
          e.toString().contains('Failed host lookup')) {
        debugPrint('FCM Token not saved: Device is offline. Ignored safely.');
      } else {
        debugPrint('Error saving FCM Token: $e');
      }
    }
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await _localNotifications.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'hima_ti_notif_channel_v2', // PENTING: Gunakan ID baru agar settingan suara menimpa channel lama di HP user
          'Pengumuman HIMA-TI',
          channelDescription: 'Notifikasi resmi dan pengingat dari HIMA-TI UNIKU',
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          sound: RawResourceAndroidNotificationSound('perkasa_notif'), // Tanpa ekstensi .mp3
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(
          sound: 'perkasa_notif.mp3', // Dengan ekstensi .mp3
          presentSound: true,
        ),
      ),
      payload: payload,
    );
  }

  Future<void> scheduleDailyFunNotification() async {
    // Stub for future feature
  }

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
  }) async {
    // Stub for scheduled notifications
  }

  Future<void> cancelAll() async {
    await _localNotifications.cancelAll();
  }
}


