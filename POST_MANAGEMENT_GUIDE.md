# Hướng dẫn kỹ thuật: Chức năng Quản lý Bài đăng

## Tổng quan kiến trúc

```
Flutter (Client)
├── lib/features/home/screens/home_screen.dart       ← Màn hình chính, hiển thị feed
├── lib/features/home/widgets/post_card.dart         ← Widget hiển thị 1 bài đăng
├── lib/features/post/screens/create_post_screen.dart ← UI tạo / chỉnh sửa bài
├── lib/features/post/models/post_model.dart         ← Data class
├── lib/core/services/post_service.dart              ← Gọi REST API
├── lib/core/services/upload_service.dart            ← Upload file lên Cloudinary
└── lib/core/services/api_client.dart                ← HTTP client dùng chung

Backend (Express + Node.js)
├── post.routes.js            ← Khai báo endpoints
├── auth.middleware.js        ← Xác thực JWT
├── upload.middleware.js      ← Nhận file, stream lên Cloudinary
├── post.controller.js        ← Logic xử lý nghiệp vụ
└── Post.js (Model)           ← Schema MongoDB
```

---

## 1. Backend

### 1.1 `backend/src/models/Post.js` — Schema MongoDB

Định nghĩa cấu trúc document bài đăng trong MongoDB.

```
author       → ObjectId tham chiếu đến User (bắt buộc)
title        → Tiêu đề (không bắt buộc)
content      → Nội dung bài viết
imagePath    → URL ảnh/video trên Cloudinary (null nếu không có)
emotion      → Cảm xúc: "Vui vẻ", "Buồn"... (null nếu không chọn)
audience     → Phạm vi: "toan_khach_san" | "bo_phan" | "chi_minh_toi"
taggedUsers  → Mảng ObjectId người được tag
sharedFrom   → ObjectId bài gốc nếu đây là bài share (null nếu không)
likes        → Mảng ObjectId người đã like
commentCount → Số bình luận (tăng khi có comment mới)
shareCount   → Số lần chia sẻ
isDeleted    → Soft delete: true = đã xóa, không hiển thị
timestamps   → createdAt, updatedAt tự động
```

**Cơ chế virtual field:**
```js
postSchema.virtual('likeCount').get(function () {
  return (this.likes || []).length;
});
```
`likeCount` không lưu trong DB mà tính động từ độ dài mảng `likes` mỗi khi serialize sang JSON.

---

### 1.2 `backend/src/middleware/auth.middleware.js` — Xác thực JWT

Mọi request đến `/api/posts` đều phải qua middleware `protect` trước.

**Luồng xử lý:**
```
Request đến
    │
    ▼
Lấy header: Authorization: Bearer <token>
    │
    ▼
jwt.verify(token, JWT_SECRET)
    │  ← Ném lỗi nếu token sai chữ ký hoặc hết hạn
    ▼
User.findById(decoded.id)
    │  ← Kiểm tra user còn tồn tại và isActive = true
    ▼
req.user = user  ← Gắn vào request để controller dùng
    │
    ▼
next() → Chuyển sang controller
```

**Nếu thất bại:** Trả về `401 Unauthorized`, request không đến được controller.

---

### 1.3 `backend/src/middleware/upload.middleware.js` — Xử lý file upload

Có 2 instance multer và 1 hàm upload Cloudinary:

**`upload` (dùng cho posts/avatars):**
- Lưu file vào RAM (`memoryStorage`) — không ghi xuống disk
- Chỉ chấp nhận: jpg, jpeg, png, gif, webp, bmp, mp4, mov, avi, mkv, webm
- Giới hạn: 50MB

**`uploadChat` (dùng cho chat):**
- Lưu vào RAM
- Chấp nhận mọi loại file
- Giới hạn: 10MB

**`uploadToCloudinary(buffer, folder)`:**
```
buffer (RAM)
    │
    ▼
Readable.from(buffer)          ← Chuyển Buffer thành Node.js Stream
    │
    ▼
cloudinary.uploader.upload_stream(
  { folder: 'fourpoint/posts', resource_type: 'auto' }
)
    │  resource_type: 'auto' → Cloudinary tự nhận diện ảnh hay video
    ▼
Cloudinary xử lý và lưu trữ
    │
    ▼
Trả về result.secure_url       ← URL HTTPS của file trên Cloudinary
```

**Lý do dùng stream thay vì upload trực tiếp:**
Cloudinary SDK yêu cầu stream để upload buffer. `Readable.from(buffer)` chuyển Buffer thành ReadableStream rồi `.pipe()` vào upload stream của Cloudinary.

---

### 1.4 `backend/src/routes/post.routes.js` — Định nghĩa endpoints

```
GET    /api/posts              protect → getPosts
POST   /api/posts              protect → upload.single('image') → createPost
POST   /api/posts/upload-image protect → upload.single('image') → [inline handler]
GET    /api/posts/:id          protect → getPostById
PATCH  /api/posts/:id          protect → upload.single('image') → updatePost
DELETE /api/posts/:id          protect → deletePost
POST   /api/posts/:id/like     protect → toggleLike
GET    /api/posts/:id/likes    protect → getPostLikes
```

