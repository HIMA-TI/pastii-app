import 'package:flutter/material.dart';
import 'dart:async';
import 'package:intl/intl.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/theme/theme.dart';
import 'widgets/slide_action_button.dart';
import 'widgets/slide_action_button.dart';
import '../services/event_service.dart';
import '../../../../core/services/notification_service.dart';
import 'package:add_2_calendar/add_2_calendar.dart';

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
  
  // User Info
  String? _userAvatarUrl;

  // Attendance State
  Map<String, dynamic>? _attendanceData;
  bool _isLoadingAttendance = true;

  // Event Location (Default to FKOM if null)
  late final LatLng _eventLocation;
  late final int _radiusMeters;

  final GlobalKey<dynamic> _slideKey = GlobalKey(); // Key for accessing reset()

  @override
  void initState() {
    super.initState();
    _initUserInfo();
    _initLocation();
    _checkAttendanceStatus();
    _syncOfflineData();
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
    }
  }

  @override
  void dispose() {
    _positionStreamSubscription?.cancel();
    super.dispose();
  }

  void _initLocation() {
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
        if (permission == LocationPermission.denied) throw 'Location permissions are denied';
      }
      if (permission == LocationPermission.deniedForever) throw 'Location permissions are permanently denied.';
      
      // 2. Start Stream
      // distanceFilter: 5 means update only if moved 5 meters. Best practice for battery.
      const LocationSettings locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      );

      _positionStreamSubscription = Geolocator.getPositionStream(locationSettings: locationSettings).listen(
        (Position position) {
          _updateLocationState(position);
        },
        onError: (e) {
             if (mounted) {
               setState(() {
                  _locationError = e.toString();
                  _isCheckingLocation = false;
               });
             }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _locationError = e.toString();
          _isCheckingLocation = false;
        });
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

  // Legacy manual check removed/replaced
  Future<void> _checkUserLocation() async {
     // Just force update if needed, but stream handles it.
     // We can keep this for the Refresh button if we want to keep it as a fallback, 
     // but the requirement said "dont use refresh button".
     // So we'll just restart the listener if called.
     await _positionStreamSubscription?.cancel();
     _startListeningToLocationUpdates();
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
            String message = '';
            Color color = Colors.green;

            if (result == 'SUCCESS') {
              if (status == 'PRESENT') {
                 message = 'Mantap, Udah Absen! 🎉';
              } else if (status == 'LATE') {
                 message = 'Udah Absen (Telat), Thanks alasannya! ⏱️';
                 color = Colors.orange;
              } else {
                 message = 'Izin diterima, GWS/Semangat ya! 📩';
                 color = Colors.blue;
              }
            } else if (result == 'OFFLINE') {
               message = 'Yah Offline. Simpen dulu ya, nanti dikirim! 📡';
               color = Colors.orange;
            }

            ScaffoldMessenger.of(context).showSnackBar(
               SnackBar(content: Text(message), backgroundColor: color),
            );
            
            // Refresh State
           await _checkAttendanceStatus();
        }
      } catch (e) {
        if (context.mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(e.toString().replaceAll('Exception: ', '')),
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
           if (result == 'SUCCESS') {
             ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Sipp, Hati-hati di jalan ya! 👋'),
                  backgroundColor: Colors.blue,
                ),
             );
           }
            // Refresh State
           await _checkAttendanceStatus();
        }
      } catch (e) {
        if (context.mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(e.toString().replaceAll('Exception: ', '')),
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
    bool isEventActive = false;

    if (now.isBefore(startTime)) {
      statusText = 'BELUM MULAI';
      statusColor = const Color(0xFF4285F4);
    } else if (now.isAfter(endTime)) {
      statusText = 'UDAH TUTUP';
      statusColor = Colors.grey;
    } else {
      isEventActive = true;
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

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: Colors.black87),
        centerTitle: true,
        title: Text('Detail Kegiatan', style: AppTheme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          type == 'RAPAT' ? Icons.groups_rounded : Icons.work_rounded,
                          color: statusColor,
                          size: 48,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          statusText,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Action Buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed: _addToCalendar, 
                            icon: const Icon(Icons.calendar_month_rounded, color: Colors.blue),
                            tooltip: 'Masukin Kalender',
                            style: IconButton.styleFrom(backgroundColor: Colors.blue.withOpacity(0.1)),
                          ),
                          const SizedBox(width: 16),
                          IconButton(
                            onPressed: _setReminder, 
                            icon: const Icon(Icons.alarm_rounded, color: Colors.orange),
                            tooltip: 'Ingetin Gw',
                            style: IconButton.styleFrom(backgroundColor: Colors.orange.withOpacity(0.1)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Location Map Section
                Text('Posisi?', style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Container(
                  height: 250,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey[200]!),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      FlutterMap(
                        options: MapOptions(
                          initialCenter: _eventLocation,
                          initialZoom: 16.0,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                            subdomains: const ['a', 'b', 'c'],
                            userAgentPackageName: 'com.ghiffa.hima_ti_uniku',
                          ),
                          CircleLayer(
                            circles: [
                              CircleMarker(
                                point: _eventLocation,
                                color: Colors.blue.withOpacity(0.1),
                                borderColor: Colors.blue,
                                borderStrokeWidth: 2,
                                radius: _radiusMeters.toDouble(), // Display radius in meters (approximation)
                                useRadiusInMeter: true,
                              ),
                            ],
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: _eventLocation,
                                width: 40,
                                height: 40,
                                child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                              ),
                                if (_currentPosition != null)
                                  Marker(
                                    point: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
                                    width: 48, // Slightly larger for avatar
                                    height: 48,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            blurRadius: 8, 
                                            color: Colors.black.withOpacity(0.3),
                                            offset: const Offset(0, 2),
                                          )
                                        ],
                                        border: Border.all(color: Colors.white, width: 2),
                                      ),
                                      child: CircleAvatar(
                                        backgroundColor: Colors.blue,
                                        backgroundImage: _userAvatarUrl != null 
                                            ? NetworkImage(_userAvatarUrl!) 
                                            : null,
                                        child: _userAvatarUrl == null 
                                            ? const Icon(Icons.person, color: Colors.white, size: 24) 
                                            : null,
                                      ),
                                    ),
                                  ),
                            ],
                          ),
                        ],
                      ),
                      // Distance Overlay
                      Positioned(
                        bottom: 16,
                        left: 16,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [BoxShadow(blurRadius: 10, color: Colors.black12)],
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _isWithinRange ? Icons.check_circle : Icons.error,
                                color: _isWithinRange ? Colors.green : Colors.red,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _isCheckingLocation ? 'Nyari lokasi lo...' :
                                      _locationError != null ? _locationError! :
                                      _isWithinRange ? 'Sipp, posisi aman!' : 'Kejauhan bos, deketan lagi!',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (!_isCheckingLocation && _locationError == null)
                                    Text(
                                      'Jarak: ${_distanceInMeters.toStringAsFixed(0)}m (Max ${_radiusMeters}m)',
                                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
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

                const SizedBox(height: 24),

                // Info Section
                Text('When yh', style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey[100]!),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded, color: Colors.grey, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(dateString, style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text(timeString, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),

                Text('Detailnya Nih', style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey[100]!),
                  ),
                  child: Text(
                    description,
                    style: const TextStyle(color: Colors.black87, height: 1.5),
                  ),
                ),
                
                const SizedBox(height: 160), 
              ],
            ),
          ),
          
           if (_isLoadingAttendance) 
             const SizedBox.shrink()
           else 
             _buildBottomAction(),
        ],
      ),
    );
  }

  Widget _buildBottomAction() {
     if (_attendanceData != null) {
        final bool requiresCheckout = widget.event['requires_checkout'] ?? false;
        final bool isCheckedOut = _attendanceData!['check_out_time'] != null;
        final bool isPending = _attendanceData!['is_pending'] == true;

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
        
        if (requiresCheckout && !isCheckedOut) {
           // Checkout Logic - Only enable if within range
           return Positioned(
             left: 24, right: 24, bottom: 32,
             child: AnimatedOpacity(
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
             ),
           );
        }

        return Positioned(
          left: 24, right: 24, bottom: 32,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(16)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Text(
                  isCheckedOut ? 'UDAH KELAR 👋' : 'UDAH ABSEN (${_attendanceData!['status']})',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
          ),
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
