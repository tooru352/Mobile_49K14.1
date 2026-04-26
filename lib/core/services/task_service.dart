import 'api_client.dart';

class TaskService {
  static Future<Map<String, dynamic>> getTasks({
    String? status,
    String? priority,
    String? search,
  }) async {
    final params = <String, String>{};
    if (status != null) params['status'] = status;
    if (priority != null) params['priority'] = priority;
    if (search != null && search.isNotEmpty) params['search'] = search;

    final query = params.isNotEmpty
        ? '?${params.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&')}'
        : '';

    final res = await ApiClient.get('/tasks$query');
    return res;
  }

  static Future<Map<String, dynamic>> getTaskById(String id) async {
    final res = await ApiClient.get('/tasks/$id');
    return res['data'];
  }

  static Future<Map<String, dynamic>> createTask({
    required String title,
    required String description,
    required String department,
    required String assigneeId,
    required String priority,
    required String deadline,
    String location = '',
  }) async {
    final res = await ApiClient.post('/tasks', {
      'title': title,
      'description': description,
      'department': department,
      'assignee': assigneeId,
      'priority': priority,
      'deadline': deadline,
      'location': location,
    });
    return res['data'];
  }

  static Future<Map<String, dynamic>> updateTask(
      String id, Map<String, dynamic> data) async {
    final res = await ApiClient.patch('/tasks/$id', data);
    return res['data'];
  }

  static Future<void> completeTask(String id) async {
    await ApiClient.post('/tasks/$id/complete', {});
  }

  static Future<void> deleteTask(String id) async {
    await ApiClient.delete('/tasks/$id');
  }

  static Future<List<dynamic>> getPendingAcceptanceTasks() async {
    final res = await ApiClient.get('/tasks/pending-acceptance');
    return res['data'] as List;
  }

  static Future<Map<String, dynamic>> acceptTask(String id) async {
    final res = await ApiClient.post('/tasks/$id/accept', {});
    return res;
  }

  static Future<Map<String, dynamic>> rejectTask(String id, String reason) async {
    final res = await ApiClient.post('/tasks/$id/reject', {'reason': reason});
    return res;
  }
}