**Lưu ý quan trọng:** Route `/upload-image` phải khai báo TRƯỚC `/:id`.
Nếu đặt sau, Express sẽ match `/upload-image` vào `/:id` với `id = "upload-image"`.

**Endpoint upload-image (inline handler):**
```js
router.post('/upload-image', protect, upload.single('image'), async (req, res) => {
  // req.file.buffer đã có sẵn từ multer
  const url = await uploadToCloudinary(req.file.buffer, 'fourpoint/posts');
  res.json({ success: true, url });
});
```
Endpoint này chỉ làm 1 việc: nhận file → upload Cloudinary → trả URL. Tách riêng để Flutter upload trước, lấy URL, rồi mới tạo bài.

---

### 1.5 `backend/src/controllers/post.controller.js` — Logic nghiệp vụ

**`getPosts` — Lấy danh sách bài:**
```
1. Xây filter MongoDB:
   - isDeleted: false
   - audience: 'toan_khach_san' HOẶC bài của chính mình
   → Staff chỉ thấy bài "toàn khách sạn" và bài của mình

2. Phân trang: skip = (page-1) * limit

3. populate('author', 'name avatarUrl department jobTitle')
   → Lấy thông tin tác giả từ collection User

4. populate sharedFrom (2 cấp)
   → Lấy bài gốc khi share chain: A share B share C → lấy C

5. Tính isLikedByMe:
   post.likes.some(id => id === currentUserId)
   → Trả về true/false để Flutter biết user đã like chưa
```

**`createPost` — Tạo bài mới:**
```
1. Lấy imagePath từ req.body (URL Cloudinary đã upload trước)
   HOẶC từ req.file nếu gửi multipart trực tiếp

2. Parse taggedUsers (có thể là JSON string hoặc array)

3. Post.create({...}) → Lưu vào MongoDB

4. Nếu có sharedFrom → tăng shareCount bài gốc

5. Nếu có taggedUsers → tạo Notification cho từng người được tag

6. populate author → trả về bài đầy đủ thông tin
```

**`toggleLike` — Like/Unlike:**
```
1. Kiểm tra userId đã trong mảng likes chưa

2. Nếu đã like → pull (xóa khỏi mảng)
   Nếu chưa like → push (thêm vào mảng) + tạo Notification

3. Trả về { liked: bool, likeCount: number, likes: [...] }
```

**`deletePost` — Xóa bài:**
```
Soft delete: post.isDeleted = true → save()
Không xóa khỏi DB, chỉ ẩn khỏi feed
```

---

## 2. Frontend (Flutter)

### 2.1 `lib/features/post/models/post_model.dart` — Data class

Class thuần Dart, không có logic. Chứa tất cả thông tin cần hiển thị của 1 bài đăng.

```dart
PostData {
  id, authorId          → ID để gọi API
  authorName, initials  → Hiển thị tên
  avatarColorValue      → Màu nền avatar fallback
  authorAvatarUrl       → URL ảnh avatar thật
  badge, badgeColorValue → Nhãn audience (Toàn khách sạn...)
  role, timeAgo         → Chức vụ và thời gian đăng
  content               → Nội dung bài
  likes, comments, shares → Số liệu tương tác
  emotion               → Cảm xúc
  imagePath             → URL ảnh/video trên Cloudinary
  sharedPost            → PostData lồng nhau nếu là bài share
  isLikedByMe           → Trạng thái like của user hiện tại
}
```

---

### 2.2 `lib/core/services/api_client.dart` — HTTP Client dùng chung

**Base URL tự động theo môi trường:**
```dart
static String get baseUrl {
  if (kIsWeb) return 'http://localhost:3000/api';
  if (platform == Android) return 'http://192.168.1.57:3000/api'; // IP máy thật
  return 'http://localhost:3000/api';
}
```

**Token management:**
- Lưu JWT vào `SharedPreferences` (persistent qua lần mở app)
- Cache trong memory (`_cachedToken`) để tránh đọc disk mỗi request
- Tự động gắn vào header: `Authorization: Bearer <token>`

**`_handle(response)` — Xử lý response:**
```
statusCode 200-299 → return body (Map)
statusCode 401     → throw "Phiên đăng nhập hết hạn"
statusCode khác    → throw body['message']
body rỗng          → throw "Server không phản hồi"
body không phải JSON → throw "Phản hồi không hợp lệ"
```

**`resolveUrl(path)`:**
```dart
// Chuyển relative path thành full URL
'/uploads/avatar.jpg' → 'http://192.168.1.57:3000/uploads/avatar.jpg'
'https://cloudinary.com/...' → giữ nguyên (đã là full URL)
```

---

### 2.3 `lib/core/services/post_service.dart` — Gọi API bài đăng

Wrapper mỏng trên `ApiClient`, mỗi method tương ứng 1 endpoint:

