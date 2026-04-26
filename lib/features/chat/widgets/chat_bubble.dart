import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/message_model.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/navigation_service.dart';
import '../../../core/widgets/main_screen.dart';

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
    if (diff.inDays == 1) {
      return 'Hôm qua ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
    return '${time.day}/${time.month} ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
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
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('Sao chép'),
              onTap: () {
                Clipboard.setData(ClipboardData(text: message.content));
                Navigator.pop(context);
                onCopied?.call();
              },
            ),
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

  bool get _isImage {
    if (message.type == MessageType.image) return true;
    final c = message.content;
    return c.startsWith('/uploads/') &&
        RegExp(r'\.(jpg|jpeg|png|gif|webp)$', caseSensitive: false).hasMatch(c);
  }

  bool get _isPostShare => message.type == MessageType.postShare;

  String _resolveUrl(String path) {
    if (path.startsWith('http')) return path;
    return ApiClient.resolveUrl(path);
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
        padding: const EdgeInsets.only(
            left: AppSpacing.xl, right: AppSpacing.m, bottom: AppSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                GestureDetector(
                  onTap: () => _showContextMenu(context),
                  child: const Padding(
                    padding: EdgeInsets.only(right: 4, bottom: 4),
                    child: Icon(Icons.more_horiz,
                        size: 16, color: AppColors.textSecondary),
                  ),
                ),
                if (_isPostShare)
                  _buildPostShareCard(context, width, isMine: true)
                else if (_isImage)
                  _buildImageContent(width, isMine: true)
                else
                  Container(
                    constraints: BoxConstraints(maxWidth: width * 0.65),
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.m, vertical: AppSpacing.s),
                    decoration: const BoxDecoration(
                      color: Color(0xFF7B6CF6),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(18),
                        topRight: Radius.circular(18),
                        bottomLeft: Radius.circular(18),
                        bottomRight: Radius.circular(4),
                      ),
                    ),
                    child: Text(message.content,
                        style: const TextStyle(
                            color: Colors.white, fontSize: AppTextSize.body)),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (message.isEdited)
                  const Text('(Đã chỉnh sửa) ',
                      style: TextStyle(
                          fontSize: AppTextSize.small,
                          color: AppColors.textSecondary,
                          fontStyle: FontStyle.italic)),
                Text(_formatTime(message.time),
                    style: const TextStyle(
                        fontSize: AppTextSize.small,
                        color: AppColors.textSecondary)),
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
        padding: const EdgeInsets.only(
            left: AppSpacing.m, right: AppSpacing.xl, bottom: AppSpacing.m),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundImage:
                  avatarUrl != null ? NetworkImage(avatarUrl!) : null,
              backgroundColor: AppColors.border,
              child: avatarUrl == null
                  ? const Icon(Icons.person,
                      size: 18, color: AppColors.textSecondary)
                  : null,
            ),
            const SizedBox(width: AppSpacing.s),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_isPostShare)
                  _buildPostShareCard(context, width, isMine: false)
                else if (_isImage)
                  _buildImageContent(width, isMine: false)
                else
                  Container(
                    constraints: BoxConstraints(maxWidth: width * 0.65),
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.m, vertical: AppSpacing.s),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(4),
                        topRight: Radius.circular(18),
                        bottomLeft: Radius.circular(18),
                        bottomRight: Radius.circular(18),
                      ),
                      boxShadow: [
                        BoxShadow(
                            color: AppColors.shadow,
                            blurRadius: 4,
                            offset: Offset(0, 1))
                      ],
                    ),
                    child: Text(message.content,
                        style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: AppTextSize.body)),
                  ),
                const SizedBox(height: 4),
                Text(_formatTime(message.time),
                    style: const TextStyle(
                        fontSize: AppTextSize.small,
                        color: AppColors.textSecondary)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Card hiển thị bài viết được chia sẻ
  Widget _buildPostShareCard(BuildContext context, double width, {required bool isMine}) {
    final pd = message.postShareData;
    final authorName = pd?.authorName ?? '';
    final content = pd?.content ?? message.content;
    final imagePath = pd?.imagePath;
    final authorAvatar = pd?.authorAvatar;
    final initials = authorName.isNotEmpty
        ? authorName.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
        : '?';

    // Nếu có tin nhắn kèm theo (content của message)
    final extraMsg = message.content.trim();

    return Column(
      crossAxisAlignment:
          isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        // Tin nhắn kèm theo (nếu có)
        if (extraMsg.isNotEmpty)
          Container(
            constraints: BoxConstraints(maxWidth: width * 0.65),
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isMine ? const Color(0xFF7B6CF6) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: isMine
                  ? null
                  : const [BoxShadow(color: AppColors.shadow, blurRadius: 4)],
            ),
            child: Text(extraMsg,
                style: TextStyle(
                    color: isMine ? Colors.white : AppColors.textPrimary,
                    fontSize: AppTextSize.body)),
          ),

        // Card bài viết
        Container(
          width: width * 0.72,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: const [
              BoxShadow(color: AppColors.shadow, blurRadius: 6, offset: Offset(0, 2))
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ảnh bài viết (nếu có)
              if (imagePath != null)
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(12)),
                  child: Image.network(
                    _resolveUrl(imagePath),
                    width: double.infinity,
                    height: 140,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),

              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Author row
                    Row(children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: const Color(0xFF1565C0),
                        backgroundImage: authorAvatar != null
                            ? NetworkImage(_resolveUrl(authorAvatar))
                            : null,
                        child: authorAvatar == null
                            ? Text(initials,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold))
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(authorName,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 13),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ]),
                    const SizedBox(height: 8),

                    // Nội dung rút gọn
                    Text(
                      content.length > 100
                          ? '${content.substring(0, 100)}...'
                          : content,
                      style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 13,
                          height: 1.4),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Nút xem bài viết
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: Colors.grey.shade200)),
                ),
                child: TextButton(
                  onPressed: () {
                    final postId = pd?.postId;
                    if (postId != null && postId.isNotEmpty) {
                      // Lưu postId cần scroll
                      NavigationService.pendingScrollToPostId = postId;
                      // Navigate về MainScreen tab Home, xóa stack chat
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MainScreen(initialIndex: 0),
                        ),
                        (route) => false,
                      );
                    }
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: const RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.vertical(bottom: Radius.circular(12)),
                    ),
                  ),
                  child: const Text('Xem bài viết',
                      style: TextStyle(
                          color: Color(0xFF1565C0),
                          fontWeight: FontWeight.bold,
                          fontSize: 14)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImageContent(double width, {required bool isMine}) {
    return ClipRRect(
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(18),
        topRight: const Radius.circular(18),
        bottomLeft:
            isMine ? const Radius.circular(18) : const Radius.circular(4),
        bottomRight:
            isMine ? const Radius.circular(4) : const Radius.circular(18),
      ),
      child: Image.network(
        _resolveUrl(message.content),
        width: width * 0.55,
        height: 180,
        fit: BoxFit.cover,
        loadingBuilder: (_, child, progress) => progress == null
            ? child
            : Container(
                width: width * 0.55,
                height: 180,
                color: AppColors.border,
                child: const Center(child: CircularProgressIndicator())),
        errorBuilder: (_, __, ___) => Container(
          width: width * 0.55,
          height: 180,
          color: AppColors.border,
          child: const Icon(Icons.broken_image,
              color: AppColors.textSecondary, size: 40),
        ),
      ),
    );
  }

  Widget _buildRecalledBubble(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
          left: AppSpacing.xl, right: AppSpacing.m, bottom: AppSpacing.m),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.m, vertical: AppSpacing.s),
          decoration: BoxDecoration(
            color: Colors.transparent,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.delete_outline,
                  size: 16, color: AppColors.textSecondary),
              SizedBox(width: 6),
              Text('Tin nhắn đã bị xóa',
                  style: TextStyle(
                      fontSize: AppTextSize.caption,
                      color: AppColors.textSecondary,
                      fontStyle: FontStyle.italic)),
            ],
          ),
        ),
      ),
    );
  }
}
