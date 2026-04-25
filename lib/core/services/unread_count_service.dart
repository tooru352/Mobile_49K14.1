import 'package:flutter/foundation.dart';
import 'chat_service.dart';
import 'auth_service.dart';

/// Service quản lý số lượng tin nhắn chưa đọc
class UnreadCountService extends ChangeNotifier {
  static final UnreadCountService _instance = UnreadCountService._internal();
  factory UnreadCountService() => _instance;
  UnreadCountService._internal();

  int _unreadCount = 0;
  int get unreadCount => _unreadCount;

  /// Load số lượng tin nhắn chưa đọc từ API
  Future<void> loadUnreadCount() async {
    try {
      final conversations = await ChatService.getConversations();
      final myId = AuthService.currentUser?['_id'] as String? ?? '';
      int count = 0;
      
      for (var conv in conversations) {
        final unreadCounts = (conv as Map<String, dynamic>)['unreadCounts'] as Map?;
        final myUnreadCount = unreadCounts?[myId] as int? ?? 0;
        
        // Chỉ đếm nếu MÌNH có unread count > 0
        if (myUnreadCount > 0) {
          count++;
        }
      }
      
      _unreadCount = count;
      notifyListeners();
    } catch (e) {
      // Bỏ qua lỗi
    }
  }

  /// Tăng số lượng tin nhắn chưa đọc
  void increment() {
    _unreadCount++;
    notifyListeners();
  }

  /// Giảm số lượng tin nhắn chưa đọc
  void decrement() {
    if (_unreadCount > 0) {
      _unreadCount--;
      notifyListeners();
    }
  }

  /// Reset về 0
  void reset() {
    _unreadCount = 0;
    notifyListeners();
  }

  /// Set giá trị cụ thể
  void setCount(int count) {
    _unreadCount = count;
    notifyListeners();
  }
}
