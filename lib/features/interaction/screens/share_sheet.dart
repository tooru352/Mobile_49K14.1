import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../features/post/models/post_model.dart';
import '../../../features/post/screens/create_post_screen.dart';
import '../../../core/services/user_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/chat_service.dart';
import '../../../core/services/api_client.dart';
import '../../../features/chat/screens/chat_detail_screen.dart';

void showShareSheet(BuildContext context, PostData post,
    {VoidCallback? onShared}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => _ShareSheet(post: post, onShared: onShared),
  );
}

class _ShareSheet extends StatefulWidget {
  final PostData post;
  final VoidCallback? onShared;
  const _ShareSheet({required this.post, this.onShared});

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  List<Map<String, dynamic>> _suggestedUsers = [];

  @override
  void initState() {
    super.initState();
    _loadSuggested();
  }

  Future<void> _loadSuggested() async {
    try {
      final myId = AuthService.currentUser?['_id'] as String? ?? '';
      final data = await UserService.getUsers();
      setState(() {
        _suggestedUsers = data
            .map((u) => u as Map<String, dynamic>)
            .where((u) => u['_id'] != myId)
            .take(4)
            .toList();
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 16),
          const Text('Chia sẻ bài viết',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          const Divider(),

          // Chia sẻ lên bảng tin
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: const Color(0xFFE3F2FD), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.article_outlined, color: Color(0xFF1565C0), size: 22),
            ),
            title: const Text('Chia sẻ lên bảng tin của tôi'),
            trailing: const Icon(Icons.chevron_right, color: Colors.grey),
            onTap: () {
              Navigator.pop(context);
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => CreatePostScreen(sharedPost: widget.post)),
              ).then((result) {
                if (result == true) {
                  widget.onShared?.call();
                  if (context.mounted) _showToast(context, 'Đã chia sẻ lên bảng tin');
                }
              });
            },
          ),

          // Gửi tin nhắn
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.chat_bubble_outline, color: Color(0xFF43A047), size: 22),
            ),
            title: const Text('Gửi dưới dạng tin nhắn'),
            trailing: const Icon(Icons.chevron_right, color: Colors.grey),
            onTap: () {
              Navigator.pop(context);
              _showSendMessageSheet(context, widget.post);
            },
          ),

          // Sao chép liên kết
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.link, color: Colors.grey, size: 22),
            ),
            title: const Text('Sao chép liên kết'),
            trailing: const Icon(Icons.chevron_right, color: Colors.grey),
            onTap: () {
              Navigator.pop(context);
              Clipboard.setData(ClipboardData(text: 'fourpoint://post/${widget.post.id ?? "unknown"}'));
              _showToast(context, 'Đã sao chép liên kết');
            },
          ),

          const Divider(),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('GỢI Ý NGƯỜI NHẬN',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1)),
            ),
          ),

          // Gợi ý người nhận từ API
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _suggestedUsers.isEmpty
                ? const SizedBox(height: 60, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: _suggestedUsers.map((u) {
                      final name = u['name'] as String? ?? '';
                      final shortName = name.split(' ').last;
                      final initials = name.isNotEmpty
                          ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase() : '?';
                      final avatarUrl = u['avatarUrl'] as String?;
                      return GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                          _showSendMessageSheet(context, widget.post, preselectedUser: u);
                        },
                        child: Column(children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: const Color(0xFF1565C0),
                            backgroundImage: avatarUrl != null
                                ? NetworkImage(ApiClient.resolveUrl(avatarUrl)) : null,
                            child: avatarUrl == null
                                ? Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))
                                : null,
                          ),
                          const SizedBox(height: 4),
                          Text(shortName, style: const TextStyle(fontSize: 12)),
                        ]),
                      );
                    }).toList(),
                  ),
          ),

          const SizedBox(height: 16),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng',
                style: TextStyle(color: Colors.black87, fontSize: 15, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

void _showSendMessageSheet(BuildContext context, PostData post,
    {Map<String, dynamic>? preselectedUser}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => _SendMessageSheet(post: post, preselectedUser: preselectedUser),
  );
}

class _SendMessageSheet extends StatefulWidget {
  final PostData post;
  final Map<String, dynamic>? preselectedUser;
  const _SendMessageSheet({required this.post, this.preselectedUser});

  @override
  State<_SendMessageSheet> createState() => _SendMessageSheetState();
}

