# Giải thích chi tiết Backend - Thêm/Sửa/Xóa/Tìm kiếm bài đăng

## 1. backend/src/models/Post.js — Schema MongoDB

Định nghĩa cấu trúc document bài đăng trong MongoDB. Mọi thao tác thêm/sửa/xóa/tìm kiếm đều dựa trên schema này.

### Từng field

```js
author: { type: ObjectId, ref: 'User', required: true }
// Bắt buộc phải có tác giả
// ref: 'User' → populate() lấy thông tin từ collection users
// Khi tạo bài: lấy từ req.user._id do auth.middleware gắn vào

content: { type: String, default: '' }
// Nội dung bài, không bắt buộc (có thể đăng ảnh không có chữ)

imagePath: { type: String, default: null }
// URL Cloudinary của ảnh/video. null = không có media

emotion: { type: String, default: null }
// "Vui vẻ", "Buồn"... null = không chọn cảm xúc

audience: { type: String, enum: ['toan_khach_san', 'chi_minh_toi'], default: 'toan_khach_san' }
// enum → MongoDB từ chối giá trị ngoài danh sách
// Dùng để lọc bài khi getPosts()

sharedFrom: { type: ObjectId, ref: 'Post', default: null }
// ID bài gốc nếu đây là bài share. null = bài gốc

likes: [{ type: ObjectId, ref: 'User' }]
// Mảng ID người đã like. Thêm/xóa ID khi like/unlike

commentCount: { type: Number, default: 0 }
// Tăng thủ công mỗi khi có comment mới

shareCount: { type: Number, default: 0 }
// Tăng khi có người share bài này

isDeleted: { type: Boolean, default: false }
// Soft delete: true = đã xóa, không hiển thị nhưng vẫn còn trong DB
// getPosts() luôn filter isDeleted: false
```

### Virtual field likeCount

```js
postSchema.virtual('likeCount').get(function() {
  return (this.likes || []).length;
});
// Không lưu vào DB, tính động từ độ dài mảng likes
// Mỗi lần serialize sang JSON → tự tính lại

postSchema.set('toJSON', { virtuals: true });
// Bật virtual fields khi chuyển sang JSON
// Nhờ đó response có likeCount dù DB không lưu field này
```

---

## 2. backend/src/middleware/auth.middleware.js — Xác thực JWT

Chạy trước mọi request đến /api/posts. Nếu không qua được middleware này thì request không bao giờ đến controller.

```js
const protect = async (req, res, next) => {
  const authHeader = req.headers.authorization;
  // Lấy header: "Authorization: Bearer eyJhbGci..."

  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ message: 'Not authorized, no token' });
    // Không có token → từ chối ngay, không cho vào controller
  }

  const token = authHeader.split(' ')[1];
  // "Bearer eyJhbGci..." → split → ['Bearer', 'eyJhbGci...'] → lấy index 1

  const decoded = jwt.verify(token, process.env.JWT_SECRET);
  // Giải mã token bằng secret key
  // Nếu token hết hạn hoặc bị giả mạo → ném lỗi → catch → 401

  const user = await User.findById(decoded.id);
  if (!user || !user.isActive) {
    return res.status(401).json({ message: 'User not found or inactive' });
    // User bị xóa hoặc bị khóa → từ chối
  }

  req.user = user;
  // Gắn user vào request → controller dùng req.user._id, req.user.role
  next();
  // Chuyển sang middleware/controller tiếp theo
};
```

---

## 3. backend/src/middleware/upload.middleware.js — Xử lý file upload

```js
const storage = multer.memoryStorage();
// Lưu file vào RAM thay vì ghi xuống disk
// Lý do: nhanh hơn, không cần dọn file tạm, phù hợp để stream lên Cloudinary

const fileFilter = (req, file, cb) => {
  const allowedExt = /\.(jpeg|jpg|png|gif|webp|bmp|mp4|mov|avi|mkv|webm)$/i;
  if (allowedExt.test(file.originalname)) {
    cb(null, true);   // chấp nhận file
  } else {
    cb(new Error('Only image and video files are allowed'), false); // từ chối
  }
};

const upload = multer({
  storage,
  fileFilter,
  limits: { fileSize: 50 * 1024 * 1024 }, // 50MB tối đa
});
// upload.single('image') → nhận đúng 1 file từ field tên "image"
// Sau khi chạy xong → req.file.buffer chứa bytes của file trong RAM

const uploadToCloudinary = (buffer, folder) => {
  return new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      { folder, resource_type: 'auto' },
      // folder: 'fourpoint/posts' → lưu vào thư mục này trên Cloudinary
      // resource_type: 'auto' → Cloudinary tự nhận diện ảnh hay video
      (error, result) => {
        if (error) return reject(error);
        resolve(result.secure_url);
        // secure_url: "https://res.cloudinary.com/dvbeooxth/image/upload/..."
      }
    );
    Readable.from(buffer).pipe(stream);
    // Chuyển Buffer thành Node.js ReadableStream
    // .pipe() → đẩy dữ liệu vào upload_stream của Cloudinary
  });
};
```

