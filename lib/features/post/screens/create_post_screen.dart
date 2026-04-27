import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/post_model.dart';
import '../widgets/audience_picker.dart';
import '../widgets/emotion_picker.dart';
import '../../../core/services/post_service.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/upload_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/widgets/safe_network_image.dart';
import '../../../core/widgets/video_player_widget.dart';

class CreatePostScreen extends StatefulWidget {
  final PostData? editPost;
  final PostData? sharedPost;
  final bool isSharing; // Thêm flag để biết đây là share

  const CreatePostScreen({
    super.key, 
    this.editPost, 
    this.sharedPost,
    this.isSharing = false,
  });

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  late final TextEditingController _contentController;
  late String _audience;
  EmotionOption? _emotion;
  File? _pickedImage;
  Uint8List? _pickedBytes;
  String? _pickedFileName;
  String? _existingImagePath;
  bool _isVideo = false; // Thêm flag để biết file là video
  bool get _isEdit => widget.editPost != null;

  // Helper để check xem file có phải video không
  bool _isVideoFile(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    return ['mp4', 'mov', 'avi', 'mkv', 'webm'].contains(ext);
  }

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
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.media, // Cho phép chọn cả ảnh và video
        allowMultiple: false,
        withData: kIsWeb, // trên web cần bytes
      );
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.single;
        final fileName = file.name;
        
        // Kiểm tra extension là ảnh hoặc video
        final ext = fileName.split('.').last.toLowerCase();
        if (!['jpg', 'jpeg', 'png', 'gif', 'webp', 'mp4', 'mov', 'avi', 'mkv', 'webm'].contains(ext)) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Vui lòng chọn file ảnh (jpg, png, gif) hoặc video (mp4, mov, avi)')),
            );
          }
          return;
        }

        if (kIsWeb) {
          // Web: dùng bytes
          if (file.bytes == null) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Không thể đọc file'), backgroundColor: Colors.red),
              );
            }
            return;
          }
          setState(() {
            _pickedBytes = Uint8List.fromList(file.bytes!);
            _pickedFileName = fileName;
            _pickedImage = null;
            _existingImagePath = null;
            _isVideo = _isVideoFile(fileName);
          });
        } else {
          // Mobile: dùng path
          final path = file.path;
          if (path != null) {
            setState(() {
              _pickedImage = File(path);
              _pickedBytes = null;
              _pickedFileName = null;
              _existingImagePath = null;
              _isVideo = _isVideoFile(fileName);
            });
          }
        }
      }
    } catch (e) {
      debugPrint('FilePicker error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi chọn file: $e'), backgroundColor: Colors.red),
        );
      }
    }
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
        });
      } else {
        // Upload ảnh/video nếu có
        String? uploadedImageUrl;
        if (_pickedImage != null || _pickedBytes != null) {
          // Kiểm tra xem là video hay ảnh
          final fileName = _pickedFileName ?? _pickedImage?.path.split('/').last ?? '';
          final ext = fileName.split('.').last.toLowerCase();
          final isVideo = ['mp4', 'mov', 'avi', 'mkv', 'webm'].contains(ext);
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(children: [
                  SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                  SizedBox(width: 12),
                  Text(isVideo ? 'Đang tải video lên...' : 'Đang tải ảnh lên...'),
                ]),
                duration: Duration(seconds: 30), // Video có thể mất nhiều thời gian hơn
              ),
            );
          }
          
          if (kIsWeb && _pickedBytes != null) {
            uploadedImageUrl = await UploadService.uploadImageBytes(_pickedBytes!, _pickedFileName ?? 'file');
          } else if (_pickedImage != null) {
            uploadedImageUrl = await UploadService.uploadImage(_pickedImage!);
          }
          
          if (mounted) ScaffoldMessenger.of(context).clearSnackBars();
          debugPrint('UPLOAD RESULT: $uploadedImageUrl');
          if (uploadedImageUrl == null && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Không thể tải ${isVideo ? "video" : "ảnh"}, đăng bài không có ${isVideo ? "video" : "ảnh"}'),
                  backgroundColor: Colors.orange),
            );
          }
        }

        await PostService.createPost(
          content: text,
          emotion: _emotion?.label,
          audience: _audience,
          imagePath: uploadedImageUrl,
          sharedFrom: widget.sharedPost?.id,
        );
      }
      if (!mounted) return;
      
      // Hiển thị toast trước khi pop
      if (widget.isSharing) {
        _showSuccessToast('Đã chia sẻ lên bảng tin');
      } else {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
      );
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
    Future.delayed(const Duration(milliseconds: 500), () {
      Navigator.pop(context, true);
    });
    Future.delayed(const Duration(seconds: 2), entry.remove);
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
                      SafeAvatarImage(
                        imageUrl: _myAvatar,
                        fallbackText: _myInitials,
                        radius: 22,
                        backgroundColor: const Color(0xFF1565C0),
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

                  // Image/Video preview
                  if (_pickedImage != null || _pickedBytes != null || _existingImagePath != null)
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: _isVideo
                              ? Container(
                                  width: double.infinity,
                                  height: 200,
                                  color: Colors.black,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.videocam, size: 64, color: Colors.white54),
                                      const SizedBox(height: 12),
                                      Text(
                                        _pickedFileName ?? 'Video đã chọn',
                                        style: const TextStyle(color: Colors.white70, fontSize: 14),
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Video sẽ được xem sau khi đăng',
                                        style: TextStyle(color: Colors.white54, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                )
                              : _pickedImage != null && !kIsWeb
                                  ? Image.file(_pickedImage!,
                                      width: double.infinity,
                                      fit: BoxFit.cover)
                                  : _pickedBytes != null
                                      ? Image.memory(_pickedBytes!,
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
                              _pickedBytes = null;
                              _pickedFileName = null;
                              _existingImagePath = null;
                              _isVideo = false;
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
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Khung "Thêm vào bài viết" với viền bo
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Row(
              children: [
                const Text(
                  'Thêm vào bài viết',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF424242),
                  ),
                ),
                const Spacer(),
                // Icon ảnh
                GestureDetector(
                  onTap: _pickImage,
                  child: const Icon(
                    Icons.image_outlined,
                    color: Color(0xFF43A047),
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                // Icon cảm xúc
                GestureDetector(
                  onTap: () async {
                    final e = await showEmotionPicker(context);
                    if (e != null) setState(() => _emotion = e);
                  },
                  child: const Text('😊', style: TextStyle(fontSize: 24)),
                ),
                const SizedBox(width: 16),
                // Icon more
                Icon(
                  Icons.more_horiz,
                  color: Colors.grey[600],
                  size: 28,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Expandable options
          InkWell(
            onTap: _pickImage,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF43A047),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.image, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Ảnh/Video',
                    style: TextStyle(
                      fontSize: 15,
                      color: Color(0xFF424242),
                    ),
                  ),
                ],
              ),
            ),
          ),
          InkWell(
            onTap: () async {
              final e = await showEmotionPicker(context);
              if (e != null) setState(() => _emotion = e);
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: const Text('😊', style: TextStyle(fontSize: 18)),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Cảm xúc/Hoạt động',
                    style: TextStyle(
                      fontSize: 15,
                      color: Color(0xFF424242),
                    ),
                  ),
                ],
              ),
            ),
          ),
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
