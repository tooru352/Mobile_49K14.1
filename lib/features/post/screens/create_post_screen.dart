import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/post_model.dart';
import '../widgets/audience_picker.dart';
import '../widgets/emotion_picker.dart';
import '../../../core/services/user_service.dart';
import '../../../core/services/post_service.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/upload_service.dart';
import '../../../core/services/auth_service.dart';

class CreatePostScreen extends StatefulWidget {
  final PostData? editPost;
  final PostData? sharedPost;

  const CreatePostScreen({super.key, this.editPost, this.sharedPost});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  late final TextEditingController _contentController;
  late String _audience;
  EmotionOption? _emotion;
  File? _pickedImage;
  String? _existingImagePath;
  final List<String> _taggedUsers = [];
  bool get _isEdit => widget.editPost != null;

  // Danh sách user từ API
  List<Map<String, dynamic>> _allUsers = [];

  String get _myName {
    final user = AuthService.currentUser;
    return user?['name'] as String? ?? '';
  }

  String get _myInitials {
    final name = _myName;
    if (name.isEmpty) return '?';
    return name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase();
  }

  String? get _myAvatar {
    final raw = AuthService.currentUser?['avatarUrl'] as String?;
    if (raw == null) return null;
    return raw.startsWith('http') ? raw : ApiClient.resolveUrl(raw);
  }

