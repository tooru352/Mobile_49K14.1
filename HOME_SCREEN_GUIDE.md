# Giải thích chi tiết `home_screen.dart`

File: `lib/features/home/screens/home_screen.dart`

---

## Các file được import vào

| Import | Từ file |
|--------|---------|
| `PostCard` | `lib/features/home/widgets/post_card.dart` |
| `StoryInput` | `lib/features/home/widgets/story_input.dart` |
| `NotificationScreen` | `lib/features/home/screens/notification_screen.dart` |
| `PostData` | `lib/features/post/models/post_model.dart` (export qua post_card.dart) |
| `CreatePostScreen` | `lib/features/post/screens/create_post_screen.dart` |
| `PostService` | `lib/core/services/post_service.dart` |
| `AuthService` | `lib/core/services/auth_service.dart` |
| `NavigationService` | `lib/core/services/navigation_service.dart` |

---

## Biến state

```dart
bool _isSearching          // đang ở chế độ tìm kiếm hay không
String _searchQuery        // từ khóa tìm kiếm hiện tại
TextEditingController _searchController  // controller cho TextField tìm kiếm

List<PostData> _posts      // danh sách bài đăng đã load từ API
bool _isLoading            // đang gọi API hay không
String? _error             // thông báo lỗi nếu API thất bại

ScrollController _scrollController     // điều khiển scroll ListView
Map<String, GlobalKey> _postKeys       // map postId → GlobalKey để scroll đến đúng bài
String? _cachedAvatar                  // cache URL avatar để detect thay đổi
```

---

## `_loadPosts()` — Gọi API lấy danh sách bài đăng

```dart
Future<void> _loadPosts() async {
```
- `Future<void>`: hàm bất đồng bộ, không trả về giá trị
- `async`: cho phép dùng `await` bên trong

```dart
  try {
    setState(() { _isLoading = true; _error = null; });
```
- `setState()`: báo Flutter vẽ lại UI
- `_isLoading = true`: `build()` sẽ hiển thị vòng xoay loading
- `_error = null`: xóa thông báo lỗi cũ nếu có

```dart
    final data = await PostService.getPosts();
```
- `PostService.getPosts()` → từ `lib/core/services/post_service.dart`
- Gọi `GET /api/posts` → trả về `List<dynamic>` (mảng JSON từ server)
- `await`: chờ API trả về xong mới chạy tiếp

```dart
    setState(() {
      _posts = data.map((p) => _mapPost(p)).toList();
      _isLoading = false;
    });
```
- `data.map()`: duyệt từng phần tử JSON trong mảng
- `_mapPost(p)`: chuyển mỗi `Map<String,dynamic>` thành `PostData` object
- `.toList()`: chuyển `Iterable` thành `List`
- `_isLoading = false`: tắt loading, `build()` hiển thị danh sách bài

```dart
  } catch (e) {
    setState(() { _error = e.toString(); _isLoading = false; });
  }
```
- Nếu API lỗi (mất mạng, server down...) → lưu thông báo lỗi
- `build()` sẽ hiển thị màn hình lỗi với nút "Thử lại"

---

## `_audienceLabel()` — Chuyển mã thành nhãn hiển thị

```dart
String _audienceLabel(String? value) {
  switch (value) {
    case 'toan_khach_san': return 'Toàn khách sạn';
    case 'bo_phan':        return 'Bộ phận';
    case 'chi_minh_toi':   return 'Chỉ mình tôi';
    default: return value ?? 'Toàn khách sạn';
  }
}
```
- Nhận giá trị lưu trong MongoDB (`'toan_khach_san'`)
- Trả về chuỗi tiếng Việt để hiển thị trên badge (`'Toàn khách sạn'`)
- `?? 'Toàn khách sạn'`: nếu `value` là null → dùng giá trị mặc định

---

## `_mapPost()` — Chuyển JSON thành PostData object

Hàm này nhận 1 bài đăng dạng JSON từ API và chuyển thành `PostData` object.
`PostData` → từ `lib/features/post/models/post_model.dart`

