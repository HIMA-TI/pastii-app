import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/admin_guard.dart';
import '../services/division_service.dart';
import 'division_form_screen.dart';

class ManageDivisionsScreen extends StatelessWidget {
  const ManageDivisionsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      AdminGuard(child: const _ManageDivisionsView());
}

class _ManageDivisionsView extends StatefulWidget {
  const _ManageDivisionsView();

  @override
  State<_ManageDivisionsView> createState() => _ManageDivisionsScreenState();
}

class _ManageDivisionsScreenState extends State<_ManageDivisionsView> {
  final DivisionService _divisionService = DivisionService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _divisions = [];

  @override
  void initState() {
    super.initState();
    _fetchDivisions();
  }

  Future<void> _fetchDivisions() async {
    setState(() => _isLoading = true);
    try {
      final divs = await _divisionService.getDivisions();
      setState(() => _divisions = divs);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading divisions: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteDivision(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Division?'),
        content: const Text('This may fail if users are assigned to this division.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
       try {
         await _divisionService.deleteDivision(id);
         _fetchDivisions(); // Refresh list
       } catch (e) {
         if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
         }
       }
    }
  }

  void _navigateToForm({Map<String, dynamic>? division}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => DivisionFormScreen(division: division)),
    );

    if (result == true) {
      _fetchDivisions(); // Refresh if saved
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Kelola Divisi', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black87),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToForm(),
        backgroundColor: AppTheme.primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator()) 
        : _divisions.isEmpty 
          ? const Center(child: Text('No divisions found'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _divisions.length,
              itemBuilder: (context, index) {
                final div = _divisions[index];

                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.grey[200]!),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: CircleAvatar(
                      backgroundColor: Colors.purple.withValues(alpha: 0.1),
                      child: const Icon(Icons.group, color: Colors.purple),
                      // Optional: load logo_url if present
                      // foregroundImage: div['logo_url'] != null ? NetworkImage(div['logo_url']) : null,
                    ),
                    title: Text(
                      div['name'] ?? 'Untitled',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    subtitle: Text(
                      div['description'] ?? 'No description',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: PopupMenuButton(
                      icon: const Icon(Icons.more_vert),
                      onSelected: (value) {
                        if (value == 'edit') {
                          _navigateToForm(division: div);
                        } else if (value == 'delete') {
                          _deleteDivision(div['id']);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [Icon(Icons.edit, size: 20), SizedBox(width: 8), Text('Edit')],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [Icon(Icons.delete, size: 20, color: Colors.red), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.red))],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
