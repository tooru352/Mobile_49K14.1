import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/post_service.dart';
import '../../../core/services/api_client.dart';

// Regex detect link bài viết
final _postLinkRegex = RegExp(r'fourpoint://post/([a-zA-Z0-9]+)');

class ChatInputBar extends StatefulWidget {
  final void Function(String message) onSend;
  final void Function(File file)? onFilePicked;
  final void Function()? onAddPressed;
  final String? editingText;
  final void Function(String newText)? onEditConfirm;
  final void Function()? onEditCancel;
  final void Function(Map<String, dynamic> postData, String message)? onSendPostShare;

  const ChatInputBar({
    super.key,
    required this.onSend,
    this.onFilePicked,
    this.onAddPressed,
    this.editingText,
    this.onEditConfirm,
    this.onEditCancel,
    this.onSendPostShare,
  });

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final TextEditingController _controller = TextEditingController();
  Map<String, dynamic>? _postPreview;
  bool _loadingPreview = false;
  String? _previewPostId;

  @override
  void initState() {
    super.initState();
    if (widget.editingText != null) {
      _controller.text = widget.editingText!;
      _controller.selection =
          TextSelection.collapsed(offset: _controller.text.length);
    }
    _controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(ChatInputBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.editingText != null &&
        widget.editingText != oldWidget.editingText) {
      _controller.text = widget.editingText!;
      _controller.selection =
          TextSelection.collapsed(offset: _controller.text.length);
    }
    if (widget.editingText == null && oldWidget.editingText != null) {
      _controller.clear();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final text = _controller.text;
    final match = _postLinkRegex.firstMatch(text);
    if (match != null) {
      final postId = match.group(1)!;
      if (postId != _previewPostId) {
        _previewPostId = postId;
        _fetchPostPreview(postId);
      }
    } else {
      if (_postPreview != null || _loadingPreview) {
        setState(() {
          _postPreview = null;
          _previewPostId = null;
          _loadingPreview = false;
        });
      }
    }
  }

  Future<void> _fetchPostPreview(String postId) async {
    setState(() => _loadingPreview = true);
    try {
      final data = await PostService.getPostById(postId);
      if (mounted && _previewPostId == postId) {
        setState(() {
          _postPreview = data;
          _loadingPreview = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _postPreview = null;
          _loadingPreview = false;
        });
      }
    }
  }

  void _handleSend() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    if (widget.editingText != null) {
      widget.onEditConfirm?.call(text);
    } else if (_postPreview != null && widget.onSendPostShare != null) {
      // Có link bài viết → gửi dạng post_share
      final author =
          _postPreview!['author'] as Map<String, dynamic>? ?? {};
      final postData = {
        'postId': _postPreview!['_id'] as String? ?? '',
        'content': _postPreview!['content'] as String? ?? '',
        'authorName': author['name'] as String? ?? '',
        'authorAvatar': author['avatarUrl'] as String?,
        'imagePath': _postPreview!['imagePath'] as String?,
      };
      final extraMsg = text.replaceAll(_postLinkRegex, '').trim();
      widget.onSendPostShare!(postData, extraMsg);
      _controller.clear();
      setState(() {
        _postPreview = null;
        _previewPostId = null;
      });
    } else {
      widget.onSend(text);
      _controller.clear();
    }
  }

  void _showAttachMenu() {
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
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8)),
                child: Icon(Icons.image, color: Colors.green.shade700),
              ),
              title: const Text('Gửi ảnh'),
              onTap: () async {
                Navigator.pop(context);
                await _pickFile(FileType.image);
              },
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8)),
                child: Icon(Icons.attach_file, color: Colors.blue.shade700),
              ),
              title: const Text('Gửi file'),
              onTap: () async {
                Navigator.pop(context);
                await _pickFile(FileType.any);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFile(FileType type) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: type,
        allowMultiple: false,
        withData: true, // Đảm bảo có bytes cho web
      );
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.single;
        
        // Thử dùng path trước (mobile), nếu không có thì thông báo
        if (file.path != null) {
          final fileObj = File(file.path!);
          widget.onFilePicked?.call(fileObj);
        } else {
          // Web hoặc platform không hỗ trợ path
          debugPrint('File path not available, platform: ${Theme.of(context).platform}');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Gửi file trong chat chỉ hỗ trợ trên mobile app. Trên web, hãy dùng tính năng đăng bài để chia sẻ ảnh.'),
                backgroundColor: Colors.orange,
                duration: Duration(seconds: 4),
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('FilePicker error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi chọn file: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.editingText != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Preview bài viết khi có link
        if (_loadingPreview)
          Container(
            color: Colors.white,
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: const Row(children: [
              SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 8),
              Text('Đang tải bài viết...',
                  style: TextStyle(fontSize: 13, color: Colors.grey)),
            ]),
          )
        else if (_postPreview != null)
          _buildPostPreviewBanner(),

        // Input bar
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.m, vertical: AppSpacing.s),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.divider)),
          ),
          child: Row(
            children: [
              if (!isEditing)
                IconButton(
                  icon: const Icon(Icons.add_circle_outline,
                      color: AppColors.textSecondary),
                  onPressed: _showAttachMenu,
                ),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.m),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: TextField(
                    controller: _controller,
                    autofocus: isEditing,
                    decoration: InputDecoration(
                      hintText: isEditing
                          ? 'Chỉnh sửa tin nhắn...'
                          : 'Nhập tin nhắn.....',
                      hintStyle:
                          const TextStyle(color: AppColors.textHint),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.s),
                    ),
                    onSubmitted: (_) => _handleSend(),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s),
              if (isEditing)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: _handleSend,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 18),
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: widget.onEditCancel,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                            Icons.close,
                            color: AppColors.textSecondary,
                            size: 18),
                      ),
                    ),
                  ],
                )
              else
                GestureDetector(
                  onTap: _handleSend,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                        Icons.send,
                        color: Colors.white,
                        size: 18),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPostPreviewBanner() {
    final author =
        _postPreview!['author'] as Map<String, dynamic>? ?? {};
    final authorName = author['name'] as String? ?? '';
    final content = _postPreview!['content'] as String? ?? '';
    final avatarUrl = author['avatarUrl'] as String?;
    final initials = authorName.isNotEmpty
        ? authorName
            .trim()
            .split(' ')
            .map((w) => w[0])
            .take(2)
            .join()
            .toUpperCase()
        : '?';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey.shade200),
          left: const BorderSide(color: Color(0xFF1565C0), width: 3),
        ),
      ),
      padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: const Color(0xFF1565C0),
          backgroundImage: avatarUrl != null
              ? NetworkImage(ApiClient.resolveUrl(avatarUrl))
              : null,
          child: avatarUrl == null
              ? Text(initials,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold))
              : null,
        ),
        const SizedBox(width: 8),
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(authorName,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 12)),
            Text(
              content.length > 60
                  ? '${content.substring(0, 60)}...'
                  : content,
              style:
                  TextStyle(color: Colors.grey[600], fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        )),
        GestureDetector(
          onTap: () => setState(() {
            _postPreview = null;
            _previewPostId = null;
          }),
          child:
              const Icon(Icons.close, size: 18, color: Colors.grey),
        ),
      ]),
    );
  }
}
