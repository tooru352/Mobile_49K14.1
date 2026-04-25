import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'api_client.dart';
import 'auth_service.dart';

class SocketService {
  static IO.Socket? _socket;
  static bool _isConnected = false;

  /// Khởi tạo và kết nối Socket.IO
  static void connect() {
    try {
      if (_socket != null && _isConnected) {
        return;
      }

      final userId = AuthService.currentUser?['_id'] as String?;
      if (userId == null) {
        return;
      }

      _socket = IO.io(
        ApiClient.baseUrl.replaceAll('/api', ''),
        IO.OptionBuilder()
            .setTransports(['websocket'])
            .disableAutoConnect()
            .build(),
      );

      _socket!.connect();

      _socket!.onConnect((_) {
        _isConnected = true;
        // Join room với userId
        _socket!.emit('join', userId);
      });

      _socket!.onDisconnect((_) {
        _isConnected = false;
      });

      _socket!.onError((error) {
        // Bỏ qua lỗi socket để không ảnh hưởng đến login
      });
    } catch (e) {
      // Bỏ qua lỗi để không ảnh hưởng đến login
    }
  }

  /// Ngắt kết nối Socket.IO
  static void disconnect() {
    try {
      if (_socket != null) {
        _socket!.disconnect();
        _socket!.dispose();
        _socket = null;
        _isConnected = false;
      }
    } catch (e) {
      // Bỏ qua lỗi
    }
  }

  /// Emit event
  static void emit(String event, dynamic data) {
    try {
      _socket?.emit(event, data);
    } catch (e) {
      // Bỏ qua lỗi
    }
  }

  /// Lắng nghe event
  static void on(String event, Function(dynamic) callback) {
    try {
      _socket?.on(event, callback);
    } catch (e) {
      // Bỏ qua lỗi
    }
  }

  /// Hủy lắng nghe event
  static void off(String event) {
    try {
      _socket?.off(event);
    } catch (e) {
      // Bỏ qua lỗi
    }
  }

  /// Lắng nghe event 'new_message'
  static void onNewMessage(Function(Map<String, dynamic>) callback) {
    on('new_message', (data) {
      callback(data as Map<String, dynamic>);
    });
  }

  /// Hủy lắng nghe event 'new_message'
  static void offNewMessage() {
    off('new_message');
  }

  /// Kiểm tra trạng thái kết nối
  static bool get isConnected => _isConnected;
}
