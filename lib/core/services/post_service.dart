import 'api_client.dart';

class PostService {
  static Future<List<dynamic>> getPosts({String? search}) async {
    final query = search != null && search.isNotEmpty
        ? '?search=${Uri.encodeComponent(search)}'
        : '';
    final res = await ApiClient.get('/posts$query');
    return res['data'] as List;
  }

  static Future<Map<String, dynamic>> createPost({
    required String content,
    String? emotion,
    String audience = 'toan_khach_san',
    List<String> taggedUsers = const [],
    String? imagePath,
    String? sharedFrom,
  }) async {
    final res = await ApiClient.post('/posts', {
      'content': content,
      if (emotion != null) 'emotion': emotion,
      'audience': audience,
      'taggedUsers': taggedUsers,
      if (imagePath != null) 'imagePath': imagePath,
      if (sharedFrom != null) 'sharedFrom': sharedFrom,
    });
    return res['data'];
  }

  static Future<Map<String, dynamic>> updatePost(
      String id, Map<String, dynamic> data) async {
    final res = await ApiClient.patch('/posts/$id', data);
    return res['data'];
  }

  static Future<void> deletePost(String id) async {
    await ApiClient.delete('/posts/$id');
  }

  static Future<Map<String, dynamic>> toggleLike(String id) async {
    final res = await ApiClient.post('/posts/$id/like', {});
    return res;
  }

  static Future<Map<String, dynamic>> getPostById(String id) async {
    final res = await ApiClient.get('/posts/$id');
    return res['data'] as Map<String, dynamic>;
  }

  static Future<List<dynamic>> getPostLikes(String id) async {
    final res = await ApiClient.get('/posts/$id/likes');
    return res['data'] as List;
  }

  static Future<List<dynamic>> getComments(String postId) async {
    final res = await ApiClient.get('/posts/$postId/comments');
    return res['data'] as List;
  }

  static Future<Map<String, dynamic>> createComment(
      String postId, String content,
      {String? parentComment, String? imagePath}) async {
    
    // Nếu imagePath là URL (đã upload lên Cloudinary), gửi JSON
    if (imagePath != null && imagePath.startsWith('http')) {
      final res = await ApiClient.post('/posts/$postId/comments', {
        'content': content,
        'imagePath': imagePath,
        if (parentComment != null) 'parentComment': parentComment,
      });
      return res['data'];
    }
    
    // Nếu imagePath là file path local, gửi multipart
    if (imagePath != null) {
      final fields = <String, String>{
        if (content.isNotEmpty) 'content': content,
        if (parentComment != null) 'parentComment': parentComment,
      };
      final res = await ApiClient.multipartPost(
        '/posts/$postId/comments',
        fields: fields,
        filePath: imagePath,
        fileField: 'image',
      );
      return res['data'];
    }
    
    // Gửi JSON bình thường khi chỉ có text
    final res = await ApiClient.post('/posts/$postId/comments', {
      'content': content,
      if (parentComment != null) 'parentComment': parentComment,
    });
    return res['data'];
  }

  static Future<void> deleteComment(String postId, String commentId) async {
    await ApiClient.delete('/posts/$postId/comments/$commentId');
  }

  static Future<Map<String, dynamic>> toggleCommentLike(
      String postId, String commentId) async {
    final res = await ApiClient.post(
        '/posts/$postId/comments/$commentId/like', {});
    return res;
  }

  static Future<List<dynamic>> getCommentLikes(
      String postId, String commentId) async {
    final res = await ApiClient.get('/posts/$postId/comments/$commentId/likes');
    return res['data'] as List;
  }
}
