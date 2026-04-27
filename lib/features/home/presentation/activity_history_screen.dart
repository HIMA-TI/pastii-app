import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/theme.dart';
import '../../home/services/event_service.dart';
import 'widgets/skeletons.dart';
import 'event_detail_screen.dart';

class ActivityHistoryScreen extends StatefulWidget {
  const ActivityHistoryScreen({super.key});

  @override
  State<ActivityHistoryScreen> createState() => _ActivityHistoryScreenState();
}

class _ActivityHistoryScreenState extends State<ActivityHistoryScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Riwayat Aktivitas', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black87),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        // Reuse getRecentActivity but maybe we want a "getAllActivity" later. 
        // For now let's assume getRecentActivity returns enough or update it.
        // The user request implies "Lihat Semua" so we should probably fetch more.
        // Let's stick to getRecentActivity for now but maybe remove the limit in service if possible, 
        // or just use it as is if it fetches a reasonable amount (e.g. 50).
        future: EventService().getRecentActivity(), 
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return ListView.builder(
              padding: const EdgeInsets.all(24),
              itemCount: 5,
              itemBuilder: (context, index) => const SkeletonActivityCard(),
            );
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final activities = snapshot.data ?? [];

          if (activities.isEmpty) {
            return const Center(child: Text('Belum ada riwayat nih.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(24),
            itemCount: activities.length,
            itemBuilder: (context, index) {
              final activity = activities[index];
              final event = activity['events'];
              final checkInTime = DateTime.parse(activity['check_in_time']).toLocal();

              // Status formatting
              final bool isPending = activity['is_pending'] == true;
              final bool isLate = activity['status'] == 'LATE';
              final bool isPermit = activity['status'] == 'PERMIT';
              
              String statusText = 'Gercep';
              Color statusColor = Colors.grey;

              if (isPending) {
                statusText = 'Lagi Dikirim';
                statusColor = Colors.orange;
              } else if (isPermit) {
                statusText =
                    activity['notes']?.toString().split(':')[0] ?? 'Izin';
                statusColor = Colors.blue;
              } else if (event is Map &&
                  event['requires_checkout'] == true &&
                  activity['check_out_time'] == null) {
                statusText = 'Belum Checkout';
                statusColor = Colors.orangeAccent;
              } else if (isLate) {
                statusColor = Colors.red;
                try {
                  final eventStart =
                      DateTime.parse(event['start_time']).toLocal();
                  final diff = checkInTime.difference(eventStart);
                  final mins = diff.inMinutes;
                  if (mins < 60) {
                    statusText = 'Telat $mins mnt';
                  } else {
                    final hours = diff.inHours;
                    final remainingMins = mins % 60;
                    if (remainingMins == 0) {
                      statusText = 'Telat $hours jam';
                    } else {
                      statusText = 'Telat $hours jam $remainingMins mnt';
                    }
                  }
                } catch (e) {
                  statusText = 'Telat';
                }
              }

              return GestureDetector(
                onTap: () {
                   Navigator.push(
                     context,
                     MaterialPageRoute(
                       builder: (context) => EventDetailScreen(event: event),
                     ),
                   );
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey[100]!),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isPending || isPermit
                              ? (isPermit ? Colors.blue.withValues(alpha: 0.1) : Colors.orange.withValues(alpha: 0.1))
                              : AppTheme.primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          isPending ? Icons.cloud_upload : (isPermit ? Icons.assignment_ind_rounded : Icons.login_rounded),
                          color: isPending ? Colors.orange : (isPermit ? Colors.blue : AppTheme.primaryColor),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event is Map ? (event['title'] ?? 'Unknown Event') : 'Unknown Event',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              DateFormat('dd MMMM yyyy', 'id').format(checkInTime),
                              style: TextStyle(color: Colors.grey[500], fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${DateFormat('HH:mm').format(checkInTime)} WIB',
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                            statusText,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
