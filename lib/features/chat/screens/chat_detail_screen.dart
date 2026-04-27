import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/message_model.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/chat_input_bar.dart';
import 'call_screen.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/chat_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/socket_service.dart';
// import '../../../core/services/call_manager.dart'; // Tạm thời comment

class ChatDetailScreen extends StatefulWidget {
  final String? conversationId;
  final String? otherUserId;
  final String userName;
  final String? userAvatar;
  final bool isOnline;

  const ChatDetailScreen({
    super.key,
    this.conversationId,
    this.otherUserId,
    required this.userName,
    this.userAvatar,
    this.isOnline = false,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final ScrollController _scrollController = ScrollController();
  MessageModel? _editingMessage;
  List<MessageModel> _messages = [];
  String? _conversationId;
  bool _isLoading = true;
  bool _isSending = false;
  Timer? _pollTimer;

  String get _myId => AuthService.currentUser?['_id'] as String? ?? '';

  @override
  void initState() {
    super.initState();
    _init();
    _setupSocketListener();
  }

  void _setupSocketListener() {
    // Lắng nghe tin nhắn mới từ Socket.IO cho conversation hiện tại
    SocketService.on('new_message', (data) {
      final messageData = data as Map<String, dynamic>;
      final messageConvId = messageData['conversationId'] as String?;
      
      print('🔔 Received new message: convId=$messageConvId, currentConvId=$_conversationId');
      
      // Chỉ reload nếu tin nhắn thuộc conversation hiện tại
      if (messageConvId == _conversationId) {
        print('✅ Reloading messages for current conversation');
        _reloadMessagesQuietly(); // Sử dụng reload âm thầm
        
        // Scroll xuống cuối để thấy tin nhắn mới
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      } else {
        print('❌ Message not for current conversation');
      }
    });
  }

  Future<void> _init() async {
    _conversationId = widget.conversationId;
    if (_conversationId == null && widget.otherUserId != null) {
      try {
        final conv = await ChatService.createConversation([widget.otherUserId!]);
        _conversationId = conv['_id'] as String?;
      } catch (_) {}
    }
    await _loadMessages();
    
    // Mark conversation as read khi vào chat
    if (_conversationId != null) {
      try {
        await ChatService.markAsRead(_conversationId!);
      } catch (_) {}
    }
    
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      await _reloadMessagesQuietly(); // Sử dụng reload âm thầm cho polling
      await _checkIncomingCall();
    });
  }

