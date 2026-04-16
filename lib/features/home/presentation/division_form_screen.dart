import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/custom_success_modal.dart';
import '../services/division_service.dart';

class DivisionFormScreen extends StatefulWidget {
  final Map<String, dynamic>? division;

  const DivisionFormScreen({super.key, this.division});

  @override
  State<DivisionFormScreen> createState() => _DivisionFormScreenState();
}

class _DivisionFormScreenState extends State<DivisionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descController;
  late TextEditingController _logoController;
  
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.division?['name'] ?? '');
    _descController = TextEditingController(text: widget.division?['description'] ?? '');
    _logoController = TextEditingController(text: widget.division?['logo_url'] ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _logoController.dispose();
    super.dispose();
  }

  Future<void> _saveDivision() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final data = {
        'name': _nameController.text.trim(),
        'description': _descController.text.trim(),
        'logo_url': _logoController.text.trim().isEmpty ? null : _logoController.text.trim(),
      };

      if (widget.division == null) {
        await DivisionService().createDivision(data);
      } else {
        await DivisionService().updateDivision(widget.division!['id'], data);
      }

      if (mounted) {
        await CustomSuccessModal.show(
          context,
          title: widget.division == null ? 'Divisi Berhasil Dibuat! 🎉' : 'Divisi Berhasil Diperbarui! ✅',
          message: widget.division == null
              ? 'Divisi baru sudah ditambahkan ke daftar.'
              : 'Perubahan data divisi telah tersimpan.',
          onClosed: () => Navigator.pop(context, true),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.division == null ? 'Add Division' : 'Edit Division', style: const TextStyle(color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black87),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _saveDivision,
            icon: _isLoading 
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) 
              : const Icon(Icons.check, color: AppTheme.primaryColor),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Division Name',
                  border: OutlineInputBorder(),
                  hintText: 'e.g. Divisi Multimedia',
                ),
                validator: (value) => value == null || value.isEmpty ? 'Please enter a name' : null,
              ),
              const SizedBox(height: 16),
              
              TextFormField(
                controller: _descController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                  hintText: 'Brief description of the division',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _logoController,
                decoration: const InputDecoration(
                  labelText: 'Logo URL (Optional)',
                  border: OutlineInputBorder(),
                  hintText: 'https://example.com/logo.png',
                ),
                keyboardType: TextInputType.url,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