```dart
getPosts()        → GET  /posts
createPost()      → POST /posts  (gửi JSON với imagePath là URL Cloudinary)
updatePost()      → PATCH /posts/:id
deletePost()      → DELETE /posts/:id
toggleLike()      → POST /posts/:id/like
createComment()   → POST /posts/:id/comments
                   ├── Nếu imagePath là URL → gửi JSON
                   ├── Nếu imagePath là file path → gửi multipart
                   └── Nếu chỉ text → gửi JSON
```

---

### 2.4 `lib/core/services/upload_service.dart` — Upload file

Tách riêng khỏi PostService vì upload là bước độc lập trước khi tạo bài.

**2 luồng upload:**

**Mobile (File path):**
```dart
_upload(filePath, endpoint)
    │
    ▼
http.MultipartRequest('POST', uri)
  ..headers['Authorization'] = 'Bearer $token'
  ..files.add(MultipartFile.fromPath('image', filePath))
    │
    ▼
POST /api/posts/upload-image
    │
    ▼
Nhận { url: "https://res.cloudinary.com/..." }
```

**Web (Bytes):**
```dart
_uploadBytes(bytes, filename, endpoint)
    │
    ▼
http.MultipartRequest('POST', uri)
  ..files.add(MultipartFile.fromBytes('image', bytes, filename: filename))
    │
    ▼
POST /api/posts/upload-image
    │
    ▼
Nhận { url: "https://res.cloudinary.com/..." }
```

**Timeout: 120 giây** — Đủ thời gian upload video lớn qua mạng chậm.

---

### 2.5 `lib/features/post/screens/create_post_screen.dart` — UI tạo bài

**State quan trọng:**
```dart
_pickedImage    → File object (mobile)
_pickedBytes    → Uint8List (web)
_pickedFileName → Tên file gốc
_isVideo        → true nếu file là video (mp4, mov, avi, mkv, webm)
_existingImagePath → URL ảnh hiện tại khi đang edit
```

**Luồng tạo bài mới:**
```
User nhập nội dung
    │
    ▼
User chọn file (FilePicker.platform.pickFiles)
    │  type: FileType.media → chỉ hiện ảnh và video
    │  withData: kIsWeb → web cần bytes, mobile dùng path
    ▼
setState: lưu file + set _isVideo
    │
    ▼
User nhấn "Đăng" → _onSubmit()
    │
    ├── Nếu có file → UploadService.uploadImage() / uploadImageBytes()
    │       │  POST /api/posts/upload-image
    │       └── Nhận uploadedImageUrl
    │
    ▼
PostService.createPost(content, imagePath: uploadedImageUrl)
    │  POST /api/posts  { content, imagePath: "https://..." }
    ▼
Navigator.pop(context, true) → HomeScreen reload feed
```

**Luồng chỉnh sửa bài:**
```
Chỉ cập nhật content, emotion, audience
Không upload lại ảnh (imagePath giữ nguyên)
PATCH /api/posts/:id
```

---

### 2.6 `lib/features/home/screens/home_screen.dart` — Feed chính

**`_loadPosts()`:**
```dart
PostService.getPosts()
    │  GET /api/posts
    ▼
data.map((p) => _mapPost(p))  ← Chuyển JSON → PostData
    │
    ▼
setState(_posts = [...])  ← Rebuild ListView
```

**`_mapPost(p)`** — Chuyển đổi JSON từ API sang PostData:
```
p['author']['name']     → authorName
p['author']['avatarUrl'] → authorAvatarUrl
p['imagePath']          → imagePath (URL Cloudinary)
p['isLikedByMe']        → isLikedByMe (tính từ server)
p['sharedFrom']         → đệ quy _mapPost() để tạo PostData lồng nhau
```

**Scroll đến bài cụ thể:**
Khi nhận notification về bài đăng, app navigate về Home và scroll đến bài đó:
```dart
scrollToPost(postId)
    │
    ├── Nếu widget đã render → Scrollable.ensureVisible()
    └── Nếu chưa render → scroll từng bước 500px để force ListView render
                          → rồi ensureVisible()
```

---

### 2.7 `lib/features/home/widgets/post_card.dart` — Hiển thị bài đăng

**`_buildImage(path)`** — Tự nhận diện ảnh hay video:
```dart
_isVideoUrl(url)
    │
    ├── true  → VideoPlayerWidget(videoUrl: url)
    │           Tap để play/pause, có progress bar
    └── false → Image.network(url)
                errorBuilder → Icon broken_image
```

**`_isVideoUrl(url)`** kiểm tra:
- URL kết thúc bằng `.mp4`, `.mov`, `.avi`, `.mkv`, `.webm`
- URL chứa `/video/` (Cloudinary video path)

**`_toggleLike()`** — Optimistic update:
```
1. setState: đảo _liked, cộng/trừ _likes ngay lập tức (UI phản hồi nhanh)
2. Gọi API PostService.toggleLike()
3. Nếu thành công → cập nhật lại từ server response
4. Nếu lỗi → rollback về trạng thái cũ
```

---

