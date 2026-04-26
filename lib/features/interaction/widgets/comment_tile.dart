import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/comment_model.dart';
import '../../../core/services/api_client.dart';

class CommentTile extends StatefulWidget {
  final CommentModel comment;
  final bool isReply;
  final VoidCallback? onReply;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;
  final VoidCallback? onLike;
  final VoidCallback? onShowLikes;

  const CommentTile({
    super.key,
    required this.comment,
    this.isReply = false,
    this.onReply,
    this.onDelete,
    this.onEdit,
    this.onLike,
    this.onShowLikes,
  });

  @override
  State<CommentTile> createState() => _CommentTileState();
}

class _CommentTileState extends State<CommentTile> {
  @override
  Widget build(BuildContext context) {
    final c = widget.comment;
    return Padding(
      padding: EdgeInsets.only(left: widget.isReply ? 48 : 0, bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          CircleAvatar(
            backgroundColor: Color(c.avatarColorValue),
            radius: widget.isReply ? 16 : 20,
            backgroundImage: c.avatarUrl != null
                ? NetworkImage(ApiClient.resolveUrl(c.avatarUrl!))
                : null,
            child: c.avatarUrl == null
                ? Text(c.authorInitials,
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: widget.isReply ? 10 : 12))
                : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Bubble + nút options
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onLongPress: _showOptions,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(c.authorName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold, fontSize: 13)),
                                  const Spacer(),
                                  _TimeAgoText(createdAt: c.createdAt, fallback: c.timeAgo),
                                ],
                              ),
                              const SizedBox(height: 4),
                              if (c.content.isNotEmpty)
                                Text(c.content, style: const TextStyle(fontSize: 14, height: 1.4)),
                              if (c.imagePath != null) ...[
                                if (c.content.isNotEmpty) const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    ApiClient.resolveUrl(c.imagePath!),
                                    width: 200,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      width: 200, height: 120,
                                      color: Colors.grey[200],
                                      child: const Icon(Icons.broken_image, color: Colors.grey),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Nút ... để mở options (thay thế long press trên Windows)
                    GestureDetector(
                      onTap: _showOptions,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 4, top: 4),
                        child: Icon(Icons.more_horiz, size: 18, color: Colors.grey[400]),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),

                // Actions dưới bubble
                Row(
                  children: [
                    // Like
                    GestureDetector(
                      onTap: () {
                        widget.onLike?.call();
                        setState(() {});
                      },
                      child: Text(
                        c.liked ? 'Đã thích' : 'Thích',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: c.liked ? const Color(0xFF1565C0) : Colors.grey[600],
                        ),
                      ),
                    ),
                    if (c.likes > 0) ...[
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: widget.onShowLikes,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1565C0),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.thumb_up, size: 10, color: Colors.white),
                              const SizedBox(width: 2),
                              Text('${c.likes}',
                                  style: const TextStyle(color: Colors.white, fontSize: 10)),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 12),
                    // Reply
                    GestureDetector(
                      onTap: widget.onReply,
                      child: Text('Trả lời',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[600])),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Sao chép — tất cả đều thấy
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('Sao chép'),
              onTap: () {
                Navigator.pop(context);
                Clipboard.setData(ClipboardData(text: widget.comment.content));
                _showToast(context, 'Đã sao chép');
              },
            ),
            // Trả lời — tất cả đều thấy
            ListTile(
              leading: const Icon(Icons.reply_outlined),
              title: const Text('Trả lời'),
              onTap: () { Navigator.pop(context); widget.onReply?.call(); },
            ),
            // Chỉnh sửa — chỉ tác giả comment
            if (widget.comment.isOwner)
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: Color(0xFF1565C0)),
                title: const Text('Chỉnh sửa'),
                onTap: () { Navigator.pop(context); widget.onEdit?.call(); },
              ),
            // Xóa — tác giả comment, tác giả bài viết, hoặc admin
            if (widget.comment.isOwner || widget.comment.isPostOwner || widget.comment.isAdmin)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Xóa', style: TextStyle(color: Colors.red)),
                onTap: () { Navigator.pop(context); _confirmDelete(); },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Xóa bình luận này?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy', style: TextStyle(color: Color(0xFF1565C0)))),
          TextButton(onPressed: () => Navigator.pop(context, true),
              child: const Text('Xóa', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed == true) widget.onDelete?.call();
  }
}

// Widget hiển thị thời gian thực (tự cập nhật mỗi phút)
class _TimeAgoText extends StatefulWidget {
  final String? createdAt;
  final String fallback;
  const _TimeAgoText({this.createdAt, required this.fallback});

  @override
  State<_TimeAgoText> createState() => _TimeAgoTextState();
}

class _TimeAgoTextState extends State<_TimeAgoText> {
  late String _text;

  @override
  void initState() {
    super.initState();
    _text = _compute();
    // Cập nhật mỗi 30 giây
    Future.delayed(const Duration(seconds: 30), _refresh);
  }

  void _refresh() {
    if (!mounted) return;
    setState(() => _text = _compute());
    Future.delayed(const Duration(seconds: 30), _refresh);
  }

  String _compute() {
    if (widget.createdAt == null) return widget.fallback;
    final dt = DateTime.tryParse(widget.createdAt!);
    if (dt == null) return widget.fallback;
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    if (diff.inDays == 1) return 'Hôm qua';
    return '${diff.inDays} ngày trước';
  }

  @override
  Widget build(BuildContext context) {
    return Text(_text, style: TextStyle(color: Colors.grey[500], fontSize: 11));
  }
}

void _showToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}