  @override
  void initState() {
    super.initState();
    final post = widget.editPost;
    _contentController = TextEditingController(
      text: post != null ? post.content : '',
    );
    _audience = post?.audience ?? 'toan_khach_san';
    _existingImagePath = post?.imagePath;
    if (post?.emotion != null) {
      _emotion = kEmotions.firstWhere(
        (e) => e.label == post!.emotion,
        orElse: () => kEmotions.first,
      );
    }
    if (post != null) _taggedUsers.addAll(post.taggedUsers);
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    try {
      final data = await UserService.getUsers();
      setState(() {
        _allUsers = data.map((u) => u as Map<String, dynamic>).toList();
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );
      if (result != null && result.files.isNotEmpty) {
        final path = result.files.single.path;
        if (path != null) {
          // Kiểm tra extension là ảnh
          final ext = path.split('.').last.toLowerCase();
          if (['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext)) {
            setState(() {
              _pickedImage = File(path);
              _existingImagePath = null;
            });
          } else {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Vui lòng chọn file ảnh (jpg, png, gif)')),
              );
            }
          }
        }
      }
    } catch (e) {
      debugPrint('FilePicker error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi chọn ảnh: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showTagUserDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Nhắc đến người dùng',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              ..._allUsers.map((user) {
                final name = user['name'] as String? ?? '';
                final tagged = _taggedUsers.contains(name);
                return CheckboxListTile(
                  value: tagged,
                  title: Text(name),
                  subtitle: Text(user['jobTitle'] as String? ?? '', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                  activeColor: const Color(0xFF1565C0),
                  onChanged: (val) {
                    setModalState(() {
                      if (val == true) { _taggedUsers.add(name); }
                      else { _taggedUsers.remove(name); }
                    });
                    setState(() {});
                  },
                );
              }),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onSubmit() async {
    final text = _contentController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập nội dung bài viết')),
      );
      return;
    }

    if (_isEdit) {
      final confirmed = await _showConfirmDialog(
        icon: Icons.warning_amber_rounded,
        iconBgColor: const Color(0xFFFFF9C4),
        iconColor: const Color(0xFFF9A825),
        title: 'Xác nhận chỉnh sửa?',
        message: 'Bạn có chắc chắn muốn chỉnh sửa bài viết này không?',
        confirmLabel: 'Lưu',
        confirmColor: const Color(0xFF43A047),
      );
      if (!confirmed) return;
    }

    try {
      final token = await ApiClient.getToken();
      if (token == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vui lòng đăng nhập lại'), backgroundColor: Colors.orange),
        );
        return;
      }

      if (_isEdit && widget.editPost?.id != null) {
        await PostService.updatePost(widget.editPost!.id!, {
          'content': text,
          'emotion': _emotion?.label,
          'audience': _audience,
          'taggedUsers': _taggedUsers,
        });
      } else {
        // Upload ảnh nếu có
        String? uploadedImageUrl;
        if (_pickedImage != null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(children: [
                  SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                  SizedBox(width: 12),
                  Text('Đang tải ảnh lên...'),
                ]),
                duration: Duration(seconds: 10),
              ),
            );
          }
          uploadedImageUrl = await UploadService.uploadImage(_pickedImage!);
          if (mounted) ScaffoldMessenger.of(context).clearSnackBars();
          debugPrint('UPLOAD RESULT: $uploadedImageUrl');
          if (uploadedImageUrl == null && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Không thể tải ảnh, đăng bài không có ảnh'),
                  backgroundColor: Colors.orange),
            );
          }
        }

        await PostService.createPost(
          content: text,
          emotion: _emotion?.label,
          audience: _audience,
          taggedUsers: _taggedUsers,
          imagePath: uploadedImageUrl,
          sharedFrom: widget.sharedPost?.id,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<bool> _showConfirmDialog({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String message,
    required String confirmLabel,
    required Color confirmColor,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: iconColor, size: 26),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(message,
                  style: TextStyle(color: Colors.grey[600], fontSize: 14,
                      height: 1.5)),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text('Hủy',
                        style: TextStyle(color: Colors.black87)),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: confirmColor,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(confirmLabel,
                        style: const TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _isEdit ? 'Chỉnh sửa bài viết' : 'Tạo bài viết',
          style: const TextStyle(
              color: Colors.black87,
              fontWeight: FontWeight.bold,
              fontSize: 17),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12, top: 8, bottom: 8),
            child: ElevatedButton(
              onPressed: _onSubmit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1565C0),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
              ),
              child: Text(
                _isEdit ? 'Lưu' : 'Đăng',
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Author info
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: const Color(0xFF1565C0),
                        radius: 22,
                        backgroundImage: _myAvatar != null
                            ? NetworkImage(_myAvatar!) : null,
                        child: _myAvatar == null
                            ? Text(_myInitials,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold))
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_myName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          const SizedBox(height: 4),
                          AudiencePicker(
                            selected: _audience,
                            onChanged: (v) => setState(() => _audience = v),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Emotion tag
                  if (_emotion != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Text(
                            '${_emotion!.emoji} Cảm thấy ${_emotion!.label}',
                            style: const TextStyle(
                                color: Color(0xFF1565C0), fontSize: 14),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () =>
                                setState(() => _emotion = null),
                            child: const Icon(Icons.close,
                                size: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),

                  // Tagged users
                  if (_taggedUsers.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Wrap(
                        spacing: 6,
                        children: _taggedUsers
                            .map((u) => Chip(
                                  label: Text('@$u',
                                      style: const TextStyle(fontSize: 12)),
                                  deleteIcon: const Icon(Icons.close,
                                      size: 14),
                                  onDeleted: () => setState(
                                      () => _taggedUsers.remove(u)),
                                  backgroundColor:
                                      const Color(0xFFE3F2FD),
                                  side: BorderSide.none,
                                ))
                            .toList(),
                      ),
                    ),

                  // Content input
                  TextField(
                    controller: _contentController,
                    maxLines: null,
                    minLines: 5,
                    decoration: InputDecoration(
                      hintText: _isEdit
                          ? 'Chỉnh sửa nội dung...'
                          : 'Bạn đang nghĩ gì?',
                      hintStyle: TextStyle(color: Colors.grey[400], fontSize: 16),
                      border: InputBorder.none,
                    ),
                    style: const TextStyle(fontSize: 15, height: 1.5),
                  ),

                  // Shared post preview
                  if (widget.sharedPost != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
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
                                backgroundColor: Color(widget.sharedPost!.avatarColorValue),
                                radius: 14,
                                child: Text(widget.sharedPost!.authorInitials,
                                    style: const TextStyle(color: Colors.white, fontSize: 10)),
                              ),
                              const SizedBox(width: 8),
                              Text(widget.sharedPost!.authorName,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            widget.sharedPost!.content.length > 80
                                ? '${widget.sharedPost!.content.substring(0, 80)}...'
                                : widget.sharedPost!.content,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.sharedPost!.content.substring(0, widget.sharedPost!.content.length.clamp(0, 80))}...',
                            style: TextStyle(color: Colors.grey[600], fontSize: 13),
                          ),
                        ],
                      ),
                    ),

                  // Image preview
                  if (_pickedImage != null || _existingImagePath != null)
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: _pickedImage != null
                              ? Image.file(_pickedImage!,
                                  width: double.infinity,
                                  fit: BoxFit.cover)
                              : Image.network(
                                  _existingImagePath!,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    height: 180,
                                    color: Colors.grey[200],
                                    child: const Icon(Icons.broken_image,
                                        size: 48, color: Colors.grey),
                                  ),
                                ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _pickedImage = null;
                              _existingImagePath = null;
                            }),
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              padding: const EdgeInsets.all(4),
                              child: const Icon(Icons.close,
                                  color: Colors.white, size: 18),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),

          // Bottom toolbar
          _buildBottomToolbar(),
        ],
      ),
    );
  }

  Widget _buildBottomToolbar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey[200]!)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(height: 1),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF43A047),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.image, color: Colors.white, size: 20),
            ),
            title: const Text('Ảnh/Video'),
            onTap: _pickImage,
            dense: true,
          ),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: const Text('😊', style: TextStyle(fontSize: 18)),
            ),
            title: const Text('Cảm xúc/Hoạt động'),
            onTap: () async {
              final e = await showEmotionPicker(context);
              if (e != null) setState(() => _emotion = e);
            },
            dense: true,
          ),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF1565C0).withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.alternate_email,
                  color: Color(0xFF1565C0), size: 20),
            ),
            title: const Text('Nhắc đến người dùng'),
            onTap: _showTagUserDialog,
            dense: true,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _ToolbarIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ToolbarIcon(
      {required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Icon(icon, color: color, size: 26),
    );
  }
}