---

## 4. backend/src/routes/post.routes.js — Định nghĩa endpoints

```js
router.get('/', protect, getPosts);
// GET /api/posts → qua protect (xác thực) → getPosts controller
// Dùng cho: load feed, tìm kiếm bài

router.post('/', protect, upload.single('image'), createPost);
// POST /api/posts → protect → multer nhận file → createPost
// upload.single('image'): nếu có file field "image" → lưu vào req.file

router.post('/upload-image', protect, upload.single('image'), async (req, res) => {
// POST /api/posts/upload-image → upload file lên Cloudinary, trả URL
// PHẢI đặt TRƯỚC /:id, nếu không Express match "upload-image" vào :id

  if (!req.file) return res.status(400).json({ message: 'No file uploaded' });
  const url = await uploadToCloudinary(req.file.buffer, 'fourpoint/posts');
  res.json({ success: true, url });
  // Flutter nhận url này → gửi vào createPost(imagePath: url)
});

router.get('/:id', protect, getPostById);
// GET /api/posts/:id → lấy chi tiết 1 bài

router.patch('/:id', protect, upload.single('image'), updatePost);
// PATCH /api/posts/:id → sửa bài

router.delete('/:id', protect, deletePost);
// DELETE /api/posts/:id → xóa bài (soft delete)
```

---

## 5. backend/src/controllers/post.controller.js — Logic nghiệp vụ

### getPosts — Lấy feed và tìm kiếm

```js
const getPosts = async (req, res, next) => {
  const { search, page = 1, limit = 20 } = req.query;
  // Lấy query params: ?search=keyword&page=2&limit=10
  // page, limit mặc định là 1 và 20 nếu không truyền

  const userId = req.user._id.toString();
  // ID user đang đăng nhập, dùng để tính isLikedByMe

  const filter = {
    isDeleted: false,
    // Không lấy bài đã xóa (soft delete)
    $or: [
      { audience: 'toan_khach_san' },
      // Bài công khai → ai cũng thấy
      { audience: { $exists: false } },
      { audience: null },
      // Bài cũ không có audience → coi như công khai
      { author: req.user._id },
      // Bài của chính mình → luôn thấy dù audience là gì
    ],
  };

  if (search) {
    filter.$and = [
      { $or: filter.$or },
      { $or: [{ content: { $regex: search, $options: 'i' } }] }
      // $regex: tìm kiếm theo pattern trong nội dung bài
      // $options: 'i' → không phân biệt hoa thường
    ];
    delete filter.$or;
    // Khi có search: dùng $and để kết hợp filter audience VÀ filter nội dung
  }

  const skip = (page - 1) * limit;
  // Phân trang: page 2, limit 20 → skip 20 bài đầu

  const [posts, total] = await Promise.all([
    Post.find(filter)
      .populate('author', 'name avatarUrl department jobTitle')
      // populate: thay ObjectId author bằng object User thật
      // Chỉ lấy các field: name, avatarUrl, department, jobTitle
      .populate('taggedUsers', 'name')
      .populate({ path: 'sharedFrom', ... })
      // populate bài gốc khi share, lồng 2 cấp
      .sort({ createdAt: -1 })
      // Sắp xếp mới nhất lên đầu
      .skip(skip).limit(Number(limit)),
    Post.countDocuments(filter),
    // Đếm tổng số bài để tính số trang
  ]);
  // Promise.all: chạy 2 query song song, nhanh hơn chạy tuần tự

  const postsWithMeta = posts.map(p => {
    const obj = p.toJSON();
    obj.isLikedByMe = (p.likes || []).some(id => id.toString() === userId);
    // Kiểm tra userId có trong mảng likes không → true/false
    // Flutter dùng để hiển thị nút "Thích" hay "Đã thích"
    if (obj.sharedFrom && obj.sharedFrom.sharedFrom) {
      obj.sharedFrom = obj.sharedFrom.sharedFrom;
      // Share chain: A share B share C → lấy C (bài gốc thực sự)
    }
    return obj;
  });

  res.json({ success: true, data: postsWithMeta, pagination: { total, page, limit } });
};
```

