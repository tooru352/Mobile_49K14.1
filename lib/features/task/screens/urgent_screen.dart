import 'package:flutter/material.dart';
import 'package:group2_mobile/features/task/screens/notification_screen.dart';
import 'package:group2_mobile/features/task/screens/task_detail_screen.dart';
import '../../../core/services/task_service.dart';

class UrgentScreen extends StatefulWidget {
  const UrgentScreen({Key? key}) : super(key: key);
  @override
  State<UrgentScreen> createState() => _UrgentScreenState();
}

class _UrgentScreenState extends State<UrgentScreen> {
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
      final res = await TaskService.getTasks(priority: 'Khẩn cấp');
      setState(() { _tasks = res['data'] as List? ?? []; _isLoading = false; });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  String _delay(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.isNegative) return 'Còn ${(-diff.inMinutes)} phút';
    return 'Trễ: ${diff.inMinutes}p';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
        title: const Text('CÔNG VIỆC KHẨN CẤP', style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold)),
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
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.red.shade200)),
                      child: Row(children: [
                        Icon(Icons.error_outline, color: Colors.red.shade700, size: 24),
                        const SizedBox(width: 12),
                        Expanded(child: Text('CẦN XỬ LÝ NGAY — ${_tasks.length} công việc',
                            style: const TextStyle(color: Colors.red, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.5))),
                      ]),
                    ),
                    const SizedBox(height: 24),
                    if (_tasks.isEmpty)
                      Center(child: Padding(
                        padding: const EdgeInsets.only(top: 32),
                        child: Column(children: [
                          Icon(Icons.check_circle_outline, size: 56, color: Colors.green[400]),
                          const SizedBox(height: 12),
                          Text('Không có công việc khẩn cấp', style: TextStyle(color: Colors.grey[500])),
                        ]),
                      ))
                    else
                      ..._tasks.map((t) {
                        final status = t['status'] as String? ?? 'pending';
                        final isCompleted = status == 'completed';
                        final statusColor = isCompleted ? Colors.green : Colors.red;
                        final statusLabel = isCompleted ? 'Đã hoàn thành' : 'Chưa xử lý';
                        final assignee = t['assignee'] as Map<String, dynamic>? ?? {};
                        final taskId = t['_id'] as String?;

                        return GestureDetector(
                          onTap: () {
                            if (taskId != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TaskDetailScreen(taskId: taskId),
                                ),
                              ).then((_) => _load());
                            }
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.red.withOpacity(0.3), width: 2),
                                boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 2))]),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(color: Colors.red.withOpacity(0.1),
                                    borderRadius: const BorderRadius.only(topLeft: Radius.circular(14), topRight: Radius.circular(14))),
                                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                  Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(color: Colors.red.withOpacity(0.2), borderRadius: BorderRadius.circular(6)),
                                      child: const Text('KHẨN CẤP', style: TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5))),
                                  Row(children: [
                                    Icon(Icons.access_time, size: 16, color: Colors.red.shade700),
                                    const SizedBox(width: 4),
                                    Text(_delay(t['deadline'] as String?),
                                        style: TextStyle(color: Colors.red.shade700, fontSize: 13, fontWeight: FontWeight.bold)),
                                  ]),
                                ]),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(t['title'] ?? '', style: const TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold, height: 1.4)),
                                  const SizedBox(height: 12),
                                  Row(children: [
                                    Icon(Icons.location_on_outlined, size: 16, color: Colors.grey.shade600),
                                    const SizedBox(width: 6),
                                    Expanded(child: Text(t['location'] ?? t['department'] ?? '',
                                        style: TextStyle(color: Colors.grey.shade700, fontSize: 13))),
                                  ]),
                                  if ((assignee['name'] as String? ?? '').isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Row(children: [
                                      Icon(Icons.person_outline, size: 16, color: Colors.grey.shade600),
                                      const SizedBox(width: 6),
                                      Text(assignee['name'] as String, style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                                    ]),
                                  ],
                                  const SizedBox(height: 16),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                                      Icon(isCompleted ? Icons.check_circle : Icons.warning_amber, size: 16, color: statusColor),
                                      const SizedBox(width: 6),
                                      Text(statusLabel, style: TextStyle(color: statusColor, fontSize: 13, fontWeight: FontWeight.w600)),
                                    ]),
                                  ),
                                ]),
                              ),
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
}