```dart
PostData _mapPost(Map<String, dynamic> p) {
```
- `p` là 1 bài đăng dạng JSON: `{ _id, author, content, likes, imagePath... }`

```dart
  final author = p['author'] as Map<String, dynamic>? ?? {};
```
- `p['author']` là object lồng nhau: `{ _id, name, avatarUrl, jobTitle }`
- `?? {}`: nếu null thì dùng map rỗng, tránh crash

```dart
  final authorId = author['_id'] as String? ?? '';
```
- ID tác giả, dùng để kiểm tra "bài này có phải của mình không" trong `PostCard`

```dart
  final name = author['name'] as String? ?? '';
```
- Tên đầy đủ tác giả: `"Đoàn Xuân Toàn"`

```dart
  final initials = name.isNotEmpty
      ? name.trim().split(' ').map((w) => w[0]).take(2).join().toUpperCase()
      : '?';
```
- Tạo chữ cái đầu từ tên để làm avatar fallback
- `"Đoàn Xuân Toàn"` → `split(' ')` → `['Đoàn','Xuân','Toàn']`
- `.map((w) => w[0])` → `['Đ','X','T']`
- `.take(2)` → `['Đ','X']`
- `.join().toUpperCase()` → `"ĐX"`

```dart
  PostData? sharedPost;
  final sharedFrom = p['sharedFrom'];
  if (sharedFrom != null && sharedFrom is Map<String, dynamic>) {
    sharedPost = _mapPost(sharedFrom);
  }
```
- Nếu bài này là bài share → gọi đệ quy `_mapPost()` cho bài gốc
- Kết quả: `PostData` lồng trong `PostData`

```dart
  return PostData(
    id: p['_id'] as String?,
    // MongoDB ID, dùng để gọi API update/delete/like

    authorId: authorId,
    // Dùng trong PostCard để kiểm tra isOwner → hiện/ẩn nút sửa/xóa

    authorName: name,
    authorInitials: initials,

    avatarColorValue: 0xFF1565C0,
    // Màu nền avatar fallback (xanh dương), hardcode

    authorAvatarUrl: author['avatarUrl'] as String?,
    // URL ảnh avatar từ Cloudinary hoặc URL bên ngoài

    badge: _audienceLabel(p['audience'] as String?),
    // Gọi _audienceLabel() → "Toàn khách sạn"

    badgeColorValue: 0xFF1976D2,
    // Màu badge, hardcode

    role: author['jobTitle'] as String? ?? '',
    // Chức vụ: "Nhân viên", "Quản lý"... từ field jobTitle trong User model

    timeAgo: _timeAgo(p['createdAt'] as String?),
    // Gọi _timeAgo() → "5 phút trước"
    // p['createdAt'] là ISO string từ MongoDB timestamps

    content: p['content'] as String? ?? '',

    likes: (p['likeCount'] as num?)?.toInt() ?? 0,
    // likeCount là virtual field trong Post.js (tính từ độ dài mảng likes)
    // num? → có thể là int hoặc double từ JSON → .toInt() để chắc chắn là int

    comments: (p['commentCount'] as num?)?.toInt() ?? 0,
    // commentCount lưu trực tiếp trong DB, tăng mỗi khi có comment mới

    shares: (p['shareCount'] as num?)?.toInt() ?? 0,

    emotion: p['emotion'] as String?,
    // "Vui vẻ", "Buồn"... hoặc null nếu không chọn cảm xúc

    audience: p['audience'] as String?,
    // Giữ nguyên giá trị gốc 'toan_khach_san' để dùng trong CreatePostScreen

    imagePath: p['imagePath'] as String?,
    // URL Cloudinary của ảnh/video, null nếu không có

    sharedPost: sharedPost,
    // PostData lồng nhau nếu là bài share, null nếu không

    isLikedByMe: p['isLikedByMe'] as bool? ?? false,
    // Backend tính sẵn: likes.some(id => id === currentUserId)
    // Dùng để hiển thị "Thích" hay "Đã thích" ngay khi load
  );
}
```

---

## `_timeAgo()` — Tính thời gian tương đối

