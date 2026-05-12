# Vai trò của `lib/features/post/` trong chức năng Thêm/Sửa/Xóa bài đăng

## Cấu trúc package

```
lib/features/post/
├── models/
│   └── post_model.dart          ← Khuôn dữ liệu PostData
├── screens/
│   └── create_post_screen.dart  ← Màn hình tạo và sửa bài
├── widgets/
│   ├── audience_picker.dart     ← Widget chọn phạm vi bài đăng
│   └── emotion_picker.dart      ← Widget chọn cảm xúc
└── services/                    ← Thư mục rỗng (chưa dùng)
```

---

## 1. `post_model.dart` — Khuôn dữ liệu

### Vai trò
Định nghĩa class `PostData` — là "hợp đồng" dữ liệu giữa API response và UI.

`home_screen._mapPost()` dùng nó để đóng gói JSON thô từ server thành object có cấu trúc rõ ràng. Không có nó thì mọi nơi phải dùng `Map<String,dynamic>` thô, dễ nhầm tên field và không có gợi ý code.

### Các field quan trọng

```dart
class PostData {
  final String? id;            // MongoDB ID → dùng để gọi API update/delete
  final String? authorId;      // ID tác giả → kiểm tra isOwner trong PostCard
  final String authorName;     // Tên tác giả → hiển thị trên card
  final String authorInitials; // Chữ cái đầu → avatar fallback
  final String? authorAvatarUrl; // URL ảnh avatar
  final String? badge;         // "Toàn khách sạn" → hiển thị nhãn audience
  final String role;           // Chức vụ tác giả
  final String timeAgo;        // "5 phút trước"
  final String content;        // Nội dung bài
  final int likes;             // Số lượt thích
  final int comments;          // Số bình luận
  final int shares;            // Số lần chia sẻ
  final String? emotion;       // "Vui vẻ", "Buồn"... hoặc null
  final String? imagePath;     // URL ảnh/video trên Cloudinary
  final String? audience;      // 'toan_khach_san' | 'chi_minh_toi'
  final PostData? sharedPost;  // Bài gốc nếu đây là bài share (lồng nhau)
  final bool isLikedByMe;      // User hiện tại đã like chưa
}
```

### Được dùng ở đâu

| File | Cách dùng |
|------|-----------|
| `home_screen.dart` | `_mapPost()` tạo ra `PostData` từ JSON |
| `post_card.dart` | Nhận `PostData` để hiển thị bài |
| `create_post_screen.dart` | Nhận `PostData` qua `editPost` khi sửa bài |
| `share_sheet.dart` | Nhận `PostData` để chia sẻ bài |
| `comment_screen.dart` | Nhận `PostData` để hiển thị bài trong màn hình bình luận |

---

## 2. `create_post_screen.dart` — Màn hình tạo và sửa bài

### Vai trò
File quan trọng nhất trong package, đảm nhận cả 2 chức năng **thêm** và **sửa** bài đăng trong cùng 1 màn hình.

### Phân biệt chế độ tạo mới vs chỉnh sửa

```dart
class CreatePostScreen extends StatefulWidget {
  final PostData? editPost;   // null = tạo mới, có giá trị = chỉnh sửa
  final PostData? sharedPost; // bài gốc khi đang share
  final bool isSharing;       // đang ở chế độ share hay không
}

bool get _isEdit => widget.editPost != null;
// Dùng để:
// - Đổi tiêu đề AppBar: "Tạo bài viết" / "Chỉnh sửa bài viết"
// - Đổi nhãn nút: "Đăng" / "Lưu"
// - Điền sẵn nội dung cũ vào TextField khi sửa
// - Gọi createPost() hoặc updatePost() tương ứng
```

### Luồng THÊM bài mới

