import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import '../../../features/post/models/post_model.dart';
import '../models/comment_model.dart';
import '../widgets/comment_tile.dart';
import '../../../core/services/post_service.dart';
import '../../../core/services/upload_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/user_service.dart';
import 'comment_likes_screen.dart';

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
  CommentModel? _editingComment;
  List<CommentModel> _comments = [];
  bool _isLoading = true;
  bool _isSending = false;
  bool _showEmoji = false;
  File? _selectedImage;
  Uint8List? _selectedBytes;
  String? _selectedFileName;
  final ImagePicker _picker = ImagePicker();

  // Mention (@) state
  List<Map<String, dynamic>> _allUsers = [];
  List<Map<String, dynamic>> _mentionSuggestions = [];
  bool _showMentions = false;
  int _mentionStartIndex = -1;

  // Thông tin user hiện tại
  String _myName = '';
  String _myInitials = 'NM';
  String? _myId;
  String? _myAvatarUrl;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
    _loadComments();
    _loadUsers();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (kIsWeb) {
      // Web: dùng FilePicker
      try {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.image,
          allowMultiple: false,
          withData: true,
        );
        if (result != null && result.files.isNotEmpty) {
          final file = result.files.single;
          if (file.bytes != null) {
            setState(() {
              _selectedBytes = Uint8List.fromList(file.bytes!);
              _selectedFileName = file.name;
              _selectedImage = null;
              _showEmoji = false;
            });
          }
        }
      } catch (e) {
        debugPrint('FilePicker error: $e');
      }
    } else {
      // Mobile: dùng ImagePicker
      final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (picked != null) {
        setState(() {
          _selectedImage = File(picked.path);
          _selectedBytes = null;
          _selectedFileName = null;
          _showEmoji = false;
        });
      }
    }
  }

  void _toggleEmoji() {
    _focusNode.unfocus();
    setState(() => _showEmoji = !_showEmoji);
  }

  Future<void> _loadUsers() async {
    try {
      final data = await UserService.getUsers();
      setState(() {
        _allUsers = data
            .map((u) => u as Map<String, dynamic>)
            .where((u) => u['_id'] != _myId) // loại bỏ chính mình
            .toList();
      });
    } catch (_) {}
  }

  void _onTextChanged() {
    final text = _controller.text;
    final cursor = _controller.selection.baseOffset;
    
    // Cập nhật UI cho nút gửi
    setState(() {});
    
    if (cursor < 0) return;

    // Tìm vị trí @ gần nhất trước con trỏ
    final textBeforeCursor = text.substring(0, cursor);
    final atIndex = textBeforeCursor.lastIndexOf('@');

    if (atIndex == -1) {
      _hideMentions();
      return;
    }

    // Kiểm tra ký tự trước @ phải là khoảng trắng hoặc đầu chuỗi
    if (atIndex > 0 && text[atIndex - 1] != ' ' && text[atIndex - 1] != '\n') {
      _hideMentions();
      return;
    }

    final query = textBeforeCursor.substring(atIndex + 1).toLowerCase();

    // Nếu query có khoảng trắng → không phải mention nữa
    if (query.contains(' ') && query.trim().split(' ').length > 3) {
      _hideMentions();
      return;
    }

    final filtered = _allUsers.where((u) {
      final name = (u['name'] as String? ?? '').toLowerCase();
      return name.contains(query);
    }).toList();

    setState(() {
      _mentionStartIndex = atIndex;
      _mentionSuggestions = filtered;
      _showMentions = filtered.isNotEmpty;
    });
  }

  void _hideMentions() {
    if (_showMentions) {
      setState(() {
        _showMentions = false;
        _mentionSuggestions = [];
        _mentionStartIndex = -1;
      });
    }
  }

  void _selectMention(Map<String, dynamic> user) {
    final name = user['name'] as String? ?? '';
    final text = _controller.text;
    final cursor = _controller.selection.baseOffset;

    // Thay thế từ vị trí @ đến con trỏ bằng @Tên
    final before = text.substring(0, _mentionStartIndex);
    final after = text.substring(cursor);
    final newText = '$before@$name $after';
    final newCursor = before.length + name.length + 2; // +2 cho @ và space

    _controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newCursor),
    );
    _hideMentions();
    _focusNode.requestFocus();
  }

  Future<void> _loadCurrentUser() async {
    try {
      final user = AuthService.currentUser;
      if (user != null) {
        setState(() {
          _myName = user['name'] as String? ?? '';
          _myId = user['_id'] as String?;
          _myAvatarUrl = user['avatarUrl'] as String?;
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
      postId: widget.post.id ?? '',
      authorName: name,
      authorInitials: initials,
      avatarColorValue: _colorFromId(authorId),
      avatarUrl: author['avatarUrl'] as String?,
      content: c['content'] as String? ?? '',
      imagePath: c['imagePath'] as String?,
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
    final hasImage = _selectedImage != null || _selectedBytes != null;
    if ((text.isEmpty && !hasImage) || widget.post.id == null || _isSending) return;

    setState(() => _isSending = true);
    try {
      if (_editingComment != null) {
        // Chế độ chỉnh sửa
        // TODO: Gọi API update comment khi có endpoint
        setState(() {
          _editingComment!.content = text;
          _controller.clear();
          _editingComment = null;
          _isSending = false;
          _selectedImage = null;
          _selectedBytes = null;
          _selectedFileName = null;
          _showEmoji = false;
        });
        _focusNode.unfocus();
        _showSuccessToast('Chỉnh sửa bình luận thành công');
      } else {
        // Chế độ tạo mới
        String? uploadedImageUrl;
        
        // Upload ảnh nếu có
        if (hasImage) {
          if (kIsWeb && _selectedBytes != null) {
            uploadedImageUrl = await UploadService.uploadImageBytes(_selectedBytes!, _selectedFileName ?? 'comment.jpg');
          } else if (_selectedImage != null) {
            uploadedImageUrl = await UploadService.uploadImage(_selectedImage!);
          }
        }
        
        final content = _replyingTo != null ? '@${_replyingTo!.authorName} $text' : text;
        await PostService.createComment(
          widget.post.id!,
          content,
          parentComment: _replyingTo?.id,
          imagePath: uploadedImageUrl,
        );
        _controller.clear();
        setState(() {
          _replyingTo = null;
          _isSending = false;
          _selectedImage = null;
          _selectedBytes = null;
          _selectedFileName = null;
          _showEmoji = false;
        });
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
      }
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
      _showSuccessToast('Xóa bình luận thành công');
    } catch (_) {}
  }

  Future<void> _editComment(CommentModel comment) async {
    setState(() {
      _editingComment = comment;
      _controller.text = comment.content;
      _replyingTo = null; // Hủy reply mode nếu đang reply
      _selectedImage = null;
      _selectedBytes = null;
      _selectedFileName = null;
      _showEmoji = false;
    });
    _focusNode.requestFocus();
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
                                  onShowLikes: c.likes > 0 ? () => Navigator.push(context,
                                    MaterialPageRoute(builder: (_) => CommentLikesScreen(
                                      postId: widget.post.id ?? '',
                                      commentId: c.id,
                                      totalLikes: c.likes,
                                    ))) : null,
                                ),
                                ...c.replies.map((r) => CommentTile(
                                  comment: r, isReply: true,
                                  onReply: () { setState(() => _replyingTo = c); _focusNode.requestFocus(); },
                                  onDelete: () => _deleteComment(r.id, parentId: c.id),
                                  onEdit: () => _editComment(r),
                                  onLike: () => _likeComment(r),
                                  onShowLikes: r.likes > 0 ? () => Navigator.push(context,
                                    MaterialPageRoute(builder: (_) => CommentLikesScreen(
                                      postId: widget.post.id ?? '',
                                      commentId: r.id,
                                      totalLikes: r.likes,
                                    ))) : null,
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

        // Edit indicator
        if (_editingComment != null)
          Container(
            color: const Color(0xFFFFF3E0),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              const Icon(Icons.edit, size: 16, color: Color(0xFFFF8F00)),
              const SizedBox(width: 8),
              Expanded(child: Text('Đang chỉnh sửa bình luận',
                  style: const TextStyle(fontSize: 13, color: Color(0xFFFF8F00)))),
              GestureDetector(
                  onTap: () => setState(() {
                    _editingComment = null;
                    _controller.clear();
                  }),
                  child: const Icon(Icons.close, size: 18, color: Colors.grey)),
            ]),
          ),

        // Mention suggestions
        if (_showMentions)
          Container(
            constraints: const BoxConstraints(maxHeight: 200),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey[200]!)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8, offset: const Offset(0, -2))],
            ),
            child: ListView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: _mentionSuggestions.length,
              itemBuilder: (_, i) {
                final u = _mentionSuggestions[i];
                final name = u['name'] as String? ?? '';
                final jobTitle = u['jobTitle'] as String? ?? u['department'] as String? ?? '';
                final avatarUrl = u['avatarUrl'] as String?;
                final initials = name.isNotEmpty
                    ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
                    : '?';
                return InkWell(
                  onTap: () => _selectMention(u),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: const Color(0xFF1565C0),
                        backgroundImage: avatarUrl != null
                            ? NetworkImage(ApiClient.resolveUrl(avatarUrl)) : null,
                        child: avatarUrl == null
                            ? Text(initials, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          if (jobTitle.isNotEmpty)
                            Text(jobTitle, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                        ],
                      )),
                      const Icon(Icons.alternate_email, size: 16, color: Color(0xFF1565C0)),
                    ]),
                  ),
                );
              },
            ),
          ),

        // Input bar
        Container(
          decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey[200]!)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4)]),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Preview ảnh đã chọn
              if (_selectedImage != null || _selectedBytes != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: _selectedImage != null && !kIsWeb
                            ? Image.file(_selectedImage!, height: 120, fit: BoxFit.cover)
                            : Image.memory(_selectedBytes!, height: 120, fit: BoxFit.cover),
                      ),
                      Positioned(
                        top: 4, right: 4,
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _selectedImage = null;
                            _selectedBytes = null;
                            _selectedFileName = null;
                          }),
                          child: Container(
                            decoration: const BoxDecoration(
                              color: Colors.black54, shape: BoxShape.circle),
                            child: const Icon(Icons.close, color: Colors.white, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Row(children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFF1565C0),
                  radius: 18,
                  backgroundImage: _myAvatarUrl != null
                      ? NetworkImage(ApiClient.resolveUrl(_myAvatarUrl!))
                      : null,
                  child: _myAvatarUrl == null
                      ? Text(_myInitials,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11))
                      : null,
                ),
                const SizedBox(width: 8),
                Expanded(child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  maxLines: null,
                  onTap: () => setState(() => _showEmoji = false),
                  decoration: InputDecoration(
                    hintText: _editingComment != null
                        ? 'Chỉnh sửa bình luận...'
                        : _replyingTo != null
                            ? 'Trả lời ${_replyingTo!.authorName}...'
                            : 'Viết bình luận...',
                    hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                    filled: true, fillColor: Colors.grey[100],
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Nút emoji
                        GestureDetector(
                          onTap: _toggleEmoji,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Icon(
                              _showEmoji ? Icons.keyboard : Icons.emoji_emotions_outlined,
                              color: Colors.grey[500], size: 22,
                            ),
                          ),
                        ),
                        // Nút chọn ảnh (ẩn khi đang edit)
                        if (_editingComment == null)
                          GestureDetector(
                            onTap: _pickImage,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 10, left: 2),
                              child: Icon(Icons.image_outlined, color: Colors.grey[500], size: 22),
                            ),
                          ),
                      ],
                    ),
                  ),
                )),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _isSending ? null : _submitComment,
                  child: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: (_isSending || (_controller.text.trim().isEmpty && _selectedImage == null && _selectedBytes == null))
                          ? Colors.grey[300]
                          : const Color(0xFF1565C0),
                      shape: BoxShape.circle,
                    ),
                    child: _isSending
                        ? const Padding(padding: EdgeInsets.all(10),
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.send, color: Colors.white, size: 18),
                  ),
                ),
              ]),
            ],
          ),
        ),

        // Emoji picker
        if (_showEmoji)
          SizedBox(
            height: 280,
            child: EmojiPicker(
              onEmojiSelected: (_, emoji) {
                final text = _controller.text;
                final sel = _controller.selection;
                final newText = text.replaceRange(
                  sel.start < 0 ? text.length : sel.start,
                  sel.end < 0 ? text.length : sel.end,
                  emoji.emoji,
                );
                _controller.value = TextEditingValue(
                  text: newText,
                  selection: TextSelection.collapsed(
                    offset: (sel.start < 0 ? text.length : sel.start) + emoji.emoji.length,
                  ),
                );
              },
              config: const Config(
                height: 280,
                emojiViewConfig: EmojiViewConfig(columns: 8),
                categoryViewConfig: CategoryViewConfig(
                  initCategory: Category.SMILEYS,
                ),
              ),
            ),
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

  void _showSuccessToast(String message) {
    final overlay = Overlay.of(context);
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        top: 60, left: 24, right: 24,
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 12, offset: const Offset(0, 4))],
                border: Border.all(color: const Color(0xFFB9F6CA)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircleAvatar(backgroundColor: Color(0xFF66BB6A), radius: 12,
                      child: Icon(Icons.check, color: Colors.white, size: 14)),
                  const SizedBox(width: 10),
                  Text(message, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  const SizedBox(width: 10),
                  const Icon(Icons.close, size: 16, color: Colors.grey),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 2), entry.remove);
  }
}
