import 'package:flutter/material.dart';
import '../../../core/services/post_service.dart';
import '../../../core/services/api_client.dart';

class CommentLikesScreen extends StatefulWidget {
  final String postId;
  final String commentId;
  final int totalLikes;

  const CommentLikesScreen({
    super.key,
    required this.postId,
    required this.commentId,
    required this.totalLikes,
  });

  @override
  State<CommentLikesScreen> createState() => _CommentLikesScreenState();
}

class _CommentLikesScreenState extends State<CommentLikesScreen> {
  List<dynamic> _likers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      setState(() => _isLoading = true);
      final data = await PostService.getCommentLikes(widget.postId, widget.commentId);
      setState(() { _likers = data; _isLoading = false; });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Người đã thích',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            const Icon(Icons.thumb_up, color: Color(0xFF1565C0), size: 20),
            const SizedBox(width: 8),
            Text(
              '${widget.totalLikes} lượt thích',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
          ]),
        ),
        const Divider(height: 1),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _likers.isEmpty
                  ? Center(child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.thumb_up_outlined, size: 48, color: Colors.grey[400]),
                        const SizedBox(height: 12),
                        Text(
                          'Chưa có ai thích bình luận này',
                          style: TextStyle(color: Colors.grey[500]),
                        ),
                      ],
                    ))
                  : ListView.builder(
                      itemCount: _likers.length,
                      itemBuilder: (_, i) {
                        final u = _likers[i] as Map<String, dynamic>;
                        final name = u['name'] as String? ?? '';
                        final initials = name.isNotEmpty
                            ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
                            : '?';
                        final jobTitle = u['jobTitle'] as String? ?? u['department'] as String? ?? '';
                        final avatarUrl = u['avatarUrl'] as String?;
                        final avatarImage = avatarUrl != null
                            ? NetworkImage(ApiClient.resolveUrl(avatarUrl))
                            : null;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFF1565C0),
                            backgroundImage: avatarImage,
                            child: avatarImage == null
                                ? Text(initials,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13))
                                : null,
                          ),
                          title: Text(name,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(jobTitle,
                              style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                        );
                      },
                    ),
        ),
      ]),
    );
  }
}
