import 'package:flutter/material.dart';
import 'dart:async';
import '../../../core/services/webrtc_service.dart';

class VoiceCallScreen extends StatefulWidget {
  final String userId;
  final String userName;
  final String? avatarUrl;
  final bool isIncoming;

  const VoiceCallScreen({
    super.key,
    required this.userId,
    required this.userName,
    this.avatarUrl,
    this.isIncoming = false,
  });

  @override
  State<VoiceCallScreen> createState() => _VoiceCallScreenState();
}

class _VoiceCallScreenState extends State<VoiceCallScreen>
    with SingleTickerProviderStateMixin {
  final _webrtcService = WebRTCService();
  late AnimationController _animationController;
  Timer? _durationTimer;
  int _callDuration = 0;

  @override
  void initState() {
    super.initState();
    
    // Animation cho sóng lan tỏa
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    // Lắng nghe thay đổi trạng thái
    _webrtcService.onCallStateChanged = (state) {
      if (mounted) {
        setState(() {});
        
        if (state == CallState.connected) {
          _startDurationTimer();
        } else if (state == CallState.ended || state == CallState.missed) {
          _endCall();
        }
      }
    };

    _webrtcService.onError = (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      }
    };

    // Nếu là cuộc gọi đi, bắt đầu gọi
    if (!widget.isIncoming) {
      _webrtcService.makeCall(widget.userId, widget.userName);
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _durationTimer?.cancel();
    super.dispose();
  }

  void _startDurationTimer() {
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _callDuration++;
        });
      }
    });
  }

  void _endCall() {
    _durationTimer?.cancel();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        Navigator.pop(context);
      }
    });
  }

  String _getCallStateText() {
    switch (_webrtcService.callState) {
      case CallState.calling:
        return 'Đang gọi...';
      case CallState.ringing:
        return 'Đang đổ chuông...';
      case CallState.connected:
        final minutes = _callDuration ~/ 60;
        final seconds = _callDuration % 60;
        return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
      case CallState.ended:
        return 'Đã kết thúc';
      case CallState.missed:
        return 'Không bắt máy';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRinging = _webrtcService.callState == CallState.ringing;
    final isConnected = _webrtcService.callState == CallState.connected;

    return Scaffold(
      backgroundColor: const Color(0xFF1a1a2e),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 60),
            
            // Tên người gọi
            Text(
              widget.userName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: 8),
            
            // Trạng thái cuộc gọi
            Text(
              _getCallStateText(),
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 16,
              ),
            ),
            
            const Spacer(),
            
            // Avatar với animation
            Stack(
              alignment: Alignment.center,
              children: [
                // Sóng lan tỏa
                if (!isConnected)
                  ...List.generate(3, (index) {
                    return AnimatedBuilder(
                      animation: _animationController,
                      builder: (context, child) {
                        final delay = index * 0.3;
                        final value = (_animationController.value - delay).clamp(0.0, 1.0);
                        return Container(
                          width: 200 + (value * 100),
                          height: 200 + (value * 100),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3 * (1 - value)),
                              width: 2,
                            ),
                          ),
                        );
                      },
                    );
                  }),
                
                // Avatar
                Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF2d2d44),
                    border: Border.all(color: Colors.white, width: 4),
                    image: widget.avatarUrl != null
                        ? DecorationImage(
                            image: NetworkImage(widget.avatarUrl!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: widget.avatarUrl == null
                      ? Center(
                          child: Text(
                            widget.userName[0].toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 64,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      : null,
                ),
              ],
            ),
            
            const Spacer(),
            
            // Nút điều khiển
            Padding(
              padding: const EdgeInsets.all(40),
              child: isRinging
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Nút từ chối
                        _buildCallButton(
                          icon: Icons.call_end,
                          color: Colors.red,
                          onPressed: () {
                            _webrtcService.rejectCall();
                            Navigator.pop(context);
                          },
                        ),
                        // Nút chấp nhận
                        _buildCallButton(
                          icon: Icons.call,
                          color: Colors.green,
                          onPressed: () {
                            _webrtcService.acceptCall();
                          },
                        ),
                      ],
                    )
                  : _buildCallButton(
                      icon: Icons.call_end,
                      color: Colors.red,
                      onPressed: () {
                        _webrtcService.endCall();
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCallButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 70,
        height: 70,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.4),
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: 32,
        ),
      ),
    );
  }
}
