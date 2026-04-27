import 'package:flutter/material.dart';
import '../widgets/post_card.dart';
import '../widgets/story_input.dart';
import 'notification_screen.dart';
import '../../../features/post/models/post_model.dart';
import '../../../features/post/screens/create_post_screen.dart';
import '../../../core/services/post_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/navigation_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  bool _isSearching = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  List<PostData> _posts = [];
  bool _isLoading = true;
  String? _error;

  // ScrollController để scroll đến bài viết cụ thể
  final ScrollController _scrollController = ScrollController();
  // GlobalKey cho từng PostCard để tính vị trí
  final Map<String, GlobalKey> _postKeys = {};

  // Track avatar để rebuild StoryInput khi avatar thay đổi
  String? _cachedAvatar;

  @override
  void initState() {
    super.initState();
    _loadPosts();
    _cachedAvatar = AuthService.currentUser?['avatarUrl'] as String?;
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.toLowerCase());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Kiểm tra nếu avatar thay đổi → rebuild
    final newAvatar = AuthService.currentUser?['avatarUrl'] as String?;
    if (newAvatar != _cachedAvatar) {
      _cachedAvatar = newAvatar;
      if (mounted) setState(() {});
    }
    // Scroll đến bài viết nếu có pending
    _checkPendingScroll();
  }

  void _checkPendingScroll() {
    final postId = NavigationService.pendingScrollToPostId;
    if (postId == null) return;
    NavigationService.pendingScrollToPostId = null;
    Future.delayed(const Duration(milliseconds: 500), () {
      scrollToPost(postId);
    });
  }

  /// Public method — được gọi từ MainScreen sau khi navigate về tab Home
  void scrollToPost(String postId) {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index != -1) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToIndex(postId, index));
    } else {
      _waitAndScroll(postId, retries: 15);
    }
  }

  void _waitAndScroll(String postId, {int retries = 15}) {
    if (!mounted || retries <= 0) return;
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index != -1) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToIndex(postId, index));
      return;
    }
    Future.delayed(const Duration(milliseconds: 300), () {
      _waitAndScroll(postId, retries: retries - 1);
    });
  }

  Future<void> _scrollToIndex(String postId, int index) async {
    if (!mounted || !_scrollController.hasClients) return;

    // Thử ensureVisible nếu widget đã trong viewport
    final key = _postKeys[postId];
    if (key?.currentContext != null) {
      await Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        alignment: 0.0,
      );
      return;
    }

    // Widget chưa render — scroll từng bước nhỏ để force ListView render item đó
    final maxExtent = _scrollController.position.maxScrollExtent;
    const step = 500.0;
    double current = _scrollController.offset;

    while (mounted && _scrollController.hasClients) {
      final k = _postKeys[postId];
      if (k?.currentContext != null) {
        await Scrollable.ensureVisible(
          k!.currentContext!,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
          alignment: 0.0,
        );
        return;
      }
      if (current >= maxExtent) break;
      current = (current + step).clamp(0.0, maxExtent);
      await _scrollController.animateTo(
        current,
        duration: const Duration(milliseconds: 120),
        curve: Curves.linear,
      );
    }

    // Lần cuối thử ensureVisible
    final k = _postKeys[postId];
    if (k?.currentContext != null) {
      Scrollable.ensureVisible(
        k!.currentContext!,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
        alignment: 0.0,
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ── Load posts từ API ────────────────────────────────────────────────────────
  Future<void> _loadPosts() async {
    try {
      setState(() { _isLoading = true; _error = null; });
      final data = await PostService.getPosts();
      setState(() {
        _posts = data.map((p) => _mapPost(p)).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  String _audienceLabel(String? value) {
    switch (value) {
      case 'toan_khach_san': return 'Toàn khách sạn';
      case 'bo_phan': return 'Bộ phận';
      case 'chi_minh_toi': return 'Chỉ mình tôi';
      default: return value ?? 'Toàn khách sạn';
    }
  }

  PostData _mapPost(Map<String, dynamic> p) {
    final author = p['author'] as Map<String, dynamic>? ?? {};
    final authorId = author['_id'] as String? ?? '';
    final name = author['name'] as String? ?? '';
    final initials = name.isNotEmpty
        ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
        : '?';

    // Map bài gốc nếu có chia sẻ — luôn lấy bài gốc thực sự (không phải bài share)
    PostData? sharedPost;
    final sharedFrom = p['sharedFrom'];
    if (sharedFrom != null && sharedFrom is Map<String, dynamic>) {
      sharedPost = _mapPost(sharedFrom);
    }

    return PostData(
      id: p['_id'] as String?,
      authorId: authorId,
      authorName: name,
      authorInitials: initials,
      avatarColorValue: 0xFF1565C0,
      authorAvatarUrl: author['avatarUrl'] as String?,
      badge: _audienceLabel(p['audience'] as String?),
      badgeColorValue: 0xFF1976D2,
      role: author['jobTitle'] as String? ?? '',
      timeAgo: _timeAgo(p['createdAt'] as String?),
      content: p['content'] as String? ?? '',
      likes: (p['likeCount'] as num?)?.toInt() ?? 0,
      comments: (p['commentCount'] as num?)?.toInt() ?? 0,
      shares: (p['shareCount'] as num?)?.toInt() ?? 0,
      emotion: p['emotion'] as String?,
      audience: p['audience'] as String?,
      imagePath: p['imagePath'] as String?,
      sharedPost: sharedPost,
      isLikedByMe: p['isLikedByMe'] as bool? ?? false,
    );
  }

  String _timeAgo(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    return '${diff.inDays} ngày trước';
  }

  List<PostData> get _filteredPosts {
    if (_searchQuery.isEmpty) return _posts;
    return _posts.where((post) {
      return post.content.toLowerCase().contains(_searchQuery) ||
          post.authorName.toLowerCase().contains(_searchQuery);
    }).toList();
  }

  Future<void> _openCreatePost() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CreatePostScreen()),
    );
    if (result == true) {
      await _loadPosts();
      if (mounted) _showToast('Đăng bài thành công');
    }
  }

  Future<void> _openEditPost(PostData post) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => CreatePostScreen(editPost: post)),
    );
    if (result == true) {
      await _loadPosts();
      if (mounted) _showToast('Chỉnh sửa thành công');
    }
  }

  Future<void> _deletePost(PostData post) async {
    final confirmed = await _showConfirmDialog(
      icon: Icons.warning_amber_rounded,
      iconBgColor: const Color(0xFFFFCDD2),
      iconColor: const Color(0xFFD32F2F),
      title: 'Xác nhận xóa?',
      message: 'Bạn có chắc chắn muốn xóa bài viết này không? Hành động này không thể hoàn tác.',
      confirmLabel: 'Xóa',
      confirmColor: const Color(0xFFD32F2F),
    );
    if (confirmed && post.id != null) {
      try {
        await PostService.deletePost(post.id!);
        await _loadPosts();
        if (mounted) _showToast('Xóa bài viết thành công');
      } catch (e) {
        if (mounted) _showToast('Lỗi: $e');
      }
    }
  }

  Future<bool> _showConfirmDialog({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String message,
    required String confirmLabel,
    required Color confirmColor,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56, 
                    height: 56,
                    decoration: BoxDecoration(
                      color: iconBgColor, 
                      shape: BoxShape.circle
                    ),
                    child: Icon(icon, color: iconColor, size: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold, 
                            fontSize: 20,
                            color: Color(0xFF212121),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          message, 
                          style: const TextStyle(
                            color: Color(0xFF757575), 
                            fontSize: 14, 
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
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
                        backgroundColor: confirmColor,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        confirmLabel, 
                        style: const TextStyle(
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
    return result ?? false;
  }

  void _showToast(String message) {
    final overlay = Overlay.of(context);
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        top: 60, left: 24, right: 24,
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 12, offset: const Offset(0, 4))],
                border: Border.all(color: const Color(0xFFB9F6CA)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircleAvatar(backgroundColor: Color(0xFF66BB6A), radius: 12,
                      child: Icon(Icons.check, color: Colors.white, size: 14)),
                  const SizedBox(width: 10),
                  Text(message, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  const SizedBox(width: 10),
                  const Icon(Icons.close, size: 16, color: Colors.grey),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    if (_isSearching) {
      return AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => setState(() { _isSearching = false; _searchController.clear(); }),
        ),
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Tìm kiếm bài viết trên FourPoints',
            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 15),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
            filled: true, fillColor: Colors.grey[100],
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
        ),
      );
    }
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 1,
      titleSpacing: 16,
      title: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: const Color(0xFF1565C0), borderRadius: BorderRadius.circular(8)),
            alignment: Alignment.center,
            child: const Text('FP', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
          ),
          const SizedBox(width: 10),
          const Text('FourPoint Hotel',
              style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 17)),
        ],
      ),
      actions: [
        IconButton(icon: const Icon(Icons.search, color: Colors.black87, size: 26),
            onPressed: () => setState(() => _isSearching = true)),
        IconButton(
          icon: const Icon(Icons.notifications_outlined, color: Colors.black87, size: 26),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationScreen())),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_off, size: 56, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text('Không thể kết nối server', style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _loadPosts, child: const Text('Thử lại')),
          ],
        ),
      );
    }

    final posts = _filteredPosts;
    return RefreshIndicator(
      onRefresh: _loadPosts,
      child: ListView(
        controller: _scrollController,
        children: [
          if (!_isSearching) StoryInput(key: ValueKey(AuthService.currentUser?['avatarUrl']), onTap: _openCreatePost),
          if (posts.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 60),
              child: Column(
                children: [
                  Icon(Icons.article_outlined, size: 56, color: Colors.grey[400]),
                  const SizedBox(height: 12),
                  Text(
                    _searchQuery.isNotEmpty
                        ? 'Không tìm thấy kết quả cho "$_searchQuery"'
                        : 'Chưa có bài viết nào',
                    style: TextStyle(color: Colors.grey[500], fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            ...posts.map((post) {
              final key = _postKeys.putIfAbsent(post.id ?? '', () => GlobalKey());
              return PostCard(
                key: key,
                post: post,
                onEdit: () => _openEditPost(post),
                onDelete: () => _deletePost(post),
                onReload: _loadPosts,
              );
            }),
        ],
      ),
    );
  }
}
