import 'package:flutter/material.dart';
import '../../home/widgets/post_card.dart';
import '../models/post_model.dart';
import '../../../core/services/post_service.dart';
import '../../../core/services/api_client.dart';
import '../../interaction/screens/comment_screen.dart';

class PostDetailScreen extends StatefulWidget {
  final String postId;

  const PostDetailScreen({super.key, required this.postId});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  PostData? _post;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      setState(() { _isLoading = true; _error = null; });
      final data = await PostService.getPostById(widget.postId);
      setState(() {
        _post = _mapPost(data);
        _isLoading = false;
      });
    } catch (e) {
      setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  PostData _mapPost(Map<String, dynamic> p) {
    final author = p['author'] as Map<String, dynamic>? ?? {};
    final authorId = author['_id'] as String? ?? '';
    final name = author['name'] as String? ?? '';
    final initials = name.isNotEmpty
        ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
        : '?';
    PostData? sharedPost;
    final sharedFrom = p['sharedFrom'];
    if (sharedFrom != null && sharedFrom is Map<String, dynamic>) {
      sharedPost = _mapPost(sharedFrom);
    }
    return PostData(
      id: p['_id'] as String?,
      authorId: authorId,
      authorName: name,
      authorInitials: initials,
      avatarColorValue: 0xFF1565C0,
      authorAvatarUrl: author['avatarUrl'] as String?,
      badge: _audienceLabel(p['audience'] as String?),
      badgeColorValue: 0xFF1976D2,
      role: author['jobTitle'] as String? ?? '',
      timeAgo: _timeAgo(p['createdAt'] as String?),
      content: p['content'] as String? ?? '',
      likes: (p['likeCount'] as num?)?.toInt() ?? 0,
      comments: (p['commentCount'] as num?)?.toInt() ?? 0,
      shares: (p['shareCount'] as num?)?.toInt() ?? 0,
      emotion: p['emotion'] as String?,
      audience: p['audience'] as String?,
      imagePath: p['imagePath'] as String?,
      sharedPost: sharedPost,
      isLikedByMe: p['isLikedByMe'] as bool? ?? false,
    );
  }

  String _audienceLabel(String? v) {
    switch (v) {
      case 'toan_khach_san': return 'Toàn khách sạn';
      case 'bo_phan': return 'Bộ phận';
      case 'chi_minh_toi': return 'Chỉ mình tôi';
      default: return v ?? 'Toàn khách sạn';
    }
  }

  String _timeAgo(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    return '${diff.inDays} ngày trước';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final post = _post;
    if (post == null) {
      return AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Bài viết',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 17)),
      );
    }

    final avatarUrl = post.authorAvatarUrl;

    return AppBar(
      backgroundColor: Colors.white,
      elevation: 1,
      leadingWidth: 48,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.black87),
        onPressed: () => Navigator.pop(context),
      ),
      titleSpacing: 0,
      title: Row(children: [
        // Avatar tác giả
        CircleAvatar(
          radius: 20,
          backgroundColor: Color(post.avatarColorValue),
          backgroundImage: avatarUrl != null
              ? NetworkImage(ApiClient.resolveUrl(avatarUrl))
              : null,
          child: avatarUrl == null
              ? Text(post.authorInitials,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))
              : null,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(post.authorName,
                  style: const TextStyle(
                      color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 15),
                  overflow: TextOverflow.ellipsis),
              Row(children: [
                Text(post.timeAgo,
                    style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                const SizedBox(width: 4),
                Text('·', style: TextStyle(color: Colors.grey[500])),
                const SizedBox(width: 4),
                Icon(Icons.public, size: 13, color: Colors.grey[600]),
              ]),
            ],
          ),
        ),
      ]),
      actions: [
        IconButton(
          icon: const Icon(Icons.more_horiz, color: Colors.black87),
          onPressed: () {},
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    if (_error != null) {
      return Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 56, color: Colors.grey[400]),
          const SizedBox(height: 12),
          Text('Không thể tải bài viết', style: TextStyle(color: Colors.grey[600])),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _load, child: const Text('Thử lại')),
        ],
      ));
    }

    if (_post == null) return const Center(child: Text('Bài viết không tồn tại'));

    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            // Bài viết (PostCard tự có header, nhưng AppBar đã có rồi nên dùng PostCard bình thường)
            PostCard(
              post: _post!,
              onReload: _load,
            ),

            // Phần bình luận inline bên dưới
            _InlineComments(post: _post!),
          ],
        ),
      ),
    );
  }
}

// ── Bình luận inline (giống comment_screen nhưng không có AppBar) ─────────────
class _InlineComments extends StatefulWidget {
  final PostData post;
  const _InlineComments({required this.post});

  @override
  State<_InlineComments> createState() => _InlineCommentsState();
}

class _InlineCommentsState extends State<_InlineComments> {
  @override
  Widget build(BuildContext context) {
    // Mở CommentScreen dạng bottom sheet khi tap "Bình luận"
    // Ở đây chỉ hiển thị nút mở bình luận
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CommentScreen(post: widget.post)),
      ),
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Icon(Icons.chat_bubble_outline, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Text(
            'Xem tất cả ${widget.post.comments} bình luận',
            style: TextStyle(
                color: Colors.grey[700],
                fontSize: 14,
                fontWeight: FontWeight.w500),
          ),
          const Spacer(),
          Icon(Icons.chevron_right, color: Colors.grey[400]),
        ]),
      ),
    );
  }
}
