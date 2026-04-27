import 'package:flutter/material.dart';
import '../models/conversation_model.dart';
import 'chat_detail_screen.dart';
import '../screens/chat_search_screen.dart';
import '../screens/active_users_screen.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/chat_service.dart';
import '../../../core/services/user_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/socket_service.dart';
import '../../../core/services/unread_count_service.dart';
import '../../../core/utils/name_formatter.dart';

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
    _setupSocketListener();
    _load();
  }

  @override
  void dispose() {
    SocketService.offNewMessage();
    super.dispose();
  }

  void _setupSocketListener() {
    // Lắng nghe tin nhắn mới từ Socket.IO
    SocketService.onNewMessage((data) {
      // Reload danh sách conversation để cập nhật
      _load();
      // Cập nhật số lượng tin nhắn chưa đọc
      UnreadCountService().loadUnreadCount();
    });
  }

  Future<void> _load() async {
    try {
      setState(() => _isLoading = true);
      debugPrint('📡 Fetching conversations and active users...');
      final results = await Future.wait([
        ChatService.getConversations(),
        UserService.getUsers(isOnline: true),
      ]);
      final convData = results[0] as List;
      final usersData = results[1] as List;
      
      final myId = AuthService.currentUser?['_id'] as String? ?? '';
      
      debugPrint('✅ Got ${usersData.length} active users');
      for (var u in usersData) {
        final m = u as Map<String, dynamic>;
        debugPrint('  - ${m['name']} (${m['email']}) isOnline: ${m['isOnline']}');
      }

      setState(() {
        // Convert to _ActiveUser list
        final allUsers = usersData.map((u) {
          final m = u as Map<String, dynamic>;
          return _ActiveUser(
            m['_id'] as String? ?? '',
            m['name'] as String? ?? '',
            true,
            m['avatarUrl'] as String? ?? '',
          );
        }).toList();
        
        // Sắp xếp: current user lên đầu
        allUsers.sort((a, b) {
          if (a.userId == myId) return -1;
          if (b.userId == myId) return 1;
          return 0;
        });
        
        _activeUsers = allUsers;

        _conversations = convData.map((c) {
          final m = c as Map<String, dynamic>;
          final participants = m['participants'] as List? ?? [];
          final isGroup = m['isGroup'] as bool? ?? false;
          final lastMsg = m['lastMessage'] as Map<String, dynamic>?;
          // Hiển thị "Đã gửi ảnh" nếu tin nhắn cuối là ảnh
          final lastMsgType = lastMsg?['type'] as String? ?? 'text';
          final lastMsgRaw = lastMsg?['content'] as String? ?? '';
          final isLastImage = lastMsgType == 'image' ||
              (lastMsgRaw.startsWith('http') && RegExp(r'\.(jpg|jpeg|png|gif|webp)$', caseSensitive: false).hasMatch(lastMsgRaw)) ||
              (lastMsgRaw.startsWith('/uploads/') &&
                  RegExp(r'\.(jpg|jpeg|png|gif|webp)$', caseSensitive: false).hasMatch(lastMsgRaw));
          final lastMsgContent = isLastImage ? '📷 Đã gửi ảnh' : lastMsgRaw;
          final updatedAt = m['updatedAt'] as String? ?? '';
          final dt = DateTime.tryParse(updatedAt);
          String timeStr = '';
          if (dt != null) {
            // Chuyển sang múi giờ Việt Nam (UTC+7)
            final vnTime = dt.toUtc().add(const Duration(hours: 7));
            final now = DateTime.now().toUtc().add(const Duration(hours: 7));
            final diff = now.difference(vnTime);
            
            if (diff.inMinutes < 1) {
              timeStr = 'Vừa xong';
            } else if (diff.inMinutes < 60) {
              timeStr = '${diff.inMinutes} phút';
            } else if (diff.inHours < 24 && vnTime.day == now.day) {
              // Trong ngày - hiển thị giờ với AM/PM
              final hour = vnTime.hour;
              final minute = vnTime.minute;
              final period = hour < 12 ? 'SA' : 'CH'; // Sáng/Chiều
              final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
              timeStr = '${displayHour}:${minute.toString().padLeft(2,'0')} $period';
            } else if (diff.inDays < 7) {
              // Trong tuần - hiển thị "Hôm qua", "2 ngày trước"...
              if (diff.inDays == 1) {
                timeStr = 'Hôm qua';
              } else {
                timeStr = '${diff.inDays} ngày trước';
              }
            } else {
              // Lâu hơn - hiển thị ngày/tháng
              timeStr = '${vnTime.day}/${vnTime.month}';
            }
          }
          String name = m['groupName'] as String? ?? '';
          String? avatarUrl;
          String? otherUserId;
          bool isOnline = false;
          final myId = AuthService.currentUser?['_id'] as String? ?? '';
          if (!isGroup && participants.isNotEmpty) {
            final other = participants.firstWhere(
              (p) => (p as Map<String, dynamic>)['_id'] != myId,
              orElse: () => participants.first,
            ) as Map<String, dynamic>;
            final fullName = other['name'] as String? ?? '';
            final jobTitle = other['jobTitle'] as String?;
            name = NameFormatter.formatNameWithJobTitle(fullName, jobTitle);
            avatarUrl = other['avatarUrl'] as String?;
            otherUserId = other['_id'] as String?;
            isOnline = other['isOnline'] as bool? ?? false;
          }
          
          // Chỉ in đậm nếu MÌNH có unread count > 0
          final unreadCounts = m['unreadCounts'] as Map?;
          final myUnreadCount = unreadCounts?[myId] as int? ?? 0;
          final unread = myUnreadCount > 0;
          
          // Lưu creatorId để kiểm tra quyền xóa
          final creatorId = m['creatorId'] as String?;
          return ConversationModel(
            id: m['_id'] as String? ?? '',
            name: name,
            avatarUrl: avatarUrl,
            lastMessage: lastMsgContent,
            time: timeStr,
            isOnline: isOnline,
            hasUnread: unread,
            unreadCount: myUnreadCount, // Số lượng tin nhắn chưa đọc
            isGroup: isGroup,
            otherUserId: otherUserId,
            creatorId: creatorId,
          );
        }).toList();
        
        // Sắp xếp: nhóm mới tạo lên đầu, sau đó tin nhắn chưa đọc, cuối cùng theo thời gian
        _conversations.sort((a, b) {
          // Lấy thời gian tạo conversation
          final aData = convData.firstWhere((c) => (c as Map)['_id'] == a.id, orElse: () => {});
          final bData = convData.firstWhere((c) => (c as Map)['_id'] == b.id, orElse: () => {});
          final aCreatedAt = DateTime.tryParse((aData as Map)['createdAt'] as String? ?? '') ?? DateTime(2000);
          final bCreatedAt = DateTime.tryParse((bData as Map)['createdAt'] as String? ?? '') ?? DateTime(2000);
          final aUpdatedAt = DateTime.tryParse((aData)['updatedAt'] as String? ?? '') ?? DateTime(2000);
          final bUpdatedAt = DateTime.tryParse((bData)['updatedAt'] as String? ?? '') ?? DateTime(2000);
          
          // Nếu nhóm được tạo trong vòng 5 phút gần đây, ưu tiên lên đầu
          final now = DateTime.now();
          final aIsNew = now.difference(aCreatedAt).inMinutes < 5;
          final bIsNew = now.difference(bCreatedAt).inMinutes < 5;
          
          if (aIsNew && !bIsNew) return -1;
          if (!aIsNew && bIsNew) return 1;
          
          // Ưu tiên tin nhắn chưa đọc
          if (a.hasUnread && !b.hasUnread) return -1;
          if (!a.hasUnread && b.hasUnread) return 1;
          
          // Sắp xếp theo thời gian cập nhật mới nhất
          return bUpdatedAt.compareTo(aUpdatedAt);
        });
        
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
            icon: const Icon(Icons.search,
                color: AppColors.textPrimary, size: 26),
            onPressed: () => _showSearchUsers(context),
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
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ActiveUsersScreen(),
                    ),
                  );
                },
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
            itemBuilder: (_, i) => _buildActiveAvatar(_activeUsers[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveAvatar(_ActiveUser user) {
    final myId = AuthService.currentUser?['_id'] as String? ?? '';
    final isCurrentUser = user.userId == myId;
    final initials = user.name.isNotEmpty
        ? user.name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
        : '?';
    return InkWell(
      onTap: () async {
        // Mở chat với user này
        try {
          final conv = await ChatService.createConversation([user.userId]);
          if (!context.mounted) return;
          
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatDetailScreen(
                conversationId: conv['_id'] as String?,
                otherUserId: user.userId,
                userName: user.name,
                userAvatar: user.avatarUrl.isNotEmpty ? user.avatarUrl : null,
                isOnline: true,
              ),
            ),
          ).then((_) => _load());
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Không thể mở chat')),
            );
          }
        }
      },
      borderRadius: BorderRadius.circular(50),
      child: Padding(
        padding: const EdgeInsets.only(right: AppSpacing.m),
        child: Column(
          children: [
            Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: isCurrentUser ? Border.all(color: AppColors.error, width: 2.5) : null,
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
      onTap: () {
        // Lưu trạng thái unread trước khi vào
        final wasUnread = conv.hasUnread;
        
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatDetailScreen(
              conversationId: conv.id,
              userName: conv.name,
              isOnline: conv.isOnline,
              userAvatar: conv.avatarUrl,
            ),
          ),
        ).then((_) {
          _load();
          // Nếu trước đó là unread, giảm count
          if (wasUnread) {
            UnreadCountService().loadUnreadCount();
          }
        });
      },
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
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (conv.hasUnread && conv.unreadCount > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          margin: const EdgeInsets.only(left: AppSpacing.s),
                          decoration: BoxDecoration(
                            color: AppColors.error,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            conv.unreadCount > 99 ? '99+' : '${conv.unreadCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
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
            
            // Reload ngay sau khi tạo nhóm thành công
            await _load();
            
            // Đợi một chút để UI cập nhật
            await Future.delayed(const Duration(milliseconds: 500));
            
            Navigator.push(context, MaterialPageRoute(
              builder: (_) => ChatDetailScreen(
                conversationId: conv['_id'] as String?,
                userName: groupName,
                isOnline: false,
              ),
            )).then((_) => _load());
          } catch (_) {
            // Nếu có lỗi vẫn reload để đảm bảo
            _load();
          }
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
        onReload: _load, // Truyền callback reload
        onGroupCreated: _load, // Thêm callback cho tạo nhóm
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

  void _showSearchUsers(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SearchUsersSheet(
        onUserSelected: (userId, userName, avatarUrl) async {
          // Tạo conversation mới với user được chọn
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
  final String userId;
  final String name;
  final bool isOnline;
  final String avatarUrl;
  const _ActiveUser(this.userId, this.name, this.isOnline, this.avatarUrl);
}

// ── Sheet tìm kiếm người dùng ────────────────────────────────────────────────
class _SearchUsersSheet extends StatefulWidget {
  final Function(String userId, String userName, String? avatarUrl) onUserSelected;
  const _SearchUsersSheet({required this.onUserSelected});

  @override
  State<_SearchUsersSheet> createState() => _SearchUsersSheetState();
}

class _SearchUsersSheetState extends State<_SearchUsersSheet> {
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
              final department = (u as Map)['department'] as String? ?? '';
              final jobTitle = (u as Map)['jobTitle'] as String? ?? '';
              final searchText = '$name $department $jobTitle'.toLowerCase();
              return searchText.contains(q.toLowerCase());
            }).toList();
    });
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
          // Handle bar
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tìm kiếm người',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.grey),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _filter,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Tìm theo tên, bộ phận, chức vụ...',
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Results count
          if (_searchCtrl.text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Tìm thấy ${_filtered.length} người',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          
          const SizedBox(height: 8),
          
          // User list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _searchCtrl.text.isEmpty ? Icons.search : Icons.search_off,
                              size: 48,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _searchCtrl.text.isEmpty
                                  ? 'Nhập tên để tìm kiếm'
                                  : 'Không tìm thấy người nào',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) {
                          final u = _filtered[i] as Map<String, dynamic>;
                          final name = u['name'] as String? ?? '';
                          final avatarUrl = u['avatarUrl'] as String?;
                          final department = u['department'] as String? ?? '';
                          final jobTitle = u['jobTitle'] as String? ?? '';
                          final isOnline = u['isOnline'] as bool? ?? false;
                          
                          // Tạo initials từ tên
                          final initials = name.isNotEmpty
                              ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
                              : '?';
                          
                          // Màu avatar ngẫu nhiên
                          final colors = [
                            const Color(0xFF1565C0), // Blue
                            const Color(0xFFD81B60), // Pink
                            const Color(0xFF00897B), // Teal
                            const Color(0xFFF57C00), // Orange
                            const Color(0xFF5E35B1), // Purple
                          ];
                          final avatarColor = colors[i % colors.length];
                          
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            leading: Stack(
                              children: [
                                CircleAvatar(
                                  radius: 26,
                                  backgroundColor: avatarColor,
                                  backgroundImage: avatarUrl != null
                                      ? NetworkImage(avatarUrl)
                                      : null,
                                  child: avatarUrl == null
                                      ? Text(
                                          initials,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        )
                                      : null,
                                ),
                                if (isOnline)
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      width: 14,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        color: Colors.green,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            title: Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            subtitle: Text(
                              [jobTitle, department].where((s) => s.isNotEmpty).join(' • '),
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 13,
                              ),
                            ),
                            trailing: Icon(
                              Icons.chat_bubble_outline,
                              color: Colors.grey[400],
                              size: 20,
                            ),
                            onTap: () {
                              Navigator.pop(context);
                              widget.onUserSelected(
                                u['_id'] as String,
                                name,
                                avatarUrl,
                              );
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

// ── Sheet chọn user để nhắn tin mới ──────────────────────────────────────────
class _NewChatSheet extends StatefulWidget {
  final Function(String userId, String userName, String? avatarUrl) onUserSelected;
  final VoidCallback? onReload; // Callback để reload danh sách
  final VoidCallback? onGroupCreated; // Callback khi tạo nhóm
  const _NewChatSheet({required this.onUserSelected, this.onReload, this.onGroupCreated});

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
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle bar
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tin nhắn mới',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.grey),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          
          // Subtitle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Bắt đầu trò chuyện với nhân viên hoặc tạo nhóm',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 13,
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 12),
          
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _filter,
              decoration: InputDecoration(
                hintText: 'Tìm theo tên hoặc bộ phận...',
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Nút tạo nhóm
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: InkWell(
              onTap: () {
                final parentContext = context; // Lưu context của parent
                Navigator.pop(context); // Đóng sheet "Tin nhắn mới"
                
                // Mở sheet tạo nhóm
                showModalBottomSheet(
                  context: parentContext,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => _CreateGroupSheet(
                    onGroupCreated: (participantIds, groupName) async {
                      try {
                        final conv = await ChatService.createConversation(
                          participantIds,
                          isGroup: true,
                          groupName: groupName,
                        );
                        if (!parentContext.mounted) return;
                        
                        // Gọi callback reload ngay sau khi tạo nhóm
                        widget.onGroupCreated?.call();
                        
                        // Đợi một chút để UI cập nhật
                        await Future.delayed(const Duration(milliseconds: 500));
                        
                        // Mở màn hình chat nhóm
                        Navigator.push(
                          parentContext,
                          MaterialPageRoute(
                            builder: (_) => ChatDetailScreen(
                              conversationId: conv['_id'] as String?,
                              userName: groupName,
                              isOnline: false,
                            ),
                          ),
                        ).then((_) {
                          // Reload lại sau khi đóng màn hình chat
                          widget.onReload?.call();
                        });
                      } catch (_) {
                        // Nếu có lỗi vẫn reload để đảm bảo
                        widget.onGroupCreated?.call();
                      }
                    },
                  ),
                );
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: const Color(0xFF1565C0),
                    width: 2,
                    style: BorderStyle.solid,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1565C0).withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.group_add,
                        color: Color(0xFF1565C0),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Tạo nhóm trò chuyện mới',
                      style: TextStyle(
                        color: Color(0xFF1565C0),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Section header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'GỢI Ý & GẦN ĐÂY',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 8),
          
          // User list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off, size: 48, color: Colors.grey[400]),
                            const SizedBox(height: 8),
                            Text(
                              'Không tìm thấy người dùng',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) {
                          final u = _filtered[i] as Map<String, dynamic>;
                          final name = u['name'] as String? ?? '';
                          final avatarUrl = u['avatarUrl'] as String?;
                          final jobTitle = u['jobTitle'] as String? ?? u['department'] as String? ?? '';
                          final isOnline = u['isOnline'] as bool? ?? false;
                          
                          // Tạo initials từ tên
                          final initials = name.isNotEmpty
                              ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
                              : '?';
                          
                          // Màu avatar ngẫu nhiên
                          final colors = [
                            const Color(0xFF1565C0), // Blue
                            const Color(0xFFD81B60), // Pink
                            const Color(0xFF00897B), // Teal
                            const Color(0xFFF57C00), // Orange
                            const Color(0xFF5E35B1), // Purple
                          ];
                          final avatarColor = colors[i % colors.length];
                          
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            leading: Stack(
                              children: [
                                CircleAvatar(
                                  radius: 26,
                                  backgroundColor: avatarColor,
                                  backgroundImage: avatarUrl != null
                                      ? NetworkImage(avatarUrl)
                                      : null,
                                  child: avatarUrl == null
                                      ? Text(
                                          initials,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        )
                                      : null,
                                ),
                                if (isOnline)
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      width: 14,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        color: Colors.green,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            title: Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            subtitle: jobTitle.isNotEmpty
                                ? Text(
                                    jobTitle,
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 13,
                                    ),
                                  )
                                : null,
                            onTap: () {
                              Navigator.pop(context);
                              widget.onUserSelected(
                                u['_id'] as String,
                                name,
                                avatarUrl,
                              );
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
