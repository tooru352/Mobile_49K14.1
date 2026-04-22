import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/api_client.dart';

enum CallState { ringing, connected, ended }

class CallScreen extends StatefulWidget {
  final String userName;
  final String? avatarUrl;
  final bool isIncoming;
  final String? callId;       // ID cuộc gọi (bên nhận truyền vào)
  final String? calleeId;     // ID người nhận (bên gọi truyền vào)

  const CallScreen({
    super.key,
    required this.userName,
    this.avatarUrl,
    this.isIncoming = false,
    this.callId,
    this.calleeId,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;
  int _dots = 0;
  Timer? _dotsTimer;
  Timer? _callTimer;
  Timer? _statusTimer;
  final AudioPlayer _audioPlayer = AudioPlayer();

  CallState _callState = CallState.ringing;
  bool _isMuted = false;
  bool _isSpeakerOff = false;
  int _callSeconds = 0;
  String? _callId;

  String get _initials {
    final parts = widget.userName.trim().split(' ');
    if (parts.length >= 2) return '${parts[parts.length - 2][0]}${parts.last[0]}'.toUpperCase();
    return widget.userName.substring(0, 2).toUpperCase();
  }

  String get _callDuration {
    final m = (_callSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_callSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void initState() {
    super.initState();
    _callId = widget.callId;

    _pulseController = AnimationController(vsync: this, duration: const Duration(seconds: 1))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _dotsTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) setState(() => _dots = (_dots + 1) % 4);
    });

    if (!widget.isIncoming) {
      _startCall();
      _playRingtone();
    }
  }

  Future<void> _startCall() async {
    if (widget.calleeId == null) return;
    try {
      final res = await ApiClient.post('/calls/start', {'calleeId': widget.calleeId});
      _callId = (res['data'] as Map<String, dynamic>)['_id'] as String?;
      // Poll trạng thái cuộc gọi mỗi 2 giây
      _statusTimer = Timer.periodic(const Duration(seconds: 2), (_) => _checkCallStatus());
    } catch (_) {}
  }

  Future<void> _checkCallStatus() async {
    if (_callId == null) return;
    try {
      final res = await ApiClient.get('/calls/$_callId/status');
      final status = (res['data'] as Map<String, dynamic>)['status'] as String?;
      if (status == 'accepted' && _callState == CallState.ringing) {
        _audioPlayer.stop();
        _statusTimer?.cancel();
        setState(() => _callState = CallState.connected);
        _callTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _callSeconds++);
        });
      } else if ((status == 'rejected' || status == 'ended') && _callState == CallState.ringing) {
        _endCall();
      }
    } catch (_) {}
  }

  Future<void> _playRingtone() async {
    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.play(UrlSource('https://www.soundjay.com/phone/sounds/phone-calling-1.mp3'));
    } catch (_) {}
  }

  Future<void> _acceptCall() async {
    _audioPlayer.stop();
    if (_callId != null) {
      try { await ApiClient.patch('/calls/$_callId/accept', {}); } catch (_) {}
    }
    setState(() => _callState = CallState.connected);
    _callTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _callSeconds++);
    });
  }

  Future<void> _endCall() async {
    _audioPlayer.stop();
    _callTimer?.cancel();
    _statusTimer?.cancel();
    if (_callId != null) {
      try {
        await ApiClient.patch('/calls/$_callId/end',
            {'status': _callState == CallState.ringing ? 'rejected' : 'ended'});
      } catch (_) {}
    }
    setState(() => _callState = CallState.ended);
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) Navigator.pop(context);
    });
  }

  void _toggleMute() {
    setState(() => _isMuted = !_isMuted);
    _audioPlayer.setVolume(_isMuted ? 0 : 1);
  }

  void _toggleSpeaker() => setState(() => _isSpeakerOff = !_isSpeakerOff);

  @override
  void dispose() {
    _pulseController.dispose();
    _dotsTimer?.cancel();
    _callTimer?.cancel();
    _statusTimer?.cancel();
    _audioPlayer.stop();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1B2A),
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              AnimatedBuilder(
                animation: _pulseAnim,
                builder: (_, child) => Transform.scale(
                  scale: _callState == CallState.ringing ? _pulseAnim.value : 1.0,
                  child: child,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_callState == CallState.ringing) ...[
                      Container(width: 170, height: 170,
                          decoration: BoxDecoration(shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFF00BCD4).withOpacity(0.25), width: 2))),
                      Container(width: 138, height: 138,
                          decoration: BoxDecoration(shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFF00BCD4).withOpacity(0.45), width: 2))),
                    ],
                    CircleAvatar(
                      radius: 54,
                      backgroundColor: const Color(0xFF00BCD4),
                      backgroundImage: widget.avatarUrl != null ? NetworkImage(widget.avatarUrl!) : null,
                      child: widget.avatarUrl == null
                          ? Text(_initials, style: const TextStyle(color: Color(0xFF0D1B2A), fontSize: 28, fontWeight: FontWeight.bold))
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.l),
              Text(widget.userName, textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: AppTextSize.heading2, fontWeight: FontWeight.bold)),
              const SizedBox(height: AppSpacing.s),
              Text(
                _callState == CallState.connected ? _callDuration
                    : _callState == CallState.ringing
                        ? (widget.isIncoming ? 'Cuộc gọi đến...' : 'Đang gọi${'.' * _dots}')
                        : 'Đã kết thúc',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _callState == CallState.connected ? Colors.greenAccent : const Color(0xFF00BCD4),
                  fontSize: AppTextSize.body,
                  fontWeight: _callState == CallState.connected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              const Spacer(flex: 2),
              if (_callState == CallState.connected)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildToggleButton(icon: _isMuted ? Icons.mic_off : Icons.mic,
                        label: _isMuted ? 'Bật mic' : 'Tắt mic', active: _isMuted, onTap: _toggleMute),
                    const SizedBox(width: 40),
                    _buildToggleButton(icon: _isSpeakerOff ? Icons.volume_off : Icons.volume_up,
                        label: _isSpeakerOff ? 'Bật loa' : 'Tắt loa', active: _isSpeakerOff, onTap: _toggleSpeaker),
                  ],
                ),
              const Spacer(flex: 1),
              if (_callState == CallState.ringing && widget.isIncoming)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildCallButton(icon: Icons.call_end, color: AppColors.error, label: 'TỪ CHỐI', onTap: _endCall),
                    _buildCallButton(icon: Icons.call, color: Colors.green, label: 'CHẤP NHẬN', onTap: _acceptCall),
                  ],
                )
              else
                _buildCallButton(icon: Icons.call_end, color: AppColors.error, label: 'KẾT THÚC', onTap: _endCall),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCallButton({required IconData icon, required Color color, required String label, required VoidCallback onTap}) {
    return Column(children: [
      GestureDetector(onTap: onTap,
          child: Container(width: 68, height: 68,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 30))),
      const SizedBox(height: AppSpacing.s),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: AppTextSize.caption, letterSpacing: 1)),
    ]);
  }

  Widget _buildToggleButton({required IconData icon, required String label, required bool active, required VoidCallback onTap}) {
    return GestureDetector(onTap: onTap,
      child: Column(children: [
        Container(width: 60, height: 60,
            decoration: BoxDecoration(
              color: active ? const Color(0xFF00BCD4) : Colors.white.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: active ? const Color(0xFF0D1B2A) : Colors.white, size: 26)),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(color: active ? const Color(0xFF00BCD4) : Colors.white70, fontSize: AppTextSize.small)),
      ]),
    );
  }
}