```
home_screen._openCreatePost()
    │  Navigator.push(CreatePostScreen())
    ▼
CreatePostScreen (editPost = null)
    │
    ├── User nhập nội dung vào TextField
    ├── User chọn audience qua AudiencePicker
    ├── User chọn cảm xúc qua EmotionPicker (tùy chọn)
    ├── User chọn ảnh/video qua FilePicker (tùy chọn)
    │
    ▼ nhấn "Đăng" → _onSubmit()
    │
    ├── Nếu có file → UploadService.uploadImage() / uploadImageBytes()
    │       │  POST /api/posts/upload-image
    │       └── Nhận uploadedImageUrl từ Cloudinary
    │
    ▼
PostService.createPost(
  content: text,
  emotion: _emotion?.label,
  audience: _audience,
  imagePath: uploadedImageUrl,  // URL Cloudinary hoặc null
)
    │  POST /api/posts
    ▼
Navigator.pop(context, true)
    │
    ▼
home_screen nhận result = true → _loadPosts() → hiển thị bài mới
```

### Luồng SỬA bài

```
home_screen._openEditPost(post)
    │  Navigator.push(CreatePostScreen(editPost: post))
    ▼
CreatePostScreen (editPost = post)
    │
    ├── initState() điền sẵn:
    │   ├── _contentController.text = post.content
    │   ├── _audience = post.audience
    │   ├── _existingImagePath = post.imagePath  ← ảnh cũ
    │   └── _emotion = kEmotions.firstWhere(post.emotion)
    │
    ├── User chỉnh sửa nội dung
    │
    ▼ nhấn "Lưu" → hiện dialog xác nhận → _onSubmit()
    │
    │  Lưu ý: sửa bài KHÔNG upload lại ảnh
    │  Chỉ cập nhật: content, emotion, audience
    │
PostService.updatePost(post.id!, {
  'content': text,
  'emotion': _emotion?.label,
  'audience': _audience,
})
    │  PATCH /api/posts/:id
    ▼
Navigator.pop(context, true)
    │
    ▼
home_screen nhận result = true → _loadPosts() → hiển thị bài đã sửa
```

### Xử lý ảnh/video trong tạo bài

```dart
// Phân biệt môi trường
if (kIsWeb) {
  // Web không có file path → dùng bytes
  _pickedBytes = Uint8List.fromList(file.bytes!);
  _pickedFileName = fileName;
} else {
  // Mobile → dùng File object
  _pickedImage = File(path);
}

// Phân biệt ảnh và video
_isVideo = _isVideoFile(fileName);
// true → hiển thị preview đen với icon camera
// false → hiển thị preview ảnh thực tế

// Upload khi submit
if (kIsWeb && _pickedBytes != null) {
  uploadedImageUrl = await UploadService.uploadImageBytes(_pickedBytes!, filename);
} else if (_pickedImage != null) {
  uploadedImageUrl = await UploadService.uploadImage(_pickedImage!);
}
```

### Dialog xác nhận khi sửa bài

```dart
// Chỉ hiện khi _isEdit = true
final confirmed = await _showConfirmDialog(
  title: 'Xác nhận chỉnh sửa?',
  confirmLabel: 'Lưu',
  confirmColor: Color(0xFF43A047), // xanh lá
);
if (!confirmed) return; // user nhấn Hủy → không làm gì
```

### Toast thành công khi share

```dart
// Khi isSharing = true → không pop ngay mà hiện toast trước
if (widget.isSharing) {
  _showSuccessToast('Đã chia sẻ lên bảng tin');
  // Sau 500ms → pop(true)
} else {
  Navigator.pop(context, true); // tạo/sửa bình thường → pop ngay
}
```

---

## 3. `audience_picker.dart` — Widget chọn phạm vi

### Vai trò
Cho phép user chọn ai được xem bài khi tạo/sửa. Giá trị được gửi lên API trong field `audience`, backend dùng để lọc khi `GET /api/posts`.

### Các lựa chọn

```dart
const kAudienceOptions = [
  AudienceOption(
    value: 'toan_khach_san',  // lưu vào DB
    label: 'Toàn khách sạn', // hiển thị UI
    icon: Icons.public,
    color: Color(0xFF1976D2), // xanh dương
  ),
  AudienceOption(
    value: 'chi_minh_toi',
    label: 'Chỉ mình tôi',
    icon: Icons.lock,
    color: Color(0xFF757575), // xám
  ),
];
```

### Cách hoạt động

