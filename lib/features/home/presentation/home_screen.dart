import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/home_providers.dart';
import 'widgets/skeletons.dart';
import '../../../core/theme/theme.dart';
import 'widgets/home_header.dart';
import 'widgets/attendance_card.dart';
import 'widgets/division_selection_modal.dart';
import 'widgets/event_card.dart';
import 'event_detail_screen.dart';
import 'activity_history_screen.dart';
import '../../../core/theme/tech_pattern_painter.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    _checkDivision();
    ref.read(eventServiceProvider).syncPendingCheckIns();
  }

  Future<void> _checkDivision() async {
    await Future.delayed(const Duration(milliseconds: 100));
    if (!mounted) return;

    final divisionId = await ref.read(divisionServiceProvider).getUserDivision();

    if (divisionId == null && mounted) {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const DivisionSelectionModal(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final todayEventsAsync = ref.watch(todayEventsProvider);
    final activityAsync = ref.watch(recentActivityProvider);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.primaryColor,
            Color(0xFF061A13), // Deep dark green for tech look
          ],
        ),
      ),
      child: CustomPaint(
        painter: TechPatternPainter(
          color: Colors.white.withValues(alpha: 0.05),
          density: 1.5,
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
          child: Column(
            children: [
              // Dark Header section
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 24, 24, 32),
                child: HomeHeader(),
              ),

              // White overlapping sheet
              Expanded(
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF0F4F8),
                    borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                    child: RefreshIndicator(
                      onRefresh: () async {
                        await Future.wait([
                          ref.refresh(todayEventsProvider.future),
                          ref.refresh(recentActivityProvider.future),
                        ]);
                      },
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Data Loading with Dart 3 Pattern Matching
                            switch (todayEventsAsync) {
                              AsyncData(:final value) => _buildEventsContent(value),
                              AsyncError(:final error) => Text('Error loading events: $error'),
                              _ => _buildSkeletonContent(),
                            },

                            const SizedBox(height: 24),

                            // Your Activity Header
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
                                      MaterialPageRoute(
                                        builder: (context) => const ActivityHistoryScreen(),
                                      ),
                                    );
                                  },
                                  child: const Text('Lihat Semua'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Dynamic Activity Feed
                            switch (activityAsync) {
                              AsyncData(:final value) => _buildActivityContent(value),
                              AsyncError(:final error) => Text('Error loading activity: $error'),
                              _ => ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: 3,
                                  itemBuilder: (context, index) => const SkeletonActivityCard(),
                                ),
                            },

                            const SizedBox(height: 100), // Space for bottom button
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildSkeletonContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ringkasan Presensi',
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
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.25,
          children: List.generate(4, (index) => const SkeletonAttendanceCard()),
        ),
        const SizedBox(height: 24),
        Text(
          "Agenda Terdekat",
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
          itemBuilder: (context, index) => const SkeletonEventCard(),
        ),
      ],
    );
  }

  Widget _buildEventsContent(List<Map<String, dynamic>> events) {
    final now = DateTime.now();

    final agendaEvents = events.where((event) {
      final endTime = DateTime.parse(
              event['start_time']?.toString() ?? DateTime.now().toIso8601String())
          .toLocal();
      final eventEndStr = event['end_time']?.toString();
      final eventEnd = eventEndStr != null
          ? DateTime.parse(eventEndStr).toLocal()
          : endTime.add(const Duration(hours: 1));

      if (now.isAfter(eventEnd)) return false;

      final attendanceList = event['attendance'] as List<dynamic>? ?? [];
      if (attendanceList.isNotEmpty) return false;

      return true;
    }).toList();

    final totalEvents = events.length;
    int attended = 0;
    int onTime = 0;
    int late = 0;

    for (var event in events) {
      final attendanceList = event['attendance'] as List<dynamic>? ?? [];
      if (attendanceList.isNotEmpty) {
        attended++;
        final status = attendanceList.first['status'];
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
        Text(
          'Ringkasan Presensi',
          style: AppTheme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: AttendanceCard(
                  title: 'Agenda',
                  value: totalEvents.toString(),
                  subtitle: 'Jadwal aktif',
                  icon: Icons.calendar_today_rounded,
                  iconColor: AppTheme.primaryColor,
                  iconBgColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AttendanceCard(
                  title: 'Hadir',
                  value: attended.toString(),
                  subtitle: 'Absen masuk',
                  icon: Icons.check_circle_outlined,
                  iconColor: AppTheme.primaryColor,
                  iconBgColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: AttendanceCard(
                  title: 'Gercep',
                  value: onTime.toString(),
                  subtitle: 'Hadir on-time',
                  icon: Icons.access_time_rounded,
                  iconColor: AppTheme.primaryColor,
                  iconBgColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AttendanceCard(
                  title: 'Telat',
                  value: late.toString(),
                  subtitle: 'Hadir terlambat',
                  icon: Icons.warning_rounded,
                  iconColor: const Color(0xFFFF8A65),
                  iconBgColor: const Color(0xFFFF8A65).withValues(alpha: 0.1),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          "Agenda Terdekat",
          style: AppTheme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        if (agendaEvents.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey[100]!),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.collections_bookmark_rounded,
                    size: 48,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  "Yeay, Kosong!",
                  style: AppTheme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Belum ada agenda buat 7 hari ke depan.",
                  textAlign: TextAlign.center,
                  style: AppTheme.textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                    height: 1.5,
                  ),
                ),
              ],
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: agendaEvents.length,
            itemBuilder: (context, index) {
              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EventDetailScreen(
                        event: agendaEvents[index],
                      ),
                    ),
                  ).then((_) {
                    ref.invalidate(todayEventsProvider);
                    ref.invalidate(recentActivityProvider);
                  });
                },
                child: EventCard(event: agendaEvents[index]),
              );
            },
          ),
      ],
    );
  }

  Widget _buildActivityContent(List<Map<String, dynamic>> activities) {
    if (activities.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: const Center(
          child: Text('Belum ada aktivitas nih'),
        ),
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
              ref.invalidate(todayEventsProvider);
              ref.invalidate(recentActivityProvider);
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
                        ? Colors.orange.withValues(alpha: 0.1)
                        : AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isPending ? Icons.cloud_upload : Icons.login_rounded,
                    color: isPending ? Colors.orange : AppTheme.primaryColor,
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
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${DateFormat('HH:mm').format(checkInTime)} WIB',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      isPending
                          ? 'Lagi Dikirim'
                          : (activity['status'] == 'PERMIT'
                              ? (activity['notes']?.toString().split(':')[0] ?? 'Izin')
                              : (event is Map && 
                                 event['requires_checkout'] == true && 
                                 activity['check_out_time'] == null
                                  ? 'Belum Checkout'
                                  : (isLate
                                      ? (() {
                                          try {
                                            final eventStart = DateTime.parse(
                                                    event['start_time'].toString())
                                                .toLocal();
                                            final diff =
                                                checkInTime.difference(eventStart);
                                            final mins = diff.inMinutes;
                                            if (mins < 60) return 'Telat $mins mnt';
                                            final hours = diff.inHours;
                                            final remainingMins = mins % 60;
                                            if (remainingMins == 0) {
                                              return 'Telat $hours jam';
                                            }
                                            return 'Telat $hours jam $remainingMins mnt';
                                          } catch (e) {
                                            return 'Telat';
                                          }
                                        })()
                                      : 'Gercep'))),
                      style: TextStyle(
                        color: isPending
                            ? Colors.orange
                            : (activity['status'] == 'PERMIT'
                                ? Colors.blue
                                : (event is Map && 
                                   event['requires_checkout'] == true && 
                                   activity['check_out_time'] == null
                                    ? Colors.orangeAccent
                                    : (isLate ? Colors.red : Colors.grey))),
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
  }
}
