import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/theme.dart';
import '../../services/division_service.dart';
import 'chat_bubble.dart';

class DivisionChatSection extends StatefulWidget {
  final int divisionId;
  final String divisionName;

  const DivisionChatSection({
    super.key,
    required this.divisionId,
    required this.divisionName,
  });

  @override
  State<DivisionChatSection> createState() => _DivisionChatSectionState();
}

class _DivisionChatSectionState extends State<DivisionChatSection> {
  final DivisionService _divisionService = DivisionService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = true;
  RealtimeChannel? _subscription;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _subscribeToChat();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    if (_subscription != null) _supabase.removeChannel(_subscription!);
    super.dispose();
  }

  Future<void> _loadMessages() async {
    try {
      final messages = await _divisionService.getDivisionMessages(widget.divisionId);
      if (mounted) {
        setState(() {
          _messages = messages;
          _isLoading = false;
        });
        _scrollToBottom();
        _divisionService.markChatAsRead(widget.divisionId);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _subscribeToChat() {
    _subscription = _divisionService.subscribeToMessages(widget.divisionId, (payload) async {
      final eventType = payload.eventType;
      final newRecord = payload.newRecord;
      final oldRecord = payload.oldRecord;

      if (!mounted) return;

      if (eventType == PostgresChangeEvent.insert) {
        // Handle New Message
        // Filter by division_id since we removed server-side filter
        if (newRecord['division_id'] != widget.divisionId) return;

        final newMessageId = newRecord['id'];
        if (_messages.any((m) => m['id'] == newMessageId)) return;

        final currentUser = _supabase.auth.currentUser;
        Map<String, dynamic> messageWithProfile = Map.from(newRecord);

        if (newRecord['user_id'] == currentUser?.id) {
          messageWithProfile['profiles'] = {
            'full_name': currentUser?.userMetadata?['full_name'] ?? 'Saya',
            'avatar_url': currentUser?.userMetadata?['avatar_url'],
          };
        } else {
          try {
             // Fetch sender profile using rpc or cached data would be better, but select is okay for now
             final profile = await _supabase.from('profiles').select('full_name, avatar_url').eq('id', newRecord['user_id']).single();
             messageWithProfile['profiles'] = profile;
          } catch (_) {
             messageWithProfile['profiles'] = {'full_name': 'User', 'avatar_url': null};
          }
        }

        if (mounted) {
          setState(() {
            _messages.add(messageWithProfile);
          });
          _scrollToBottom();
          _divisionService.markChatAsRead(widget.divisionId);
        }
      } else if (eventType == PostgresChangeEvent.update) {
        // Handle Edit / Soft Delete
        final msgId = newRecord['id'];
        final index = _messages.indexWhere((m) => m['id'].toString() == msgId.toString());

        if (index != -1) {
          setState(() {
            final oldMsg = _messages[index];
            _messages[index] = {
              ...oldMsg,
              ...newRecord,
            };
          });
        }
      } else if (eventType == PostgresChangeEvent.delete) {
        final msgId = oldRecord['id'];
        if (msgId != null) {
          setState(() {
            _messages.removeWhere((m) => m['id'].toString() == msgId.toString());
          });
        }
      }
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 100,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();

    // Optimistic Update
    final currentUser = _supabase.auth.currentUser;
    final tempId = DateTime.now().millisecondsSinceEpoch;
    final optimisticMessage = {
      'id': tempId,
      'user_id': currentUser?.id,
      'content': text,
      'created_at': DateTime.now().toIso8601String(),
      'profiles': {
        'full_name': currentUser?.userMetadata?['full_name'] ?? 'Saya',
        'avatar_url': currentUser?.userMetadata?['avatar_url'],
      }
    };

    setState(() {
      _messages.add(optimisticMessage);
    });
    _scrollToBottom();

    try {
      await _divisionService.sendMessage(widget.divisionId, text);
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.removeWhere((m) => m['id'] == tempId);
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal mengirim pesan')));
      }
    }
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year && date1.month == date2.month && date1.day == date2.day;
  }

  Widget _buildDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final dateToCheck = DateTime(date.year, date.month, date.day);

    String label;
    if (dateToCheck == today) {
      label = 'Hari Ini';
    } else if (dateToCheck == yesterday) {
      label = 'Kemarin';
    } else {
      label = DateFormat('d MMMM yyyy', 'id_ID').format(date);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
  
  // --- Actions ---

  Future<void> _showEditDialog(Map<String, dynamic> msg) async {
    if (msg['is_deleted'] == true) return;
    final editController = TextEditingController(text: msg['content']);
    
    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Pesan'),
        content: TextField(
          controller: editController,
          decoration: const InputDecoration(hintText: 'Tulis pesan baru...'),
          maxLines: 3,
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final router = Navigator.of(dialogContext);
              final messenger = ScaffoldMessenger.of(context);
              router.pop();
              try {
                await _divisionService.editMessage(msg['id'], editController.text.trim());
              } catch (e) {
                if (mounted) messenger.showSnackBar(SnackBar(content: Text('Gagal edit: $e')));
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    editController.dispose();
  }

  void _showDeleteConfirmation(int messageId) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Pesan?'),
        content: const Text('Pesan akan dihapus untuk semua orang dan tidak bisa dikembalikan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
          TextButton(
            onPressed: () async {
              final router = Navigator.of(dialogContext);
              final messenger = ScaffoldMessenger.of(context);
              router.pop();
              try {
                await _divisionService.deleteMessage(messageId);
              } catch (e) {
                if (mounted) messenger.showSnackBar(SnackBar(content: Text('Gagal hapus: $e')));
              }
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showMessageInfo(Map<String, dynamic> msg) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Info Pesan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _divisionService.getMessageReadBy(widget.divisionId, DateTime.parse(msg['created_at'])),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text('Belum ada yang membaca.'),
                    );
                  }
                  final readers = snapshot.data!;
                  return ListView.builder(
                    shrinkWrap: true,
                    itemCount: readers.length,
                    itemBuilder: (context, index) {
                      final reader = readers[index];
                      final profile = reader['profiles'];
                      final time = DateFormat('HH:mm, d MMM').format(DateTime.parse(reader['last_read_at']).toLocal());
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: profile['avatar_url'] != null ? NetworkImage(profile['avatar_url']) : null,
                          onBackgroundImageError: (exception, stackTrace) {},
                          child: profile['avatar_url'] == null ? const Icon(Icons.person) : null,
                        ),
                        title: Text(profile['full_name'] ?? 'User'),
                        subtitle: Text('Dibaca: $time'),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        Expanded(
          child: _messages.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      Text("Belum ada obrolan.", style: TextStyle(color: Colors.grey[400])),
                      Text("Mulai diskusi sekarang!", style: TextStyle(color: Colors.grey[400])),
                    ],
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.only(top: 16, bottom: 16),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final msg = _messages[index];
                    final currentUser = _supabase.auth.currentUser;
                    final isMe = msg['user_id'] == currentUser?.id;
                    final profile = msg['profiles'] as Map<String, dynamic>?;
                    final senderName = profile?['full_name'] ?? 'Unknown';
                    final senderAvatar = profile?['avatar_url'];
                    final createdAt = DateTime.parse(msg['created_at']).toLocal();
                    final timeStr = DateFormat('HH:mm').format(createdAt);

                    bool showDateHeader = false;
                    if (index == 0) {
                      showDateHeader = true;
                    } else {
                      final prevMsg = _messages[index - 1];
                      final prevDate = DateTime.parse(prevMsg['created_at']).toLocal();
                      if (!_isSameDay(createdAt, prevDate)) {
                        showDateHeader = true;
                      }
                    }

                    return Column(
                      children: [
                        if (showDateHeader) _buildDateHeader(createdAt),
                        ChatBubble(
                          message: msg['content'],
                          senderName: senderName,
                          senderAvatar: senderAvatar,
                          time: timeStr,
                          isMe: isMe,
                          isDeleted: msg['is_deleted'] ?? false,
                          isEdited: msg['edited_at'] != null,
                          onEdit: isMe ? () => _showEditDialog(msg) : null,
                          onDelete: isMe ? () => _showDeleteConfirmation(msg['id']) : null,
                          onInfo: () => _showMessageInfo(msg),
                        ),
                      ],
                    );
                  },
                ),
        ),
        _buildMessageInput(),
      ],
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _messageController,
                  decoration: const InputDecoration(
                    hintText: 'Tulis pesan...',
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                  minLines: 1,
                  maxLines: 4,
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: _sendMessage,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: AppTheme.primaryColor,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
