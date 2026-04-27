import 'package:flutter/material.dart';

class DivisionMembersScreen extends StatelessWidget {
  final String divisionName;
  final List<Map<String, dynamic>> members;

  const DivisionMembersScreen({
    super.key,
    required this.divisionName,
    required this.members,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50], // Light background
      appBar: AppBar(
        title: Text(
          'Anggota $divisionName',
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: members.isEmpty
          ? const Center(child: Text('Belum ada anggota.'))
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3, // 3 Columns
                crossAxisSpacing: 16,
                mainAxisSpacing: 24,
                childAspectRatio: 0.75, // Taller for name/role
              ),
              itemCount: members.length,
              itemBuilder: (context, index) {
                final member = members[index];
                final name = member['full_name'] ?? 'Member';
                final avatarUrl = member['avatar_url'];
                // final email = member['email']; // Optional: Display email/angkatan if needed

                return Column(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: avatarUrl != null
                              ? Image.network(
                                  avatarUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Image.asset('assets/images/placeholder_avatar.png', fit: BoxFit.cover),
                                )
                              : Image.asset('assets/images/placeholder_avatar.png', fit: BoxFit.cover),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    // Optional: Role or Status
                    /*
                    const SizedBox(height: 2),
                    Text(
                      'Anggota', 
                      style: TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                    */
                  ],
                );
              },
            ),
    );
  }
}
