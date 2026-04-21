import 'api_client.dart';

class NotificationService {
  static Future<Map<String, dynamic>> getNotifications() async {
    final res = await ApiClient.get('/notifications');
    return res;
  }

  static Future<void> markAsRead(String id) async {
    await ApiClient.patch('/notifications/$id/read', {});
  }

  static Future<void> markAllAsRead() async {
    await ApiClient.patch('/notifications/read-all', {});
  }

  static Future<void> deleteNotification(String id) async {
    await ApiClient.delete('/notifications/$id');
  }
}
