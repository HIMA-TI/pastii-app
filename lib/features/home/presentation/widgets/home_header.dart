import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/theme.dart';
import '../../../auth/services/auth_provider.dart';

class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Inject automatically via Riverpod
    final userState = ref.watch(authProvider);
    final user = userState.value;
    // Fallback name if no metadata - extract first name
    final String fullName =
        user?.userMetadata?['full_name'] ??
        user?.email?.split('@').first ??
        'Member';
    final String firstName = fullName.split(' ').first;

    final hour = DateTime.now().hour;
    String greeting;
    if (hour >= 4 && hour < 11) {
      greeting = "Pagi cuy! Gaspol terus hari ini,";
    } else if (hour >= 11 && hour < 15) {
      greeting = "Siang bro! Lanjut push aktivitasnya,";
    } else if (hour >= 15 && hour < 18) {
      greeting = "Sore euy! Waktunya chill bentaran,";
    } else {
      greeting = "Malem sob! Udahan dulu, waktunya rehat,";
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Row: Icons and Avatar
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Left: Grid/Menu Icon
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.grid_view_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),

            // Right: Bell and Avatar
            Row(
              children: [
                // Notification Bell
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                // Avatar
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.network(
                      user?.userMetadata?['avatar_url'] ??
                          user?.userMetadata?['picture'] ??
                          'https://i.pravatar.cc/150?u=hima_ti',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(Icons.account_circle, size: 48, color: Colors.grey);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 32),

        // Greeting Texts
        Text(
          greeting,
          style: AppTheme.textTheme.bodyMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "What's up, $firstName!",
          style: AppTheme.textTheme.displayLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.white,
            fontSize: 28,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
      ],
    );
  }
}