## 3. Luồng upload ảnh/video đầy đủ

```
[Flutter] User chọn file
    │
    ▼
FilePicker → File (mobile) hoặc Uint8List (web)
    │
    ▼
UploadService._upload() / _uploadBytes()
    │  POST /api/posts/upload-image
    │  Content-Type: multipart/form-data
    │  Authorization: Bearer <JWT>
    │  Body: field "image" = file bytes
    │
    ▼
[Backend] multer.memoryStorage()
    │  Nhận file vào req.file.buffer (RAM, không ghi disk)
    │
    ▼
uploadToCloudinary(req.file.buffer, 'fourpoint/posts')
    │  Readable.from(buffer).pipe(upload_stream)
    │  resource_type: 'auto' → tự nhận diện image/video
    │
    ▼
[Cloudinary] Lưu trữ và tối ưu
    │  Trả về result.secure_url
    │  "https://res.cloudinary.com/dvbeooxth/image/upload/..."
    │  "https://res.cloudinary.com/dvbeooxth/video/upload/..."
    │
    ▼
[Backend] res.json({ success: true, url: "https://..." })
    │
    ▼
[Flutter] uploadedImageUrl = "https://..."
    │
    ▼
PostService.createPost(imagePath: uploadedImageUrl)
    │  POST /api/posts
    │  Body: { content, imagePath: "https://..." }
    │
    ▼
[Backend] Post.create({ imagePath: "https://..." })
    │  Lưu URL vào MongoDB
    │
    ▼
[Flutter] HomeScreen reload → PostCard._buildImage(imagePath)
    │  Nhận diện video/ảnh qua URL
    └── Hiển thị VideoPlayerWidget hoặc Image.network
```

---

## 4. Danh sách API endpoints

| Method | Endpoint | Mô tả | Auth |
|--------|----------|-------|------|
| GET | `/api/posts` | Lấy feed bài đăng (phân trang) | ✅ |
| POST | `/api/posts` | Tạo bài mới | ✅ |
| POST | `/api/posts/upload-image` | Upload ảnh/video → trả URL | ✅ |
| GET | `/api/posts/:id` | Chi tiết 1 bài | ✅ |
| PATCH | `/api/posts/:id` | Chỉnh sửa bài | ✅ |
| DELETE | `/api/posts/:id` | Xóa bài (soft delete) | ✅ |
| POST | `/api/posts/:id/like` | Like / Unlike | ✅ |
| GET | `/api/posts/:id/likes` | Danh sách người like | ✅ |
| GET | `/api/posts/:id/comments` | Danh sách bình luận | ✅ |
| POST | `/api/posts/:id/comments` | Thêm bình luận | ✅ |

**Header bắt buộc cho mọi request:**
```
Authorization: Bearer <JWT_TOKEN>
```

**Query params cho GET /api/posts:**
```
?search=keyword   → Tìm kiếm theo nội dung
?page=1           → Trang (mặc định 1)
?limit=20         → Số bài mỗi trang (mặc định 20)
```

---

## 5. Cấu hình môi trường

**`backend/.env`:**
```
MONGODB_URI=mongodb+srv://admin:kimhoa144@cluster0.mvijwel.mongodb.net/fourpoint_hotel
CLOUDINARY_CLOUD_NAME=dvbeooxth
CLOUDINARY_API_KEY=534445974693265
CLOUDINARY_API_SECRET=Njia902u-BPS8O5QuGT976inccw
JWT_SECRET=your_super_secret_jwt_key_here
```

**`lib/core/services/api_client.dart`:**
```dart
// Android emulator (Genymotion): dùng IP máy thật
'http://192.168.1.57:3000/api'

// Web: localhost
'http://localhost:3000/api'
```


---

## 6. Các file giao diện (UI)

### 6.1 `lib/features/home/widgets/post_card.dart` — Card hiển thị 1 bài đăng

Đây là widget trung tâm của feed. Mỗi bài đăng trong danh sách là 1 `PostCard`.

#### Cấu trúc widget

```
PostCard (StatefulWidget)
│  State: _liked, _likes, _likeLoading
│
└── Container (nền trắng, margin bottom 8, padding 16)
    └── Column
        ├── Header (Row)
        │   ├── CircleAvatar (avatar tác giả)
        │   ├── Column (tên + badge + role/time)
        │   └── PopupMenuButton (menu 3 chấm)
        │
        ├── Emotion tag (nếu có)
        ├── Content text
        ├── Shared post preview (nếu là bài share)
        ├── Tagged users (nếu có)
        ├── Ảnh / Video (nếu có)
        ├── Stats row (lượt thích • bình luận • chia sẻ)
        ├── Divider
        └── Actions row (Thích | Bình luận | Chia sẻ)
```

#### Giải thích từng phần UI

