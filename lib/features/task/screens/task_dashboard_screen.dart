import 'package:flutter/material.dart';
import 'package:group2_mobile/features/task/screens/in_progress_screen.dart';
import 'package:group2_mobile/features/task/screens/completed_screen.dart';
import 'package:group2_mobile/features/task/screens/urgent_screen.dart';
import 'package:group2_mobile/features/task/screens/notification_screen.dart';
import 'package:group2_mobile/features/task/screens/create_task_screen.dart';
import 'package:group2_mobile/features/task/screens/task_detail_screen.dart';
import 'package:group2_mobile/features/task/screens/search_screen.dart';
import '../../../core/services/task_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/widgets/main_screen.dart';

class TaskDashboardScreen extends StatefulWidget {
  const TaskDashboardScreen({Key? key}) : super(key: key);
  @override
  State<TaskDashboardScreen> createState() => _TaskDashboardScreenState();
}

class _TaskDashboardScreenState extends State<TaskDashboardScreen> {
  List<dynamic> _tasks = [];
  Map<String, dynamic> _stats = {'total': 0, 'inProgress': 0, 'completed': 0, 'urgent': 0};
  bool _isLoading = true;
  int _pendingCount = 0;
  int _unreadNotificationCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      setState(() => _isLoading = true);
      final res = await TaskService.getTasks();
      
      // Load pending tasks count for staff
      int pendingCount = 0;
      if (!_isManager()) {
        try {
          final pendingTasks = await TaskService.getPendingAcceptanceTasks();
          pendingCount = pendingTasks.length;
        } catch (_) {}
      }
      
      // Load unread notification count for everyone
      int unreadCount = 0;
      try {
        final notifRes = await NotificationService.getNotifications();
        unreadCount = notifRes['unreadCount'] as int? ?? 0;
      } catch (_) {}
      
