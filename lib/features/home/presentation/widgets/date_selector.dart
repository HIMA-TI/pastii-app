import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/theme.dart';

class DateSelector extends StatelessWidget {
  const DateSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    // Generate dates: Today - 1, Today, Today + 1, Today + 2
    final dates = List.generate(4, (index) => now.add(Duration(days: index - 1)));

    return SizedBox(
      height: 85,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: dates.length,
        separatorBuilder: (_, _) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final date = dates[index];
          final isSelected = index == 1; // Today is selected (index 1)

          return Container(
            width: 70,
            decoration: BoxDecoration(
              color: isSelected ? AppTheme.primaryColor : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: isSelected ? null : Border.all(color: Colors.grey[200]!),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  DateFormat('dd').format(date),
                  style: AppTheme.textTheme.bodyLarge?.copyWith(
                    color: isSelected ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('E').format(date),
                  style: AppTheme.textTheme.bodyMedium?.copyWith(
                    color: isSelected ? Colors.white.withValues(alpha: 0.8) : Colors.grey,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