```dart
String _timeAgo(String? iso) {
  if (iso == null) return '';
  // Không có createdAt → trả về chuỗi rỗng

  final dt = DateTime.tryParse(iso);
  // iso: "2026-05-06T10:30:00.000Z" → DateTime object
  // tryParse → trả về null nếu chuỗi không hợp lệ (không crash)

  if (dt == null) return '';

  final diff = DateTime.now().difference(dt);
  // Tính khoảng cách từ lúc đăng đến hiện tại

  if (diff.inMinutes < 1)  return 'Vừa xong';
  if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
  if (diff.inHours < 24)   return '${diff.inHours} giờ trước';
  return '${diff.inDays} ngày trước';
}
```

---

## `_filteredPosts` — Lọc bài theo từ khóa tìm kiếm

```dart
List<PostData> get _filteredPosts {
```
- `get`: đây là getter, dùng như property: `_filteredPosts` (không có dấu `()`)
- Tự động tính lại mỗi khi `_searchQuery` hoặc `_posts` thay đổi

```dart
  if (_searchQuery.isEmpty) return _posts;
  // Không có từ khóa → trả về toàn bộ danh sách gốc

  return _posts.where((post) {
    return post.content.toLowerCase().contains(_searchQuery) ||
        post.authorName.toLowerCase().contains(_searchQuery);
    // Tìm trong nội dung bài HOẶC tên tác giả
    // .toLowerCase() → tìm không phân biệt hoa thường
  }).toList();
}
```

---

## `_openCreatePost()` — Mở màn hình tạo bài

```dart
Future<void> _openCreatePost() async {
  final result = await Navigator.push<bool>(
  // Navigator.push → mở màn hình mới, chờ kết quả trả về
  // <bool> → màn hình mới sẽ trả về true/false khi đóng

    context,
    MaterialPageRoute(builder: (_) => const CreatePostScreen()),
    // CreatePostScreen → lib/features/post/screens/create_post_screen.dart
  );

  if (result == true) {
  // CreatePostScreen gọi Navigator.pop(context, true) khi đăng thành công

    await _loadPosts();
    // Reload lại feed để hiển thị bài mới vừa đăng

    if (mounted) _showToast('Đăng bài thành công');
    // mounted → kiểm tra widget còn tồn tại không (tránh crash nếu đã dispose)
  }
}
```

---

## `_openEditPost()` — Mở màn hình chỉnh sửa bài

```dart
Future<void> _openEditPost(PostData post) async {
  final result = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (_) => CreatePostScreen(editPost: post)),
    // Truyền post vào CreatePostScreen qua param editPost
    // CreatePostScreen kiểm tra editPost != null → chế độ chỉnh sửa
  );

  if (result == true) {
    await _loadPosts();
    if (mounted) _showToast('Chỉnh sửa thành công');
  }
}
```

---

## `_deletePost()` — Xóa bài đăng

```dart
Future<void> _deletePost(PostData post) async {
  final confirmed = await _showConfirmDialog(...);
  // Hiển thị dialog xác nhận, chờ user chọn Xóa hoặc Hủy

  if (confirmed && post.id != null) {
  // Chỉ xóa nếu user xác nhận VÀ bài có ID

    try {
      await PostService.deletePost(post.id!);
      // PostService.deletePost() → lib/core/services/post_service.dart
      // Gọi DELETE /api/posts/:id → backend set isDeleted = true (soft delete)

      await _loadPosts();
      // Reload feed, bài đã xóa sẽ không còn xuất hiện

      if (mounted) _showToast('Xóa bài viết thành công');
    } catch (e) {
      if (mounted) _showToast('Lỗi: $e');
    }
  }
}
```

---

## `_showConfirmDialog()` — Dialog xác nhận

```dart
Future<bool> _showConfirmDialog({
  required IconData icon,
  required Color iconBgColor,
  required Color iconColor,
  required String title,
  required String message,
  required String confirmLabel,
  required Color confirmColor,
}) async {
```
- Nhận các tham số để tùy chỉnh giao diện dialog (icon, màu, tiêu đề, nội dung)
- Dùng chung cho cả xóa bài và chỉnh sửa bài

