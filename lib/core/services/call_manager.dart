import 'package:flutter/material.dart';
import 'socket_service.dart';
import 'webrtc_service.dart';
import 'auth_service.dart';
import '../../features/chat/screens/voice_call_screen.dart';

class CallManager {
  static final CallManager _instance = CallManager._internal();
  factory CallManager() => _instance;
  CallManager._internal();

  BuildContext? _context;
  final _webrtcService = WebRTCService();

  /// Khởi tạo call manager
  void init(BuildContext context) {
    _context = context;
    _setupSocketListeners();
  }

  /// Setup socket listeners cho cuộc gọi
  void _setupSocketListeners() {
    // Nhận cuộc gọi đến
    SocketService.on('incoming_call', (data) {
      final callData = data as Map<String, dynamic>;
      _handleIncomingCall(callData);
    });

    // Cuộc gọi được chấp nhận
    SocketService.on('call_accepted', (data) {
      final callData = data as Map<String, dynamic>;
      _webrtcService.handleAnswer(callData['answer'] as Map<String, dynamic>);
    });

    // Cuộc gọi bị từ chối
    SocketService.on('call_rejected', (data) {
      _webrtcService.endCall();
      _showSnackBar('Cuộc gọi bị từ chối');
    });

    // Cuộc gọi kết thúc
    SocketService.on('call_ended', (data) {
      _webrtcService.endCall();
    });

    // ICE candidate
    SocketService.on('ice_candidate', (data) {
      final callData = data as Map<String, dynamic>;
      _webrtcService.handleIceCandidate(
        callData['candidate'] as Map<String, dynamic>,
      );
    });
  }

  /// Xử lý cuộc gọi đến
  void _handleIncomingCall(Map<String, dynamic> data) {
    if (_context == null) return;

    final fromUserId = data['from'] as String?;
    final userName = data['userName'] as String?;
    
    if (fromUserId == null || userName == null) return;

    // Lưu offer để xử lý sau
    _webrtcService.receiveCall(data);

    // Hiển thị màn hình cuộc gọi đến
    Navigator.of(_context!).push(
      MaterialPageRoute(
        builder: (_) => VoiceCallScreen(
          userId: fromUserId,
          userName: userName,
          isIncoming: true,
        ),
      ),
    );
  }

  /// Bắt đầu cuộc gọi
  void makeCall(String userId, String userName, {String? avatarUrl}) {
    if (_context == null) return;

    // Thêm userId của người gọi vào data
    final myId = AuthService.currentUser?['_id'] as String? ?? '';
    
    Navigator.of(_context!).push(
      MaterialPageRoute(
        builder: (_) => VoiceCallScreen(
          userId: userId,
          userName: userName,
          avatarUrl: avatarUrl,
          isIncoming: false,
        ),
      ),
    );
  }

  /// Hiển thị snackbar
  void _showSnackBar(String message) {
    if (_context == null) return;
    
    ScaffoldMessenger.of(_context!).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// Cleanup
  void dispose() {
    SocketService.off('incoming_call');
    SocketService.off('call_accepted');
    SocketService.off('call_rejected');
    SocketService.off('call_ended');
    SocketService.off('ice_candidate');
  }
}
