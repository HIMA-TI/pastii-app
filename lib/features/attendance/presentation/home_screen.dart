import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/custom_button.dart';
import 'package:intl/intl.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Mock Logic
  bool _isInsideRange = true; // Simulates GPS Range
  bool _isCheckedIn = false;
  DateTime? _checkInTime;
  DateTime? _checkOutTime;

  void _handleAttendance() {
    if (!_isInsideRange) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("You are outside the office range!"),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() {
      if (!_isCheckedIn) {
        _isCheckedIn = true;
        _checkInTime = DateTime.now();
      } else {
        _isCheckedIn = false;
        _checkOutTime = DateTime.now();
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isCheckedIn ? "Checked In Successfully!" : "Checked Out Successfully!"),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 24,
                        backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=11'), // Mock Image
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Michael Mitc",
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            "Lead UI/UX Designer",
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: const Icon(Icons.notifications_outlined),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // Calendar Strip (Static Mock)
              SizedBox(
                height: 80,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: 7,
                  itemBuilder: (context, index) {
                    bool isSelected = index == 3; // Mock selected
                    return Container(
                      width: 60,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? AppTheme.primaryColor : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: isSelected ? null : Border.all(color: Colors.grey[200]!),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "0${index + 6}",
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: isSelected ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Thu",
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: isSelected ? Colors.white.withOpacity(0.8) : AppTheme.secondaryColor,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 30),

              // Attendance Card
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
                    Row(
                      children: [
                        Expanded(
                          child: _buildTimeCard(
                            context,
                            "Check In",
                            _checkInTime,
                            Icons.login,
                            isActive: _isCheckedIn,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildTimeCard(
                            context,
                            "Check Out",
                            _checkOutTime,
                            Icons.logout,
                            isActive: !_isCheckedIn && _checkOutTime != null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 24),
                    Column(
                      children: [
                        Text(
                          DateFormat('hh:mm a').format(DateTime.now()),
                          style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            fontSize: 40,
                          ),
                        ),
                        Text(
                          DateFormat('EEEE, d MMMM yyyy').format(DateTime.now()),
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    
                    // Main Action Button
                    SlideActionBtn(
                      text: _isCheckedIn ? "Swipe to Check Out" : "Swipe to Check In",
                      onSubmit: _handleAttendance,
                      isInsideRange: _isInsideRange,
                    ),

                    const SizedBox(height: 16),
                    // Mock GPS Toggle for Testing
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Switch(
                          value: _isInsideRange,
                          onChanged: (value) {
                            setState(() {
                              _isInsideRange = value;
                            });
                          },
                          activeColor: AppTheme.primaryColor,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "Mock GPS: ${_isInsideRange ? 'Inside' : 'Outside'}",
                          style: TextStyle(
                            color: _isInsideRange ? Colors.green : Colors.red,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 30),
              
              // Stats Grid
              Row(
                children: [
                  Expanded(child: _buildStatCard("Break Time", "00:30 min", Icons.coffee, Colors.orange[100]!, Colors.orange)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildStatCard("Total Days", "28", Icons.calendar_today, Colors.blue[100]!, Colors.blue)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimeCard(BuildContext context, String title, DateTime? time, IconData icon, {bool isActive = false}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isActive ? AppTheme.primaryColor.withOpacity(0.1) : AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 20, color: AppTheme.primaryColor),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            time != null ? DateFormat('hh:mm a').format(time) : "--:--",
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          Text(
            time != null ? "On Time" : "Go Home",
            style: const TextStyle(fontSize: 10, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color bg, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ],
      ),
    );
  }
}

// Simple Slide to Action Mock (Button for now)
class SlideActionBtn extends StatelessWidget {
  final String text;
  final VoidCallback onSubmit;
  final bool isInsideRange;

  const SlideActionBtn({
    super.key,
    required this.text,
    required this.onSubmit,
    required this.isInsideRange,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onSubmit,
        style: ElevatedButton.styleFrom(
          backgroundColor: isInsideRange ? AppTheme.primaryColor : Colors.grey,
          padding: const EdgeInsets.symmetric(vertical: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(text),
      ),
    );
  }
}
