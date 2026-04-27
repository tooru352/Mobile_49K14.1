import 'package:flutter/material.dart';
import 'package:group2_mobile/features/task/screens/notification_screen.dart';
import 'package:group2_mobile/features/task/screens/task_detail_screen.dart';
import '../../../core/services/task_service.dart';

class InProgressScreen extends StatefulWidget {
  const InProgressScreen({Key? key}) : super(key: key);
  @override
  State<InProgressScreen> createState() => _InProgressScreenState();
}

class _InProgressScreenState extends State<InProgressScreen> {
  List<dynamic> _tasks = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload mỗi khi màn hình được hiển thị lại
    _load();
  }

  Future<void> _load() async {
    try {
      setState(() => _isLoading = true);
      final res = await TaskService.getTasks(status: 'in_progress');
      setState(() { _tasks = res['data'] as List? ?? []; _isLoading = false; });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  int get _avgProgress {
    if (_tasks.isEmpty) return 0;
    final sum = _tasks.fold<int>(0, (s, t) => s + ((t['progress'] as num?)?.toInt() ?? 0));
    return sum ~/ _tasks.length;
  }

  String _formatDeadline(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    // Hiển thị: "27/4, 10:16"
    return '${dt.day}/${dt.month}, ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
        title: const Text('Đang thực hiện', style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold)),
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
                      width: double.infinity, padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: Colors.lightBlue.shade50, borderRadius: BorderRadius.circular(16)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('HOÀN THÀNH', style: TextStyle(color: Colors.blue.shade700, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                        const SizedBox(height: 8),
                        Text('$_avgProgress%', style: const TextStyle(color: Colors.black, fontSize: 36, fontWeight: FontWeight.bold)),
                      ]),
                    ),
                    const SizedBox(height: 24),
                    const Text('DANH SÁCH CÔNG VIỆC',
                        style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
                    const SizedBox(height: 16),
                    if (_tasks.isEmpty)
                      Center(child: Padding(
                        padding: const EdgeInsets.only(top: 32),
                        child: Column(children: [
                          Icon(Icons.task_outlined, size: 56, color: Colors.grey[400]),
                          const SizedBox(height: 12),
                          Text('Không có công việc đang thực hiện', style: TextStyle(color: Colors.grey[500])),
                        ]),
                      ))
                    else
                      ..._tasks.map((t) {
                        final progress = ((t['progress'] as num?)?.toDouble() ?? 0) / 100;
                        final priority = t['priority'] as String?;
                        final dept = t['department'] as String? ?? '';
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
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))]),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                Expanded(child: Text(t['title'] ?? '', style: const TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.w600))),
                                if (priority == 'Khẩn cấp')
                                  Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                                      child: const Text('KHẨN CẤP', style: TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.bold))),
                              ]),
                              const SizedBox(height: 8),
                              Row(children: [
                                Icon(Icons.business_center_outlined, size: 16, color: Colors.grey.shade600),
                                const SizedBox(width: 6),
                                Text('Bộ phận: $dept', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                              ]),
                              const SizedBox(height: 16),
                              Row(children: [
                                const Text('Tiến độ', style: TextStyle(color: Colors.grey, fontSize: 13)),
                                const Spacer(),
                                Text('${(progress * 100).toInt()}%', style: TextStyle(color: Colors.blue.shade700, fontSize: 14, fontWeight: FontWeight.w600)),
                              ]),
                              const SizedBox(height: 8),
                              ClipRRect(borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(value: progress, backgroundColor: Colors.grey.shade200,
                                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue), minHeight: 6)),
                              const SizedBox(height: 16),
                              Row(children: [
                                Icon(Icons.access_time, size: 18, color: Colors.grey.shade600),
                                const SizedBox(width: 6),
                                Text(_formatDeadline(t['deadline'] as String?),
                                    style: TextStyle(color: Colors.grey.shade700, fontSize: 14, fontWeight: FontWeight.w500)),
                                const Spacer(),
                                Icon(Icons.arrow_forward_ios, size: 16, color: Colors.blue.shade700),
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
}
