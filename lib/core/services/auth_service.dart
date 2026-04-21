import 'api_client.dart';

class AuthService {
  // Lưu thông tin user hiện tại trong bộ nhớ
  static Map<String, dynamic>? _currentUser;
  static Map<String, dynamic>? get currentUser => _currentUser;

  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    final res = await ApiClient.post('/auth/login', {
      'email': email,
      'password': password,
    });
    // Lưu token vào memory
    await ApiClient.saveToken(res['token'] as String);
    _currentUser = res['data'] as Map<String, dynamic>;
    return _currentUser!;
  }

  static Future<void> logout() async {
    try {
      await ApiClient.post('/auth/logout', {});
    } catch (_) {}
    await ApiClient.clearToken();
    _currentUser = null;
  }

  static Future<Map<String, dynamic>> getMe() async {
    final res = await ApiClient.get('/auth/me');
    _currentUser = res['data'] as Map<String, dynamic>;
    return _currentUser!;
  }

  static Future<void> changePassword(
      String currentPassword, String newPassword) async {
    await ApiClient.patch('/auth/change-password', {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final res = await ApiClient.post('/auth/register', {
      'name': name,
      'email': email,
      'phone': phone,
      'password': password,
    });
    await ApiClient.saveToken(res['token'] as String);
    _currentUser = res['data'] as Map<String, dynamic>;
    return _currentUser!;
  }
}
