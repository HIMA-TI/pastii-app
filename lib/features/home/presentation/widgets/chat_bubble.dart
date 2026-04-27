import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/theme.dart';

class ChatBubble extends StatelessWidget {
  final String message;
  final String senderName;
  final String? senderAvatar;
  final String time;
  final bool isMe;
  final bool isDeleted;
  final bool isEdited;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onInfo;

  const ChatBubble({
    super.key,
    required this.message,
    required this.senderName,
    this.senderAvatar,
    required this.time,
    required this.isMe,
    this.isDeleted = false,
    this.isEdited = false,
    this.onEdit,
    this.onDelete,
    this.onInfo,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isMe) ...[
                CircleAvatar(
                  radius: 16,
                  backgroundImage: senderAvatar != null ? NetworkImage(senderAvatar!) : null,
                  onBackgroundImageError: (exception, stackTrace) {},
                  backgroundColor: Colors.grey[200],
                  child: senderAvatar == null 
                      ? Text(senderName[0].toUpperCase(), style: const TextStyle(fontSize: 12, color: Colors.grey)) 
                      : null,
                ),
                const SizedBox(width: 8),
              ],
              
              Flexible(
                child: Container(
                  padding: const EdgeInsets.only(left: 12, right: 8, top: 8, bottom: 8),
                  decoration: BoxDecoration(
                    color: isDeleted 
                        ? Colors.grey[300] 
                        : (isMe ? AppTheme.primaryColor : Colors.white),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isMe ? 16 : 4),
                      bottomRight: Radius.circular(isMe ? 4 : 16),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Message Content
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (!isMe && !isDeleted)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 4, right: 8),
                                      child: Text(
                                        senderName,
                                        style: GoogleFonts.poppins(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.primaryColor,
                                        ),
                                      ),
                                    ),
                                  
                                  if (isDeleted)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.block, size: 14, color: Colors.grey[600]),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            'Pesan ini telah dihapus',
                                            style: GoogleFonts.poppins(
                                              fontSize: 14,
                                              fontStyle: FontStyle.italic,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    Text(
                                      message,
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        color: isMe ? Colors.white : Colors.black87,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            
                            // Right Column: Menu (Top) + Time (Bottom)
                            const SizedBox(width: 8),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                // Menu Button
                                if (!isDeleted)
                                  SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: PopupMenuButton<String>(
                                      padding: EdgeInsets.zero,
                                      icon: Icon(
                                        Icons.keyboard_arrow_down, 
                                        size: 18, 
                                        color: isMe ? Colors.white.withValues(alpha: 0.7) : Colors.grey[400]
                                      ),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      onSelected: (value) {
                                        if (value == 'edit') onEdit?.call();
                                        if (value == 'delete') onDelete?.call();
                                        if (value == 'info') onInfo?.call();
                                      },
                                      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                                        if (isMe) ...[
                                          const PopupMenuItem<String>(
                                            value: 'edit',
                                            child: Row(children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Edit')]),
                                          ),
                                          const PopupMenuItem<String>(
                                            value: 'delete',
                                            child: Row(children: [Icon(Icons.delete, size: 18, color: Colors.red), SizedBox(width: 8), Text('Hapus', style: TextStyle(color: Colors.red))]),
                                          ),
                                          const PopupMenuDivider(),
                                        ],
                                        const PopupMenuItem<String>(
                                          value: 'info',
                                          child: Row(children: [Icon(Icons.info_outline, size: 18), SizedBox(width: 8), Text('Info')]),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  const SizedBox(height: 20), // Placeholder to keep alignment if deleted

                                // Time & Edit Status
                                Padding(
                                  padding: const EdgeInsets.only(top: 4), // Gap between menu and time (or pushed to bottom)
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (isEdited && !isDeleted) ...[
                                        Text(
                                          'diedit ',
                                          style: GoogleFonts.poppins(
                                            fontSize: 9,
                                            fontStyle: FontStyle.italic,
                                            color: isMe ? Colors.white.withValues(alpha: 0.7) : Colors.grey[500],
                                          ),
                                        ),
                                      ],
                                      Text(
                                        time,
                                        style: GoogleFonts.poppins(
                                          fontSize: 10,
                                          color: isDeleted 
                                            ? Colors.grey[500] 
                                            : (isMe ? Colors.white.withValues(alpha: 0.7) : Colors.grey[500]),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