  Future<void> _checkIncomingCall() async {
    try {
      final res = await ApiClient.get('/calls/incoming');
      final call = res['data'];
      if (call == null || !mounted) return;
      final callId = call['_id'] as String?;
      final caller = call['caller'] as Map<String, dynamic>? ?? {};
      final callerName = caller['name'] as String? ?? 'Ai đó';
      final callerAvatar = caller['avatarUrl'] as String?;
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => CallScreen(
          userName: callerName,
          avatarUrl: callerAvatar,
          isIncoming: true,
          callId: callId,
        ),
      ));
    } catch (_) {}
  }

  Future<void> _loadMessages() async {
    if (_conversationId == null) {
      setState(() => _isLoading = false);
      return;
    }
    try {
      final data = await ChatService.getMessages(_conversationId!);
      final newMessages = data
          .map((m) => _mapMessage(m as Map<String, dynamic>))
          .toList();
      if (mounted && newMessages.length != _messages.length) {
        setState(() {
          _messages = newMessages;
          _isLoading = false;
        });
        _scrollToBottom();
      } else if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Reload tin nhắn âm thầm (không hiện loading indicator)
  Future<void> _reloadMessagesQuietly() async {
    if (_conversationId == null) return;
    try {
      final data = await ChatService.getMessages(_conversationId!);
      final newMessages = data
          .map((m) => _mapMessage(m as Map<String, dynamic>))
          .toList();
      if (mounted) {
        setState(() {
          _messages = newMessages;
          // Không thay đổi _isLoading để không hiện loading indicator
        });
        _scrollToBottom();
      }
    } catch (_) {
      // Bỏ qua lỗi để không ảnh hưởng UI
    }
  }

  MessageModel _mapMessage(Map<String, dynamic> m) {
    final sender = m['sender'] as Map<String, dynamic>? ?? {};
    final senderId = sender['_id'] as String? ?? '';
    final content = m['content'] as String? ?? '';
    final msgType = m['type'] as String? ?? 'text';

    // Xác định loại tin nhắn
    MessageType type;
    PostShareData? postShareData;

    if (msgType == 'post_share') {
      type = MessageType.postShare;
      final pd = m['postData'] as Map<String, dynamic>?;
      if (pd != null) postShareData = PostShareData.fromMap(pd);
    } else {
      final isImage = msgType == 'image' ||
          (content.startsWith('http') && RegExp(r'\.(jpg|jpeg|png|gif|webp)$', caseSensitive: false).hasMatch(content)) ||
          (content.startsWith('/uploads/') &&
              (content.endsWith('.jpg') ||
                  content.endsWith('.jpeg') ||
                  content.endsWith('.png') ||
                  content.endsWith('.gif') ||
                  content.endsWith('.webp')));
      type = isImage ? MessageType.image : MessageType.text;
    }

    // Parse read receipts
    final readByData = m['readBy'] as List? ?? [];
    final readReceipts = readByData.map((r) {
      final readData = r as Map<String, dynamic>;
      final user = readData['user'] as Map<String, dynamic>? ?? {};
      return ReadReceipt(
        userId: user['_id'] as String? ?? '',
        userName: user['name'] as String? ?? '',
        readAt: DateTime.tryParse(readData['readAt'] as String? ?? '') ?? DateTime.now(),
      );
    }).toList();

    return MessageModel(
      id: m['_id'] as String? ?? '',
      content: content,
      isMine: senderId == _myId,
      time: DateTime.tryParse(m['createdAt'] as String? ?? '') ?? DateTime.now(),
      type: type,
      status: m['status'] == 'recalled'
          ? MessageStatus.recalled
          : MessageStatus.normal,
      isEdited: m['isEdited'] as bool? ?? false,
      postShareData: postShareData,
      readBy: readReceipts,
    );
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSend(String text) async {
    if (_isSending || _conversationId == null) return;
    setState(() => _isSending = true);
    try {
      print('📤 Sending message to conversation: $_conversationId');
      await ChatService.sendMessage(_conversationId!, text);
      print('✅ Message sent successfully');
      await _loadMessages();
    } catch (e) {
      print('❌ Error sending message: $e');
    } finally {
      setState(() => _isSending = false);
    }
  }

  Future<void> _handleSendPostShare(Map<String, dynamic> postData, String message) async {
    if (_isSending || _conversationId == null) return;
    setState(() => _isSending = true);
    try {
      await ChatService.sendMessage(
        _conversationId!,
        message,
        type: 'post_share',
        postData: postData,
      );
      await _loadMessages();
    } catch (_) {
    } finally {
      setState(() => _isSending = false);
    }
  }

  Future<void> _handleFilePicked(File file) async {
    if (_conversationId == null) return;
    try {
      _showToast('Đang gửi...');
      await ChatService.sendFile(_conversationId!, file);
      await _loadMessages();
    } catch (e) {
      _showToast('Gửi thất bại: $e');
    }
  }

  void _handleEdit(MessageModel msg) {
    setState(() => _editingMessage = msg);
  }

  Future<void> _handleEditConfirm(String newText) async {
    if (_editingMessage == null) return;
    try {
      await ChatService.editMessage(_editingMessage!.id, newText);
      setState(() => _editingMessage = null);
      await _loadMessages();
      _showToast('Tin nhắn đã được chỉnh sửa');
    } catch (_) {}
  }

  void _handleEditCancel() {
    setState(() => _editingMessage = null);
  }

  Future<void> _handleDelete(MessageModel msg) async {
    // Kiểm tra xem có phải tin nhắn của mình không
    if (!msg.isMine) {
      // Tin nhắn của đối phương - chỉ có thể xóa cho tôi
      _confirmDeleteForMe(msg);
      return;
    }
    
    // Tin nhắn của mình - kiểm tra thời gian để quyết định có thể xóa cho mọi người không
    final now = DateTime.now();
    final timeDiff = now.difference(msg.time);
    final canDeleteForAll = timeDiff.inMinutes <= 10;

    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.delete_outline, color: Colors.red, size: 32),
              ),
              const SizedBox(height: 16),
              const Text(
                'Xóa tin nhắn?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF212121),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              
              // Hiển thị thông báo nếu quá 10 phút
              if (!canDeleteForAll)
                Text(
                  'Tin nhắn đã gửi quá 10 phút, chỉ có thể xóa cho bạn',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.orange[700],
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              
              const SizedBox(height: 20),
              
              // Nút "Xóa cho mọi người" - chỉ hiện nếu trong vòng 10 phút
              if (canDeleteForAll)
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _confirmDeleteForAll(msg);
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Xóa cho mọi người',
                      style: TextStyle(
                        color: Color(0xFF424242),
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              
              // Nút "Xóa cho tôi" - luôn hiển thị
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _confirmDeleteForMe(msg);
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text(
                    'Xóa cho tôi',
                    style: TextStyle(
                      color: Color(0xFF424242),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 8),
              
              // Nút Hủy
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text(
                    'Hủy',
                    style: TextStyle(
                      color: Color(0xFF1565C0),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDeleteForAll(MessageModel msg) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.warning_outlined, color: Colors.orange, size: 28),
              ),
              const SizedBox(height: 16),
              const Text(
                'Xác nhận xóa?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF212121),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Bạn có chắc chắn muốn xóa vĩnh viễn tin nhắn này không? Hành động này không thể hoàn tác.',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF757575),
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: const Text(
                        'Hủy',
                        style: TextStyle(
                          color: Color(0xFF424242),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Xóa',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    
    if (confirmed == true) {
      try {
        await ChatService.recallMessage(msg.id);
        await _loadMessages();
        _showToast('Xóa thành công');
      } catch (_) {}
    }
  }

  Future<void> _confirmDeleteForMe(MessageModel msg) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.warning_outlined, color: Colors.orange, size: 28),
              ),
              const SizedBox(height: 16),
              const Text(
                'Xác nhận xóa?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF212121),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Bạn có chắc chắn muốn xóa tin nhắn này không? Hành động này không thể hoàn tác.',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF757575),
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: const Text(
                        'Hủy',
                        style: TextStyle(
                          color: Color(0xFF424242),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Xóa',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    
    if (confirmed == true) {
      try {
        await ChatService.deleteForMe(msg.id);
        await _loadMessages();
        _showToast('Xóa thành công');
      } catch (_) {}
    }
  }

  Future<void> _handleRecall(MessageModel msg) async {
    try {
      await ChatService.recallMessage(msg.id);
      await _loadMessages();
      _showToast('Thu hồi thành công');
    } catch (_) {}
  }

  void _showToast(String message) {
    final overlay = Overlay.of(context);
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        bottom: 80, left: 24, right: 24,
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E2E),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 12, offset: const Offset(0, 4))],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      color: Color(0xFF4CAF50),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check, color: Colors.white, size: 16),
                  ),
                  const SizedBox(width: 12),
                  Text(message, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 2), entry.remove);
  }

  void _handleCall() {
    // Tạm thời hiện thông báo vì flutter_webrtc chưa tương thích Flutter 3.41.6
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1E1E2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        margin: const EdgeInsets.only(bottom: 80, left: AppSpacing.l, right: AppSpacing.l),
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.blue, size: 20),
            const SizedBox(width: AppSpacing.s),
            const Expanded(
              child: Text(
                'Chức năng gọi thoại đang được phát triển',
                style: TextStyle(color: Colors.white, fontSize: AppTextSize.caption),
              ),
            ),
          ],
        ),
      ),
    );
    
    /* TODO: Bật lại khi flutter_webrtc tương thích với Flutter 3.41.6
    if (widget.otherUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể gọi điện')),
      );
      return;
    }
    
    CallManager().makeCall(
      widget.otherUserId!,
      widget.userName,
      avatarUrl: widget.userAvatar,
    );
    */
  }

  void _showMoreOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.search, color: Color(0xFF1565C0)),
              title: const Text('Tìm kiếm trong cuộc trò chuyện'),
              onTap: () { Navigator.pop(context); _showSearchInChat(); },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Xóa cuộc trò chuyện',
                  style: TextStyle(color: Colors.red)),
              onTap: () async {
                Navigator.pop(context);
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Xóa cuộc trò chuyện?'),
                    content: const Text('Tất cả tin nhắn sẽ bị xóa vĩnh viễn.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Hủy')),
                      TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Xóa',
                              style: TextStyle(color: Colors.red))),
                    ],
                  ),
                );
                if (confirmed == true && _conversationId != null) {
                  try {
                    await ChatService.deleteConversation(_conversationId!);
                    if (mounted) Navigator.pop(context);
                  } catch (_) {}
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showSearchInChat() {
    final searchCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) {
          final query = searchCtrl.text.toLowerCase();
          final results = query.isEmpty
              ? <MessageModel>[]
              : _messages
                  .where((m) =>
                      m.content.toLowerCase().contains(query) &&
                      m.status != MessageStatus.recalled &&
                      m.type == MessageType.text)
                  .toList();
          return AlertDialog(
            title: const Text('Tìm kiếm tin nhắn'),
            content: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: searchCtrl,
                    autofocus: true,
                    onChanged: (_) => setS(() {}),
                    decoration: InputDecoration(
                      hintText: 'Nhập từ khóa...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none),
                    ),
                  ),
                  if (results.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('${results.length} kết quả',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 300),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: results.length,
                        itemBuilder: (_, i) {
                          final msg = results[i];
                          return ListTile(
                            dense: true,
                            leading: Icon(
                                msg.isMine ? Icons.person : Icons.person_outline,
                                size: 18),
                            title: Text(msg.content,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13)),
                            subtitle: Text(
                                '${msg.time.day}/${msg.time.month} ${msg.time.hour.toString().padLeft(2, '0')}:${msg.time.minute.toString().padLeft(2, '0')}',
                                style: TextStyle(
                                    color: Colors.grey[500], fontSize: 11)),
                          );
                        },
                      ),
                    ),
                  ] else if (query.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text('Không tìm thấy kết quả',
                          style: TextStyle(color: Colors.grey[500])),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Đóng')),
            ],
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _scrollController.dispose();
    // Không tắt Socket listener ở đây vì chat list screen cần dùng
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          Expanded(
            child: _isLoading && _messages.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.only(top: AppSpacing.m),
                    itemCount: _messages.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) return _buildDateHeader('HÔM NAY');
                      final msg = _messages[index - 1];
                      return ChatBubble(
                        message: msg,
                        avatarUrl: widget.userAvatar,
                        onDelete: _handleDelete,
                        onRecall: _handleRecall,
                        onEdit: _handleEdit,
                        onCopied: () => _showToast('Sao chép thành công'),
                      );
                    },
                  ),
          ),
          ChatInputBar(
            onSend: _handleSend,
            onFilePicked: _handleFilePicked,
            onAddPressed: () {},
            editingText: _editingMessage?.content,
            onEditConfirm: _handleEditConfirm,
            onEditCancel: _handleEditCancel,
            onSendPostShare: _handleSendPostShare,
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0.5,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
        onPressed: () => Navigator.pop(context),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundImage: widget.userAvatar != null
                ? NetworkImage(widget.userAvatar!)
                : null,
            backgroundColor: AppColors.border,
            child: widget.userAvatar == null
                ? const Icon(Icons.person, color: AppColors.textSecondary)
                : null,
          ),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.userName,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppTextSize.subtitle,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.isOnline 
                            ? AppColors.success 
                            : Colors.grey.shade400,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      widget.isOnline ? 'Đang hoạt động' : 'Không hoạt động',
                      style: TextStyle(
                        color: widget.isOnline 
                            ? AppColors.success 
                            : Colors.grey.shade600,
                        fontSize: AppTextSize.small,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.call_outlined, color: AppColors.textPrimary),
          onPressed: _handleCall,
        ),
        IconButton(
          icon: const Icon(Icons.more_vert, color: AppColors.textPrimary),
          onPressed: _showMoreOptions,
        ),
      ],
    );
  }

  Widget _buildDateHeader(String label) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.m),
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.m, vertical: AppSpacing.xs),
        decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(12)),
        child: Text(label,
            style: const TextStyle(
                fontSize: AppTextSize.small,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500)),
      ),
    );
  }
}
