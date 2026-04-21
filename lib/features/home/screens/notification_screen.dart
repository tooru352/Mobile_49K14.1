import 'package:flutter/material.dart';
import '../../../core/services/notification_service.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<dynamic> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      setState(() => _isLoading = true);
      final res = await NotificationService.getNotifications();
      setState(() {
        _notifications = res['data'] as List? ?? [];
        _unreadCount = (res['unreadCount'] as num?)?.toInt() ?? 0;
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _markAllRead() async {
    try {
      await NotificationService.markAllAsRead();
      await _load();
    } catch (_) {}
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'like_post': case 'like_comment': return Icons.thumb_up;
      case 'comment_post': return Icons.chat_bubble;
      case 'share_post': return Icons.reply;
      case 'mention': return Icons.alternate_email;
      case 'task_assigned': case 'task_completed': return Icons.task_alt;
      case 'schedule_created': return Icons.calendar_month;
      default: return Icons.notifications;
    }
  }

  Color _colorFor(String type) {
    switch (type) {
      case 'like_post': case 'like_comment': return const Color(0xFF1976D2);
      case 'comment_post': return const Color(0xFF43A047);
      case 'share_post': return const Color(0xFFE53935);
      case 'mention': return const Color(0xFFFF8F00);
      case 'task_assigned': case 'task_completed': return const Color(0xFF00897B);
      default: return const Color(0xFF1565C0);
    }
  }

  String _timeAgo(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    if (diff.inDays == 1) return 'Hôm qua';
    return '${diff.inDays} ngày trước';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Thông báo',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 17)),
        actions: [
          if (_unreadCount > 0)
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Đọc tất cả',
                  style: TextStyle(color: Color(0xFF1565C0), fontSize: 14)),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_none, size: 56, color: Colors.grey[400]),
                      const SizedBox(height: 12),
                      Text('Không có thông báo nào',
                          style: TextStyle(color: Colors.grey[500])),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    itemCount: _notifications.length,
                    itemBuilder: (context, index) {
                      final item = _notifications[index] as Map<String, dynamic>;
                      final isRead = item['isRead'] as bool? ?? true;
                      final sender = item['sender'] as Map<String, dynamic>? ?? {};
                      final senderName = sender['name'] as String? ?? 'Hệ thống';
                      final initials = senderName.isNotEmpty
                          ? senderName.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
                          : 'FP';
                      final type = item['type'] as String? ?? 'system';

                      return Container(
                        color: isRead ? Colors.white : const Color(0xFFE8F0FE),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        margin: const EdgeInsets.only(bottom: 1),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              children: [
                                CircleAvatar(
                                  backgroundColor: _colorFor(type),
                                  radius: 24,
                                  child: Text(initials,
                                      style: const TextStyle(color: Colors.white,
                                          fontWeight: FontWeight.bold, fontSize: 14)),
                                ),
                                Positioned(
                                  bottom: 0, right: 0,
                                  child: Container(
                                    width: 20, height: 20,
                                    decoration: BoxDecoration(
                                      color: _colorFor(type),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 1.5),
                                    ),
                                    child: Icon(_iconFor(type), color: Colors.white, size: 11),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item['message'] as String? ?? '',
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: isRead ? FontWeight.normal : FontWeight.w600,
                                          color: Colors.black87, height: 1.4)),
                                  const SizedBox(height: 4),
                                  Text(_timeAgo(item['createdAt'] as String?),
                                      style: TextStyle(fontSize: 12,
                                          color: isRead ? Colors.grey[500] : const Color(0xFF1565C0))),
                                ],
                              ),
                            ),
                            if (!isRead)
                              Container(
                                width: 10, height: 10,
                                margin: const EdgeInsets.only(top: 4, left: 8),
                                decoration: const BoxDecoration(
                                    color: Color(0xFF1565C0), shape: BoxShape.circle),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
