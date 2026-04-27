import 'dart:io';
import 'package:flutter/material.dart';
import '../../../features/post/models/post_model.dart';
import '../../../features/interaction/screens/comment_screen.dart';
import '../../../features/interaction/screens/likes_screen.dart';
import '../../../features/interaction/screens/share_sheet.dart';
import '../../../core/services/post_service.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/widgets/video_player_widget.dart';

export '../../../features/post/models/post_model.dart';

class PostCard extends StatefulWidget {
  final PostData post;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onReload; // callback để reload home sau share/comment

  const PostCard({
    super.key,
    required this.post,
    this.onEdit,
    this.onDelete,
    this.onReload,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool _liked = false;
  late int _likes;
  bool _likeLoading = false;

  @override
  void initState() {
    super.initState();
    _likes = widget.post.likes;
    _liked = widget.post.isLikedByMe; // ← trạng thái từ server
  }

  // ── Like / Unlike → lưu vào DB ──────────────────────────────────────────────
  Future<void> _toggleLike() async {
    debugPrint('LIKE CALLED: postId=${widget.post.id}, loading=$_likeLoading');
    if (_likeLoading || widget.post.id == null) {
      debugPrint('LIKE SKIPPED: id null or loading');
      return;
    }
    setState(() {
      _likeLoading = true;
      _liked = !_liked;
      _likes += _liked ? 1 : -1;
    });
    try {
      debugPrint('LIKE: postId=${widget.post.id}');
      final res = await PostService.toggleLike(widget.post.id!);
      debugPrint('LIKE response: $res');
      setState(() {
        _liked = res['liked'] as bool? ?? _liked;
        _likes = (res['likeCount'] as num?)?.toInt() ?? _likes;
      });
    } catch (e) {
      debugPrint('LIKE ERROR: $e');
      // Rollback nếu lỗi
      setState(() {
        _liked = !_liked;
        _likes += _liked ? 1 : -1;
      });
    } finally {
      setState(() => _likeLoading = false);
    }
  }

  void _showOptions() {
    // Deprecated - now using PopupMenuButton
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final avatarColor = Color(post.avatarColorValue);
    final badgeColor = post.badgeColorValue != null ? Color(post.badgeColorValue!) : null;

    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────────────────
          Row(
            children: [
              CircleAvatar(
                backgroundColor: avatarColor,
                radius: 22,
                backgroundImage: post.authorAvatarUrl != null
                    ? NetworkImage(ApiClient.resolveUrl(post.authorAvatarUrl!))
                    : null,
                child: post.authorAvatarUrl == null
                    ? Text(post.authorInitials,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14))
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(post.authorName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        if (post.badge != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: badgeColor ?? const Color(0xFF1976D2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(post.badge!,
                                style: const TextStyle(color: Colors.white, fontSize: 11)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('${post.role} • ${post.timeAgo}',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz, color: Colors.grey),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                offset: const Offset(0, 40),
                itemBuilder: (context) {
                  final myId = AuthService.currentUser?['_id'] as String?;
                  final myRole = AuthService.currentUser?['role'] as String? ?? 'staff';
                  final isOwner = widget.post.authorId != null && widget.post.authorId == myId;
                  final isAdmin = myRole == 'admin';

                  return [
                    if (isOwner)
                      const PopupMenuItem<String>(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, color: Color(0xFFFF9800), size: 20),
                            SizedBox(width: 12),
                            Text('Chỉnh sửa'),
                          ],
                        ),
                      ),
                    if (isOwner || isAdmin)
                      const PopupMenuItem<String>(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline, color: Colors.red, size: 20),
                            SizedBox(width: 12),
                            Text('Xóa', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                  ];
                },
                onSelected: (value) {
                  if (value == 'edit') {
                    widget.onEdit?.call();
                  } else if (value == 'delete') {
                    widget.onDelete?.call();
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ── Emotion ──────────────────────────────────────────────────────────
          if (post.emotion != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('${_emotionEmoji(post.emotion!)} Cảm thấy ${post.emotion}',
                  style: const TextStyle(color: Color(0xFF1565C0), fontSize: 13)),
            ),

          // ── Content ──────────────────────────────────────────────────────────
          Text(post.content,
              style: TextStyle(color: Colors.grey[800], fontSize: 14, height: 1.5)),

          // ── Shared post preview ───────────────────────────────────────────────
          if (post.sharedPost != null)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Color(post.sharedPost!.avatarColorValue),
                        radius: 14,
                        backgroundImage: post.sharedPost!.authorAvatarUrl != null
                            ? NetworkImage(ApiClient.resolveUrl(post.sharedPost!.authorAvatarUrl!))
                            : null,
                        child: post.sharedPost!.authorAvatarUrl == null
                            ? Text(post.sharedPost!.authorInitials,
                                style: const TextStyle(color: Colors.white, fontSize: 10))
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(post.sharedPost!.authorName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            Text(post.sharedPost!.timeAgo,
                                style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    post.sharedPost!.content,
                    style: TextStyle(color: Colors.grey[700], fontSize: 13, height: 1.4),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (post.sharedPost!.imagePath != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: _buildImage(post.sharedPost!.imagePath!),
                      ),
                    ),
                ],
              ),
            ),

          if (post.taggedUsers.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Cùng với ${post.taggedUsers.map((u) => '@$u').join(', ')}',
                style: const TextStyle(color: Color(0xFF1565C0), fontSize: 13),
              ),
            ),

          if (post.imagePath != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _buildImage(post.imagePath!),
              ),
            ),

          const SizedBox(height: 12),

          // ── Stats ─────────────────────────────────────────────────────────────
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => LikesScreen(postId: widget.post.id ?? '', totalLikes: _likes),
                )),
                child: Row(
                  children: [
                    Icon(Icons.thumb_up, size: 16, color: Colors.blue[600]),
                    const SizedBox(width: 4),
                    Text('$_likes lượt thích',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                  ],
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => CommentScreen(post: post))),
                child: Text(
                  '${post.comments} bình luận • ${post.shares} chia sẻ',
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
              ),
            ],
          ),
          const Divider(height: 20),

          // ── Actions ───────────────────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _ActionButton(
                icon: _liked ? Icons.thumb_up : Icons.thumb_up_outlined,
                label: _liked ? 'Đã thích' : 'Thích',
                color: _liked ? Colors.blue : Colors.grey[700]!,
                onTap: _toggleLike,
              ),
              _ActionButton(
                icon: Icons.chat_bubble_outline,
                label: 'Bình luận',
                color: Colors.grey[700]!,
                onTap: () async {
                  await Navigator.push(context,
                      MaterialPageRoute(builder: (_) => CommentScreen(post: post)));
                  widget.onReload?.call();
                },
              ),
              _ActionButton(
                icon: Icons.reply_outlined,
                label: 'Chia sẻ',
                color: Colors.grey[700]!,
                onTap: () => showShareSheet(context, post, onShared: () {
                  widget.onReload?.call();
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImage(String path) {
    // Ảnh/Video từ server (URL tuyệt đối hoặc path /uploads/...)
    final url = path.startsWith('http')
        ? path
        : '${ApiClient.baseUrl.replaceAll('/api', '')}$path';
    
    // Kiểm tra xem có phải video không
    final isVideo = _isVideoUrl(url);
    
    if (isVideo) {
      return VideoPlayerWidget(
        videoUrl: url,
        autoPlay: false,
        looping: false,
      );
    }
    
    return Image.network(
      url,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        height: 180,
        color: Colors.grey[200],
        child: const Icon(Icons.broken_image, size: 48, color: Colors.grey),
      ),
    );
  }

  bool _isVideoUrl(String url) {
    final lowerUrl = url.toLowerCase();
    return lowerUrl.endsWith('.mp4') ||
        lowerUrl.endsWith('.mov') ||
        lowerUrl.endsWith('.avi') ||
        lowerUrl.endsWith('.mkv') ||
        lowerUrl.endsWith('.webm') ||
        lowerUrl.contains('/video/');
  }

  String _emotionEmoji(String emotion) {
    const map = {
      'Vui vẻ': '😄', 'Hạnh phúc': '😊', 'Tuyệt vời': '🤩',
      'Biết ơn': '🙏', 'Tự hào': '😎', 'Bực mình': '😤',
      'Mệt mỏi': '😩', 'Lo lắng': '😟', 'Buồn': '😢', 'Tức giận': '😡',
    };
    return map[emotion] ?? '😊';
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: color, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}
