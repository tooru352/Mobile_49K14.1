import 'package:intl/intl.dart';
import '../models/schedule_model.dart';
import 'api_client.dart';

class ScheduleService {
  static String _fmtWeek(DateTime weekStart) =>
      DateFormat('yyyy-MM-dd').format(weekStart);

  /// Lấy lịch theo tuần. Trả về null nếu chưa có lịch.
  static Future<ScheduleModel?> getByWeek(DateTime weekStart) async {
    try {
      final res = await ApiClient.get('/schedules/${_fmtWeek(weekStart)}');
      return ScheduleModel.fromJson(res['data']);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  /// Tạo lịch mới
  static Future<ScheduleModel> create({
    required DateTime weekStart,
    required List<Map<String, dynamic>> shifts,
  }) async {
    final res = await ApiClient.post('/schedules', {
      'weekStart': _fmtWeek(weekStart),
      'shifts': shifts,
    });
    return ScheduleModel.fromJson(res['data']);
  }

  /// Cập nhật lịch
  static Future<ScheduleModel> update({
    required DateTime weekStart,
    required List<Map<String, dynamic>> shifts,
  }) async {
    final res = await ApiClient.patch('/schedules/${_fmtWeek(weekStart)}', {
      'shifts': shifts,
    });
    return ScheduleModel.fromJson(res['data']);
  }

  /// Xóa lịch
  static Future<void> delete(DateTime weekStart) async {
    await ApiClient.delete('/schedules/${_fmtWeek(weekStart)}');
  }

  /// Chuyển từ List<List<String?>> (local format) sang API format
  /// [employees] là danh sách employee id theo thứ tự
  static List<Map<String, dynamic>> toApiShifts(
    List<String> employeeIds,
    List<List<String?>> schedules,
  ) {
    return List.generate(employeeIds.length, (i) => {
      'employee': employeeIds[i],
      'days': schedules[i].map((s) => s ?? '').toList(),
    });
  }
}