class _SendMessageSheetState extends State<_SendMessageSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _msgCtrl = TextEditingController();
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _filtered = [];
  String? _selectedUserId;
  String? _selectedUserName;
  bool _isLoading = true;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _loadUsers();
    // Preselect nếu được truyền vào
    if (widget.preselectedUser != null) {
      _selectedUserId = widget.preselectedUser!['_id'] as String?;
      _selectedUserName = widget.preselectedUser!['name'] as String?;
    }
  }

  Future<void> _loadUsers() async {
    try {
      final myId = AuthService.currentUser?['_id'] as String? ?? '';
      final data = await UserService.getUsers();
      setState(() {
        _users = data
            .map((u) => u as Map<String, dynamic>)
            .where((u) => u['_id'] != myId)
            .toList();
        _filtered = _users;
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  void _filter(String q) {
    setState(() {
      _filtered = q.isEmpty
          ? _users
          : _users.where((u) {
              final name = (u['name'] as String? ?? '').toLowerCase();
              return name.contains(q.toLowerCase());
            }).toList();
    });
  }

  Future<void> _send() async {
    if (_selectedUserId == null || _isSending) return;
    setState(() => _isSending = true);
    try {
      // Tạo hoặc lấy conversation với user được chọn
      final conv = await ChatService.createConversation([_selectedUserId!]);
      final convId = conv['_id'] as String?;
      if (convId == null) throw Exception('Không tạo được cuộc trò chuyện');

      // Gửi tin nhắn dạng post_share
      final extraMsg = _msgCtrl.text.trim();
      await ChatService.sendMessage(
        convId,
        extraMsg,
        type: 'post_share',
        postData: {
          'postId': widget.post.id ?? '',
          'content': widget.post.content,
          'authorName': widget.post.authorName,
          'authorAvatar': widget.post.authorAvatarUrl,
          'imagePath': widget.post.imagePath,
        },
      );

      if (!mounted) return;
      Navigator.pop(context);

      // Mở thẳng màn hình chat
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          conversationId: convId,
          otherUserId: _selectedUserId,
          userName: _selectedUserName ?? '',
          userAvatar: _users.firstWhere(
            (u) => u['_id'] == _selectedUserId,
            orElse: () => {},
          )['avatarUrl'] as String?,
        ),
      ));
    } catch (e) {
      setState(() => _isSending = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      builder: (_, ctrl) => Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
              const Expanded(
                child: Text('Gửi tin nhắn',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              TextButton(
                onPressed: (_selectedUserId == null || _isSending) ? null : _send,
                child: _isSending
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text('Gửi',
                        style: TextStyle(
                          color: _selectedUserId == null ? Colors.grey : const Color(0xFF1565C0),
                          fontWeight: FontWeight.bold,
                        )),
              ),
            ]),
          ),

          // Search
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _filter,
              decoration: InputDecoration(
                hintText: 'Tìm kiếm người nhận...',
                prefixIcon: const Icon(Icons.search, size: 20),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                filled: true, fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),

          // Selected indicator
          if (_selectedUserId != null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE3F2FD),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.check_circle, color: Color(0xFF1565C0), size: 16),
                const SizedBox(width: 6),
                Text('Đã chọn: $_selectedUserName',
                    style: const TextStyle(color: Color(0xFF1565C0), fontSize: 13)),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => setState(() { _selectedUserId = null; _selectedUserName = null; }),
                  child: const Icon(Icons.close, size: 16, color: Color(0xFF1565C0)),
                ),
              ]),
            ),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('CHỌN NGƯỜI NHẬN',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold,
                      color: Colors.grey, letterSpacing: 1)),
            ),
          ),

          // Danh sách user
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: ctrl,
                    itemCount: _filtered.length,
                    itemBuilder: (_, i) {
                      final u = _filtered[i];
                      final uid = u['_id'] as String? ?? '';
                      final name = u['name'] as String? ?? '';
                      final jobTitle = u['jobTitle'] as String? ?? u['department'] as String? ?? '';
                      final avatarUrl = u['avatarUrl'] as String?;
                      final initials = name.isNotEmpty
                          ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase() : '?';
                      final isSelected = _selectedUserId == uid;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF1565C0),
                          backgroundImage: avatarUrl != null
                              ? NetworkImage(ApiClient.resolveUrl(avatarUrl)) : null,
                          child: avatarUrl == null
                              ? Text(initials, style: const TextStyle(
                                  color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))
                              : null,
                        ),
                        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(jobTitle,
                            style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                        trailing: Container(
                          width: 22, height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected ? const Color(0xFF1565C0) : Colors.transparent,
                            border: Border.all(
                                color: isSelected ? const Color(0xFF1565C0) : Colors.grey[400]!),
                          ),
                          child: isSelected
                              ? const Icon(Icons.check, color: Colors.white, size: 14) : null,
                        ),
                        onTap: () => setState(() {
                          _selectedUserId = uid;
                          _selectedUserName = name;
                        }),
                      );
                    },
                  ),
          ),

          // Post preview + message input
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Row(children: [
              const Icon(Icons.article_outlined, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.post.content.length > 60
                      ? '${widget.post.content.substring(0, 60)}...'
                      : widget.post.content,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                ),
              ),
            ]),
          ),

          Padding(
            padding: EdgeInsets.only(
              left: 12, right: 12,
              bottom: MediaQuery.of(context).viewInsets.bottom + 8,
            ),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _msgCtrl,
                  decoration: InputDecoration(
                    hintText: 'Thêm tin nhắn (tuỳ chọn)...',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                    filled: true, fillColor: Colors.grey[100],
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: (_selectedUserId == null || _isSending) ? null : _send,
                child: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: _selectedUserId == null ? Colors.grey[300] : const Color(0xFF1565C0),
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
        ],
      ),
    );
  }
}

void _showToast(BuildContext context, String message) {
  final overlay = Overlay.of(context);
  final entry = OverlayEntry(
    builder: (_) => Positioned(
      bottom: 80,
      left: 24,
      right: 24,
      child: Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 4))
              ],
              border: Border.all(color: const Color(0xFFB9F6CA)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFF66BB6A),
                  radius: 12,
                  child: Icon(Icons.check, color: Colors.white, size: 14),
                ),
                const SizedBox(width: 10),
                Text(message,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w500)),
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
