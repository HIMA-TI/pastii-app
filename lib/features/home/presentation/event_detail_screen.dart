import 'package:hima_ti_uniku/core/utils/error_helper.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'package:intl/intl.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/theme/tech_pattern_painter.dart';
import '../../../../core/widgets/custom_success_modal.dart';
import 'widgets/slide_action_button.dart';
import '../services/event_service.dart';
import '../../../../core/services/notification_service.dart';
import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:dio_cache_interceptor_hive_store/dio_cache_interceptor_hive_store.dart';
import 'package:path_provider/path_provider.dart';

class EventDetailScreen extends StatefulWidget {
  final Map<String, dynamic> event;

  const EventDetailScreen({super.key, required this.event});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  // Location State
  bool _isCheckingLocation = true;
  String? _locationError;
  Position? _currentPosition;
  bool _isWithinRange = false;
  double _distanceInMeters = 0;
  StreamSubscription<Position>? _positionStreamSubscription;
  final MapController _mapController = MapController();
  
  // User Info
  String? _userAvatarUrl;

  // Map Cache Store
  HiveCacheStore? _cacheStore;

  // Attendance State
  bool _isLoadingAttendance = true;
  Map<String, dynamic>? _attendanceData;

  // Event Location (Default to FKOM if null)
  late final LatLng _eventLocation;
  late final int _radiusMeters;

  final GlobalKey<dynamic> _slideKey = GlobalKey(); // Key for accessing reset()

  @override
  void initState() {
    super.initState();
    _initUserInfo();
    _initMapCache();
    _initEventLocationData(); // Initialize LatLng synchronously
    _checkAttendanceStatus();
    _syncOfflineData();
  }

  void _initEventLocationData() {
    // Parse location from event data (joined from locations table)
    final locationData = widget.event['locations'];
    final double? lat = locationData?['latitude'];
    final double? lng = locationData?['longitude'];
    _radiusMeters = locationData?['radius_meters'] ?? 100;

    if (lat != null && lng != null) {
      _eventLocation = LatLng(lat, lng);
    } else {
      // Fallback: FKOM Uniku
      _eventLocation = const LatLng(-6.975806, 108.477500);
    }
  }

  void _initUserInfo() {
    final user = EventService().currentUser; // Access via service or direct instance
    if (user != null) {
       final metadata = user.userMetadata;
       setState(() {
         // common keys for google oauth
         _userAvatarUrl = metadata?['avatar_url'] ?? metadata?['picture'];
       });
    }
  }

  Future<void> _syncOfflineData() async {
    await EventService().syncPendingCheckIns();
    _checkAttendanceStatus(); // Re-fetch after sync attempt
  }

  Future<void> _checkAttendanceStatus() async {
    final eventId = widget.event['id'];
    final data = await EventService().getCheckInStatus(eventId);
    if (mounted) {
      setState(() {
        _attendanceData = data;
        _isLoadingAttendance = false;
      });

      if (data != null && data['latitude'] != null && data['longitude'] != null) {
        final lat = (data['latitude'] as num).toDouble();
        final lng = (data['longitude'] as num).toDouble();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _mapController.move(LatLng(lat, lng), 16.0);
        });
      }

      // ── LOGIC: Determine if we need live tracking ──
      final bool requiresCheckout = widget.event['requires_checkout'] ?? false;
      final bool isCheckedOut = data?['check_out_time'] != null;
      final String currentStatus = data?['status'] ?? 'NONE';

      bool needsLiveTracking = true;
      if (data != null) {
        // If already permission/absent, no need tracking
        if (currentStatus == 'PERMIT' || currentStatus == 'IZIN' || currentStatus == 'ABSENT') {
          needsLiveTracking = false;
        } 
        // If checked in and doesnt need checkout, no need tracking
        else if (!requiresCheckout) {
          needsLiveTracking = false;
        }
        // If already checked out, no need tracking
        else if (isCheckedOut) {
          needsLiveTracking = false;
        }
      }

