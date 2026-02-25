import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/theme.dart';
import '../services/event_service.dart';
import 'event_detail_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, List<Map<String, dynamic>>> _events = {};
  List<Map<String, dynamic>> _selectedDayEvents = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _fetchEventsForMonth(_focusedDay);
  }

  /// Normalize date to remove time part for map keys
  DateTime _normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  Future<void> _fetchEventsForMonth(DateTime month) async {
    setState(() => _isLoading = true);
    
    // Calculate range: First day of month to Last day of month
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59);

    try {
      final eventsList = await EventService().getEventsRange(start, end);
      
      final Map<DateTime, List<Map<String, dynamic>>> newEvents = {};
      
      for (var event in eventsList) {
        final eventDate = DateTime.parse(event['start_time']).toLocal();
        final key = _normalizeDate(eventDate);
        
        if (newEvents[key] == null) {
          newEvents[key] = [];
        }
        newEvents[key]!.add(event);
      }

      if (mounted) {
        setState(() {
          _events = newEvents;
          _isLoading = false;
          // Refresh selected day events if it's in the loaded range
          if (_selectedDay != null) {
            _selectedDayEvents = _getEventsForDay(_selectedDay!);
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      print("Error loading calendar: $e");
    }
  }

  List<Map<String, dynamic>> _getEventsForDay(DateTime day) {
    return _events[_normalizeDate(day)] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Agenda HIMA', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.primaryColor),
            onPressed: () => _fetchEventsForMonth(_focusedDay),
          )
        ],
      ),
      body: Column(
        children: [
          _buildTableCalendar(),
          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 8),
          Expanded(child: _buildEventList()),
        ],
      ),
    );
  }

  Widget _buildTableCalendar() {
    return TableCalendar(
      firstDay: DateTime.now().subtract(const Duration(days: 365)),
      lastDay: DateTime.now().add(const Duration(days: 365)),
      focusedDay: _focusedDay,
      calendarFormat: CalendarFormat.month,
      selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
      eventLoader: _getEventsForDay,
      startingDayOfWeek: StartingDayOfWeek.monday,
      headerStyle: HeaderStyle(
        titleCentered: true,
        formatButtonVisible: false,
        titleTextStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        leftChevronIcon: const Icon(Icons.chevron_left, color: AppTheme.primaryColor),
        rightChevronIcon: const Icon(Icons.chevron_right, color: AppTheme.primaryColor),
      ),
      calendarStyle: CalendarStyle(
        selectedDecoration: const BoxDecoration(
          color: AppTheme.primaryColor,
          shape: BoxShape.circle,
        ),
        todayDecoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.3),
          shape: BoxShape.circle,
        ),
        markerDecoration: const BoxDecoration(
          color: AppTheme.secondaryColor,
          shape: BoxShape.circle,
        ),
        markersMaxCount: 3,
      ),
      onDaySelected: (selectedDay, focusedDay) {
        if (!isSameDay(_selectedDay, selectedDay)) {
          setState(() {
            _selectedDay = selectedDay;
            _focusedDay = focusedDay;
            _selectedDayEvents = _getEventsForDay(selectedDay);
          });
        }
      },
      onPageChanged: (focusedDay) {
        _focusedDay = focusedDay;
        _fetchEventsForMonth(focusedDay);
      },
    );
  }

  Widget _buildEventList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_selectedDayEvents.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy, size: 60, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No events on ${DateFormat('EEE, d MMM').format(_selectedDay!)}',
              style: TextStyle(color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _selectedDayEvents.length,
      itemBuilder: (context, index) {
        final event = _selectedDayEvents[index];
        final startTime = DateTime.parse(event['start_time']).toLocal();
        final endTime = DateTime.parse(event['end_time']).toLocal();
        final isMeeting = event['type'] == 'MEETING' || event['type'] == 'RAPAT';

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey[200]!),
          ),
          elevation: 0,
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: divContainer(
              isMeeting ? Icons.groups : Icons.event,
              isMeeting ? Colors.orange : AppTheme.primaryColor,
            ),
            title: Text(
              event['title'] ?? 'Untitled',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      '${DateFormat('HH:mm').format(startTime)} - ${DateFormat('HH:mm').format(endTime)}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                  ],
                ),
                if (event['locations'] != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.location_on, size: 14, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          event['locations']['name'] ?? 'Unknown Location',
                          style: TextStyle(color: Colors.grey[600], fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            onTap: () {
               Navigator.push(
                 context,
                 MaterialPageRoute(builder: (context) => EventDetailScreen(event: event)),
               );
            },
          ),
        );
      },
    );
  }

  Widget divContainer(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color),
    );
  }
}
