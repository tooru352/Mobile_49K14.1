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

class MessageModel {
  final String id;
  final String content;
  final bool isMine;
  final DateTime time;
  final MessageType type;
  final MessageStatus status;
  final bool isEdited;
  final PostShareData? postShareData;

  const MessageModel({
    required this.id,
    required this.content,
    required this.isMine,
    required this.time,
    this.type = MessageType.text,
    this.status = MessageStatus.normal,
    this.isEdited = false,
    this.postShareData,
  });

  MessageModel copyWith({
    String? content,
    MessageStatus? status,
    bool? isEdited,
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
    );
  }
}
