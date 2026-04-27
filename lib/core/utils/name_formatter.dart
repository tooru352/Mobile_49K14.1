/// Helper để format tên người dùng
class NameFormatter {
  /// Lấy tên đệm và tên từ họ tên đầy đủ
  /// VD: "Đoàn Xuân Toàn" → "Xuân Toàn"
  static String getFirstAndLastName(String fullName) {
    final parts = fullName.trim().split(' ');
    if (parts.length <= 1) return fullName;
    // Bỏ họ (phần tử đầu), lấy phần còn lại
    return parts.sublist(1).join(' ');
  }

  /// Format tên với jobTitle
  /// VD: "Đoàn Xuân Toàn" + "Nhân viên" → "Xuân Toàn - Nhân viên"
  static String formatNameWithJobTitle(String fullName, String? jobTitle) {
    final shortName = getFirstAndLastName(fullName);
    if (jobTitle == null || jobTitle.isEmpty) {
      return shortName;
    }
    return '$shortName - $jobTitle';
  }
}