```dart
  final result = await showDialog<bool>(
  // showDialog → Flutter built-in, hiển thị popup đè lên màn hình
  // <bool> → dialog trả về true (xác nhận) hoặc false (hủy)

    context: context,
    builder: (_) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      // Bo góc 20px cho dialog

      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          // min → Column chỉ cao bằng nội dung, không chiếm toàn màn hình

          children: [
            Row([
              Container(icon tròn 56x56),     // icon cảnh báo/xác nhận
              Column([Text(title), Text(message)]),  // tiêu đề + nội dung
            ]),
            Row([
              OutlinedButton('Hủy',
                onPressed: () => Navigator.pop(context, false)),
                // pop với false → result = false → không thực hiện

              ElevatedButton(confirmLabel,
                onPressed: () => Navigator.pop(context, true)),
                // pop với true → result = true → tiến hành thực hiện
            ]),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
  // ?? false → nếu user nhấn ra ngoài dialog (dismiss) → coi như hủy
}
```

---

## `_showToast()` — Thông báo nổi tạm thời

```dart
void _showToast(String message) {
  final overlay = Overlay.of(context);
  // Overlay → lớp widget đặc biệt của Flutter, nằm trên tất cả widget khác
  // Dùng để hiển thị nội dung đè lên màn hình mà không cần Scaffold

  final entry = OverlayEntry(
  // OverlayEntry → 1 widget được chèn vào Overlay

    builder: (_) => Positioned(
      top: 60, left: 24, right: 24,
      // Đặt cố định ở vị trí top:60, cách lề trái/phải 24px

      child: Center(
        child: Material(
          color: Colors.transparent,
          // Material trong suốt để không che nền

          child: Container(
            // Hộp trắng bo tròn, có shadow và viền xanh lá
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [...],
              border: Border.all(color: Color(0xFFB9F6CA)), // viền xanh lá nhạt
            ),
            child: Row([
              CircleAvatar(icon check xanh, radius: 12),  // icon ✓
              Text(message),                               // nội dung thông báo
              Icon(Icons.close),                           // icon X (trang trí)
            ]),
          ),
        ),
      ),
    ),
  );

  overlay.insert(entry);
  // Chèn toast vào Overlay → hiển thị ngay lập tức

  Future.delayed(Duration(seconds: 2), entry.remove);
  // Sau 2 giây → tự động xóa toast khỏi Overlay
}
```

---

## `build()` — Vẽ UI chính

```dart
@override
Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: Color(0xFFF0F2F5), // nền xám nhạt
    appBar: _buildAppBar(),  // gọi hàm bên dưới
    body: _buildBody(),      // gọi hàm bên dưới
  );
}
```
- `@override`: ghi đè method có sẵn của Flutter
- Flutter tự gọi `build()` mỗi khi `setState()` được gọi

---

## `_buildAppBar()` — Thanh tiêu đề

```dart
PreferredSizeWidget _buildAppBar() {
  if (_isSearching) {
  // Đang tìm kiếm → hiển thị AppBar có TextField

    return AppBar(
      leading: IconButton(
        icon: Icon(arrow_back),
        onPressed: () => setState(() {
          _isSearching = false;
          _searchController.clear();
          // Tắt chế độ search, xóa từ khóa
        }),
      ),
      title: TextField(
        controller: _searchController,
        // _searchController.addListener() trong initState
        // → mỗi khi gõ → setState(_searchQuery) → _filteredPosts tự lọc lại
        autofocus: true, // tự focus bàn phím khi mở
      ),
    );
  }

  // Bình thường → AppBar logo + tên + icon search + icon notification
  return AppBar(
    title: Row([
      Container(logo FP, 36x36, bo góc 8),
      Text('FourPoint Hotel'),
    ]),
    actions: [
      IconButton(
        icon: Icon(search),
        onPressed: () => setState(() => _isSearching = true),
        // Bật chế độ search
      ),
      IconButton(
        icon: Icon(notifications_outlined),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => NotificationScreen()),
          // NotificationScreen → lib/features/home/screens/notification_screen.dart
        ),
      ),
    ],
  );
}
```