**Avatar tác giả:**
```dart
CircleAvatar(
  backgroundColor: avatarColor,   // màu nền fallback (xanh dương)
  radius: 22,                      // kích thước 44x44px
  backgroundImage: post.authorAvatarUrl != null
      ? NetworkImage(ApiClient.resolveUrl(post.authorAvatarUrl!))
      : null,                      // load ảnh từ URL nếu có
  child: post.authorAvatarUrl == null
      ? Text(post.authorInitials)  // hiển thị chữ cái đầu nếu không có ảnh
      : null,
)
```
- Nếu có `authorAvatarUrl` → load ảnh từ network, `child` = null (ảnh che phủ)
- Nếu không có → hiển thị chữ cái đầu tên (VD: "XT" cho Xuân Toàn)

**Badge audience:**
```dart
Container(
  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
  decoration: BoxDecoration(
    color: badgeColor,             // màu xanh dương
    borderRadius: BorderRadius.circular(4),
  ),
  child: Text(post.badge!),        // "Toàn khách sạn", "Bộ phận"...
)
```
Hiển thị phạm vi bài đăng dưới dạng nhãn màu ngay cạnh tên tác giả.

**Menu 3 chấm (PopupMenuButton):**
```dart
PopupMenuButton<String>(
  offset: Offset(0, 40),           // menu xuất hiện 40px bên dưới icon
  itemBuilder: (context) {
    final isOwner = post.authorId == myId;   // chỉ chủ bài mới thấy "Chỉnh sửa"
    final isAdmin = myRole == 'admin';        // admin thấy "Xóa" mọi bài

    return [
      if (isOwner) PopupMenuItem('edit'),    // chỉ hiện nếu là chủ bài
      if (isOwner || isAdmin) PopupMenuItem('delete'),
    ];
  },
)
```
Menu động: chỉ hiển thị các tùy chọn phù hợp với quyền của user hiện tại.

**Emotion tag:**
```dart
if (post.emotion != null)
  Text('${_emotionEmoji(post.emotion!)} Cảm thấy ${post.emotion}')
```
`_emotionEmoji()` tra cứu emoji từ Map tĩnh. Chỉ render nếu `emotion != null`.

**Shared post preview (bài được chia sẻ):**
```dart
if (post.sharedPost != null)
  Container(
    decoration: BoxDecoration(
      color: Colors.grey[50],
      border: Border.all(color: Colors.grey[200]!),
    ),
    child: Column(
      // Avatar + tên tác giả bài gốc
      // Nội dung bài gốc (tối đa 3 dòng, overflow ellipsis)
      // Ảnh bài gốc nếu có
    ),
  )
```
Hiển thị bài gốc trong khung xám nhạt có viền, lồng bên trong bài share.

**Hiển thị ảnh/video:**
```dart
if (post.imagePath != null)
  ClipRRect(
    borderRadius: BorderRadius.circular(8),  // bo góc 8px
    child: _buildImage(post.imagePath!),
  )
```
`ClipRRect` cắt bo góc cho cả ảnh lẫn video.

**`_buildImage(path)` — Tự nhận diện ảnh hay video:**
```dart
Widget _buildImage(String path) {
  final url = path.startsWith('http')
      ? path                                    // URL Cloudinary → dùng nguyên
      : '${baseUrl}/uploads/...$path';          // path local → ghép thành full URL

  if (_isVideoUrl(url)) {
    return VideoPlayerWidget(videoUrl: url);    // → phát video
  }
  return Image.network(url,
    errorBuilder: (_, __, ___) => Icon(Icons.broken_image), // fallback nếu lỗi
  );
}
```

**`_isVideoUrl(url)` — Nhận diện video:**
```dart
// Kiểm tra extension hoặc Cloudinary video path
url.endsWith('.mp4') || url.endsWith('.mov') || url.contains('/video/')
```

**Stats row:**
```dart
Row(children: [
  GestureDetector(
    onTap: () => Navigator.push(LikesScreen(...)),  // tap → xem danh sách người like
    child: Row([Icon(thumb_up), Text('$_likes lượt thích')]),
  ),
  Spacer(),
  GestureDetector(
    onTap: () => Navigator.push(CommentScreen(...)), // tap → xem bình luận
    child: Text('${post.comments} bình luận • ${post.shares} chia sẻ'),
  ),
])
```

**Actions row — Optimistic like:**
```dart
// Bước 1: Cập nhật UI ngay lập tức (không chờ API)
setState(() {
  _liked = !_liked;
  _likes += _liked ? 1 : -1;
});

// Bước 2: Gọi API
final res = await PostService.toggleLike(post.id!);

// Bước 3: Đồng bộ lại từ server
setState(() {
  _liked = res['liked'];
  _likes = res['likeCount'];
});

// Nếu lỗi → rollback về trạng thái cũ
```
Kỹ thuật optimistic update: UI phản hồi ngay, không cần chờ server → trải nghiệm mượt mà.

**`_ActionButton` widget:**
```dart
InkWell(                                    // hiệu ứng ripple khi tap
  borderRadius: BorderRadius.circular(8),
  child: Padding(
    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    child: Row([Icon(...), Text(label)]),
  ),
)
```
Widget tái sử dụng cho 3 nút: Thích, Bình luận, Chia sẻ.

