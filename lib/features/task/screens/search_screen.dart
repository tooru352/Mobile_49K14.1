import 'package:flutter/material.dart';
import 'package:group2_mobile/features/task/screens/task_detail_screen.dart';
import '../../../core/services/task_service.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({Key? key}) : super(key: key);
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _results = [];
  bool _isSearching = false;
  bool _isLoading = false;

  final List<String> _departments = ['Buồng phòng', 'Kỹ thuật', 'Lễ tân', 'Dịch vụ phòng', 'An ninh', 'Nhà hàng'];

  Future<void> _search(String query) async {
    if (query.isEmpty) { setState(() => _results = []); return; }
    try {
      setState(() => _isLoading = true);
      final res = await TaskService.getTasks(search: query);
      setState(() { _results = res['data'] as List? ?? []; _isLoading = false; });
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

  @override
  void dispose() { _searchController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Tìm kiếm công việc...',
            hintStyle: TextStyle(color: Colors.grey.shade400),
            border: InputBorder.none,
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(icon: const Icon(Icons.clear, color: Colors.grey),
                    onPressed: () { setState(() { _searchController.clear(); _results = []; _isSearching = false; }); })
                : null,
          ),
          onChanged: (v) { setState(() => _isSearching = v.isNotEmpty); _search(v); },
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (!_isSearching) ...[
              const SizedBox(height: 8),
              Text('GỢI Ý THEO BỘ PHẬN', style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
              const SizedBox(height: 16),
              Wrap(spacing: 8, runSpacing: 8, children: _departments.map((dept) {
                return GestureDetector(
                  onTap: () { _searchController.text = dept; setState(() => _isSearching = true); _search(dept); },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.blue.shade100)),
                    child: Text(dept, style: TextStyle(color: Colors.blue.shade700, fontSize: 14, fontWeight: FontWeight.w500)),
                  ),
                );
              }).toList()),
            ],
            if (_isSearching) ...[
              if (_isLoading)
                const Center(child: Padding(padding: EdgeInsets.only(top: 32), child: CircularProgressIndicator()))
              else ...[
                Text('Tìm thấy ${_results.length} kết quả', style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
                const SizedBox(height: 16),
                if (_results.isEmpty)
                  Center(child: Padding(
                    padding: const EdgeInsets.only(top: 32),
                    child: Column(children: [
                      Icon(Icons.search_off, size: 56, color: Colors.grey[400]),
                      const SizedBox(height: 12),
                      Text('Không tìm thấy kết quả', style: TextStyle(color: Colors.grey[500])),
                    ]),
                  ))
                else
                  ..._results.map((t) {
                    final assignee = t['assignee'] as Map<String, dynamic>? ?? {};
                    final assigneeName = assignee['name'] as String? ?? '';
                    final priority = t['priority'] as String? ?? 'Thấp';
                    final pColor = _priorityColor(priority);
                    return GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => TaskDetailScreen(
                          title: t['title'] ?? '', priority: priority,
                          location: t['location'] ?? '', department: t['department'] ?? '',
                          assignee: assigneeName, startTime: t['deadline'] ?? '',
                          description: t['description'] ?? '',
                        ),
                      )),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))]),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: pColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                                child: Text(priority, style: TextStyle(color: pColor, fontSize: 11, fontWeight: FontWeight.bold))),
                            Text(t['location'] ?? '', style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                          ]),
                          const SizedBox(height: 12),
                          Text(t['title'] ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black)),
                          const SizedBox(height: 8),
                          Row(children: [
                            Icon(Icons.business_center_outlined, size: 14, color: Colors.grey.shade600),
                            const SizedBox(width: 6),
                            Text(t['department'] ?? '', style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                          ]),
                          if (assigneeName.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Row(children: [
                              CircleAvatar(radius: 10, backgroundColor: Colors.orange.shade100,
                                  child: Text(assigneeName[0], style: TextStyle(color: Colors.orange.shade700, fontSize: 10, fontWeight: FontWeight.bold))),
                              const SizedBox(width: 8),
                              Text(assigneeName, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                            ]),
                          ],
                        ]),
                      ),
                    );
                  }).toList(),
              ],
            ],
          ]),
        ),
      ),
    );
  }
}