### createPost — Tạo bài mới

```js
const createPost = async (req, res, next) => {
  const { title, content, emotion, audience, taggedUsers, sharedFrom, imagePath: bodyImagePath } = req.body;
  // Destructure body, đổi tên imagePath thành bodyImagePath để tránh trùng biến

  let imagePath = bodyImagePath || null;
  // Ưu tiên URL từ body (đã upload trước qua /upload-image)

  if (req.file) {
    imagePath = await uploadToCloudinary(req.file.buffer, 'fourpoint/posts');
    // Nếu gửi file trực tiếp (không qua /upload-image) → upload luôn
  }

  let parsedTaggedUsers = [];
  if (taggedUsers) {
    if (typeof taggedUsers === 'string') {
      parsedTaggedUsers = JSON.parse(taggedUsers);
      // Khi gửi multipart, array bị serialize thành JSON string → parse lại
    } else if (Array.isArray(taggedUsers)) {
      parsedTaggedUsers = taggedUsers;
    }
  }

  const post = await Post.create({
    author: req.user._id,  // lấy từ req.user do middleware protect gắn vào
    title,
    content: content || '',
    imagePath,
    emotion: emotion || null,
    audience: audience || 'toan_khach_san',
    taggedUsers: parsedTaggedUsers,
    sharedFrom: sharedFrom || null,
  });
  // Post.create() → insert 1 document vào MongoDB

  if (sharedFrom) {
    await Post.findByIdAndUpdate(sharedFrom, { $inc: { shareCount: 1 } });
    // $inc: tăng shareCount lên 1 (atomic, an toàn khi nhiều user cùng share)
    const originalPost = await Post.findById(sharedFrom);
    if (originalPost && originalPost.sharedFrom) {
      await Post.findByIdAndUpdate(originalPost.sharedFrom, { $inc: { shareCount: 1 } });
      // Nếu bài được share cũng là bài share → tăng shareCount bài gốc thực sự
    }
  }

  if (parsedTaggedUsers.length > 0) {
    for (const userId of parsedTaggedUsers) {
      if (userId !== req.user._id.toString()) {
        await Notification.create({ recipient: userId, type: 'mention', ... });
        // Tạo thông báo cho từng người được tag (trừ chính mình)
      }
    }
  }

  await post.populate('author', 'name avatarUrl department jobTitle');
  // Populate author trước khi trả về để Flutter có đủ thông tin hiển thị
  res.status(201).json({ success: true, data: post });
  // 201 Created thay vì 200 OK
};
```

### updatePost — Sửa bài

```js
const updatePost = async (req, res, next) => {
  const post = await Post.findOne({ _id: req.params.id, isDeleted: false });
  // Tìm bài theo ID VÀ chưa bị xóa
  if (!post) return res.status(404).json({ message: 'Post not found' });

  if (post.author.toString() !== req.user._id.toString()) {
    return res.status(403).json({ message: 'Not authorized to edit this post' });
    // Chỉ chủ bài mới được sửa. 403 Forbidden
  }

  const { title, content, emotion, audience, taggedUsers } = req.body;
  if (title !== undefined) post.title = title;
  if (content !== undefined) post.content = content;
  if (emotion !== undefined) post.emotion = emotion;
  if (audience !== undefined) post.audience = audience;
  // Chỉ cập nhật field nào được gửi lên
  // undefined = không gửi = giữ nguyên giá trị cũ

  if (req.file) post.imagePath = await uploadToCloudinary(req.file.buffer, 'fourpoint/posts');
  // Nếu có file mới → upload và cập nhật imagePath

  await post.save();
  // Lưu lại vào MongoDB, Mongoose tự cập nhật updatedAt

  await post.populate('author', 'name avatarUrl department jobTitle');
  res.json({ success: true, data: post });
};
```