---

### 6.2 `lib/features/post/screens/post_detail_screen.dart` — Chi tiết bài đăng

Màn hình mở khi nhấn vào thông báo hoặc link bài đăng cụ thể.

#### Cấu trúc

```
PostDetailScreen (StatefulWidget)
│  State: _post (PostData?), _isLoading, _error
│
└── Scaffold
    ├── AppBar (động — thay đổi theo trạng thái load)
    └── Body
        ├── Loading → CircularProgressIndicator
        ├── Error   → Icon + Text + Nút thử lại
        └── Loaded  → SingleChildScrollView
                      ├── PostCard (bài đăng đầy đủ)
                      └── _InlineComments (nút xem bình luận)
```

#### AppBar động

```dart
PreferredSizeWidget _buildAppBar() {
  if (_post == null) {
    // Chưa load xong → AppBar đơn giản chỉ có nút back + tiêu đề "Bài viết"
    return AppBar(title: Text('Bài viết'));
  }

  // Đã load xong → AppBar có avatar + tên tác giả + thời gian
  return AppBar(
    title: Row([
      CircleAvatar(avatar tác giả, radius: 20),
      Column([
        Text(post.authorName),          // tên tác giả
        Row([Text(timeAgo), Icon(public)]) // thời gian + icon public
      ])
    ]),
    actions: [IconButton(more_horiz)],
  );
}
```
AppBar thay đổi nội dung sau khi dữ liệu load xong, tạo cảm giác liền mạch.

#### `_InlineComments` widget

```dart
GestureDetector(
  onTap: () => Navigator.push(CommentScreen(post: post)),
  child: Container(
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Row([
      Icon(chat_bubble_outline),
      Text('Xem tất cả ${post.comments} bình luận'),
      Spacer(),
      Icon(chevron_right),
    ]),
  ),
)
```
Nút mở CommentScreen dạng full-screen thay vì hiển thị inline, giúp tránh nested scroll phức tạp.

---

### 6.3 `lib/features/post/screens/create_post_screen.dart` — Tạo / Chỉnh sửa bài

#### Cấu trúc

```
CreatePostScreen (StatefulWidget)
│  Props: editPost?, sharedPost?, isSharing
│  State: _contentController, _audience, _emotion,
│         _pickedImage, _pickedBytes, _pickedFileName,
│         _existingImagePath, _isVideo
│
└── Scaffold
    ├── AppBar (nút back + tiêu đề + nút Đăng/Lưu)
    └── Column
        ├── Expanded → SingleChildScrollView
        │   ├── Author info (avatar + tên + AudiencePicker)
        │   ├── Emotion tag (nếu đã chọn)
        │   ├── TextField (nhập nội dung)
        │   ├── Shared post preview (nếu đang share)
        │   └── Image/Video preview (nếu đã chọn file)
        └── _buildBottomToolbar()
            ├── Khung "Thêm vào bài viết"
            ├── Row: icon ảnh + icon cảm xúc + icon more
            ├── ListTile "Ảnh/Video" → _pickImage()
            └── ListTile "Cảm xúc/Hoạt động" → showEmotionPicker()
```

#### AppBar

```dart
AppBar(
  title: Text(_isEdit ? 'Chỉnh sửa bài viết' : 'Tạo bài viết'),
  actions: [
    ElevatedButton(
      onPressed: _onSubmit,
      child: Text(_isEdit ? 'Lưu' : 'Đăng'),
    )
  ],
)
```
Tiêu đề và nhãn nút thay đổi tùy chế độ tạo mới hay chỉnh sửa.

#### Author info

```dart
Row([
  SafeAvatarImage(
    imageUrl: _myAvatar,       // URL avatar từ AuthService
    fallbackText: _myInitials, // chữ cái đầu nếu không có ảnh
    radius: 22,
  ),
  Column([
    Text(_myName),             // tên người dùng hiện tại
    AudiencePicker(            // dropdown chọn phạm vi
      selected: _audience,
      onChanged: (v) => setState(() => _audience = v),
    ),
  ]),
])
```

#### TextField nhập nội dung

```dart
TextField(
  controller: _contentController,
  maxLines: null,    // tự động mở rộng theo nội dung
  minLines: 5,       // tối thiểu 5 dòng
  decoration: InputDecoration(
    hintText: _isEdit ? 'Chỉnh sửa nội dung...' : 'Bạn đang nghĩ gì?',
    border: InputBorder.none,  // không có viền
  ),
)
```

#### Preview ảnh/video sau khi chọn

