class PostData {
  final String? id;
  final String? authorId;
  final String authorName;
  final String authorInitials;
  final int avatarColorValue;
  final String? authorAvatarUrl; // avatar thật từ API
  final String? badge;
  final int? badgeColorValue;
  final String role;
  final String timeAgo;
  final String content;
  final int likes;
  final int comments;
  final int shares;
  final String? emotion;
  final List<String> taggedUsers;
  final String? imagePath;
  final String? audience;
  final PostData? sharedPost;
  final bool isLikedByMe;

  const PostData({
    this.id,
    this.authorId,
    required this.authorName,
    required this.authorInitials,
    required this.avatarColorValue,
    this.authorAvatarUrl,
    this.badge,
    this.badgeColorValue,
    required this.role,
    required this.timeAgo,
    required this.content,
    this.likes = 0,
    this.comments = 0,
    this.shares = 0,
    this.emotion,
    this.taggedUsers = const [],
    this.imagePath,
    this.audience,
    this.sharedPost,
    this.isLikedByMe = false,
  });
}
