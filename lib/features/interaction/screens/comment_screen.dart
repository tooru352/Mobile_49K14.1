import 'package:flutter/material.dart';
import '../../../features/post/models/post_model.dart';
import '../models/comment_model.dart';
import '../widgets/comment_tile.dart';
import '../../../core/services/post_service.dart';
import '../../../core/services/auth_service.dart';

class CommentScreen extends StatefulWidget {
  final PostData post;
  const CommentScreen({super.key, required this.post});
  @override
  State<CommentScreen> createState() => _CommentScreenState();
}

class _CommentScreenState extends State<CommentScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  CommentModel? _replyingTo;
  List<CommentModel> _comments = [];
  bool _isLoading = true;
  bool _isSending = false;

  // Thông tin user hiện tại
  String _myName = '';
  String _myInitials = 'NM';
  String? _myId;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
    _loadComments();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUser() async {
    try {
      final user = AuthService.currentUser;
      if (user != null) {
        setState(() {
          _myName = user['name'] as String? ?? '';
          _myId = user['_id'] as String?;
          _myInitials = _myName.isNotEmpty
              ? _myName.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
              : 'NM';
        });
      }
    } catch (_) {}
  }

  Future<void> _loadComments() async {
    if (widget.post.id == null) { setState(() => _isLoading = false); return; }
    try {
      setState(() => _isLoading = true);
      final data = await PostService.getComments(widget.post.id!);
      setState(() {
        _comments = data.map((c) => _mapComment(c as Map<String, dynamic>)).toList();
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  CommentModel _mapComment(Map<String, dynamic> c) {
    final author = c['author'] as Map<String, dynamic>? ?? {};
    final authorId = author['_id'] as String? ?? '';
    final name = author['name'] as String? ?? '';
    final initials = name.isNotEmpty
        ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase() : '?';
    final replies = (c['replies'] as List? ?? [])
        .map((r) => _mapComment(r as Map<String, dynamic>)).toList();
    final myRole = AuthService.currentUser?['role'] as String? ?? 'staff';

    return CommentModel(
      id: c['_id'] as String? ?? '',
      authorName: name,
      authorInitials: initials,
      avatarColorValue: _colorFromId(authorId),
      avatarUrl: author['avatarUrl'] as String?,
      content: c['content'] as String? ?? '',
      timeAgo: _timeAgo(c['createdAt'] as String?),
      createdAt: c['createdAt'] as String?,
      isOwner: authorId == _myId,
      isPostOwner: widget.post.authorId == _myId,
      isAdmin: myRole == 'admin',
      likes: (c['likeCount'] as num?)?.toInt() ?? 0,
      liked: c['isLikedByMe'] as bool? ?? false,
      replies: replies,
    );
  }

  // Tạo màu avatar từ ID để mỗi user có màu riêng
  int _colorFromId(String id) {
    final colors = [
      0xFF1565C0, 0xFF00897B, 0xFF8E24AA, 0xFFFF8F00,
      0xFF43A047, 0xFFE53935, 0xFF00ACC1, 0xFF6D4C41,
    ];
    if (id.isEmpty) return colors[0];
    return colors[id.codeUnitAt(id.length - 1) % colors.length];
  }

  String _timeAgo(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    if (diff.inDays == 1) return 'Hôm qua';
    return '${diff.inDays} ngày trước';
  }

  Future<void> _submitComment() async {
    final text = _controller.text.trim();
    if (text.isEmpty || widget.post.id == null || _isSending) return;

    setState(() => _isSending = true);
    try {
      final content = _replyingTo != null ? '@${_replyingTo!.authorName} $text' : text;
      await PostService.createComment(
        widget.post.id!,
        content,
        parentComment: _replyingTo?.id,
      );
      _controller.clear();
      setState(() { _replyingTo = null; _isSending = false; });
      _focusNode.unfocus();
      await _loadComments();
      // Scroll xuống cuối
      Future.delayed(const Duration(milliseconds: 300), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      setState(() => _isSending = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteComment(String id, {String? parentId}) async {
    if (widget.post.id == null) return;
    try {
      await PostService.deleteComment(widget.post.id!, id);
      await _loadComments();
    } catch (_) {}
  }

  Future<void> _editComment(CommentModel comment) async {
    final ctrl = TextEditingController(text: comment.content);
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Chỉnh sửa bình luận'),
        content: TextField(controller: ctrl, maxLines: 3,
            decoration: const InputDecoration(border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1565C0)),
            child: const Text('Lưu', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      // TODO: gọi API update comment khi có endpoint
      setState(() => comment.content = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 1,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black87),
            onPressed: () => Navigator.pop(context)),
        title: Text(
          'Bình luận (${_comments.length})',
          style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
      body: Column(children: [
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadComments,
                  child: _comments.isEmpty
                      ? Center(child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.chat_bubble_outline, size: 56, color: Colors.grey[300]),
                            const SizedBox(height: 12),
                            Text('Chưa có bình luận nào\nHãy là người đầu tiên!',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.grey[500], height: 1.5)),
                          ],
                        ))
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: _comments.length,
                          itemBuilder: (_, i) {
                            final c = _comments[i];
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CommentTile(
                                  comment: c,
                                  onReply: () { setState(() => _replyingTo = c); _focusNode.requestFocus(); },
                                  onDelete: () => _deleteComment(c.id),
                                  onEdit: () => _editComment(c),
                                  onLike: () => _likeComment(c),
                                ),
                                ...c.replies.map((r) => CommentTile(
                                  comment: r, isReply: true,
                                  onReply: () { setState(() => _replyingTo = c); _focusNode.requestFocus(); },
                                  onDelete: () => _deleteComment(r.id, parentId: c.id),
                                  onEdit: () => _editComment(r),
                                  onLike: () => _likeComment(r),
                                )),
                                const SizedBox(height: 8),
                              ],
                            );
                          },
                        ),
                ),
        ),

        // Reply indicator
        if (_replyingTo != null)
          Container(
            color: const Color(0xFFE3F2FD),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              const Icon(Icons.reply, size: 16, color: Color(0xFF1565C0)),
              const SizedBox(width: 8),
              Expanded(child: Text('Đang trả lời ${_replyingTo!.authorName}',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF1565C0)))),
              GestureDetector(
                  onTap: () => setState(() => _replyingTo = null),
                  child: const Icon(Icons.close, size: 18, color: Colors.grey)),
            ]),
          ),

        // Input bar
        Container(
          decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey[200]!)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4)]),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(children: [
            CircleAvatar(
              backgroundColor: const Color(0xFF1565C0),
              radius: 18,
              child: Text(_myInitials,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
            ),
            const SizedBox(width: 8),
            Expanded(child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              maxLines: null,
              decoration: InputDecoration(
                hintText: _replyingTo != null
                    ? 'Trả lời ${_replyingTo!.authorName}...'
                    : 'Viết bình luận...',
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                filled: true, fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            )),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _isSending ? null : _submitComment,
              child: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: _isSending ? Colors.grey : const Color(0xFF1565C0),
                  shape: BoxShape.circle,
                ),
                child: _isSending
                    ? const Padding(padding: EdgeInsets.all(10),
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send, color: Colors.white, size: 18),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 8),
      ]),
    );
  }

  Future<void> _likeComment(CommentModel comment) async {
    // Toggle like locally
    setState(() {
      comment.liked = !comment.liked;
      comment.likes += comment.liked ? 1 : -1;
    });
    try {
      await PostService.toggleCommentLike(widget.post.id!, comment.id);
    } catch (_) {
      // Rollback
      setState(() {
        comment.liked = !comment.liked;
        comment.likes += comment.liked ? 1 : -1;
      });
    }
  }
}