```
Hiển thị dạng pill/chip trong CreatePostScreen
    │  tap vào
    ▼
showModalBottomSheet() → danh sách lựa chọn
    │  tap vào 1 option
    ▼
onChanged(opt.value) → setState(_audience = value) trong CreatePostScreen
    │
    ▼
Khi submit → gửi _audience lên API
```

### UI pill

```dart
Container(
  decoration: BoxDecoration(
    color: opt.color.withOpacity(0.12), // nền màu nhạt
    borderRadius: BorderRadius.circular(16), // bo tròn hoàn toàn
  ),
  child: Row([Icon, Text(label), Icon(arrow_drop_down)]),
)
```

---

## 4. `emotion_picker.dart` — Widget chọn cảm xúc

### Vai trò
Cho phép user gắn cảm xúc vào bài. Giá trị được gửi lên API trong field `emotion`, hiển thị lại trên `PostCard` dạng `"😄 Cảm thấy Vui vẻ"`.

### Danh sách cảm xúc

```dart
const List<EmotionOption> kEmotions = [
  EmotionOption('Vui vẻ', '😄'),
  EmotionOption('Hạnh phúc', '😊'),
  EmotionOption('Tuyệt vời', '🤩'),
  EmotionOption('Biết ơn', '🙏'),
  EmotionOption('Tự hào', '😎'),
  EmotionOption('Bực mình', '😤'),
  EmotionOption('Mệt mỏi', '😩'),
  EmotionOption('Lo lắng', '😟'),
  EmotionOption('Buồn', '😢'),
  EmotionOption('Tức giận', '😡'),
];
```

### Cách hoạt động

```
Tap icon 😊 trong toolbar
    │
    ▼
showEmotionPicker(context) → showModalBottomSheet
    │  Hiển thị Wrap layout (tự xuống dòng)
    │  tap vào 1 cảm xúc
    ▼
Navigator.pop(context, e) → trả về EmotionOption được chọn
    │
    ▼
setState(_emotion = e) trong CreatePostScreen
    │
    ▼
Hiển thị tag "😄 Cảm thấy Vui vẻ" bên trên TextField
Khi submit → gửi _emotion.label lên API
```

---

## 5. Quan hệ với `home_screen.dart`

```
home_screen.dart
    │
    ├── _openCreatePost()
    │       │  Navigator.push
    │       └──► CreatePostScreen()
    │                   │ dùng AudiencePicker  (audience_picker.dart)
    │                   │ dùng EmotionPicker   (emotion_picker.dart)
    │                   │ dùng PostData        (post_model.dart)
    │                   │ PostService.createPost()
    │                   └──► pop(true) → _loadPosts()
    │
    ├── _openEditPost(post)
    │       │  Navigator.push
    │       └──► CreatePostScreen(editPost: post)
    │                   │ điền sẵn PostData vào form
    │                   │ PostService.updatePost()
    │                   └──► pop(true) → _loadPosts()
    │
    └── _deletePost(post)
            │  Không dùng package post
            │  PostService.deletePost()
            └──► _loadPosts()
```

**Lưu ý:** Xóa bài không cần `CreatePostScreen` vì chỉ cần gọi API và reload, không cần UI nhập liệu.

---

## 6. Tóm tắt vai trò từng file

| File | Vai trò trong thêm/sửa/xóa |
|------|---------------------------|
| `post_model.dart` | Khuôn dữ liệu — truyền thông tin bài giữa home_screen và create_post_screen |
| `create_post_screen.dart` | UI nhập liệu — xử lý cả tạo mới lẫn chỉnh sửa trong 1 màn hình |
| `audience_picker.dart` | Widget con — chọn phạm vi bài, dùng trong create_post_screen |
| `emotion_picker.dart` | Widget con — chọn cảm xúc, dùng trong create_post_screen |


---

## 7. Quy trình thêm/sửa/xóa ảnh hưởng tới các file nào

### THÊM bài đăng

