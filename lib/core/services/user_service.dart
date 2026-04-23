import 'api_client.dart';

class UserService {
  /// Resolve avatarUrl từ relative path thành full URL
  static Map<String, dynamic> _resolveUser(Map<String, dynamic> u) {
    final avatar = u['avatarUrl'] as String?;
    if (avatar != null && !avatar.startsWith('http')) {
      return {...u, 'avatarUrl': ApiClient.resolveUrl(avatar)};
    }
    return u;
  }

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
    return (res['data'] as List).map((u) => _resolveUser(u as Map<String, dynamic>)).toList();
  }

  static Future<Map<String, dynamic>> getUserById(String id) async {
    final res = await ApiClient.get('/users/$id');
    return _resolveUser(res['data'] as Map<String, dynamic>);
  }

  static Future<Map<String, dynamic>> updateUser(
      String id, Map<String, dynamic> data) async {
    final res = await ApiClient.patch('/users/$id', data);
    return _resolveUser(res['data'] as Map<String, dynamic>);
  }
}