### deletePost — Xóa bài (soft delete)

```js
const deletePost = async (req, res, next) => {
  const post = await Post.findOne({ _id: req.params.id, isDeleted: false });
  if (!post) return res.status(404).json({ message: 'Post not found' });

  if (post.author.toString() !== req.user._id.toString() && req.user.role === 'staff') {
    return res.status(403).json({ message: 'Not authorized to delete this post' });
    // Staff chỉ xóa được bài của mình
    // Manager/Admin xóa được bài của bất kỳ ai
    // Điều kiện AND: cả 2 phải đúng mới từ chối
    // → Nếu là admin thì req.user.role === 'staff' = false → không từ chối
  }

  post.isDeleted = true;
  await post.save();
  // Soft delete: không xóa khỏi DB, chỉ đánh dấu isDeleted = true
  // Lần sau getPosts() có filter isDeleted: false → bài này không xuất hiện nữa

  res.json({ success: true, message: 'Post deleted' });
};
```

---

## 6. lib/core/services/post_service.dart — Gọi API từ Flutter

```dart
static Future<List<dynamic>> getPosts({String? search}) async {
  final query = search != null && search.isNotEmpty
      ? '?search=${Uri.encodeComponent(search)}'
      : '';
  // Uri.encodeComponent: encode ký tự đặc biệt trong từ khóa
  // "bài đăng" → "b%C3%A0i%20%C4%91%C4%83ng"
  // Tránh URL bị lỗi khi có dấu tiếng Việt hoặc khoảng trắng

  final res = await ApiClient.get('/posts$query');
  // GET /api/posts hoặc GET /api/posts?search=keyword
  return res['data'] as List;
  // Lấy mảng bài đăng từ response { success: true, data: [...] }
}

static Future<Map<String, dynamic>> createPost({
  required String content,
  String? emotion,
  String audience = 'toan_khach_san',
  List<String> taggedUsers = const [],
  String? imagePath,   // URL Cloudinary đã upload trước
  String? sharedFrom,  // ID bài gốc nếu đang share
}) async {
  final res = await ApiClient.post('/posts', {
    'content': content,
    if (emotion != null) 'emotion': emotion,
    // if trong collection literal: chỉ thêm field nếu có giá trị
    // Tránh gửi "emotion": null lên server
    'audience': audience,
    'taggedUsers': taggedUsers,
    if (imagePath != null) 'imagePath': imagePath,
    if (sharedFrom != null) 'sharedFrom': sharedFrom,
  });
  return res['data'];
}

static Future<Map<String, dynamic>> updatePost(String id, Map<String, dynamic> data) async {
  final res = await ApiClient.patch('/posts/$id', data);
  // PATCH thay vì PUT: chỉ cập nhật field được gửi, không ghi đè toàn bộ
  return res['data'];
}

static Future<void> deletePost(String id) async {
  await ApiClient.delete('/posts/$id');
  // Không cần return data vì server chỉ trả { success: true, message: '...' }
}
```

---

## 7. lib/core/services/api_client.dart — HTTP Client dùng chung

```dart
static String get baseUrl {
  if (kIsWeb) return 'http://localhost:3000/api';
  if (defaultTargetPlatform == TargetPlatform.android)
    return 'http://192.168.1.57:3000/api'; // IP máy thật cho Genymotion
  return 'http://localhost:3000/api';
  // get → tính lại mỗi lần gọi, không cache → đúng môi trường
}

static String? _cachedToken;
// Cache trong memory để không phải đọc SharedPreferences mỗi request

static Future<void> saveToken(String token) async {
  _cachedToken = token;                          // lưu vào memory
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_tokenKey, token);       // lưu vào disk (persistent)
  // Khi app tắt mở lại → đọc từ disk, không cần đăng nhập lại
}

static Future<Map<String, String>> _headers() async {
  final token = await getToken();
  return {
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
    // Tự động gắn JWT vào mọi request
  };
}

static Future<Map<String, dynamic>> get(String path) async {
  final res = await http.get(Uri.parse('$baseUrl$path'), headers: await _headers());
  return _handle(res);
  // Gọi _handle để xử lý response và ném lỗi nếu cần
}

static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
  final res = await http.post(
    Uri.parse('$baseUrl$path'),
    headers: await _headers(),
    body: jsonEncode(body),  // Map → JSON string
  );
  return _handle(res);
}

static Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body) async {
  final res = await http.patch(
    Uri.parse('$baseUrl$path'),
    headers: await _headers(),
    body: jsonEncode(body),
  );
  return _handle(res);
}

static Future<Map<String, dynamic>> delete(String path) async {
  final res = await http.delete(Uri.parse('$baseUrl$path'), headers: await _headers());
  return _handle(res);
}

static Map<String, dynamic> _handle(http.Response res) {
  final bodyStr = utf8.decode(res.bodyBytes).trim();
  // utf8.decode: đảm bảo tiếng Việt không bị lỗi encoding

  if (bodyStr.isEmpty) {
    if (res.statusCode == 401) throw ApiException('Phiên đăng nhập hết hạn', 401);
    throw ApiException('Server không phản hồi', res.statusCode);
  }

  final body = jsonDecode(bodyStr);
  // JSON string → Map<String, dynamic>

  if (res.statusCode >= 200 && res.statusCode < 300) return body;
  // 2xx → thành công → trả về body

  throw ApiException(body['message'] ?? 'Lỗi ${res.statusCode}', res.statusCode);
  // 4xx, 5xx → ném lỗi → PostService catch → hiển thị thông báo lỗi cho user
}
```

