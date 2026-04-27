import 'package:hima_ti_uniku/core/utils/error_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/admin_provider.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/custom_success_modal.dart';
import '../../../../core/widgets/admin_guard.dart';

// ──────────────────────────────────────────────────────────────────
// Status helpers
// ──────────────────────────────────────────────────────────────────
const _statusLabels = {
  'pending':   'Menunggu',
  'active':    'Aktif',
  'suspended': 'Ditangguhkan',
  'rejected':  'Ditolak',
};

const _statusIcons = {
  'pending':   Icons.hourglass_top_rounded,
  'active':    Icons.check_circle_rounded,
  'suspended': Icons.pause_circle_filled_rounded,
  'rejected':  Icons.cancel_rounded,
};

Color _statusColor(String status) {
  switch (status) {
    case 'active':    return const Color(0xFF1B5E20);
    case 'pending':   return const Color(0xFFF57F17);
    case 'suspended': return const Color(0xFF455A64);
    case 'rejected':  return const Color(0xFFB71C1C);
    default:          return Colors.grey;
  }
}

// ──────────────────────────────────────────────────────────────────
// Screen
// ──────────────────────────────────────────────────────────────────
class AdminUserManagementScreen extends ConsumerStatefulWidget {
  const AdminUserManagementScreen({super.key});

  @override
  ConsumerState<AdminUserManagementScreen> createState() =>
      _AdminUserManagementScreenState();
}

class _AdminUserManagementScreenState
    extends ConsumerState<AdminUserManagementScreen> {
  // Track which userId is currently being updated (to show per-row loading)
  String? _loadingUserId;

  Future<void> _updateStatus(String userId, String newStatus) async {
    if (!mounted) return;
    setState(() => _loadingUserId = userId);
    try {
      final service = ref.read(adminServiceProvider);
      await service.updateMemberStatus(userId, newStatus);
      if (mounted) {
        await CustomSuccessModal.show(
          context,
          title: 'Status Diperbarui! ✅',
          message:
              'Status anggota berhasil diubah menjadi "${_statusLabels[newStatus]}".',
        );
        ref.invalidate(membersProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorHelper.getFriendlyMessage(e)), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingUserId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: const Text('Kelola Anggota',
              style: TextStyle(color: Colors.black87)),
          backgroundColor: Colors.white,
          elevation: 0,
          leading: const BackButton(color: Colors.black87),
          centerTitle: true,
        ),
        body: ref.watch(membersProvider).when(
              loading: () => const Center(
                  child: CircularProgressIndicator(color: AppTheme.primaryColor)),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (members) {
                if (members.isEmpty) {
                  return const Center(child: Text('Belum ada anggota.'));
                }
                return ListView.separated(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: members.length,
                  separatorBuilder: (_, _) => const Divider(height: 1, indent: 56),
                  itemBuilder: (context, index) => _MemberTile(
                    member: members[index],
                    isLoading: _loadingUserId == members[index]['id'],
                    onStatusChanged: _updateStatus,
                  ),
                );
              },
            ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────
// Member Tile — extracted for clarity and to avoid rebuild of entire list
// ──────────────────────────────────────────────────────────────────
class _MemberTile extends StatelessWidget {
  final Map<String, dynamic> member;
  final bool isLoading;
  final Future<void> Function(String userId, String newStatus) onStatusChanged;

  const _MemberTile({
    required this.member,
    required this.isLoading,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    final String userId  = member['id'];
    final String name    = member['full_name'] ?? 'No Name';
    final String role    = member['role'] ?? 'USER';
    final String status  = member['status'] ?? 'pending';
    final String? nim    = member['nim'] as String?;
    final Color sColor   = _statusColor(status);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      // Leading: Avatar with initial
      leading: CircleAvatar(
        backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.12),
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: const TextStyle(
              color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
        ),
      ),

      // Title: name + ADMIN badge — wrapped so it never overflows
      title: Row(
        children: [
          Flexible(
            child: Text(
              name,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 14),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (role == 'ADMIN') ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.circular(4)),
              child: const Text('ADMIN',
                  style: TextStyle(
                      fontSize: 9,
                      color: Colors.white,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ],
      ),

      // Subtitle: NIM + current status chip
      subtitle: Row(
        children: [
          if (nim != null) ...[
            Flexible(
              child: Text(
                nim,
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
          ],
          // Color-coded status chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: sColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: sColor.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_statusIcons[status] ?? Icons.help_outline,
                    size: 11, color: sColor),
                const SizedBox(width: 4),
                Text(
                  _statusLabels[status] ?? status,
                  style: TextStyle(
                      fontSize: 11,
                      color: sColor,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),


      // Trailing: loading indicator OR popup menu
      trailing: isLoading
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppTheme.primaryColor),
            )
          : PopupMenuButton<String>(
              tooltip: 'Ubah Status',
              icon: const Icon(Icons.more_vert, color: Colors.grey),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 4,
              onSelected: (newStatus) => onStatusChanged(userId, newStatus),
              itemBuilder: (_) => _statusLabels.entries.map((entry) {
                final c = _statusColor(entry.key);
                return PopupMenuItem<String>(
                  value: entry.key,
                  child: Row(
                    children: [
                      Icon(_statusIcons[entry.key], color: c, size: 18),
                      const SizedBox(width: 10),
                      Text(entry.value,
                          style: TextStyle(
                              color: c, fontWeight: FontWeight.w600)),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }
}
