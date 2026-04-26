/// Service lưu trạng thái điều hướng toàn cục.
/// Dùng để truyền thông tin giữa các màn hình không có quan hệ cha-con trực tiếp.
class NavigationService {
  NavigationService._();

  /// postId cần scroll đến khi HomeScreen được hiển thị
  static String? pendingScrollToPostId;
}