---

## 8. Luồng hoàn chỉnh từng chức năng

### Thêm bài

```
Flutter: CreatePostScreen._onSubmit()
    │
    ├── Có file → UploadService → POST /api/posts/upload-image
    │       │  upload.middleware: multer nhận file vào RAM
    │       │  uploadToCloudinary: stream buffer lên Cloudinary
    │       └── Trả về { url: "https://res.cloudinary.com/..." }
    │
    ▼
PostService.createPost(content, imagePath: url, audience, emotion)
    │  POST /api/posts  body: { content, imagePath, audience, emotion }
    │
    ▼ Backend
auth.middleware.protect()
    │  Xác thực JWT → gắn req.user
    ▼
post.controller.createPost()
    │  Post.create({ author: req.user._id, content, imagePath, ... })
    │  Nếu sharedFrom → tăng shareCount
    │  Nếu taggedUsers → tạo Notification
    └── res.status(201).json({ data: post })
    │
    ▼ Flutter
PostService nhận { data: post }
home_screen._loadPosts() → hiển thị bài mới
```

### Sửa bài

```
Flutter: CreatePostScreen._onSubmit() khi _isEdit = true
    │
PostService.updatePost(id, { content, emotion, audience })
    │  PATCH /api/posts/:id
    │
    ▼ Backend
auth.middleware.protect()
    ▼
post.controller.updatePost()
    │  Post.findOne({ _id, isDeleted: false })
    │  Kiểm tra post.author === req.user._id → 403 nếu không phải chủ bài
    │  Cập nhật từng field nếu được gửi lên
    │  post.save() → MongoDB cập nhật updatedAt tự động
    └── res.json({ data: post })
    │
    ▼ Flutter
home_screen._loadPosts() → hiển thị bài đã sửa
```

### Xóa bài

```
Flutter: home_screen._deletePost(post)
    │  Dialog xác nhận → user nhấn Xóa
    │
PostService.deletePost(id)
    │  DELETE /api/posts/:id
    │
    ▼ Backend
auth.middleware.protect()
    ▼
post.controller.deletePost()
    │  Post.findOne({ _id, isDeleted: false })
    │  Kiểm tra quyền: staff chỉ xóa bài mình, manager/admin xóa tất cả
    │  post.isDeleted = true → post.save()
    └── res.json({ message: 'Post deleted' })
    │
    ▼ Flutter
home_screen._loadPosts() → bài đã xóa không còn xuất hiện
```

### Tìm kiếm bài

```
Flutter: home_screen._searchController listener
    │  setState(_searchQuery = text)
    │  _filteredPosts getter lọc client-side (tìm trong _posts đã load)
    │
    │  Hoặc gọi API với search param:
PostService.getPosts(search: keyword)
    │  GET /api/posts?search=keyword
    │
    ▼ Backend
post.controller.getPosts()
    │  filter.$and = [
    │    { $or: [audience filter] },
    │    { $or: [{ content: { $regex: keyword, $options: 'i' } }] }
    │  ]
    │  Tìm trong nội dung bài, không phân biệt hoa thường
    └── Trả về danh sách bài khớp
```
