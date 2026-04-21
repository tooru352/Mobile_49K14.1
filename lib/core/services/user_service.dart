import 'api_client.dart';

class UserService {
  static Future<List<dynamic>> getUsers({
    String? department,
    String? search,
    bool? isOnline,
  }) async {
    final params = <String, String>{};
    if (department != null) params['department'] = department;
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (isOnline != null) params['isOnline'] = isOnline.toString();

    final query = params.isNotEmpty
        ? '?${params.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&')}'
        : '';

    final res = await ApiClient.get('/users$query');
    return res['data'] as List;
  }

  static Future<Map<String, dynamic>> getUserById(String id) async {
    final res = await ApiClient.get('/users/$id');
    return res['data'];
  }

  static Future<Map<String, dynamic>> updateUser(
      String id, Map<String, dynamic> data) async {
    final res = await ApiClient.patch('/users/$id', data);
    return res['data'];
  }
}
