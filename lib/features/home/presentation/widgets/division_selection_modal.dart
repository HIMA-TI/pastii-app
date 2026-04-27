import 'package:hima_ti_uniku/core/utils/error_helper.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import '../../services/division_service.dart';

class DivisionSelectionModal extends StatefulWidget {
  const DivisionSelectionModal({super.key});

  @override
  State<DivisionSelectionModal> createState() => _DivisionSelectionModalState();
}

class _DivisionSelectionModalState extends State<DivisionSelectionModal> {
  final DivisionService _divisionService = DivisionService();
  
  List<Map<String, dynamic>> _divisions = [];
  int? _selectedDivisionId;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDivisions();
  }

  Future<void> _loadDivisions() async {
    try {
      final divisions = await _divisionService.getDivisions();
      if (mounted) {
        setState(() {
          _divisions = divisions;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ErrorHelper.getFriendlyMessage(e);
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveSelection() async {
    if (_selectedDivisionId == null) {
       setState(() => _error = 'Silakan pilih divisi terlebih dahulu.');
       return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await _divisionService.updateUserDivision(_selectedDivisionId!);
      if (mounted) {
        Navigator.of(context).pop(true); // Return true to indicate success
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ErrorHelper.getFriendlyMessage(e);
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Prevent back button
    return PopScope(
      canPop: false,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Illustration or Icon
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.groups_rounded, 
                  color: AppTheme.primaryColor,
                  size: 40,
                ),
              ),
              const SizedBox(height: 24),
              
              Text(
                'Select Your Division',
                style: AppTheme.textTheme.displayMedium?.copyWith(fontSize: 22),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Please choose your division to continue.',
                style: AppTheme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              if (_isLoading)
                const CircularProgressIndicator()
              else if (_error != null)
                Column(
                  children: [
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                    TextButton(onPressed: _loadDivisions, child: const Text('Retry'))
                  ],
                )
              else if (_divisions.isEmpty)
                Text(
                  'Belum ada data divisi di server database. Silakan laporkan ini kepada pengurus.',
                  style: AppTheme.textTheme.bodyMedium?.copyWith(color: Colors.red),
                  textAlign: TextAlign.center,
                )
              else
                DropdownButtonFormField<int>(
                  initialValue: _selectedDivisionId,
                  decoration: InputDecoration(
                    labelText: 'Pilih Divisi HIMA TI',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.grey[100],
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                  icon: const Icon(Icons.arrow_drop_down_rounded, color: AppTheme.primaryColor),
                  items: _divisions.map((div) {
                    return DropdownMenuItem<int>(
                      value: div['id'] as int,
                      child: Text(div['name'] ?? 'Unknown Division', style: const TextStyle(fontWeight: FontWeight.w500)),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedDivisionId = val;
                      _error = null;
                    });
                  },
                ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_selectedDivisionId == null || _isSaving) ? null : _saveSelection,
                  child: _isSaving 
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                      : const Text('Join Division'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