```dart
if (_pickedImage != null || _pickedBytes != null || _existingImagePath != null)
  Stack([
    ClipRRect(
      child: _isVideo
          ? Container(color: Colors.black,   // nền đen + icon camera
              child: Column([Icon(videocam), Text(filename)]))
          : _pickedImage != null && !kIsWeb
              ? Image.file(_pickedImage!)    // mobile: đọc từ file
              : _pickedBytes != null
                  ? Image.memory(_pickedBytes!)  // web: đọc từ bytes
                  : Image.network(_existingImagePath!), // edit: load từ URL
    ),
    Positioned(top: 8, right: 8,
      child: GestureDetector(
        onTap: () => setState(() {
          _pickedImage = null; _pickedBytes = null;
          _pickedFileName = null; _existingImagePath = null;
          _isVideo = false;
        }),
        child: Container(
          decoration: BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
          child: Icon(Icons.close, color: Colors.white),
        ),
      ),
    ),
  ])
```
- `Stack` để đặt nút X đè lên góc trên phải của ảnh/video
- `Positioned` đặt nút X tại tọa độ cố định trong Stack
- 3 trường hợp hiển thị ảnh: file (mobile), bytes (web), URL (edit mode)

#### Bottom toolbar

```dart
Container(
  decoration: BoxDecoration(
    border: Border(top: BorderSide(color: Colors.grey[200]!)), // đường kẻ trên
  ),
  child: Column([
    // Khung "Thêm vào bài viết" với icon ảnh + emoji + more
    Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row([
        Text('Thêm vào bài viết'),
        Spacer(),
        GestureDetector(onTap: _pickImage, child: Icon(image_outlined, color: green)),
        GestureDetector(onTap: showEmotionPicker, child: Text('😊')),
        Icon(more_horiz),
      ]),
    ),
    // ListTile Ảnh/Video
    InkWell(onTap: _pickImage, child: Row([Icon(image, green), Text('Ảnh/Video')])),
    // ListTile Cảm xúc
    InkWell(onTap: showEmotionPicker, child: Row([Text('😊'), Text('Cảm xúc/Hoạt động')])),
  ]),
)
```

---

### 6.4 `lib/features/post/widgets/audience_picker.dart` — Chọn phạm vi bài đăng

Widget dropdown cho phép chọn ai được xem bài.

#### Cấu trúc dữ liệu

```dart
class AudienceOption {
  final String value;   // lưu vào DB: 'toan_khach_san', 'chi_minh_toi'
  final String label;   // hiển thị: 'Toàn khách sạn', 'Chỉ mình tôi'
  final IconData icon;  // Icons.public, Icons.lock
  final Color color;    // màu sắc tương ứng
}
```

#### UI hiển thị (dạng pill/chip)

```dart
Container(
  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  decoration: BoxDecoration(
    color: opt.color.withOpacity(0.12),  // nền màu nhạt
    borderRadius: BorderRadius.circular(16),  // bo tròn hoàn toàn
  ),
  child: Row([
    Icon(opt.icon, size: 14),   // icon nhỏ
    Text(opt.label),             // nhãn
    Icon(arrow_drop_down),       // mũi tên xuống
  ]),
)
```

#### Bottom sheet khi tap

```dart
void _show(BuildContext context) {
  showModalBottomSheet(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)), // bo góc trên
    ),
    builder: (_) => Column([
      Text('Chọn đối tượng xem'),
      ...kAudienceOptions.map((opt) => ListTile(
        leading: CircleAvatar(icon),
        title: Text(opt.label),
        trailing: selected == opt.value ? Icon(Icons.check) : null, // dấu check option đang chọn
        onTap: () {
          onChanged(opt.value);  // callback về CreatePostScreen
          Navigator.pop(context);
        },
      )),
    ]),
  );
}
```

---

### 6.5 `lib/features/post/widgets/emotion_picker.dart` — Chọn cảm xúc

#### Dữ liệu

```dart
const List<EmotionOption> kEmotions = [
  EmotionOption('Vui vẻ', '😄'),
  EmotionOption('Hạnh phúc', '😊'),
  // ... 10 cảm xúc
];
```

#### UI — Wrap layout (tự xuống dòng)

```dart
showModalBottomSheet(
  builder: (_) => Wrap(
    spacing: 8,      // khoảng cách ngang giữa các chip
    runSpacing: 8,   // khoảng cách dọc giữa các hàng
    children: kEmotions.map((e) =>
      GestureDetector(
        onTap: () => Navigator.pop(context, e),  // trả về EmotionOption được chọn
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(20),  // pill shape
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: Row([Text(e.emoji), Text(e.label)]),
        ),
      )
    ).toList(),
  ),
)
```
`Wrap` tự động xuống dòng khi hết chỗ, phù hợp để hiển thị nhiều chip cảm xúc.

`Navigator.pop(context, e)` trả về `EmotionOption` được chọn về nơi gọi `showEmotionPicker()`.

---

### 6.6 `lib/core/widgets/video_player_widget.dart` — Phát video

#### Vòng đời (lifecycle)

```
initState()
    │
    ▼
_initializeVideo()
    │  VideoPlayerController.networkUrl(Uri.parse(videoUrl))
    │  await _controller.initialize()
    ▼
setState(_isInitialized = true)
    │
    ▼
build() → hiển thị player

dispose()
    │
    ▼
_controller.dispose()  ← Giải phóng tài nguyên, tránh memory leak
```

#### UI khi đang load

