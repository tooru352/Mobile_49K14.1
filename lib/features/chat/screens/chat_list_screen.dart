import 'package:flutter/material.dart';
import '../models/conversation_model.dart';
import 'chat_detail_screen.dart';
import '../widgets/new_message_sheet.dart';
import '../screens/chat_search_screen.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/chat_service.dart';
import '../../../core/services/user_service.dart';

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
          final lastMsgContent = lastMsg?['content'] as String? ?? '';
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
          if (!isGroup && participants.isNotEmpty) {
            final other = participants.first as Map<String, dynamic>;
            name = other['name'] as String? ?? '';
            avatarUrl = other['avatarUrl'] as String?;
          }
          final unread = (m['unreadCounts'] as Map?)?.isNotEmpty ?? false;
          return ConversationModel(
            id: m['_id'] as String? ?? '',
            name: name,
            avatarUrl: avatarUrl,
            lastMessage: lastMsgContent,
            time: timeStr,
            isOnline: false,
            hasUnread: unread,
            isGroup: isGroup,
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
            icon: const Icon(Icons.search,
                color: AppColors.textPrimary, size: 26),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const ChatSearchScreen()),
            ),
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
                  border: isFirst
                      ? Border.all(color: AppColors.error, width: 2.5)
                      : null,
                ),
                child: CircleAvatar(
                  radius: 28,
                  backgroundImage: NetworkImage(user.avatarUrl),
                  backgroundColor: AppColors.border,
                ),
              ),
              Positioned(
                right: 2,
                bottom: 2,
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
          const SizedBox(height: 4),
          Text(
            user.name.split(' ').last,
            style: const TextStyle(
              fontSize: AppTextSize.small,
              color: AppColors.textPrimary,
            ),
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
            userName: conv.name,
            isOnline: conv.isOnline,
            userAvatar: conv.avatarUrl,
          ),
        ),
      ),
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

  void _showNewMessage(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => NewMessageSheet(
        onContactSelected: (name) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatDetailScreen(
                userName: name,
                isOnline: true,
              ),
            ),
          );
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
