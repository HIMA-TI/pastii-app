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
          _error = 'Failed to load divisions. Please check your connection.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveSelection() async {
    if (_selectedDivisionId == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await _divisionService.updateUserDivision(_selectedDivisionId!);
      if (mounted) {
        Navigator.of(context).pop(true); // Return true to indicate success
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to save selection. Try again.';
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
                  color: AppTheme.primaryColor.withOpacity(0.1),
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
              else
                Flexible(
                  child: Container(
                    constraints: const BoxConstraints(maxHeight: 300),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _divisions.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final division = _divisions[index];
                        final isSelected = _selectedDivisionId == division['id'];
                        
                        return InkWell(
                          onTap: () {
                            setState(() {
                              _selectedDivisionId = division['id'];
                            });
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                            decoration: BoxDecoration(
                              color: isSelected ? AppTheme.primaryColor.withOpacity(0.1) : Colors.white,
                              border: Border.all(
                                color: isSelected ? AppTheme.primaryColor : Colors.grey[300]!,
                                width: isSelected ? 2 : 1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        division['name'] ?? 'Division',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: isSelected ? AppTheme.primaryColor : Colors.black87,
                                          fontSize: 16,
                                        ),
                                      ),
                                      if (division['description'] != null)
                                        Text(
                                          division['description'],
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                    ],
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(Icons.check_circle_rounded, color: AppTheme.primaryColor),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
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
