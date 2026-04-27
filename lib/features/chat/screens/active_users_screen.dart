import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/user_service.dart';
import '../../../core/services/chat_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/utils/name_formatter.dart';
import 'chat_detail_screen.dart';

class ActiveUsersScreen extends StatefulWidget {
  const ActiveUsersScreen({super.key});

  @override
  State<ActiveUsersScreen> createState() => _ActiveUsersScreenState();
}

class _ActiveUsersScreenState extends State<ActiveUsersScreen> {
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadActiveUsers();
  }

  Future<void> _loadActiveUsers() async {
    try {
      setState(() => _isLoading = true);
      final data = await UserService.getUsers(isOnline: true);
      final myId = AuthService.currentUser?['_id'] as String? ?? '';
      final myName = AuthService.currentUser?['name'] as String? ?? '';
      
      print('═══════════════════════════════════════');
      print('🔍 ACTIVE USERS DEBUG');
      print('═══════════════════════════════════════');
      print('👤 Current User ID: $myId');
      print('👤 Current User Name: $myName');
      print('📊 Total users from API: ${data.length}');
      print('───────────────────────────────────────');
      
      setState(() {
        final allUsers = (data as List)
            .map((u) => u as Map<String, dynamic>)
            .toList();
        
        print('📋 BEFORE SORTING:');
        for (int i = 0; i < allUsers.length; i++) {
          final user = allUsers[i];
          final userId = user['_id'] as String? ?? '';
          final userName = user['name'] as String? ?? '';
          final isMe = userId == myId;
          print('  ${i + 1}. $userName');
          print('     ID: $userId');
          print('     Is Me: $isMe ${isMe ? "← CURRENT USER" : ""}');
        }
        
        // Sắp xếp: current user lên đầu
        allUsers.sort((a, b) {
          final aId = a['_id'] as String? ?? '';
          final bId = b['_id'] as String? ?? '';
          
          if (aId == myId) return -1;
          if (bId == myId) return 1;
          return 0;
        });
        
        print('───────────────────────────────────────');
        print('📋 AFTER SORTING:');
        for (int i = 0; i < allUsers.length; i++) {
          final user = allUsers[i];
          final userId = user['_id'] as String? ?? '';
          final userName = user['name'] as String? ?? '';
          final isMe = userId == myId;
          print('  ${i + 1}. $userName');
          print('     ID: $userId');
          print('     Is Me: $isMe ${isMe ? "← CURRENT USER" : ""}');
        }
        print('═══════════════════════════════════════');
        
        _users = allUsers;
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error loading active users: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _openChat(Map<String, dynamic> user) async {
    try {
      final userId = user['_id'] as String;
      final userName = user['name'] as String? ?? '';
      final avatarUrl = user['avatarUrl'] as String?;
      
      final conv = await ChatService.createConversation([userId]);
      if (!mounted) return;
      
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatDetailScreen(
            conversationId: conv['_id'] as String?,
            otherUserId: userId,
            userName: userName,
            userAvatar: avatarUrl,
            isOnline: true,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không thể mở chat')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Đang hoạt động',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: AppTextSize.subtitle,
                fontWeight: FontWeight.w600,
              ),
            ),
            // Debug: hiển thị My ID
            if (!_isLoading && _users.isNotEmpty)
              Text(
                'My ID: ${AuthService.currentUser?['_id'] ?? 'null'}',
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 10,
                ),
              ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _users.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Không có người dùng nào đang hoạt động',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: AppTextSize.body,
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadActiveUsers,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s),
                    itemCount: _users.length,
                    itemBuilder: (context, index) {
                      final user = _users[index];
                      final userId = user['_id'] as String? ?? '';
                      final fullName = user['name'] as String? ?? '';
                      final jobTitle = user['jobTitle'] as String?;
                      final name = NameFormatter.formatNameWithJobTitle(fullName, jobTitle);
                      final avatarUrl = user['avatarUrl'] as String?;
                      final myId = AuthService.currentUser?['_id'] as String? ?? '';
                      final isCurrentUser = userId == myId;
                      
                      final initials = fullName.isNotEmpty
                          ? fullName
                              .trim()
                              .split(' ')
                              .map((w) => w[0])
                              .take(2)
                              .join()
                              .toUpperCase()
                          : '?';

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.m,
                          vertical: AppSpacing.xs,
                        ),
                        leading: Stack(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: const Color(0xFF1565C0),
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
                            Positioned(
                              right: 2,
                              bottom: 2,
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isCurrentUser ? Colors.red : AppColors.success,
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
                          isCurrentUser ? '$name (Bạn)' : name,
                          style: const TextStyle(
                            fontSize: AppTextSize.body,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        subtitle: const Text(
                          'Đang hoạt động',
                          style: TextStyle(
                            fontSize: AppTextSize.small,
                            color: AppColors.success,
                          ),
                        ),
                        trailing: isCurrentUser 
                            ? null 
                            : IconButton(
                                icon: const Icon(
                                  Icons.chat_bubble_outline,
                                  color: AppColors.primary,
                                ),
                                onPressed: () => _openChat(user),
                              ),
                        onTap: isCurrentUser ? null : () => _openChat(user),
                      );
                    },
                  ),
                ),
    );
  }
}
