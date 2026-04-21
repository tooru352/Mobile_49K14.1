class CommentModel {
  final String id;
  final String authorName;
  final String authorInitials;
  final int avatarColorValue;
  String content;
  final String timeAgo;
  final String? createdAt; // ISO string để tính thời gian thực
  final bool isOwner;
  final bool isPostOwner;
  int likes;
  bool liked;
  final List<CommentModel> replies;

  CommentModel({
    required this.id,
    required this.authorName,
    required this.authorInitials,
    required this.avatarColorValue,
    required this.content,
    required this.timeAgo,
    this.createdAt,
    this.isOwner = false,
    this.isPostOwner = false,
    this.likes = 0,
    this.liked = false,
    List<CommentModel>? replies,
  }) : replies = replies ?? [];
}
