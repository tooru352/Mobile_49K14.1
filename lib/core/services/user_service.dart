import 'api_client.dart';

/// Service quản lý người dùng.
/// Cung cấp các thao tác CRUD với user thông qua API.
class UserService {
  // ── Helpers ───────────────────────────────────────────────────────────────

  /// Resolve avatarUrl từ relative path thành full URL.
  /// Áp dụng cho tất cả user trả về từ API.
  static Map<String, dynamic> _resolveUser(Map<String, dynamic> u) {
    final avatar = u['avatarUrl'] as String?;
    if (avatar != null && !avatar.startsWith('http')) {
      return {...u, 'avatarUrl': ApiClient.resolveUrl(avatar)};
    }
    return u;
  }

  // ── API methods ───────────────────────────────────────────────────────────

  /// Lấy danh sách người dùng với các bộ lọc tùy chọn.
  /// - [department]: lọc theo bộ phận
  /// - [search]: tìm kiếm theo tên, email, chức vụ
  /// - [isOnline]: lọc theo trạng thái online
  /// Trả về cả tài khoản bị khóa (isActive: false).
  static Future<List<dynamic>> getUsers({
    String? department,
    String? search,
    bool? isOnline,
  }) async {
    // Xây dựng query string từ các tham số được cung cấp
    final params = <String, String>{};
    if (department != null) params['department'] = department;
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (isOnline != null) params['isOnline'] = isOnline.toString();

    final query = params.isNotEmpty
        ? '?${params.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&')}'
        : '';

    final res = await ApiClient.get('/users$query');
    // Resolve avatarUrl cho từng user trong danh sách
    return (res['data'] as List)
        .map((u) => _resolveUser(u as Map<String, dynamic>))
        .toList();
  }

  /// Lấy thông tin chi tiết của một user theo ID.
  static Future<Map<String, dynamic>> getUserById(String id) async {
    final res = await ApiClient.get('/users/$id');
    return _resolveUser(res['data'] as Map<String, dynamic>);
  }

  /// Cập nhật thông tin user.
  /// Phân quyền được xử lý ở backend:
  /// - Staff: chỉ sửa chính mình
  /// - Manager: sửa department, jobTitle, managerId, isActive của người khác
  /// - Admin: sửa tất cả kể cả role
  static Future<Map<String, dynamic>> updateUser(
      String id, Map<String, dynamic> data) async {
    final res = await ApiClient.patch('/users/$id', data);
    return _resolveUser(res['data'] as Map<String, dynamic>);
  }
}