```
lib/features/home/widgets/story_input.dart
    │  Ô "Công việc hôm nay..." → tap → gọi onTap callback

lib/features/home/screens/home_screen.dart
    │  _openCreatePost() → mở CreatePostScreen, nhận result → _loadPosts()

lib/features/post/screens/create_post_screen.dart
    │  UI nhập nội dung, chọn ảnh/video, audience, cảm xúc
    │  Gọi UploadService → Gọi PostService.createPost()

lib/features/post/widgets/audience_picker.dart
    │  Widget chọn phạm vi (Toàn khách sạn / Chỉ mình tôi)

lib/features/post/widgets/emotion_picker.dart
    │  Widget chọn cảm xúc

lib/core/services/upload_service.dart
    │  Upload ảnh/video lên Cloudinary → trả URL

lib/core/services/post_service.dart
    │  createPost() → POST /api/posts

lib/core/services/api_client.dart
    │  HTTP client, gắn JWT token

backend/src/routes/post.routes.js
    │  POST /api/posts → createPost controller
    │  POST /api/posts/upload-image → upload Cloudinary

backend/src/middleware/auth.middleware.js
    │  Xác thực JWT token

backend/src/middleware/upload.middleware.js
    │  Nhận file, stream lên Cloudinary

backend/src/controllers/post.controller.js
    │  createPost() → lưu vào MongoDB

backend/src/models/Post.js
    │  Schema MongoDB lưu bài đăng
```

---

### SỬA bài đăng

```
lib/features/home/widgets/post_card.dart
    │  Menu 3 chấm → onEdit callback

lib/features/home/screens/home_screen.dart
    │  _openEditPost(post) → mở CreatePostScreen(editPost: post) → _loadPosts()

lib/features/post/screens/create_post_screen.dart
    │  Điền sẵn nội dung cũ, gọi PostService.updatePost()

lib/features/post/models/post_model.dart
    │  PostData truyền dữ liệu bài cũ vào form

lib/core/services/post_service.dart
    │  updatePost() → PATCH /api/posts/:id

lib/core/services/api_client.dart
    │  HTTP client

backend/src/routes/post.routes.js
    │  PATCH /api/posts/:id → updatePost controller

backend/src/middleware/auth.middleware.js
    │  Xác thực JWT

backend/src/controllers/post.controller.js
    │  updatePost() → kiểm tra quyền → lưu lại MongoDB

backend/src/models/Post.js
    │  Schema MongoDB
```

---

### XÓA bài đăng

```
lib/features/home/widgets/post_card.dart
    │  Menu 3 chấm → onDelete callback

lib/features/home/screens/home_screen.dart
    │  _deletePost(post) → dialog xác nhận → PostService.deletePost() → _loadPosts()

lib/core/services/post_service.dart
    │  deletePost() → DELETE /api/posts/:id

lib/core/services/api_client.dart
    │  HTTP client

backend/src/routes/post.routes.js
    │  DELETE /api/posts/:id → deletePost controller

backend/src/middleware/auth.middleware.js
    │  Xác thực JWT

backend/src/controllers/post.controller.js
    │  deletePost() → set isDeleted = true (soft delete)

backend/src/models/Post.js
    │  field isDeleted: Boolean
```

---

### Tổng hợp — file nào ảnh hưởng chức năng nào

| File | Thêm | Sửa | Xóa |
|------|:----:|:---:|:---:|
| `story_input.dart` | ✅ | | |
| `home_screen.dart` | ✅ | ✅ | ✅ |
| `post_card.dart` | | ✅ | ✅ |
| `create_post_screen.dart` | ✅ | ✅ | |
| `post_model.dart` | ✅ | ✅ | |
| `audience_picker.dart` | ✅ | ✅ | |
| `emotion_picker.dart` | ✅ | ✅ | |
| `upload_service.dart` | ✅ | | |
| `post_service.dart` | ✅ | ✅ | ✅ |
| `api_client.dart` | ✅ | ✅ | ✅ |
| `post.routes.js` | ✅ | ✅ | ✅ |
| `auth.middleware.js` | ✅ | ✅ | ✅ |
| `upload.middleware.js` | ✅ | | |
| `post.controller.js` | ✅ | ✅ | ✅ |
| `Post.js` (model) | ✅ | ✅ | ✅ |