      if (needsLiveTracking) {
         _initLocation(); // Start GPS only if needed
      } else {
         if (mounted) setState(() { _isCheckingLocation = false; });
      }
    }
  }

  Future<void> _initMapCache() async {
    try {
      final dir = await getTemporaryDirectory();
      if (mounted) {
        setState(() {
          _cacheStore = HiveCacheStore(
            dir.path,
            hiveBoxName: 'hima_ti_map_cache',
          );
        });
      }
    } catch (e) {
      debugPrint("Failed to init map cache store: $e");
    }
  }

  @override
  void dispose() {
    _positionStreamSubscription?.cancel();
    _mapController.dispose();
    _cacheStore?.close();
    super.dispose();
  }

  void _initLocation() {
    _startListeningToLocationUpdates();
  }

  Future<void> _startListeningToLocationUpdates() async {
    // 1. Check Permissions
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw 'Location services are disabled.';

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw 'Izin lokasi ditolak.';
      }
      if (permission == LocationPermission.deniedForever) {
        throw 'Izin lokasi ditolak permanen. Buka setting HP kamu ya!';
      }
      
      // 2. Fast initial fix: try last known position first for instant response
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null && mounted) {
        _updateLocationState(lastKnown);
      }

      // 3. Fetch lokasi akurasi tinggi di background dengan timeout (Two-Step Fetch)
      try {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 10),
        );
        if (mounted) {
          _updateLocationState(position);
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _locationError = ErrorHelper.getFriendlyMessage(e);
            _isCheckingLocation = false;
          });
        }
      }

    } catch (e) {
      if (mounted) {
        setState(() {
          _locationError = ErrorHelper.getFriendlyMessage(e);
          _isCheckingLocation = false;
        });
        if (e.toString().contains('permanen')) {
           _showPermissionDeniedDialog();
        }
      }
    }
  }

  void _updateLocationState(Position position) {
      // 1. Check for Mock Location (Fake GPS)
      if (position.isMocked) {
         if (mounted) {
           setState(() {
              _currentPosition = position;
              _isWithinRange = false; // Block check-in
              _isCheckingLocation = false;
        _locationError = 'KETAHUAN PAKE FAKE GPS!! Kami hajar ditempat, baru kami polisikan!';
           });
         }
         return;
      }

      // 2. Check Accuracy (e.g., must be within 50 meters accuracy)
      // High accuracy GPS usually gives < 20m.
      if (position.accuracy > 50) {
         if (mounted) {
           setState(() {
              _currentPosition = position;
              _isWithinRange = false; // Block check-in
              _isCheckingLocation = false;
              _locationError = 'Sinyal GPS lemah (${position.accuracy.toStringAsFixed(0)}m), geser dikit cari sinyal...';
           });
         }
         return;
      }

      final distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        _eventLocation.latitude,
        _eventLocation.longitude,
      );

      if (mounted) {
        setState(() {
          _currentPosition = position;
          _distanceInMeters = distance;
          _isWithinRange = distance <= _radiusMeters;
          _isCheckingLocation = false;
          _locationError = null;
        });
      }
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Izin Lokasi Diperlukan', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Kamu perlu memberikan izin lokasi agar bisa absen. Buka pengaturan aplikasi untuk mengizinkan.'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Geolocator.openAppSettings();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
  }


  Future<String?> _showReasonDialog({required String title, required String hint}) async {
    String? reason;
    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          content: TextField(
            onChanged: (val) => reason = val,
            decoration: InputDecoration(
              hintText: hint,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            maxLines: 3,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context), 
              child: const Text('Batal', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, reason),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Kirim'),
            ),
          ],
        );
      },
    );
  }

  Future<String?> _showPermissionTypeDialog() async {
    return showDialog<String>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('Kenapa ga bisa hadir/di lokasi?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          children: [
            SimpleDialogOption(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              onPressed: () => Navigator.pop(context, 'Sakit'),
              child: const Text('Sakit', style: TextStyle(fontSize: 16)),
            ),
            SimpleDialogOption(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              onPressed: () => Navigator.pop(context, 'Izin'),
              child: const Text('Izin (Acara Keluarga/Lainnya)', style: TextStyle(fontSize: 16)),
            ),
            SimpleDialogOption(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              onPressed: () => Navigator.pop(context, 'Dispensasi'),
              child: const Text('Dispensasi Organisasi/Kampus', style: TextStyle(fontSize: 16)),
            ),
             SimpleDialogOption(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              onPressed: () => Navigator.pop(context, 'Lainnya'),
              child: const Text('Lainnya', style: TextStyle(fontSize: 16)),
            ),
          ],
        );
      },
    );
  }

  void _handleCheckIn(BuildContext context, {bool isPermission = false}) async {
      try {
        String status = 'PRESENT';
        String? notes;

        // 1. Determine Status & Notes
        if (isPermission) {
          status = 'PERMIT'; // Using PERMIT for Izin/Sakit
          // Show Dialog to pick reason type
          final type = await _showPermissionTypeDialog();
          if (type == null) {
            _slideKey.currentState?.reset(); // Reset slider if cancelled
            return; 
          }

          // Optional: Ask for specific details if needed, or just use the type
          // Let's allow typing details if "Izin" or just use the type for simplicity
          if (type == 'Izin' || type == 'Dispensasi' || type == 'Lainnya') {
             final details = await _showReasonDialog(title: 'Detail $type', hint: 'Jelasin dikit dong kenapa...');
             if (details == null) {
               _slideKey.currentState?.reset(); // Reset slider if cancelled
               return;
             }
             notes = '$type: $details';
          } else {
             notes = type;
          }

        } else {
          // Normal Check-in (Present or Late)
          final startTime = DateTime.parse(widget.event['start_time']).toLocal();
          final toleranceParams = widget.event['late_tolerance_minutes'] ?? 10;
          final lateThreshold = startTime.add(Duration(minutes: toleranceParams));
          
          if (DateTime.now().isAfter(lateThreshold)) {
            status = 'LATE';
            // Show Dialog for Late Reason
            final reason = await _showReasonDialog(title: 'Telat nih...', hint: 'Kenapa telat? Macet? Kesiangan?');
            if (reason == null) {
               _slideKey.currentState?.reset(); // Reset slider if cancelled
               return; 
            }
            notes = reason;
          }
        }

        // 2. Submit
        final result = await EventService().checkIn(
          eventId: widget.event['id'],
          status: status,
          latitude: _currentPosition?.latitude,
          longitude: _currentPosition?.longitude,
          notes: notes,
        );
        
        if (context.mounted) {
            String title = '';
            String message = '';

            if (result == 'SUCCESS_PRESENT') {
               title = 'Yeay, Hadir Ontime! 🎉';
               message = 'Kamu berhasil absen tepat waktu. Semangat acaranya!';
            } else if (result == 'SUCCESS_LATE') {
               title = 'Absen Telat Tervalidasi ⏱️';
               message = 'Kamu berhasil absen, tapi tercatat terlambat. Besok lebih ontime ya!';
            } else if (result == 'SUCCESS_PERMIT') {
               title = 'Izin Tercatat 📩';
               message = 'Izinmu sudah tercatat di server. GWS/Semangat ya!';
            } else if (result == 'OFFLINE') {
               title = 'Tersimpan Offline 📡';
               message = 'Jaringan tidak tersedia. Data kamu akan otomatis terkirim saat online kembali.';
            }

            if (title.isNotEmpty) {
              await CustomSuccessModal.show(
                context,
                title: title,
                message: message,
              );
            }
            
            // Refresh State
           await _checkAttendanceStatus();
        }
      } catch (e) {
        if (context.mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(ErrorHelper.getFriendlyMessage(e)),
                backgroundColor: Colors.red,
              ),
           );
        }
      }
  }

  void _addToCalendar() {
     final title = widget.event['title'] ?? 'Kegiatan';
     final description = widget.event['description'] ?? '';
     final startTime = DateTime.parse(widget.event['start_time']).toLocal();
     final endTime = DateTime.parse(widget.event['end_time']).toLocal();

     final Event event = Event(
      title: title,
      description: description,
      location: 'HIMA TI Uniku', 
      startDate: startTime,
      endDate: endTime,
      iosParams: const IOSParams(
        reminder: Duration(minutes: 15), 
      ),
    );
    Add2Calendar.addEvent2Cal(event);
  }

  void _setReminder() async {
     final startTime = DateTime.parse(widget.event['start_time']).toLocal();
     final scheduledTime = startTime.subtract(const Duration(minutes: 15));
     
     if (scheduledTime.isBefore(DateTime.now())) {
        ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(content: Text('Udah lewat atau mepet banget bos, gausah reminder! 😅'), backgroundColor: Colors.orange),
        );
        return;
     }

     await NotificationService().scheduleNotification(
       id: widget.event['id'],
       title: 'Pengingat: ${widget.event['title']}',
       body: 'Acara mulai 15 menit lagi! Jangan lupa absen ya! ⏰',
       scheduledTime: scheduledTime,
     );

     if (mounted) {
       ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(content: Text('Sipp, ntar diingetin 15 menit sebelum mulai! 👌'), backgroundColor: Colors.green),
        );
     }
  }

  void _handleCheckOut(BuildContext context) async {
      try {
        final result = await EventService().checkOut(
          eventId: widget.event['id'],
          latitude: _currentPosition?.latitude,
          longitude: _currentPosition?.longitude,
        );
        
        if (context.mounted) {
           if (result == 'SUCCESS_CHECKOUT') {
             await CustomSuccessModal.show(
               context,
               title: 'Check-out Berhasil! 👋',
               message: 'Terima kasih sudah hadir! Hati-hati di jalan ya.',
             );
           }
            // Refresh State
           await _checkAttendanceStatus();
        }
      } catch (e) {
        if (context.mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(ErrorHelper.getFriendlyMessage(e)),
                backgroundColor: Colors.red,
              ),
           );
        }
      }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.event['title'] ?? 'Kegiatan';
    final description = widget.event['description'] ?? 'Ga ada deskripsi nih.';
    final type = widget.event['type'] ?? 'EVENT';
    final startTime = DateTime.parse(widget.event['start_time']).toLocal();
    final endTime = DateTime.parse(widget.event['end_time']).toLocal();
    final toleranceParams = widget.event['late_tolerance_minutes'] ?? 10;
    
    final now = DateTime.now();
    
    // Status Logic
    String statusText;
    Color statusColor;

    if (now.isBefore(startTime)) {
      statusText = 'BELUM MULAI';
      statusColor = const Color(0xFF4285F4);
    } else if (now.isAfter(endTime)) {
      statusText = 'UDAH TUTUP';
      statusColor = Colors.grey;
    } else {
      final lateThreshold = startTime.add(Duration(minutes: toleranceParams));
      if (now.isAfter(lateThreshold)) {
        statusText = 'TELAT';
        statusColor = const Color(0xFFFF6F61); // Red
      } else {
        statusText = 'DIBUKA';
        statusColor = AppTheme.primaryColor; // Green
      }
    }

    final dateString = DateFormat('EEEE, d MMMM yyyy', 'id').format(startTime);
    final timeString = '${DateFormat('HH:mm').format(startTime)} - ${DateFormat('HH:mm').format(endTime)}';

    return Container(
      color: AppTheme.primaryColor,
      child: CustomPaint(
        painter: TechPatternPainter(
          color: Colors.white.withValues(alpha: 0.05),
        ),
        child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              Column(
                children: [
                  // ── Dark Green Header ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: Row(
                      children: [
                        // Back button
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  height: 1.2,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(alpha: 0.25),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                          color: statusColor.withValues(alpha: 0.5)),
                                    ),
                                    child: Text(
                                      statusText,
                                      style: TextStyle(
                                        color: statusColor == AppTheme.primaryColor
                                            ? Colors.white
                                            : statusColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      type == 'RAPAT' ? 'Rapat' : 'Event',
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.9),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Quick action buttons
                        Column(
                          children: [
                            GestureDetector(
                              onTap: _addToCalendar,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                    Icons.calendar_month_rounded,
                                    color: Colors.white,
                                    size: 18),
                              ),
                            ),
                            const SizedBox(height: 6),
                            GestureDetector(
                              onTap: _setReminder,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.alarm_rounded,
                                    color: Colors.white, size: 18),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // ── White Rounded Sheet ──
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF0F4F8),
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(32)),
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(32)),
                        child: SingleChildScrollView(
                          padding:
                              const EdgeInsets.fromLTRB(20, 24, 20, 180),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // ── Date & Time Card ──
                              _infoCard(
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryColor
                                            .withValues(alpha: 0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                          Icons.calendar_today_rounded,
                                          color: AppTheme.primaryColor,
                                          size: 20),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(dateString,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                  color: Colors.black87)),
                                          const SizedBox(height: 2),
                                          Text(timeString,
                                              style: TextStyle(
                                                  color: Colors.grey[500],
                                                  fontSize: 13)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 16),

                              // ── Map Section ──
                              Text(
                                  _attendanceData != null ? 'Lokasi Absen Terdeteksi' : 'Lokasi Kegiatan',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Colors.black87)),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  height: 220,
                                  color: Colors.grey.shade200,
                                  child: Stack(
                                    children: [
                                      FlutterMap(
                                        mapController: _mapController,
                                        options: MapOptions(
                                          initialCenter: (_attendanceData != null && 
                                                          _attendanceData!['latitude'] != null && 
                                                          _attendanceData!['longitude'] != null)
                                              ? LatLng((_attendanceData!['latitude'] as num).toDouble(), (_attendanceData!['longitude'] as num).toDouble())
                                              : _eventLocation,
                                          initialZoom: 16.0,
                                          interactionOptions: InteractionOptions(
                                            flags: _attendanceData != null 
                                                ? InteractiveFlag.none 
                                                : InteractiveFlag.all,
                                          ),
                                        ),
                                        children: [
                                          if (_cacheStore != null)
                                            TileLayer(
                                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                              userAgentPackageName: 'com.ghiffa.hima_ti_uniku',
                                              keepBuffer: 5,
                                              tileProvider: CachedTileProvider(
                                                store: _cacheStore!,
                                              ),
                                              errorTileCallback: (tile, error, stackTrace) {
                                                // Silent error offline
                                              },
                                            ),
                                          if (_attendanceData == null)
                                            CircleLayer(
                                              circles: [
                                                CircleMarker(
                                                  point: _eventLocation,
                                                  color: Colors.blue
                                                      .withValues(alpha: 0.1),
                                                  borderColor: Colors.blue,
                                                  borderStrokeWidth: 2,
                                                  radius:
                                                      _radiusMeters.toDouble(),
                                                  useRadiusInMeter: true,
                                                ),
                                              ],
                                            ),
                                          MarkerLayer(
                                            markers: [
                                              if (_attendanceData == null)
                                                Marker(
                                                  point: _eventLocation,
                                                  width: 40,
                                                  height: 40,
                                                  child: const Icon(
                                                      Icons.location_on,
                                                      color: Colors.red,
                                                      size: 40),
                                                ),
                                              if (_attendanceData != null)
                                                Marker(
                                                  point: (_attendanceData!['latitude'] != null && _attendanceData!['longitude'] != null)
                                                      ? LatLng((_attendanceData!['latitude'] as num).toDouble(), (_attendanceData!['longitude'] as num).toDouble())
                                                      : _eventLocation,
                                                  width: 40.0,
                                                  height: 40.0,
                                                  child: const Icon(
                                                      Icons.location_on,
                                                      color: Colors.red,
                                                      size: 40.0),
                                                ),
                                              if (_currentPosition != null && _attendanceData == null)
                                                Marker(
                                                  point: LatLng(
                                                      _currentPosition!
                                                          .latitude,
                                                      _currentPosition!
                                                          .longitude),
                                                  width: 48,
                                                  height: 48,
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      color: Colors.white,
                                                      shape: BoxShape.circle,
                                                      boxShadow: [
                                                        BoxShadow(
                                                          blurRadius: 8,
                                                          color: Colors.black
                                                              .withValues(alpha: 
                                                                  0.3),
                                                          offset:
                                                              const Offset(
                                                                  0, 2),
                                                        ),
                                                      ],
                                                      border: Border.all(
                                                          color: Colors.white,
                                                          width: 2),
                                                    ),
                                                    child: CircleAvatar(
                                                      backgroundColor:
                                                          Colors.blue,
                                                      backgroundImage:
                                                          _userAvatarUrl !=
                                                                  null
                                                              ? NetworkImage(
                                                                  _userAvatarUrl!)
                                                              : null,
                                                      onBackgroundImageError: (exception, stackTrace) {},
                                                      child: _userAvatarUrl ==
                                                              null
                                                          ? const Icon(
                                                              Icons.person,
                                                              color:
                                                                  Colors.white,
                                                              size: 24)
                                                          : null,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      // ── Distance Overlay: only show in LIVE mode ──
                                      if (_attendanceData == null)
                                       Positioned(
                                        bottom: 10,
                                        left: 10,
                                        right: 10,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            boxShadow: const [
                                              BoxShadow(
                                                  blurRadius: 10,
                                                  color: Colors.black12)
                                            ],
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                _isWithinRange
                                                    ? Icons
                                                        .check_circle_rounded
                                                    : Icons.error_rounded,
                                                color: _isWithinRange
                                                    ? Colors.green
                                                    : Colors.red,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      _isCheckingLocation
                                                          ? 'Nyari lokasi lo...'
                                                          : _locationError !=
                                                                  null
                                                              ? _locationError!
                                                              : _isWithinRange
                                                                  ? 'Posisi aman, siap absen!'
                                                                  : 'Kejauhan bos, deketan lagi!',
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 13),
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    if (!_isCheckingLocation &&
                                                        _locationError == null)
                                                      Text(
                                                        'Jarak: ${_distanceInMeters.toStringAsFixed(0)}m (Maks ${_radiusMeters}m)',
                                                        style: TextStyle(
                                                            color: Colors
                                                                .grey[500],
                                                            fontSize: 11),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      // ── Readonly Badge: shown in READONLY mode ──
                                      if (_attendanceData != null)
                                        Positioned(
                                          bottom: 10,
                                          left: 10,
                                          right: 10,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 10),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              boxShadow: const [
                                                BoxShadow(
                                                    blurRadius: 10,
                                                    color: Colors.black12)
                                              ],
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.lock_rounded,
                                                  color: AppTheme.primaryColor,
                                                  size: 20,
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.start,
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const Text(
                                                        'Lokasi absen terkunci',
                                                        style: TextStyle(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: 13),
                                                      ),
                                                      if (_attendanceData!['latitude'] != null)
                                                        Text(
                                                          '${(_attendanceData!['latitude'] as double).toStringAsFixed(5)}, ${(_attendanceData!['longitude'] as double).toStringAsFixed(5)}',
                                                          style: TextStyle(
                                                              color:
                                                                  Colors.grey[500],
                                                              fontSize: 11),
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),

                              if (_attendanceData != null && _attendanceData!['latitude'] != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8, left: 4),
                                  child: Text(
                                    'Koordinat: ${_attendanceData!['latitude']}, ${_attendanceData!['longitude']}',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 11,
                                      fontStyle: FontStyle.italic,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),

                              const SizedBox(height: 16),

                              // ── Description Card ──
                              const Text('Deskripsi',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Colors.black87)),
                              const SizedBox(height: 10),
                              _infoCard(
                                child: Text(
                                  description,
                                  style: TextStyle(
                                      color: Colors.grey[700],
                                      height: 1.6,
                                      fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // ── Bottom Attendance Action ──
              if (!_isLoadingAttendance) _buildBottomAction(),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _infoCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildFinishedBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(16)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle, color: Colors.white),
          const SizedBox(width: 12),
          Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildBottomAction() {
     if (_attendanceData != null) {
        final bool requiresCheckout = widget.event['requires_checkout'] ?? false;
        final bool isCheckedOut = _attendanceData!['check_out_time'] != null;
        final bool isPending = _attendanceData!['is_pending'] == true;
        final String currentStatus = _attendanceData!['status'] ?? 'UNKNOWN';

        if (isPending) {
           return Positioned(
             left: 24, right: 24, bottom: 32,
             child: Container(
               padding: const EdgeInsets.symmetric(vertical: 16),
               decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(16)),
               child: const Row(
                 mainAxisAlignment: MainAxisAlignment.center,
                 children: [
                   Icon(Icons.cloud_upload, color: Colors.white),
                   SizedBox(width: 12),
                   Text('LAGI DIKIRIM...', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                 ],
               ),
             ),
           );
        } 
        
        final checkOutWidget = AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: _isWithinRange ? 1.0 : 0.5,
          child: AbsorbPointer(
            absorbing: !_isWithinRange,
            child: SlideActionButton(
              text: _isWithinRange ? 'Geser Buat Keluar' : 'Merapat Dulu Bos (Out)',
              onSlideComplete: () => _handleCheckOut(context),
              isCheckIn: false, 
            ),
          ),
        );

        return Positioned(
          left: 24, right: 24, bottom: 32,
          child: switch (currentStatus) {
             'PERMIT' || 'IZIN' || 'ABSENT' => _buildFinishedBadge('UDAH SELESAI / IZIN 👋'),
             'PRESENT' || 'LATE' => (requiresCheckout && !isCheckedOut) 
                 ? checkOutWidget 
                 : _buildFinishedBadge(isCheckedOut ? 'UDAH KELAR 👋' : 'UDAH ABSEN ($currentStatus)'),
             _ => const SizedBox.shrink(),
          },
        );
     }

     final now = DateTime.now();
     final startTime = DateTime.parse(widget.event['start_time']).toLocal();
     final endTime = DateTime.parse(widget.event['end_time']).toLocal();
     final isEventActive = !now.isBefore(startTime) && !now.isAfter(endTime);

     if (isEventActive) {
        // ENHANCED LOGIC:
        // Always enabled. 
        // If Within Range -> Check In
        // If Out of Range -> Izin
        
        return Positioned(
          left: 24,
          right: 24,
          bottom: 32,
          child: SlideActionButton(
            key: _slideKey, // Add Key Here
            text: _isWithinRange ? 'Geser Buat Absen' : 'Geser Buat Izin (Sakit/Lain)',
            
            // Different visual cue for Permission? Maybe slightly different color? 
            // Theme handled in SlideActionButton, let's keep it simple for now.
            
            onSlideComplete: () {
               // Determine mode based on range
               if (_isWithinRange) {
                  _handleCheckIn(context, isPermission: false);
               } else {
                  _handleCheckIn(context, isPermission: true);
               }
            },
            isCheckIn: true,
          ),
        );
     }
     
     return const SizedBox.shrink();
  }
}
