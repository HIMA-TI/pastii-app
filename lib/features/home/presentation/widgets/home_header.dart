import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import '../../../auth/services/auth_service.dart';
import '../../services/division_service.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    // Fallback name if no metadata
    final String displayName = user?.userMetadata?['full_name'] ?? user?.email?.split('@').first ?? 'Member';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              // Profile Image Placeholder
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  image: DecorationImage(
                    image: NetworkImage(
                      user?.userMetadata?['avatar_url'] ?? 
                      user?.userMetadata?['picture'] ?? 
                      'https://i.pravatar.cc/150?u=hima_ti'
                    ),
                    fit: BoxFit.cover,
                  ),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: AppTheme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        fontSize: 18,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    FutureBuilder<String?>(
                      future: DivisionService().getUserDivisionName(),
                      builder: (context, snapshot) {
                        return Text(
                          snapshot.data ?? 'HIMA TI Member', // Fallback while loading or if null
                          style: AppTheme.textTheme.bodyMedium?.copyWith(
                             color: AppTheme.primaryColor,
                             fontWeight: FontWeight.bold,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        
        // Notification Icon
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: const Icon(
            Icons.notifications_none_rounded,
            color: Colors.black87,
            size: 24,
          ),
        ),
      ],
    );
  }
}
