import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'package:intl/intl.dart';

class EventCard extends StatelessWidget {
  final Map<String, dynamic> event;

  const EventCard({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    final title = event['title']?.toString() ?? 'Event';
    final type = event['type']?.toString() ?? 'EVENT';
    
    final startTimeStr = event['start_time']?.toString() ?? DateTime.now().toIso8601String();
    final endTimeStr = event['end_time']?.toString() ?? DateTime.now().add(const Duration(hours: 1)).toIso8601String();
    final startTime = DateTime.parse(startTimeStr).toLocal();
    final endTime = DateTime.parse(endTimeStr).toLocal();
    
    final toleranceParams = event['late_tolerance_minutes'] ?? 10;
    
    final now = DateTime.now();
    
    // Status Logic
    String statusText;
    Color statusColor;
    Color paramColor;

    if (now.isBefore(startTime)) {
      statusText = 'BELUM MULAI';
      statusColor = const Color(0xFF4285F4); // Blue
      paramColor = const Color(0xFF4285F4).withValues(alpha: 0.1);
    } else if (now.isAfter(endTime)) {
      statusText = 'SELESAI'; // Or "KELAR"
      statusColor = Colors.grey;
      paramColor = Colors.grey.withValues(alpha: 0.1);
    } else {
      // Ongoing
      final lateThreshold = startTime.add(Duration(minutes: toleranceParams));
      
      if (now.isAfter(lateThreshold)) {
        statusText = 'TELAT';
        statusColor = const Color(0xFFFF6F61); // Red/Orange
        paramColor = const Color(0xFFFF6F61).withValues(alpha: 0.1);
      } else {
        statusText = 'DIBUKA'; // Or "GAS ABSEN"
        statusColor = AppTheme.primaryColor; // Green
        paramColor = AppTheme.primaryColor.withValues(alpha: 0.1);
      }
    }
    
    // Check if user has attended
    // The query returns 'attendance' as a List<dynamic> (joined table)
    // If list is not empty, user has attended.
    final List<dynamic> attendanceList = event['attendance'] ?? [];
    final bool isAttended = attendanceList.isNotEmpty;

    if (isAttended) {
      final attendance = attendanceList.first;
      final bool isPending = attendance['is_pending'] == true;

      if (isPending) {
         statusText = 'LAGI DIKIRIM...';
         statusColor = Colors.orange;
         paramColor = Colors.orange.withValues(alpha: 0.1);
      } else {
         statusText = 'UDAH ABSEN';
         statusColor = Colors.green;
         paramColor = Colors.green.withValues(alpha: 0.1);
      }
    }

    // Date Format
    final timeFormat = DateFormat('HH:mm');
    final timeString = '${timeFormat.format(startTime)} - ${timeFormat.format(endTime)}';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[200]!), // Darker border
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04), // Stronger shadow
            blurRadius: 15, // Larger blur
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Row(
            children: [
              // Icon Container
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: paramColor, 
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  isAttended ? Icons.check_circle_rounded : (type == 'RAPAT' ? Icons.groups_rounded : Icons.work_rounded),
                  color: statusColor,
                ),
              ),
              const SizedBox(width: 16),
              
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            statusText,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeString,
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                    ),
                    if (event['description'] != null && event['description'].toString().isNotEmpty)
                      Text(
                        event['description'].toString(),
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
          
          // Optional: Overlay for "Checked In" visual flair
          if (isAttended)
             Positioned(
               right: 0,
               top: 0,
               child: Container(
                 padding: const EdgeInsets.all(4),
                 decoration: BoxDecoration(
                   color: Colors.green.withValues(alpha: 0.1),
                   shape: BoxShape.circle,
                 ),
                 child: Icon(
                    statusColor == Colors.orange ? Icons.cloud_upload : Icons.check, 
                    size: 14, 
                    color: statusColor
                 ),
               ),
             ),
        ],
      ),
    );
  }
}
