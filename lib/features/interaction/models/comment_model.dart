class CommentModel {
  final String id;
  final String authorName;
  final String authorInitials;
  final int avatarColorValue;
  final String? avatarUrl; // avatar thật từ API
  String content;
  final String timeAgo;
  final String? createdAt;
  final bool isOwner;
  final bool isPostOwner;
  final bool isAdmin;
  int likes;
  bool liked;
  final List<CommentModel> replies;

  CommentModel({
    required this.id,
    required this.authorName,
    required this.authorInitials,
    required this.avatarColorValue,
    this.avatarUrl,
    required this.content,
    required this.timeAgo,
    this.createdAt,
    this.isOwner = false,
    this.isPostOwner = false,
    this.isAdmin = false,
    this.likes = 0,
    this.liked = false,
    List<CommentModel>? replies,
  }) : replies = replies ?? [];
}