---

## `_buildBody()` — Nội dung chính

```dart
Widget _buildBody() {
  if (_isLoading) {
    return Center(child: CircularProgressIndicator());
    // Đang load API → hiển thị vòng xoay ở giữa màn hình
  }

  if (_error != null) {
    return Center(child: Column([
      Icon(wifi_off, size: 56),           // icon mất mạng
      Text('Không thể kết nối server'),
      ElevatedButton(
        onPressed: _loadPosts,            // nút thử lại → gọi lại API
        child: Text('Thử lại'),
      ),
    ]));
  }

  final posts = _filteredPosts;
  // Gọi getter _filteredPosts → lọc theo _searchQuery

  return RefreshIndicator(
    onRefresh: _loadPosts,
    // Kéo xuống để refresh → gọi lại _loadPosts()

    child: ListView(
      controller: _scrollController,
      // _scrollController → dùng để scroll đến bài cụ thể (từ notification)

      children: [
        if (!_isSearching)
          StoryInput(
            key: ValueKey(AuthService.currentUser?['avatarUrl']),
            // ValueKey → khi avatarUrl thay đổi → Flutter tạo lại StoryInput
            // AuthService → lib/core/services/auth_service.dart
            // currentUser → Map user đang đăng nhập

            onTap: _openCreatePost,
            // Tap vào ô "Bạn đang nghĩ gì?" → mở CreatePostScreen
          ),

        if (posts.isEmpty)
          Text('Chưa có bài viết nào'),
          // Hiển thị khi không có bài nào (hoặc không tìm thấy kết quả)

        ...posts.map((post) {
        // ... (spread operator) → trải các widget vào children của ListView

          final key = _postKeys.putIfAbsent(post.id ?? '', () => GlobalKey());
          // _postKeys là Map<String, GlobalKey>
          // putIfAbsent → nếu chưa có key cho postId này → tạo GlobalKey mới
          // GlobalKey → dùng để tìm vị trí widget trên màn hình khi scroll

          return PostCard(
          // PostCard → lib/features/home/widgets/post_card.dart

            key: key,
            // GlobalKey để scroll đến đúng bài khi nhấn notification

            post: post,
            // Dữ liệu PostData truyền vào PostCard để hiển thị

            onEdit: () => _openEditPost(post),
            // Callback khi user nhấn "Chỉnh sửa" trong menu 3 chấm của PostCard

            onDelete: () => _deletePost(post),
            // Callback khi user nhấn "Xóa" trong menu 3 chấm của PostCard

            onReload: _loadPosts,
            // Callback sau khi share hoặc comment → reload feed
          );
        }),
      ],
    ),
  );
}
```

---

## Luồng hoạt động tổng thể

```
App khởi động
      │
      ▼
initState()
  ├── _loadPosts()          → GET /api/posts → _posts = [PostData...]
  ├── cache avatar
  └── listen searchController

      │
      ▼
build() → Scaffold
  ├── _buildAppBar()        → logo + search + notification
  └── _buildBody()
        ├── _isLoading=true → CircularProgressIndicator
        ├── _error!=null    → màn hình lỗi + nút thử lại
        └── loaded          → RefreshIndicator > ListView
              ├── StoryInput (ô tạo bài)
              └── PostCard x N (danh sách bài)
                    ├── onEdit   → _openEditPost() → CreatePostScreen(editPost)
                    ├── onDelete → _deletePost()   → dialog → PostService.deletePost()
                    └── onReload → _loadPosts()

Kéo xuống refresh
      │
      ▼
RefreshIndicator.onRefresh → _loadPosts()

Gõ tìm kiếm
      │
      ▼
_searchController listener → setState(_searchQuery)
      │
      ▼
build() → _filteredPosts lọc lại → ListView rebuild

Nhấn notification về bài đăng
      │
      ▼
NavigationService.pendingScrollToPostId = postId
      │
      ▼
didChangeDependencies() → _checkPendingScroll()
      │
      ▼
scrollToPost(postId) → Scrollable.ensureVisible(GlobalKey)
```
