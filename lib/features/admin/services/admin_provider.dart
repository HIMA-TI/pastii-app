import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'admin_service.dart';

final adminServiceProvider = Provider<AdminService>((ref) => AdminService());

final membersProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final service = ref.watch(adminServiceProvider);
  return await service.getMembers();
});
