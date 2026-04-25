class ConversationModel {
  final String id;
  final String name;
  final String? avatarUrl;
  final String lastMessage;
  final String time;
  final bool isOnline;
  final bool hasUnread;
  final int unreadCount; // Số lượng tin nhắn chưa đọc
  final bool isGroup;
  final String? otherUserId;
  final String? creatorId; // người tạo conversation

  const ConversationModel({
    required this.id,
    required this.name,
    this.avatarUrl,
    required this.lastMessage,
    required this.time,
    this.isOnline = false,
    this.hasUnread = false,
    this.unreadCount = 0,
    this.isGroup = false,
    this.otherUserId,
    this.creatorId,
  });
}