      setState(() {
        _tasks = res['data'] as List? ?? [];
        _stats = res['stats'] as Map<String, dynamic>? ?? _stats;
        _pendingCount = pendingCount;
        _unreadNotificationCount = unreadCount;
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  Color _priorityColor(String p) {
    switch (p) {
      case 'Khẩn cấp': return Colors.red;
      case 'Cao': return Colors.deepOrange;
      case 'Trung bình': return Colors.orange;
      default: return Colors.blue;
    }
  }

  bool _isManager() {
    final user = AuthService.currentUser;
    final role = user?['role'] as String? ?? 'staff';
    return role == 'manager' || role == 'admin';
  }

  Widget _buildStatsSection() {
    final isManager = _isManager();
    
    if (isManager) {
      // Manager: Show all 4 stats
      return Column(
        children: [
          Row(children: [
            Expanded(child: _buildStatCard(
              context: context,
              icon: Icons.description_outlined, iconColor: Colors.blue, iconBgColor: Colors.blue.shade50,
              label: 'Tổng công việc', value: '${_stats['total']}', badge: 'HÔM NAY',
            )),
            const SizedBox(width: 12),
            Expanded(child: GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InProgressScreen())),
              child: _buildStatCard(
                context: context,
                icon: Icons.refresh, iconColor: Colors.cyan, iconBgColor: Colors.cyan.shade50,
                label: 'Đang thực hiện', value: '${_stats['inProgress']}',
              ),
            )),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CompletedScreen())),
              child: _buildStatCard(
                context: context,
                icon: Icons.check_circle_outline, iconColor: Colors.green, iconBgColor: Colors.green.shade50,
                label: 'Hoàn thành', value: '${_stats['completed']}',
              ),
            )),
            const SizedBox(width: 12),
            Expanded(child: GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UrgentScreen())),
              child: _buildStatCard(
                context: context,
                icon: Icons.error_outline, iconColor: Colors.red, iconBgColor: Colors.red.shade50,
                label: 'Khẩn cấp', value: '${_stats['urgent']}',
              ),
            )),
          ]),
        ],
      );
    } else {
      // Staff: Show only 2 stats (NO BANNER)
      return Row(children: [
        Expanded(child: GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InProgressScreen())),
          child: _buildStatCard(
            context: context,
            icon: Icons.refresh, iconColor: Colors.cyan, iconBgColor: Colors.cyan.shade50,
            label: 'Đang thực hiện', value: '${_stats['inProgress']}',
          ),
        )),
        const SizedBox(width: 12),
        Expanded(child: GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CompletedScreen())),
          child: _buildStatCard(
            context: context,
            icon: Icons.check_circle_outline, iconColor: Colors.green, iconBgColor: Colors.green.shade50,
            label: 'Hoàn thành', value: '${_stats['completed']}',
          ),
        )),
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.star_border, color: Colors.blue),
          ),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('FourPoint Hotel', style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold)),
            Text('HỆ THỐNG QUẢN LÝ NỘI BỘ', style: TextStyle(color: Colors.grey, fontSize: 11)),
          ],
        ),
        actions: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined, color: Colors.black),
                onPressed: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationScreen()));
                  _load(); // Reload after returning from notifications
                },
              ),
              // Badge for staff: pending tasks count
              // Badge for manager: unread notifications count
              if ((_isManager() && _unreadNotificationCount > 0) || (!_isManager() && _pendingCount > 0))
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    child: Text(
                      _isManager() ? '$_unreadNotificationCount' : '$_pendingCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.search, color: Colors.black),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen())),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Stats - Different for staff and manager
                      _buildStatsSection(),
                      const SizedBox(height: 24),
                      const Text('DANH SÁCH CÔNG VIỆC',
                          style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
                      const SizedBox(height: 16),
                      if (_tasks.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 32),
                            child: Column(children: [
                              Icon(Icons.task_outlined, size: 56, color: Colors.grey[400]),
                              const SizedBox(height: 12),
                              Text('Chưa có công việc nào', style: TextStyle(color: Colors.grey[500])),
                            ]),
                          ),
                        )
                      else
                        ..._tasks.map((t) => _buildTaskCard(t)).toList(),
                    ],
                  ),
                ),
              ),
            ),
      floatingActionButton: _isManager() ? FloatingActionButton(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateTaskScreen()));
          _load();
        },
        backgroundColor: Colors.blue,
        child: const Icon(Icons.add, size: 32),
      ) : null,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(
                  icon: Icons.home_outlined,
                  label: 'Trang chủ',
                  onTap: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const MainScreen(initialIndex: 0)),
                    );
                  },
                ),
                _buildNavItem(
                  icon: Icons.chat_bubble_outline,
                  label: 'Tin nhắn',
                  badge: '2',
                  onTap: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const MainScreen(initialIndex: 1)),
                    );
                  },
                ),
                _buildNavItem(
                  icon: Icons.calendar_month_outlined,
                  label: 'Lịch làm',
                  onTap: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const MainScreen(initialIndex: 2)),
                    );
                  },
                ),
                _buildNavItem(
                  icon: Icons.person_outline,
                  label: 'Tài khoản',
                  onTap: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const MainScreen(initialIndex: 3)),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    String? badge,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, color: Colors.grey, size: 24),
                if (badge != null)
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        badge,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({required BuildContext context, required IconData icon, required Color iconColor,
      required Color iconBgColor, required String label, required String value, String? badge}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Container(padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: iconBgColor, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: iconColor, size: 24)),
          if (badge != null)
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(6)),
                child: Text(badge, style: TextStyle(color: Colors.blue.shade700, fontSize: 10, fontWeight: FontWeight.bold))),
        ]),
        const SizedBox(height: 12),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: Colors.black, fontSize: 32, fontWeight: FontWeight.bold)),
      ]),
    );
  }

  Widget _buildTaskCard(Map<String, dynamic> task) {
    final assignee = task['assignee'] as Map<String, dynamic>? ?? {};
    final assigneeName = assignee['name'] as String? ?? '';
    final priority = task['priority'] as String? ?? 'Thấp';
    final progress = ((task['progress'] as num?)?.toDouble() ?? 0) / 100;
    final pColor = _priorityColor(priority);

    final taskId = task['_id'] as String?;
    if (taskId == null) return const SizedBox.shrink();
    
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => TaskDetailScreen(taskId: taskId),
      )).then((_) => _load()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: pColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
              child: Text(priority, style: TextStyle(color: pColor, fontSize: 11, fontWeight: FontWeight.bold))),
          const SizedBox(height: 12),
          Text(task['title'] ?? '', style: const TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.w600, height: 1.4)),
          const SizedBox(height: 12),
          Row(children: [
            CircleAvatar(radius: 16, backgroundColor: Colors.blue.withOpacity(0.2),
                child: Text(assigneeName.isNotEmpty ? assigneeName[0] : '?',
                    style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold))),
            const SizedBox(width: 8),
            Expanded(child: Text(assigneeName, style: const TextStyle(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w500))),
            Icon(Icons.access_time, size: 16, color: Colors.grey.shade400),
            const SizedBox(width: 4),
            Text(task['deadline'] != null ? _formatDate(task['deadline'] as String) : '',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            const Text('TIẾN ĐỘ', style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
            const Spacer(),
            Text('${(progress * 100).toInt()}%', style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 8),
          ClipRRect(borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: progress, backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation<Color>(progress > 0.5 ? Colors.blue : Colors.cyan), minHeight: 6)),
        ]),
      ),
    );
  }

  String _formatDate(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    return '${dt.day}/${dt.month}, ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
