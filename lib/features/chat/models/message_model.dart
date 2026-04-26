enum MessageType { text, image, postShare }
enum MessageStatus { normal, deleted, recalled }

class PostShareData {
  final String? postId;
  final String content;
  final String authorName;
  final String? authorAvatar;
  final String? imagePath;

  const PostShareData({
    this.postId,
    required this.content,
    required this.authorName,
    this.authorAvatar,
    this.imagePath,
  });

  factory PostShareData.fromMap(Map<String, dynamic> m) {
    return PostShareData(
      postId: m['postId'] as String?,
      content: m['content'] as String? ?? '',
      authorName: m['authorName'] as String? ?? '',
      authorAvatar: m['authorAvatar'] as String?,
      imagePath: m['imagePath'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    if (postId != null) 'postId': postId,
    'content': content,
    'authorName': authorName,
    if (authorAvatar != null) 'authorAvatar': authorAvatar,
    if (imagePath != null) 'imagePath': imagePath,
  };
}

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
  final PostShareData? postShareData;
  final List<ReadReceipt> readBy; // Danh sách người đã xem

  const MessageModel({
    required this.id,
    required this.content,
    required this.isMine,
    required this.time,
    this.type = MessageType.text,
    this.status = MessageStatus.normal,
    this.isEdited = false,
    this.postShareData,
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
      postShareData: postShareData,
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
