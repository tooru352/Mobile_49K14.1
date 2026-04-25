enum MessageType { text, image }
enum MessageStatus { normal, deleted, recalled }

class ReadReceipt {
  final String userId;
  final String userName;
  final DateTime readAt;

  const ReadReceipt({
    required this.userId,
    required this.userName,
    required this.readAt,
  });
}

class MessageModel {
  final String id;
  final String content;
  final bool isMine;
  final DateTime time;
  final MessageType type;
  final MessageStatus status;
  final bool isEdited;
  final List<ReadReceipt> readBy; // Danh sách người đã xem

  const MessageModel({
    required this.id,
    required this.content,
    required this.isMine,
    required this.time,
    this.type = MessageType.text,
    this.status = MessageStatus.normal,
    this.isEdited = false,
    this.readBy = const [],
  });

  MessageModel copyWith({
    String? content,
    MessageStatus? status,
    bool? isEdited,
    List<ReadReceipt>? readBy,
  }) {
    return MessageModel(
      id: id,
      content: content ?? this.content,
      isMine: isMine,
      time: time,
      type: type,
      status: status ?? this.status,
      isEdited: isEdited ?? this.isEdited,
      readBy: readBy ?? this.readBy,
    );
  }

  // Kiểm tra tin nhắn đã được xem chưa
  bool get isRead => readBy.isNotEmpty;
  
  // Lấy thời gian xem gần nhất
  DateTime? get lastReadAt => readBy.isNotEmpty 
      ? readBy.map((r) => r.readAt).reduce((a, b) => a.isAfter(b) ? a : b)
      : null;
}
