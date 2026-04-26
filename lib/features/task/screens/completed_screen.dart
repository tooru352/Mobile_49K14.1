import 'package:flutter/material.dart';
import 'package:group2_mobile/features/task/screens/notification_screen.dart';
import 'package:group2_mobile/features/task/screens/task_detail_screen.dart';
import '../../../core/services/task_service.dart';

class CompletedScreen extends StatefulWidget {
  const CompletedScreen({Key? key}) : super(key: key);
  @override
  State<CompletedScreen> createState() => _CompletedScreenState();
}

class _CompletedScreenState extends State<CompletedScreen> {
  List<dynamic> _tasks = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      setState(() => _isLoading = true);
      final res = await TaskService.getTasks(status: 'completed');
      setState(() { _tasks = res['data'] as List? ?? []; _isLoading = false; });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  String _formatDate(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    return 'Hoàn thành: ${dt.day.toString().padLeft(2,'0')}/${dt.month.toString().padLeft(2,'0')}/${dt.year}';
  }

  String _formatTime(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inDays == 0) return '${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
    if (diff.inDays == 1) return 'Hôm qua';
    return '${diff.inDays} ngày trước';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
        title: const Text('Công việc Hoàn thành', style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_outlined, color: Colors.black),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationScreen()))),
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
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: _buildStatCard('HÔM NAY', '${_tasks.where((t) {
                        final d = DateTime.tryParse(t['completedAt'] ?? '');
                        return d != null && DateTime.now().difference(d).inDays == 0;
                      }).length}', null, Colors.green)),
                      const SizedBox(width: 12),
                      Expanded(child: _buildStatCard('TUẦN NÀY', '${_tasks.where((t) {
                        final d = DateTime.tryParse(t['completedAt'] ?? '');
                        return d != null && DateTime.now().difference(d).inDays <= 7;
                      }).length}', null, Colors.blue)),
                      const SizedBox(width: 12),
                      Expanded(child: _buildStatCard('TỔNG', '${_tasks.length}', null, Colors.blue)),
                    ]),
                    const SizedBox(height: 24),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('Lịch sử nhiệm vụ', style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.w600)),
                      Text('${_tasks.length} công việc', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                    ]),
                    const SizedBox(height: 16),
                    if (_tasks.isEmpty)
                      Center(child: Padding(
                        padding: const EdgeInsets.only(top: 32),
                        child: Column(children: [
                          Icon(Icons.check_circle_outline, size: 56, color: Colors.grey[400]),
                          const SizedBox(height: 12),
                          Text('Chưa có công việc hoàn thành', style: TextStyle(color: Colors.grey[500])),
                        ]),
                      ))
                    else
                      ..._tasks.map((t) {
                        final confirmedBy = t['confirmedBy'] as Map<String, dynamic>? ?? {};
                        final confirmedName = confirmedBy['name'] as String? ?? 'Hệ thống';
                        final taskId = t['_id'] as String?;
                        
                        return GestureDetector(
                          onTap: () {
                            if (taskId != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TaskDetailScreen(taskId: taskId),
                                ),
                              ).then((_) => _load()); // Reload sau khi quay về
                            }
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))]),
                            child: Row(children: [
                              Container(padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
                                  child: Icon(Icons.check_circle, color: Colors.green.shade600, size: 28)),
                              const SizedBox(width: 16),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(t['title'] ?? '', style: const TextStyle(color: Colors.black, fontSize: 15, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 6),
                                Row(children: [
                                  Icon(Icons.access_time, size: 14, color: Colors.grey.shade600),
                                  const SizedBox(width: 4),
                                  Text(_formatDate(t['completedAt'] as String?), style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                                ]),
                                const SizedBox(height: 4),
                                Row(children: [
                                  Icon(Icons.verified_user, size: 14, color: Colors.blue.shade600),
                                  const SizedBox(width: 4),
                                  Text('Xác nhận bởi: $confirmedName',
                                      style: TextStyle(color: Colors.blue.shade700, fontSize: 12, fontWeight: FontWeight.w500)),
                                ]),
                              ])),
                              Column(children: [
                                Text(_formatTime(t['completedAt'] as String?), style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                                const SizedBox(height: 4),
                                Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey.shade400),
                              ]),
                            ]),
                          ),
                        );
                      }).toList(),
                  ]),
                ),
              ),
            ),
    );
  }

  Widget _buildStatCard(String label, String value, String? badge, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        const SizedBox(height: 8),
        Row(children: [
          Text(value, style: const TextStyle(color: Colors.black, fontSize: 24, fontWeight: FontWeight.bold)),
          if (badge != null) ...[const SizedBox(width: 4), Text(badge, style: TextStyle(color: Colors.green.shade700, fontSize: 14, fontWeight: FontWeight.w600))],
        ]),
      ]),
    );
  }
}
