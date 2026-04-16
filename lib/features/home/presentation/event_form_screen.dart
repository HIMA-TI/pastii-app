import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/custom_success_modal.dart';
import '../services/event_service.dart';

class EventFormScreen extends StatefulWidget {
  final Map<String, dynamic>? event;

  const EventFormScreen({super.key, this.event});

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late DateTime _startTime;
  late DateTime _endTime;
  String _type = 'EVENT'; // Default type
  bool _isActive = true;
  bool _requiresCheckout = true; // Default to true
  bool _isLoading = false;
  
  List<Map<String, dynamic>> _locations = [];
  int? _selectedLocationId;
  final TextEditingController _toleranceController = TextEditingController(text: '15');

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.event?['title'] ?? '');
    _descriptionController = TextEditingController(text: widget.event?['description'] ?? '');
    
    _fetchLocations();

    if (widget.event != null) {
      _startTime = DateTime.parse(widget.event!['start_time']).toLocal();
      _endTime = DateTime.parse(widget.event!['end_time']).toLocal();
      _type = widget.event!['type'] ?? 'EVENT';
      _isActive = widget.event!['is_active'] ?? true;
      _requiresCheckout = widget.event!['requires_checkout'] ?? true;
      _selectedLocationId = widget.event!['location_id'];
      _toleranceController.text = (widget.event!['late_tolerance_minutes'] ?? 15).toString();
    } else {
      final now = DateTime.now();
      _startTime = now;
      _endTime = now.add(const Duration(hours: 2));
    }
  }

  Future<void> _fetchLocations() async {
    try {
      final locs = await EventService().getAllLocations();
      if (mounted) {
        setState(() {
          _locations = locs;
          // default to first if create new (event is null) and current selection is null
          if (_selectedLocationId == null && _locations.isNotEmpty && widget.event == null) {
             _selectedLocationId = _locations.first['id'];
          }
        });
      }
    } catch (e) {
       // handle error
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _toleranceController.dispose();
    super.dispose();
  }

  Future<void> _selectDateTime(bool isStart) async {
    final initialDate = isStart ? _startTime : _endTime;
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initialDate),
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          );
        },
      );

      if (time != null && mounted) {
        setState(() {
          final newDateTime = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );

          if (isStart) {
            _startTime = newDateTime;
            if (_endTime.isBefore(_startTime)) {
              _endTime = _startTime.add(const Duration(hours: 2));
            }
          } else {
            _endTime = newDateTime;
          }
        });
      }
    }
  }

  Future<void> _saveEvent() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final eventData = {
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'start_time': _startTime.toUtc().toIso8601String(),
        'end_time': _endTime.toUtc().toIso8601String(),
        'type': _type,
        'is_active': _isActive,
        'requires_checkout': _requiresCheckout,
        'location_id': _selectedLocationId,
        'late_tolerance_minutes': int.tryParse(_toleranceController.text) ?? 15,
      };

      if (widget.event == null) {
        await EventService().createEvent(eventData);
      } else {
        await EventService().updateEvent(widget.event!['id'], eventData);
      }

      if (mounted) {
        await CustomSuccessModal.show(
          context,
          title: widget.event == null ? 'Event Berhasil Dibuat! 🎉' : 'Event Berhasil Diperbarui! ✅',
          message: widget.event == null
              ? 'Event baru telah ditambahkan ke jadwal.'
              : 'Perubahan event telah tersimpan.',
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
        title: Text(widget.event == null ? 'Create Event' : 'Edit Event', style: const TextStyle(color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black87),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _saveEvent,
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
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Event Title',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.isEmpty ? 'Please enter a title' : null,
              ),
              const SizedBox(height: 16),
              
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 24),

              DropdownButtonFormField<int>(
                isExpanded: true,
                initialValue: _selectedLocationId,
                decoration: const InputDecoration(
                  labelText: 'Location',
                  border: OutlineInputBorder(),
                ),
                items: _locations.map((loc) {
                  return DropdownMenuItem<int>(
                    value: loc['id'],
                    child: Text(
                      loc['name'] ?? 'Unknown',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedLocationId = val),
                 validator: (val) => val == null ? 'Please select a location' : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _toleranceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Late Tolerance (minutes)',
                  border: OutlineInputBorder(),
                  suffixText: 'min',
                ),
                validator: (val) => (int.tryParse(val ?? '') ?? -1) < 0 ? 'Invalid minutes' : null,
              ),
              const SizedBox(height: 24),
              
              const Text('Date & Time', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 16),
              
              _buildDateTimeRow('Start', _startTime, () => _selectDateTime(true)),
              const SizedBox(height: 12),
              _buildDateTimeRow('End', _endTime, () => _selectDateTime(false)),
              
              const SizedBox(height: 24),
              
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Event Type',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'EVENT', child: Text('Event (General)', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'MEETING', child: Text('Meeting (General)', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'RAPAT', child: Text('Rapat (Official)', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (val) => setState(() => _type = val!),
              ),
              
              const SizedBox(height: 24),
              
              SwitchListTile(
                title: const Text('Is Active?'),
                subtitle: const Text('Inactive events might be hidden'),
                value: _isActive,
                onChanged: (val) => setState(() => _isActive = val),
              ),
              SwitchListTile(
                title: const Text('Require Checkout?'),
                subtitle: const Text('If enabled, users must check out'),
                value: _requiresCheckout,
                onChanged: (val) => setState(() => _requiresCheckout = val),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateTimeRow(String label, DateTime dt, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today, size: 20, color: Colors.grey[600]),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                Text(
                  DateFormat('EEE, d MMM yyyy • HH:mm').format(dt),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Spacer(),
            const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
