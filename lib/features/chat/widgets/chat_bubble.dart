import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/message_model.dart';
import '../../../core/constants/app_constants.dart';

class ChatBubble extends StatelessWidget {
  final MessageModel message;
  final String? avatarUrl;
  final void Function(MessageModel msg)? onDelete;
  final void Function(MessageModel msg)? onRecall;
  final void Function(MessageModel msg)? onEdit;
  final void Function()? onCopied;

  const ChatBubble({
    super.key,
    required this.message,
    this.avatarUrl,
    this.onDelete,
    this.onRecall,
    this.onEdit,
    this.onCopied,
  });

  // Thời gian thật
  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inSeconds < 60) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) {
      final h = time.hour.toString().padLeft(2, '0');
      final m = time.minute.toString().padLeft(2, '0');
      return '$h:$m';
    }
    if (diff.inDays == 1) return 'Hôm qua ${time.hour.toString().padLeft(2,'0')}:${time.minute.toString().padLeft(2,'0')}';
    return '${time.day}/${time.month} ${time.hour.toString().padLeft(2,'0')}:${time.minute.toString().padLeft(2,'0')}';
  }

  void _showContextMenu(BuildContext context) {
    final canAct = message.isMine && message.status == MessageStatus.normal;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Sao chép — tất cả
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('Sao chép'),
              onTap: () {
                Clipboard.setData(ClipboardData(text: message.content));
                Navigator.pop(context);
                onCopied?.call();
              },
            ),
            // Chỉnh sửa — chỉ tin của mình
            if (canAct) ...[
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: Color(0xFF1565C0)),
                title: const Text('Chỉnh sửa'),
                onTap: () { Navigator.pop(context); onEdit?.call(message); },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Xóa tin nhắn', style: TextStyle(color: Colors.red)),
                onTap: () { Navigator.pop(context); onDelete?.call(message); },
              ),
            ],
          ],
        ),
      ),
    );
  }

  bool get _isImage => message.type == MessageType.image ||
      (message.content.startsWith('/uploads/') &&
          RegExp(r'\.(jpg|jpeg|png|gif|webp)$', caseSensitive: false).hasMatch(message.content));

  String _imageUrl(String path) {
    if (path.startsWith('http')) return path;
    return 'http://localhost:3000$path';
  }

  @override
  Widget build(BuildContext context) {
    if (message.status == MessageStatus.recalled) {
      return _buildRecalledBubble(context);
    }
    final width = MediaQuery.of(context).size.width;
    return message.isMine ? _buildMine(context, width) : _buildOther(context, width);
  }

  Widget _buildMine(BuildContext context, double width) {
    return GestureDetector(
      onLongPress: () => _showContextMenu(context),
      child: Padding(
        padding: const EdgeInsets.only(left: AppSpacing.xl, right: AppSpacing.m, bottom: AppSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Nút ... để mở options
                GestureDetector(
                  onTap: () => _showContextMenu(context),
                  child: const Padding(
                    padding: EdgeInsets.only(right: 4, bottom: 4),
                    child: Icon(Icons.more_horiz, size: 16, color: AppColors.textSecondary),
                  ),
                ),
                _isImage
                    ? _buildImageContent(width, isMine: true)
                    : Container(
                        constraints: BoxConstraints(maxWidth: width * 0.65),
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m, vertical: AppSpacing.s),
                        decoration: const BoxDecoration(
                          color: Color(0xFF7B6CF6),
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(18), topRight: Radius.circular(18),
                            bottomLeft: Radius.circular(18), bottomRight: Radius.circular(4),
                          ),
                        ),
                        child: Text(message.content,
                            style: const TextStyle(color: Colors.white, fontSize: AppTextSize.body)),
                      ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (message.isEdited)
                  const Text('(Đã chỉnh sửa) ',
                      style: TextStyle(fontSize: AppTextSize.small, color: AppColors.textSecondary, fontStyle: FontStyle.italic)),
                Text(_formatTime(message.time),
                    style: const TextStyle(fontSize: AppTextSize.small, color: AppColors.textSecondary)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOther(BuildContext context, double width) {
    return GestureDetector(
      onLongPress: () => _showContextMenu(context),
      child: Padding(
        padding: const EdgeInsets.only(left: AppSpacing.m, right: AppSpacing.xl, bottom: AppSpacing.m),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl!) : null,
              backgroundColor: AppColors.border,
              child: avatarUrl == null
                  ? const Icon(Icons.person, size: 18, color: AppColors.textSecondary) : null,
            ),
            const SizedBox(width: AppSpacing.s),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _isImage
                    ? _buildImageContent(width, isMine: false)
                    : Container(
                        constraints: BoxConstraints(maxWidth: width * 0.65),
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m, vertical: AppSpacing.s),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(4), topRight: Radius.circular(18),
                            bottomLeft: Radius.circular(18), bottomRight: Radius.circular(18),
                          ),
                          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 4, offset: Offset(0, 1))],
                        ),
                        child: Text(message.content,
                            style: const TextStyle(color: AppColors.textPrimary, fontSize: AppTextSize.body)),
                      ),
                const SizedBox(height: 4),
                Text(_formatTime(message.time),
                    style: const TextStyle(fontSize: AppTextSize.small, color: AppColors.textSecondary)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageContent(double width, {required bool isMine}) {
    return ClipRRect(
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(18), topRight: const Radius.circular(18),
        bottomLeft: isMine ? const Radius.circular(18) : const Radius.circular(4),
        bottomRight: isMine ? const Radius.circular(4) : const Radius.circular(18),
      ),
      child: Image.network(
        _imageUrl(message.content),
        width: width * 0.55, height: 180, fit: BoxFit.cover,
        loadingBuilder: (_, child, progress) => progress == null ? child
            : Container(width: width * 0.55, height: 180, color: AppColors.border,
                child: const Center(child: CircularProgressIndicator())),
        errorBuilder: (_, __, ___) => Container(
          width: width * 0.55, height: 180, color: AppColors.border,
          child: const Icon(Icons.broken_image, color: AppColors.textSecondary, size: 40),
        ),
      ),
    );
  }

  Widget _buildRecalledBubble(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.xl, right: AppSpacing.m, bottom: AppSpacing.m),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m, vertical: AppSpacing.s),
          decoration: BoxDecoration(
            color: Colors.transparent,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.delete_outline, size: 16, color: AppColors.textSecondary),
              SizedBox(width: 6),
              Text('Tin nhắn đã bị xóa',
                  style: TextStyle(fontSize: AppTextSize.caption, color: AppColors.textSecondary, fontStyle: FontStyle.italic)),
            ],
          ),
        ),
      ),
    );
  }
}
