import 'package:flutter/material.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/task_service.dart';
import '../../../core/services/notification_service.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _pendingTasks = [];
  List<dynamic> _allNotifications = [];
  int _unreadCount = 0;
  bool _isLoadingPending = false;
  bool _isLoadingNotifications = false;

  bool _isManager() {
    final user = AuthService.currentUser;
    final role = user?['role'] as String? ?? 'staff';
    return role == 'manager' || role == 'admin';
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    await Future.wait([
      _loadNotifications(),
      if (!_isManager()) _loadPendingTasks(),
    ]);
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoadingNotifications = true);
    try {
      final res = await NotificationService.getNotifications();
      setState(() {
        _allNotifications = res['data'] as List? ?? [];
        _unreadCount = res['unreadCount'] as int? ?? 0;
        _isLoadingNotifications = false;
      });
    } catch (e) {
      setState(() => _isLoadingNotifications = false);
    }
  }

  Future<void> _loadPendingTasks() async {
    setState(() => _isLoadingPending = true);
    try {
      final tasks = await TaskService.getPendingAcceptanceTasks();
      setState(() {
        _pendingTasks = tasks;
        _isLoadingPending = false;
      });
    } catch (e) {
      setState(() => _isLoadingPending = false);
    }
  }

  Future<void> _acceptTask(String taskId, String taskTitle) async {
    try {
      await TaskService.acceptTask(taskId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã chấp nhận công việc: $taskTitle'),
            backgroundColor: Colors.green,
          ),
        );
        _loadData(); // Reload all data
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _rejectTask(String taskId, String taskTitle) async {
    final reasonController = TextEditingController();
    
    final result = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Từ chối công việc'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bạn có chắc muốn từ chối công việc "$taskTitle"?',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reasonController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Nhập lý do từ chối...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.all(12),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () {
                if (reasonController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('Vui lòng nhập lý do từ chối')),
                  );
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Từ chối'),
            ),
          ],
        );
      },
    );

    if (result == true && reasonController.text.trim().isNotEmpty) {
      try {
        await TaskService.rejectTask(taskId, reasonController.text.trim());
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Đã từ chối công việc: $taskTitle'),
              backgroundColor: Colors.orange,
            ),
          );
          _loadData(); // Reload all data
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Lỗi: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Thông báo',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Colors.black),
            onPressed: () {},
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.blue,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Colors.blue,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          tabs: const [
            Tab(text: 'Tất cả'),
            Tab(text: 'Chưa đọc'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAllNotifications(),
          _buildUnreadNotifications(),
        ],
      ),
    );
  }

  Widget _buildAllNotifications() {
    final isManager = _isManager();
    
    if (_isLoadingNotifications && _allNotifications.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // For staff: Show pending tasks first
          if (!isManager) ...[
            ..._pendingTasks.map((task) {
              final taskId = task['_id'] as String;
              final title = task['title'] as String? ?? '';
              final description = task['description'] as String? ?? '';
              final createdBy = task['createdBy'] as Map<String, dynamic>?;
              final managerName = createdBy?['name'] as String? ?? 'Quản lý';
              final priority = task['priority'] as String? ?? 'Thấp';
              
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildPendingTaskNotification(
                  taskId: taskId,
                  title: title,
                  description: description,
                  managerName: managerName,
                  priority: priority,
                ),
              );
            }).toList(),
          ],
          
          // All notifications from backend
          ..._allNotifications.map((notification) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildNotificationFromBackend(notification),
            );
          }).toList(),
          
          // Empty state
          if (_allNotifications.isEmpty && (isManager || _pendingTasks.isEmpty))
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.notifications_none, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      'Không có thông báo nào',
                      style: TextStyle(color: Colors.grey[600], fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUnreadNotifications() {
    final isManager = _isManager();
    
    if (_isLoadingNotifications && _allNotifications.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final unreadNotifications = _allNotifications.where((n) => n['isRead'] == false).toList();

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // For staff: Show pending tasks first
          if (!isManager) ...[
            ..._pendingTasks.map((task) {
              final taskId = task['_id'] as String;
              final title = task['title'] as String? ?? '';
              final description = task['description'] as String? ?? '';
              final createdBy = task['createdBy'] as Map<String, dynamic>?;
              final managerName = createdBy?['name'] as String? ?? 'Quản lý';
              final priority = task['priority'] as String? ?? 'Thấp';
              
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildPendingTaskNotification(
                  taskId: taskId,
                  title: title,
                  description: description,
                  managerName: managerName,
                  priority: priority,
                ),
              );
            }).toList(),
          ],
          
          // Unread notifications from backend
          ...unreadNotifications.map((notification) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildNotificationFromBackend(notification),
            );
          }).toList(),
          
          // Empty state
          if (unreadNotifications.isEmpty && (isManager || _pendingTasks.isEmpty))
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.notifications_none, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      'Không có thông báo chưa đọc',
                      style: TextStyle(color: Colors.grey[600], fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPendingTaskNotification({
    required String taskId,
    required String title,
    required String description,
    required String managerName,
    required String priority,
  }) {
    Color priorityColor;
    switch (priority) {
      case 'Khẩn cấp':
        priorityColor = Colors.red;
        break;
      case 'Cao':
        priorityColor = Colors.deepOrange;
        break;
      case 'Trung bình':
        priorityColor = Colors.orange;
        break;
      default:
        priorityColor = Colors.blue;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.assignment, color: Colors.blue, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'CÔNG VIỆC MỚI',
                          style: TextStyle(
                            color: Colors.blue,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: priorityColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            priority,
                            style: TextStyle(
                              color: priorityColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 13,
              height: 1.4,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.person_outline, size: 14, color: Colors.grey.shade600),
              const SizedBox(width: 4),
              Text(
                'Từ: $managerName',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _rejectTask(taskId, title),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Từ chối'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _acceptTask(taskId, title),
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Đồng ý'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationFromBackend(Map<String, dynamic> notification) {
    final type = notification['type'] as String? ?? '';
    final message = notification['message'] as String? ?? '';
    final isRead = notification['isRead'] as bool? ?? false;
    final createdAt = notification['createdAt'] as String? ?? '';
    final sender = notification['sender'] as Map<String, dynamic>?;
    final senderName = sender?['name'] as String? ?? '';
    
    // Determine icon and color based on notification type
    IconData icon;
    Color iconColor;
    Color iconBgColor;
    
    switch (type) {
      case 'task_accepted':
        icon = Icons.check_circle;
        iconColor = Colors.green;
        iconBgColor = Colors.green.shade50;
        break;
      case 'task_rejected':
        icon = Icons.cancel;
        iconColor = Colors.red;
        iconBgColor = Colors.red.shade50;
        break;
      case 'task_completed':
        icon = Icons.assignment_turned_in;
        iconColor = Colors.blue;
        iconBgColor = Colors.blue.shade50;
        break;
      case 'task_assigned':
        icon = Icons.assignment;
        iconColor = Colors.orange;
        iconBgColor = Colors.orange.shade50;
        break;
      default:
        icon = Icons.notifications;
        iconColor = Colors.grey;
        iconBgColor = Colors.grey.shade100;
    }
    
    return _buildNotificationItem(
      icon: icon,
      iconColor: iconColor,
      iconBgColor: iconBgColor,
      title: message,
      subtitle: senderName.isNotEmpty ? 'Từ: $senderName' : '',
      time: _formatTime(createdAt),
      isUnread: !isRead,
    );
  }

  String _formatTime(String isoDate) {
    try {
      final date = DateTime.parse(isoDate);
      final now = DateTime.now();
      final diff = now.difference(date);
      
      if (diff.inMinutes < 1) {
        return 'VỪA XO';
      } else if (diff.inMinutes < 60) {
        return '${diff.inMinutes} PHÚT TRƯỚC';
      } else if (diff.inHours < 24) {
        return '${diff.inHours} GIỜ TRƯỚC';
      } else if (diff.inDays < 7) {
        return '${diff.inDays} NGÀY TRƯỚC';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return '';
    }
  }

  Widget _buildNotificationItem({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String subtitle,
    required String time,
    required bool isUnread,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 14,
                    fontWeight: isUnread ? FontWeight.w600 : FontWeight.normal,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  time,
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          if (isUnread)
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
