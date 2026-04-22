import 'package:flutter/material.dart';
import '../models/conversation_model.dart';
import 'chat_detail_screen.dart';
import '../widgets/new_message_sheet.dart';
import '../screens/chat_search_screen.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/chat_service.dart';
import '../../../core/services/user_service.dart';
import '../../../core/services/auth_service.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});
  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  List<_ActiveUser> _activeUsers = [];
  List<ConversationModel> _conversations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      setState(() => _isLoading = true);
      final results = await Future.wait([
        ChatService.getConversations(),
        UserService.getUsers(isOnline: true),
      ]);
      final convData = results[0] as List;
      final usersData = results[1] as List;

      setState(() {
        _activeUsers = usersData.map((u) {
          final m = u as Map<String, dynamic>;
          return _ActiveUser(m['name'] as String? ?? '', true, m['avatarUrl'] as String? ?? '');
        }).toList();

        _conversations = convData.map((c) {
          final m = c as Map<String, dynamic>;
          final participants = m['participants'] as List? ?? [];
          final isGroup = m['isGroup'] as bool? ?? false;
          final lastMsg = m['lastMessage'] as Map<String, dynamic>?;
          // Hiển thị "Đã gửi ảnh" nếu tin nhắn cuối là ảnh
          final lastMsgType = lastMsg?['type'] as String? ?? 'text';
          final lastMsgRaw = lastMsg?['content'] as String? ?? '';
          final isLastImage = lastMsgType == 'image' ||
              (lastMsgRaw.startsWith('/uploads/') &&
                  RegExp(r'\.(jpg|jpeg|png|gif|webp)$', caseSensitive: false).hasMatch(lastMsgRaw));
          final lastMsgContent = isLastImage ? '📷 Đã gửi ảnh' : lastMsgRaw;
          final updatedAt = m['updatedAt'] as String? ?? '';
          final dt = DateTime.tryParse(updatedAt);
          String timeStr = '';
          if (dt != null) {
            final diff = DateTime.now().difference(dt);
            if (diff.inMinutes < 60) timeStr = '${diff.inMinutes}p';
            else if (diff.inHours < 24) timeStr = '${dt.hour}:${dt.minute.toString().padLeft(2,'0')}';
            else timeStr = 'Hôm qua';
          }
          String name = m['groupName'] as String? ?? '';
          String? avatarUrl;
          String? otherUserId;
          final myId = AuthService.currentUser?['_id'] as String? ?? '';
          if (!isGroup && participants.isNotEmpty) {
            final other = participants.firstWhere(
              (p) => (p as Map<String, dynamic>)['_id'] != myId,
              orElse: () => participants.first,
            ) as Map<String, dynamic>;
            name = other['name'] as String? ?? '';
            avatarUrl = other['avatarUrl'] as String?;
            otherUserId = other['_id'] as String?;
          }
          final unread = (m['unreadCounts'] as Map?)?.isNotEmpty ?? false;
          // Lưu creatorId để kiểm tra quyền xóa
          final creatorId = m['creatorId'] as String?;
          return ConversationModel(
            id: m['_id'] as String? ?? '',
            name: name,
            avatarUrl: avatarUrl,
            lastMessage: lastMsgContent,
            time: timeStr,
            isOnline: false,
            hasUnread: unread,
            isGroup: isGroup,
            otherUserId: otherUserId,
            creatorId: creatorId,
          );
        }).toList();
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            _buildSearchBar(context),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildActiveSection(),
                            _buildRecentSection(),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.m, AppSpacing.m, AppSpacing.m, AppSpacing.s),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF192580),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: Text(
                'FP',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s),
          const Text(
            'FourPoint Hotel',
            style: TextStyle(
              fontSize: AppTextSize.title,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.add_circle_outline,
                color: AppColors.textPrimary, size: 26),
            onPressed: () => _showNewMessage(context),
          ),
          IconButton(
            icon: const Icon(Icons.group_add_outlined,
                color: AppColors.textPrimary, size: 26),
            onPressed: () => _showCreateGroup(context),
          ),
        ],
      ),
    );
  }

  // ── Search bar ───────────────────────────────────────────────────────────────
  Widget _buildSearchBar(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ChatSearchScreen()),
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(
            horizontal: AppSpacing.m, vertical: AppSpacing.s),
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.m, vertical: AppSpacing.s + 2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: const [
            Icon(Icons.search, color: AppColors.textHint, size: 20),
            SizedBox(width: AppSpacing.s),
            Text(
              'Tìm kiếm liên hệ hoặc tin nhắn...',
              style: TextStyle(
                  color: AppColors.textHint, fontSize: AppTextSize.body),
            ),
          ],
        ),
      ),
    );
  }

  // ── Active users ─────────────────────────────────────────────────────────────
  Widget _buildActiveSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.m, AppSpacing.m, AppSpacing.m, AppSpacing.s),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ĐANG HOẠT ĐỘNG',
                style: TextStyle(
                  fontSize: AppTextSize.small,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
              TextButton(
                onPressed: () {},
                child: const Text(
                  'Xem tất cả',
                  style: TextStyle(
                      color: AppColors.error,
                      fontSize: AppTextSize.caption,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 90,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
            itemCount: _activeUsers.length,
            itemBuilder: (_, i) => _buildActiveAvatar(_activeUsers[i], i == 0),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveAvatar(_ActiveUser user, bool isFirst) {
    final initials = user.name.isNotEmpty
        ? user.name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
        : '?';
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.m),
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: isFirst ? Border.all(color: AppColors.error, width: 2.5) : null,
                ),
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFF1565C0),
                  backgroundImage: user.avatarUrl.isNotEmpty ? NetworkImage(user.avatarUrl) : null,
                  child: user.avatarUrl.isEmpty
                      ? Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))
                      : null,
                ),
              ),
              Positioned(
                right: 2, bottom: 2,
                child: Container(
                  width: 12, height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.success,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            user.name.split(' ').last,
            style: const TextStyle(fontSize: AppTextSize.small, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  // ── Recent conversations ─────────────────────────────────────────────────────
  Widget _buildRecentSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(
              AppSpacing.m, AppSpacing.m, AppSpacing.m, AppSpacing.s),
          child: Text(
            'TRÒ CHUYỆN GẦN ĐÂY',
            style: TextStyle(
              fontSize: AppTextSize.small,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _conversations.length,
          itemBuilder: (_, i) => _buildConversationTile(_conversations[i]),
        ),
      ],
    );
  }

  Widget _buildConversationTile(ConversationModel conv) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatDetailScreen(
            conversationId: conv.id,
            userName: conv.name,
            isOnline: conv.isOnline,
            userAvatar: conv.avatarUrl,
          ),
        ),
      ).then((_) => _load()),
      onLongPress: () => _showConvOptions(conv),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.m, vertical: AppSpacing.s + 2),
        color: Colors.transparent,
        child: Row(
          children: [
            // Avatar
            Stack(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundImage: conv.avatarUrl != null
                      ? NetworkImage(conv.avatarUrl!)
                      : null,
                  backgroundColor: conv.isGroup
                      ? const Color(0xFFE8EAF6)
                      : AppColors.primaryLight,
                  child: conv.avatarUrl == null
                      ? (conv.isGroup
                          ? const Icon(Icons.group,
                              color: AppColors.primary, size: 24)
                          : Text(
                              conv.name[0],
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ))
                      : null,
                ),
                if (conv.isOnline)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.success,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: AppSpacing.m),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conv.name,
                          style: TextStyle(
                            fontSize: AppTextSize.body,
                            fontWeight: conv.hasUnread
                                ? FontWeight.bold
                                : FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        conv.time,
                        style: TextStyle(
                          fontSize: AppTextSize.small,
                          color: conv.hasUnread
                              ? AppColors.error
                              : AppColors.textSecondary,
                          fontWeight: conv.hasUnread
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conv.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppTextSize.caption,
                            color: conv.hasUnread
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                            fontWeight: conv.hasUnread
                                ? FontWeight.w500
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (conv.hasUnread)
                        Container(
                          width: 10,
                          height: 10,
                          margin: const EdgeInsets.only(left: AppSpacing.s),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.error,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateGroup(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CreateGroupSheet(
        onGroupCreated: (participantIds, groupName) async {
          try {
            final conv = await ChatService.createConversation(
              participantIds, isGroup: true, groupName: groupName,
            );
            if (!context.mounted) return;
            Navigator.push(context, MaterialPageRoute(
              builder: (_) => ChatDetailScreen(
                conversationId: conv['_id'] as String?,
                userName: groupName,
                isOnline: false,
              ),
            )).then((_) => _load());
          } catch (_) {}
        },
      ),
    );
  }

  void _showConvOptions(ConversationModel conv) {
    final myId = AuthService.currentUser?['_id'] as String? ?? '';
    final isCreator = conv.creatorId == myId;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Chỉ người tạo mới xóa được
            if (isCreator || !conv.isGroup)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Xóa cuộc trò chuyện', style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(context);
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Xóa cuộc trò chuyện?'),
                      content: const Text('Tất cả tin nhắn sẽ bị xóa vĩnh viễn.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
                        TextButton(onPressed: () => Navigator.pop(context, true),
                            child: const Text('Xóa', style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    try {
                      await ChatService.deleteConversation(conv.id);
                      _load();
                    } catch (_) {}
                  }
                },
              ),
            // Thành viên nhóm chỉ có thể rời đi
            if (conv.isGroup && !isCreator)
              ListTile(
                leading: const Icon(Icons.exit_to_app, color: Colors.orange),
                title: const Text('Rời khỏi nhóm', style: TextStyle(color: Colors.orange)),
                onTap: () async {
                  Navigator.pop(context);
                  // TODO: implement leave group API
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Đã rời khỏi nhóm')),
                  );
                  _load();
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showNewMessage(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NewChatSheet(
        onUserSelected: (userId, userName, avatarUrl) async {
          // Tạo conversation mới
          try {
            final conv = await ChatService.createConversation([userId]);
            if (!context.mounted) return;
            Navigator.push(context, MaterialPageRoute(
              builder: (_) => ChatDetailScreen(
                conversationId: conv['_id'] as String?,
                otherUserId: userId,
                userName: userName,
                userAvatar: avatarUrl,
                isOnline: true,
              ),
            )).then((_) => _load());
          } catch (_) {}
        },
      ),
    );
  }
}

class _ActiveUser {
  final String name;
  final bool isOnline;
  final String avatarUrl;
  const _ActiveUser(this.name, this.isOnline, this.avatarUrl);
}

// ── Sheet chọn user để nhắn tin mới ──────────────────────────────────────────
class _NewChatSheet extends StatefulWidget {
  final Function(String userId, String userName, String? avatarUrl) onUserSelected;
  const _NewChatSheet({required this.onUserSelected});

  @override
  State<_NewChatSheet> createState() => _NewChatSheetState();
}

class _NewChatSheetState extends State<_NewChatSheet> {
  List<dynamic> _users = [];
  List<dynamic> _filtered = [];
  bool _isLoading = true;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    try {
      final data = await UserService.getUsers();
      final myId = AuthService.currentUser?['_id'] as String? ?? '';
      setState(() {
        _users = data.where((u) => (u as Map)['_id'] != myId).toList();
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
              final name = (u as Map)['name'] as String? ?? '';
              return name.toLowerCase().contains(q.toLowerCase());
            }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Text('Tin nhắn mới', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _filter,
              decoration: InputDecoration(
                hintText: 'Tìm kiếm người dùng...',
                prefixIcon: const Icon(Icons.search),
                filled: true, fillColor: Colors.grey[100],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: _filtered.length,
                    itemBuilder: (_, i) {
                      final u = _filtered[i] as Map<String, dynamic>;
                      final name = u['name'] as String? ?? '';
                      final initials = name.isNotEmpty
                          ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase() : '?';
                      final isOnline = u['isOnline'] as bool? ?? false;
                      return ListTile(
                        leading: Stack(
                          children: [
                            CircleAvatar(
                              backgroundColor: const Color(0xFF1565C0),
                              child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                            ),
                            if (isOnline)
                              Positioned(right: 0, bottom: 0,
                                  child: Container(width: 12, height: 12,
                                      decoration: BoxDecoration(color: Colors.green, shape: BoxShape.circle,
                                          border: Border.all(color: Colors.white, width: 2)))),
                          ],
                        ),
                        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(u['jobTitle'] as String? ?? u['department'] as String? ?? '',
                            style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                        onTap: () {
                          Navigator.pop(context);
                          widget.onUserSelected(u['_id'] as String, name, u['avatarUrl'] as String?);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Sheet tạo nhóm ────────────────────────────────────────────────────────────
class _CreateGroupSheet extends StatefulWidget {
  final Function(List<String> participantIds, String groupName) onGroupCreated;
  const _CreateGroupSheet({required this.onGroupCreated});

  @override
  State<_CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends State<_CreateGroupSheet> {
  List<dynamic> _users = [];
  final Set<String> _selected = {};
  final TextEditingController _nameCtrl = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    try {
      final data = await UserService.getUsers();
      final myId = AuthService.currentUser?['_id'] as String? ?? '';
      setState(() {
        _users = data.where((u) => (u as Map)['_id'] != myId).toList();
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                const Expanded(child: Text('Tạo nhóm', textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                TextButton(
                  onPressed: _selected.isEmpty || _nameCtrl.text.trim().isEmpty ? null : () {
                    if (_selected.length < 2) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Nhóm cần ít nhất 2 thành viên (ngoài bạn)')),
                      );
                      return;
                    }
                    Navigator.pop(context);
                    widget.onGroupCreated(_selected.toList(), _nameCtrl.text.trim());
                  },
                  child: const Text('Tạo'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _nameCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Tên nhóm...',
                filled: true, fillColor: Colors.grey[100],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('Chọn thành viên (${_selected.length}) — cần ít nhất 2',
                style: TextStyle(color: _selected.length < 2 ? Colors.orange : Colors.grey[600],
                    fontSize: 13, fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: _users.length,
                    itemBuilder: (_, i) {
                      final u = _users[i] as Map<String, dynamic>;
                      final id = u['_id'] as String;
                      final name = u['name'] as String? ?? '';
                      final initials = name.isNotEmpty
                          ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase() : '?';
                      final selected = _selected.contains(id);
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF1565C0),
                          child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                        ),
                        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(u['jobTitle'] as String? ?? '', style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                        trailing: Container(
                          width: 24, height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected ? const Color(0xFF1565C0) : Colors.transparent,
                            border: Border.all(color: selected ? const Color(0xFF1565C0) : Colors.grey.shade400),
                          ),
                          child: selected ? const Icon(Icons.check, color: Colors.white, size: 16) : null,
                        ),
                        onTap: () => setState(() {
                          if (selected) _selected.remove(id);
                          else _selected.add(id);
                        }),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
