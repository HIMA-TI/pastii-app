import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'division_community_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'menu_screen.dart';
import '../../../../core/services/notification_service.dart';
import 'calendar_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  final NotificationService _notificationService = NotificationService();

  final List<Widget> _screens = [
    const HomeScreen(),
    const CalendarScreen(),
    const ProfileScreen(), // Center Item overrides this usually, or this is the screen for center
    const DivisionCommunityScreen(),
    const MenuScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _setupNotifications();
    _subscribeToNewEvents();
  }

  Future<void> _setupNotifications() async {
    await _notificationService.initialize();
    await _notificationService.scheduleDailyFunNotification();
  }

  void _subscribeToNewEvents() {
    // Listen to INSERT on 'events' table
    Supabase.instance.client
        .channel('public:events')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'events',
          callback: (payload) {
            final newEvent = payload.newRecord;
            final title = newEvent['title'] ?? 'Event Baru!';
            final type = newEvent['type'] ?? 'Event';

            _notificationService.showNotification(
              id:
                  newEvent['id'] ??
                  DateTime.now().millisecondsSinceEpoch % 100000,
              title: '📢 Ada $type Baru Nih!',
              body: "$title baru aja ditambahin. Cek sekarang yuk!",
            );
          },
        )
        .subscribe();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, // Allows body to scroll behind the floating bar
      body: IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.only(left: 24, right: 24, bottom: 16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(
              0xFF2A2A2A,
            ).withValues(alpha: 0.95), // Dark sleek background
            borderRadius: BorderRadius.circular(40), // Pill shape
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildNavItem(0, Icons.home_rounded),
              _buildNavItem(1, Icons.calendar_month_rounded),
              _buildNavItem(
                2,
                Icons.person_rounded,
              ), // Alternatively face/user icon
              _buildNavItem(3, Icons.groups_rounded),
              _buildNavItem(4, Icons.grid_view_rounded),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon) {
    bool isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => _onItemTapped(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: isSelected ? Colors.white : Colors.white54,
          size: 24,
        ),
      ),
    );
  }
}
