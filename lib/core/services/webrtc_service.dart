// Mock version - Chờ flutter_webrtc tương thích với Flutter 3.41.6
// import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'socket_service.dart';
import 'auth_service.dart';

enum CallState {
  idle,
  calling,
  ringing,
  connected,
  ended,
  missed,
}

class WebRTCService {
  static final WebRTCService _instance = WebRTCService._internal();
  factory WebRTCService() => _instance;
  WebRTCService._internal();

  CallState _callState = CallState.idle;
  String? _currentCallId;
  String? _remoteUserId;
  String? _remoteUserName;

  CallState get callState => _callState;
  String? get currentCallId => _currentCallId;
  String? get remoteUserId => _remoteUserId;
  String? get remoteUserName => _remoteUserName;

  // Callbacks
  Function(CallState)? onCallStateChanged;
  Function(String error)? onError;

  Map<String, dynamic>? _pendingOffer;

  /// Khởi tạo cuộc gọi
  Future<void> makeCall(String userId, String userName) async {
    try {
      _remoteUserId = userId;
      _remoteUserName = userName;
      _currentCallId = DateTime.now().millisecondsSinceEpoch.toString();
      
      _updateCallState(CallState.calling);

      // TODO: Implement WebRTC khi flutter_webrtc tương thích
      onError?.call('Chức năng gọi thoại đang được phát triển');
      
      // Lấy userId của mình
      final myId = AuthService.currentUser?['_id'] as String? ?? '';
      final myName = AuthService.currentUser?['name'] as String? ?? '';

      // Gửi offer qua socket
      SocketService.emit('call_user', {
        'callId': _currentCallId,
        'from': myId,
        'to': userId,
        'userName': myName,
        'offer': {},
      });

      // Timeout sau 30s
      Future.delayed(const Duration(seconds: 30), () {
        if (_callState == CallState.calling) {
          endCall();
          _updateCallState(CallState.missed);
        }
      });
    } catch (e) {
      onError?.call('Lỗi khi khởi tạo cuộc gọi: $e');
      endCall();
    }
  }

  /// Nhận cuộc gọi
  Future<void> receiveCall(Map<String, dynamic> data) async {
    try {
      _currentCallId = data['callId'] as String?;
      _remoteUserId = data['from'] as String?;
      _remoteUserName = data['userName'] as String?;
      
      _updateCallState(CallState.ringing);

      // Lưu offer để xử lý sau khi accept
      _pendingOffer = data['offer'] as Map<String, dynamic>?;
    } catch (e) {
      onError?.call('Lỗi khi nhận cuộc gọi: $e');
    }
  }

  /// Chấp nhận cuộc gọi
  Future<void> acceptCall() async {
    try {
      if (_pendingOffer == null) return;

      // TODO: Implement WebRTC khi flutter_webrtc tương thích

      // Gửi answer qua socket
      SocketService.emit('accept_call', {
        'callId': _currentCallId,
        'to': _remoteUserId,
        'answer': {},
      });

      _updateCallState(CallState.connected);
      _pendingOffer = null;
    } catch (e) {
      onError?.call('Lỗi khi chấp nhận cuộc gọi: $e');
      endCall();
    }
  }

  /// Từ chối cuộc gọi
  void rejectCall() {
    SocketService.emit('reject_call', {
      'callId': _currentCallId,
      'to': _remoteUserId,
    });
    endCall();
  }

  /// Xử lý answer từ người nhận
  Future<void> handleAnswer(Map<String, dynamic> answer) async {
    try {
      // TODO: Implement WebRTC khi flutter_webrtc tương thích
      _updateCallState(CallState.connected);
    } catch (e) {
      onError?.call('Lỗi khi xử lý answer: $e');
    }
  }

  /// Xử lý ICE candidate
  Future<void> handleIceCandidate(Map<String, dynamic> candidate) async {
    try {
      // TODO: Implement WebRTC khi flutter_webrtc tương thích
    } catch (e) {
      onError?.call('Lỗi khi xử lý ICE candidate: $e');
    }
  }

  /// Kết thúc cuộc gọi
  void endCall() {
    if (_currentCallId != null && _remoteUserId != null) {
      SocketService.emit('end_call', {
        'callId': _currentCallId,
        'to': _remoteUserId,
      });
    }

    _cleanup();
    _updateCallState(CallState.ended);
  }

  /// Cleanup resources
  void _cleanup() {
    _currentCallId = null;
    _remoteUserId = null;
    _remoteUserName = null;
    _pendingOffer = null;
  }

  /// Cập nhật trạng thái cuộc gọi
  void _updateCallState(CallState newState) {
    _callState = newState;
    onCallStateChanged?.call(newState);
  }

  /// Reset về trạng thái idle
  void reset() {
    _cleanup();
    _callState = CallState.idle;
  }
}
