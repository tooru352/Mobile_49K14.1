import 'api_client.dart';
import 'socket_service.dart';

/// Service xử lý xác thực người dùng.
/// Lưu trữ thông tin user hiện tại trong bộ nhớ (in-memory).
/// Token JWT được lưu vào SharedPreferences qua [ApiClient].
class AuthService {
  // ── State ─────────────────────────────────────────────────────────────────

  /// User đang đăng nhập, null nếu chưa đăng nhập.
  static Map<String, dynamic>? _currentUser;
  static Map<String, dynamic>? get currentUser => _currentUser;

  // ── Helpers ───────────────────────────────────────────────────────────────

  /// Resolve avatarUrl từ relative path (/uploads/...) thành full URL.
  /// Cần thiết vì backend trả về path tương đối.
  static Map<String, dynamic> _resolveUser(Map<String, dynamic> u) {
    final avatar = u['avatarUrl'] as String?;
    if (avatar != null && !avatar.startsWith('http')) {
      return {...u, 'avatarUrl': ApiClient.resolveUrl(avatar)};
    }
    return u;
  }

  // ── Auth methods ──────────────────────────────────────────────────────────

  /// Đăng nhập bằng email và mật khẩu.
  /// Lưu JWT token và thông tin user vào bộ nhớ.
  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    print('🔐 Attempting login with email: $email');
    final res = await ApiClient.post('/auth/login', {
      'email': email,
      'password': password,
    });
    await ApiClient.saveToken(res['token'] as String);
    _currentUser = _resolveUser(res['data'] as Map<String, dynamic>);
    
    print('═══════════════════════════════════════');
    print('📱 FRONTEND LOGIN - Saved User Info');
    print('═══════════════════════════════════════');
    print('📧 Email: ${_currentUser!['email']}');
    print('👤 Name: ${_currentUser!['name']}');
    print('🆔 ID: ${_currentUser!['_id']}');
    print('🟢 isOnline: ${_currentUser!['isOnline']}');
    print('═══════════════════════════════════════');
    
    // Kết nối Socket.IO sau khi đăng nhập thành công (không chặn login nếu lỗi)
    try {
      SocketService.connect();
    } catch (e) {
      // Bỏ qua lỗi socket
    }
    
    return _currentUser!;
  }

  /// Đăng xuất: gọi API để cập nhật trạng thái online,
  /// xóa token và xóa thông tin user khỏi bộ nhớ.
  static Future<void> logout() async {
    try {
      await ApiClient.post('/auth/logout', {});
    } catch (_) {
      // Bỏ qua lỗi mạng khi logout — vẫn xóa token local
    }
    
    // Ngắt kết nối Socket.IO
    try {
      SocketService.disconnect();
    } catch (e) {
      // Bỏ qua lỗi socket
    }
    
    await ApiClient.clearToken();
    _currentUser = null;
  }

  /// Lấy thông tin user hiện tại từ server (/auth/me).
  /// Dùng để đồng bộ khi admin/manager cập nhật thông tin user.
  static Future<Map<String, dynamic>> getMe() async {
    final res = await ApiClient.get('/auth/me');
    _currentUser = _resolveUser(res['data'] as Map<String, dynamic>);
    
    // Kết nối Socket.IO nếu chưa kết nối (trường hợp app restart)
    try {
      if (!SocketService.isConnected) {
        SocketService.connect();
      }
    } catch (e) {
      // Bỏ qua lỗi socket
    }
    
    return _currentUser!;
  }

  /// Đổi mật khẩu. Yêu cầu nhập mật khẩu hiện tại để xác nhận.
  static Future<void> changePassword(
      String currentPassword, String newPassword) async {
    await ApiClient.patch('/auth/change-password', {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });
  }

  /// Đăng ký tài khoản mới.
  /// Sau khi đăng ký thành công, tự động đăng nhập (lưu token + user).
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
    _currentUser = _resolveUser(res['data'] as Map<String, dynamic>);
    return _currentUser!;
  }
}