```dart
Container(
  color: Colors.black,
  child: Column([
    CircularProgressIndicator(color: Colors.white),
    Text('Đang tải video...', color: Colors.white70),
  ]),
)
```

#### UI khi load xong

```dart
GestureDetector(
  onTap: () {
    // Toggle play/pause khi tap vào video
    _controller.value.isPlaying ? _controller.pause() : _controller.play();
  },
  child: Stack([
    AspectRatio(
      aspectRatio: _controller.value.aspectRatio,  // tỉ lệ khung hình gốc của video
      child: VideoPlayer(_controller),
    ),
    // Nút play overlay (chỉ hiện khi đang pause)
    if (!_controller.value.isPlaying)
      Container(
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.3),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.play_arrow, color: Colors.white, size: 48),
      ),
    // Progress bar ở đáy
    Positioned(bottom: 0, left: 0, right: 0,
      child: VideoProgressIndicator(
        _controller,
        allowScrubbing: true,  // cho phép kéo thanh tiến trình
        colors: VideoProgressColors(
          playedColor: Colors.blue,
          bufferedColor: Colors.grey,
        ),
      ),
    ),
  ]),
)
```

- `AspectRatio` giữ đúng tỉ lệ khung hình gốc của video (16:9, 4:3...)
- `Stack` để đặt overlay play button và progress bar đè lên video
- `Positioned` đặt progress bar cố định ở đáy video
- `allowScrubbing: true` cho phép người dùng kéo để tua video

#### UI khi lỗi

```dart
Container(
  color: Colors.grey[200],
  child: Column([
    Icon(Icons.error_outline, size: 48),
    Text('Không thể phát video'),
    Text(_errorMessage),  // hiển thị chi tiết lỗi để debug
  ]),
)
```

---

### 6.7 `lib/core/widgets/safe_network_image.dart` — Load ảnh an toàn

Giải quyết vấn đề ảnh WebP từ nguồn bên ngoài bị lỗi CORS trên Flutter Web.

#### `SafeNetworkImage` — Ảnh thông thường

```dart
Image.network(
  imageUrl!,
  loadingBuilder: (context, child, loadingProgress) {
    if (loadingProgress == null) return child;  // load xong → hiển thị ảnh
    return CircularProgressIndicator(
      value: loadingProgress.cumulativeBytesLoaded /
             loadingProgress.expectedTotalBytes!,  // progress thực tế
    );
  },
  errorBuilder: (context, error, stackTrace) {
    debugPrint('Image load error: $error');  // log để debug
    return errorWidget ?? _buildError();     // fallback widget
  },
)
```

Nếu có `borderRadius` → bọc thêm `ClipRRect` để bo góc ảnh.

#### `SafeAvatarImage` — Avatar hình tròn

```dart
CircleAvatar(
  radius: radius,
  child: ClipOval(  // cắt ảnh thành hình tròn
    child: Image.network(
      imageUrl!,
      width: radius * 2,   // đúng kích thước CircleAvatar
      height: radius * 2,
      fit: BoxFit.cover,   // ảnh lấp đầy, không bị méo
      errorBuilder: (_, __, ___) => _buildFallback(),  // fallback về chữ cái
    ),
  ),
)
```

**`_buildFallback()`** — Hiển thị khi không có ảnh hoặc lỗi:
```dart
CircleAvatar(
  radius: radius,
  backgroundColor: backgroundColor ?? Colors.blue,
  child: Text(
    fallbackText,                    // chữ cái đầu tên (VD: "XT")
    style: TextStyle(
      fontSize: radius * 0.8,        // cỡ chữ tỉ lệ với kích thước avatar
      color: Colors.white,
      fontWeight: FontWeight.bold,
    ),
  ),
)
```

---

## 7. Sơ đồ quan hệ giữa các file UI

```
home_screen.dart
    │  gọi PostService.getPosts()
    │  map JSON → PostData
    │  render ListView
    │
    └── PostCard (mỗi bài)
            │
            ├── _buildImage()
            │       ├── _isVideoUrl() → VideoPlayerWidget
            │       └── Image.network (ảnh)
            │
            ├── tap "Thích" → _toggleLike() → PostService.toggleLike()
            ├── tap "Bình luận" → CommentScreen
            ├── tap "Chia sẻ" → ShareSheet → CreatePostScreen(isSharing: true)
            └── tap "..." → edit → CreatePostScreen(editPost: post)
                          → delete → PostService.deletePost()

create_post_screen.dart
    │
    ├── AudiencePicker → chọn phạm vi → lưu _audience
    ├── EmotionPicker  → chọn cảm xúc → lưu _emotion
    ├── FilePicker     → chọn file    → lưu _pickedImage/_pickedBytes
    │
    └── _onSubmit()
            ├── UploadService.uploadImage() → URL Cloudinary
            └── PostService.createPost(imagePath: URL)

post_detail_screen.dart
    │  PostService.getPostById(postId)
    │
    ├── AppBar động (thay đổi sau khi load)
    ├── PostCard (tái sử dụng widget)
    └── _InlineComments → CommentScreen
```
