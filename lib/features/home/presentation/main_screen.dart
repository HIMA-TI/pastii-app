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
               id: newEvent['id'] ?? DateTime.now().millisecondsSinceEpoch % 100000, 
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
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: AppTheme.primaryColor,
          unselectedItemColor: Colors.grey,
          showSelectedLabels: false,
          showUnselectedLabels: false,
          elevation: 0,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_rounded),
              label: 'Calendar',
            ),
            BottomNavigationBarItem(
              icon: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryColor.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Icon(Icons.person_rounded, color: Colors.white),
              ),
              label: 'Profile',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.groups_rounded),
              label: 'Community',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.grid_view_rounded),
              label: 'Menu',
            ),
          ],
        ),
      ),
    );
  }
}
