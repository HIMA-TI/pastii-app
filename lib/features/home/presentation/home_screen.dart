import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'widgets/skeletons.dart';
import '../../../core/theme/theme.dart';
import 'widgets/home_header.dart';
import 'widgets/date_selector.dart';
import 'widgets/attendance_card.dart';
import 'widgets/slide_action_button.dart';
import '../../auth/services/auth_service.dart';
import '../../home/services/division_service.dart';
import 'widgets/division_selection_modal.dart';

import 'widgets/event_card.dart';
import '../../home/services/event_service.dart';
import 'event_detail_screen.dart';
import 'activity_history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    _checkDivision();
    EventService().syncPendingCheckIns(); // Try syncing when app opens
  }

  Future<void> _checkDivision() async {
    // Small delay to ensure build context is ready (or use microtask)
    await Future.delayed(const Duration(milliseconds: 100));
    
    // Check if user has a division
    if (!mounted) return;
    final divisionService = DivisionService();
    final divisionId = await divisionService.getUserDivision();

    if (divisionId == null && mounted) {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const DivisionSelectionModal(),
      );
    }
  }

  void _handleCheckIn(BuildContext context) async {
      // Mock Check In Action
      // In real app, call Supabase
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Checking in...'),
          backgroundColor: AppTheme.primaryColor,
          duration: Duration(seconds: 2),
        ),
      );
      
      // Simulate delay
      await Future.delayed(const Duration(seconds: 2));
      
      if (context.mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Successfully Checked In!'),
              backgroundColor: Colors.green,
            ),
         );
      }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(() {});
             // Wait for UI to update (FutureBuilder will re-run)
             await Future.delayed(const Duration(milliseconds: 500)); 
          },
          child: Stack(
            children: [
              SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(), // Ensure scroll is possible even if content is short
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const HomeHeader(),
                    const SizedBox(height: 32),


                    // Data Loading
                    FutureBuilder<List<Map<String, dynamic>>>(
                      future: EventService().getTodayEvents(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                           return Column(
                             crossAxisAlignment: CrossAxisAlignment.start,
                             children: [
                               // Events Skeleton
                               Text(
                                 "Agenda Hari Ini",
                                 style: AppTheme.textTheme.bodyLarge?.copyWith(
                                   fontWeight: FontWeight.bold,
                                   fontSize: 18,
                                   color: Colors.black87,
                                 ),
                               ),
                               const SizedBox(height: 16),
                               ListView.builder(
                                 shrinkWrap: true,
                                 physics: const NeverScrollableScrollPhysics(),
                                 itemCount: 3,
                                 itemBuilder: (_, __) => const SkeletonEventCard(),
                               ),
                               
                               const SizedBox(height: 32),
                               
                               // Stats Skeleton
                               Text(
                                 'Statistik Lo',
                                 style: AppTheme.textTheme.bodyLarge?.copyWith(
                                   fontWeight: FontWeight.bold,
                                   fontSize: 18,
                                   color: Colors.black87,
                                 ),
                               ),
                               const SizedBox(height: 16),
                               GridView.count(
                                 crossAxisCount: 2,
                                 shrinkWrap: true,
                                 physics: const NeverScrollableScrollPhysics(),
                                 mainAxisSpacing: 16,
                                 crossAxisSpacing: 16,
                                 childAspectRatio: 1.1,
                                 children: List.generate(4, (index) => const SkeletonAttendanceCard()),
                               ),
                             ],
                           );
                        }
                        if (snapshot.hasError) {
                           return Text('Error loading events: ${snapshot.error}');
                        }
                        
                        final events = snapshot.data ?? [];
                        
                        // Calculate Stats
                        final totalEvents = events.length;
                        int attended = 0;
                        int onTime = 0;
                        int late = 0;

                        for (var event in events) {
                           final attendanceList = event['attendance'] as List<dynamic>? ?? [];
                           if (attendanceList.isNotEmpty) {
                              attended++;
                              final status = attendanceList.first['status'];
                              // Assume PENDING items count towards their intended status or default to ON TIME for now?
                              // Since we preserved status even for pending items, we can use it directly!
                              if (status == 'LATE') {
                                 late++;
                              } else {
                                 onTime++;
                              }
                           }
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                             // Today's Events Section
                             Text(
                               "Agenda Hari Ini",
                               style: AppTheme.textTheme.bodyLarge?.copyWith(
                                 fontWeight: FontWeight.bold,
                                 fontSize: 18,
                                 color: Colors.black87,
                               ),
                             ),
                             const SizedBox(height: 16),
                             
                             if (events.isEmpty)
                               Container(
                                 padding: const EdgeInsets.all(16),
                                 decoration: BoxDecoration(
                                   color: Colors.white, 
                                   borderRadius: BorderRadius.circular(12),
                                   border: Border.all(color: Colors.grey[200]!),
                                 ),
                                 child: const Center(child: Text('Hari ini kosong, gass ngopi! ☕')),
                               )
                             else
                               ListView.builder(
                                 shrinkWrap: true,
                                 physics: const NeverScrollableScrollPhysics(),
                                 itemCount: events.length,
                                 itemBuilder: (context, index) {
                                    return GestureDetector(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => EventDetailScreen(event: events[index]),
                                          ),
                                        ).then((_) {
                                           // Refresh home screen on return
                                           setState(() {}); 
                                        });
                                      },
                                      child: EventCard(event: events[index]),
                                    );
                                 },
                               ),
                             
                             const SizedBox(height: 32),
                             
                             // Today Attendance Header
                             Text(
                               'Statistik Lo',
                               style: AppTheme.textTheme.bodyLarge?.copyWith(
                                 fontWeight: FontWeight.bold,
                                 fontSize: 18,
                                 color: Colors.black87,
                               ),
                             ),
                             const SizedBox(height: 16),
                             
                             // Grid
                             GridView.count(
                               crossAxisCount: 2,
                               shrinkWrap: true,
                               physics: const NeverScrollableScrollPhysics(),
                               mainAxisSpacing: 16,
                               crossAxisSpacing: 16,
                               childAspectRatio: 1.1, // Adjust for card shape
                               children: [
                                 AttendanceCard(
                                   title: 'Total Agenda',
                                   value: totalEvents.toString(),
                                   subtitle: 'Jadwal Aktif',
                                   icon: Icons.calendar_today_rounded,
                                   iconColor: AppTheme.primaryColor,
                                   iconBgColor: AppTheme.primaryColor.withOpacity(0.1),
                                 ),
                                 AttendanceCard(
                                   title: 'Udah Hadir',
                                   value: attended.toString(),
                                   subtitle: 'Kali Absen',
                                   icon: Icons.check_circle_outlined,
                                   iconColor: AppTheme.primaryColor,
                                   iconBgColor: AppTheme.primaryColor.withOpacity(0.1),
                                 ),
                                 AttendanceCard(
                                   title: 'Gercep',
                                   value: onTime.toString(),
                                   subtitle: 'Anak Sholeh!',
                                   icon: Icons.access_time_rounded,
                                   iconColor: AppTheme.primaryColor, 
                                   iconBgColor: AppTheme.primaryColor.withOpacity(0.1),
                                 ),
                                 AttendanceCard(
                                   title: 'Telat',
                                   value: late.toString(),
                                   subtitle: 'Istigfar!',
                                   icon: Icons.warning_rounded,
                                   iconColor: const Color(0xFFFF8A65), // Orange-ish
                                   iconBgColor: const Color(0xFFFF8A65).withOpacity(0.1),
                                 ),
                               ],
                             ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 32),
                     
                    // Your Activity
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                          Text(
                          'Riwayat Terakhir',
                          style: AppTheme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.black87,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                             Navigator.push(
                               context,
                               MaterialPageRoute(builder: (context) => const ActivityHistoryScreen()),
                             );
                          },
                          child: const Text('Lihat Semua'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    // Dynamic Activity Feed
                    FutureBuilder<List<Map<String, dynamic>>>(
                      future: EventService().getRecentActivity(),
                      builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                             return ListView.builder(
                               shrinkWrap: true,
                               physics: const NeverScrollableScrollPhysics(),
                               itemCount: 3,
                               itemBuilder: (_, __) => const SkeletonActivityCard(),
                             );
                          }
                          if (snapshot.hasError) {
                             return Text('Error: ${snapshot.error}');
                          }
                          
                          final activities = snapshot.data ?? [];
                          
                          if (activities.isEmpty) {
                             return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey[200]!),
                                ),
                                child: const Center(child: Text('Belum ada aktivitas nih')),
                             );
                          }

                          return ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: activities.length,
                            itemBuilder: (context, index) {
                               final activity = activities[index];
                               final event = activity['events'];
                               final checkInTime = DateTime.parse(activity['check_in_time']).toLocal();
                               
                               // Status formatting
                               final bool isPending = activity['is_pending'] == true;
                               final bool isLate = activity['status'] == 'LATE';
                               
                                return GestureDetector(
                                  onTap: () {
                                     Navigator.push(
                                       context,
                                       MaterialPageRoute(
                                         builder: (context) => EventDetailScreen(event: event),
                                       ),
                                     ).then((_) {
                                        setState(() {});
                                     });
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
                                                  color: isPending 
                                                     ? Colors.orange.withOpacity(0.1) 
                                                     : AppTheme.primaryColor.withOpacity(0.1),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: Icon(
                                                  isPending ? Icons.cloud_upload : Icons.login_rounded, 
                                                  color: isPending ? Colors.orange : AppTheme.primaryColor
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
                                                           DateFormat('MMMM d, yyyy').format(checkInTime), 
                                                           style: TextStyle(color: Colors.grey[500], fontSize: 12),
                                                         ),
                                                     ],
                                                 ),
                                             ),
                                             Column(
                                                 crossAxisAlignment: CrossAxisAlignment.end,
                                                 children: [
                                                     Text(
                                                       DateFormat('h:mm a').format(checkInTime), 
                                                       style: const TextStyle(fontWeight: FontWeight.bold)
                                                     ),
                                                     Text(
                                                       isPending ? 'Lagi Dikirim' : (isLate ? 'Telat' : (activity['status'] == 'PERMIT' ? (activity['notes']?.toString().split(':')[0] ?? 'Izin') : 'Gercep')), 
                                                       style: TextStyle(
                                                         color: isPending 
                                                            ? Colors.orange 
                                                            : (isLate ? Colors.red : (activity['status'] == 'PERMIT' ? Colors.blue : Colors.grey)), 
                                                         fontSize: 12
                                                       ),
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

                    const SizedBox(height: 100), // Space for bottom button
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
