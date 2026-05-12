# Hướng dẫn kiến trúc dự án FourPoint Hotel

## 1. Model JS (Backend) vs Model Dart (Flutter)

### Tổng quan

```
Flutter App (RAM)          Backend (Node.js)          MongoDB Atlas (Disk)
─────────────────          ─────────────────          ──────────────────────
PostData (Dart)    ←JSON─  post.controller.js  ←───   Post.js (Mongoose)
ScheduleModel      ←JSON─  schedule.controller ←───   Schedule.js
TaskModel          ←JSON─  task.controller     ←───   Task.js
```

---

### Model JS — `backend/src/models/`

**Mục đích:** Định nghĩa cấu trúc document trong MongoDB. Là "nguồn sự thật" — dữ liệu thật nằm ở đây.

**Công nghệ:** Mongoose Schema

**Đặc điểm:**
- Kết nối trực tiếp với MongoDB Atlas
- Có validation (required, enum, minlength, unique)
- Có middleware tự động chạy trước/sau khi save
- Có virtual field (tính toán động, không lưu vào DB)
- Dữ liệu lưu vĩnh viễn trên cloud

**Ví dụ `User.js`:**
```js
const userSchema = new mongoose.Schema({
  name:     { type: String, required: true },
  email:    { type: String, unique: true },       // validation: không trùng
  password: { type: String, select: false },       // không trả về khi query
  role:     { type: String, enum: ['staff', 'manager', 'admin'] }, // chỉ 3 giá trị
  isActive: { type: Boolean, default: true },
});

// Middleware: tự hash password trước khi lưu vào DB
userSchema.pre('save', async function() {
  if (!this.isModified('password')) return;
  this.password = await bcrypt.hash(this.password, 12);
});
```

**Ví dụ `Post.js`:**
```js
const postSchema = new mongoose.Schema({
  author:   { type: ObjectId, ref: 'User', required: true }, // tham chiếu sang User
  content:  { type: String },
  likes:    [{ type: ObjectId, ref: 'User' }],               // mảng ObjectId
  isDeleted:{ type: Boolean, default: false },               // soft delete
}, { timestamps: true }); // tự thêm createdAt, updatedAt

// Virtual: tính động từ mảng likes, không lưu vào DB
postSchema.virtual('likeCount').get(function() {
  return this.likes.length;
});
```

**Danh sách model backend:**

| File | Collection MongoDB | Mô tả |
|------|--------------------|-------|
| `User.js` | users | Tài khoản người dùng |
| `Post.js` | posts | Bài đăng |
| `Comment.js` | comments | Bình luận |
| `Task.js` | tasks | Công việc |
| `Schedule.js` | schedules | Lịch làm việc |
| `Notification.js` | notifications | Thông báo |
| `Conversation.js` | conversations | Cuộc hội thoại chat |
| `Message.js` | messages | Tin nhắn |
| `Call.js` | calls | Lịch sử cuộc gọi |

---

### Model Dart — `lib/core/models/` và `lib/features/*/models/`

**Mục đích:** Map JSON từ API response thành object Dart để dễ dùng trong UI.

**Công nghệ:** Plain Dart class

**Đặc điểm:**
- Không kết nối DB
- Chỉ tồn tại trong RAM, mất khi đóng app
- Không có validation, không có middleware
- Dùng để truyền dữ liệu giữa các widget

**Ví dụ `post_model.dart`:**
```dart
class PostData {
  final String? id;
  final String authorName;
  final String content;
  final int likes;
  final String? imagePath;
  // Không có logic, không có DB connection
  // Chỉ là container chứa dữ liệu
}
```

**Luồng dữ liệu:**
```
API trả về JSON
    │
    ▼
home_screen._mapPost(json)   ← chuyển Map<String,dynamic> → PostData
    │
    ▼
PostCard(post: postData)     ← widget nhận PostData để hiển thị
```

**Danh sách model Flutter:**

| File | Mô tả |
|------|-------|
| `lib/features/post/models/post_model.dart` | Dữ liệu bài đăng |
| `lib/features/chat/models/conversation_model.dart` | Cuộc hội thoại |
| `lib/features/chat/models/message_model.dart` | Tin nhắn |
| `lib/features/interaction/models/comment_model.dart` | Bình luận |
| `lib/features/schedule/models/schedule_data.dart` | Lịch làm việc |
| `lib/core/models/schedule_model.dart` | Model lịch dùng chung |

---

### Bảng so sánh

| Tiêu chí | Model JS (Backend) | Model Dart (Flutter) |
|----------|-------------------|---------------------|
| Vị trí | `backend/src/models/` | `lib/*/models/` |
| Mục đích | Schema MongoDB | Container dữ liệu UI |
| Kết nối DB | Có (Mongoose) | Không |
| Lưu trữ | MongoDB Atlas (vĩnh viễn) | RAM (mất khi đóng app) |
| Validation | Có (required, enum...) | Không |
| Middleware | Có (pre save, virtual) | Không |
| Tạo bởi | Developer định nghĩa | Developer định nghĩa |
| Dùng bởi | Controller, Service (backend) | Widget, Screen (Flutter) |

---

## 2. Package `lib/core/services/`

Tầng trung gian giữa UI và backend. Mỗi service đảm nhận 1 nhóm chức năng.

### Sơ đồ vị trí

```
Widget / Screen (UI)
        │
        │ gọi method (vd: PostService.getPosts())
        ▼
lib/core/services/          ← TẦNG NÀY
        │
        │ HTTP request / Socket event
        ▼
Backend API (Express)
        │
        ▼
MongoDB Atlas
```

---

### Chi tiết từng service

#### `api_client.dart` — HTTP Client dùng chung
Tất cả service khác đều dùng file này để gọi API.

```dart
// Tự động chọn URL theo môi trường
static String get baseUrl {
  if (kIsWeb)    return 'http://localhost:3000/api';
  if (Android)   return 'http://192.168.1.57:3000/api'; // IP máy thật
  return 'http://localhost:3000/api';
}

// Tự động gắn JWT vào mọi request
headers: { 'Authorization': 'Bearer $token' }

// Xử lý lỗi tập trung
// 401 → "Phiên đăng nhập hết hạn"
// 403 → "Không có quyền"
// 500 → "Lỗi server"
```

**Các method:**
```
get(path)              → HTTP GET
post(path, body)       → HTTP POST với JSON body
patch(path, body)      → HTTP PATCH
delete(path)           → HTTP DELETE
multipartPost(path)    → HTTP POST với file (multipart/form-data)
```

---

#### `auth_service.dart` — Xác thực người dùng

```
login(email, password)
    │  POST /api/auth/login
    │  Nhận token + user data
    ▼
Lưu token vào SharedPreferences (persistent)
Lưu currentUser vào memory (static)

logout()
    │  DELETE token khỏi SharedPreferences
    └  Xóa currentUser

currentUser  → getter trả về Map user đang đăng nhập
              { _id, name, email, role, avatarUrl, jobTitle... }
```

---

#### `post_service.dart` — Bài đăng

| Method | HTTP | Endpoint |
|--------|------|----------|
| `getPosts()` | GET | `/posts` |
| `createPost()` | POST | `/posts` |
| `updatePost()` | PATCH | `/posts/:id` |
| `deletePost()` | DELETE | `/posts/:id` |
| `toggleLike()` | POST | `/posts/:id/like` |
| `getComments()` | GET | `/posts/:id/comments` |
| `createComment()` | POST | `/posts/:id/comments` |
| `deleteComment()` | DELETE | `/posts/:id/comments/:id` |

---

#### `upload_service.dart` — Upload file lên Cloudinary

```
Mobile:
uploadImage(File file)
    │  Đọc file từ path
    │  POST /api/posts/upload-image (multipart)
    └  Trả về URL Cloudinary

Web:
uploadImageBytes(List<int> bytes, String filename)
    │  Dùng bytes thay vì File (web không có file path)
    │  POST /api/posts/upload-image (multipart)
    └  Trả về URL Cloudinary

Avatar:
uploadAvatar(File)       → POST /api/users/upload-avatar
uploadAvatarBytes(bytes) → POST /api/users/upload-avatar

Timeout: 120 giây (đủ cho video lớn)
```

---

#### `chat_service.dart` — Tin nhắn

| Method | Mô tả |
|--------|-------|
| `getConversations()` | Lấy danh sách cuộc hội thoại |
| `getMessages(convId)` | Lấy tin nhắn trong 1 cuộc hội thoại |
| `sendMessage()` | Gửi tin nhắn (text/ảnh/file) |
| `createConversation()` | Tạo cuộc hội thoại mới |
| `getUsers()` | Lấy danh sách user để chat |
| `markAsRead()` | Đánh dấu đã đọc |

---

#### `task_service.dart` — Công việc

| Method | Mô tả |
|--------|-------|
| `getTasks()` | Lấy danh sách task (lọc theo status, priority) |
| `createTask()` | Tạo task mới (manager/admin) |
| `updateTask()` | Cập nhật task |
| `deleteTask()` | Xóa task |
| `acceptTask()` | Nhân viên chấp nhận task |
| `rejectTask()` | Nhân viên từ chối task |
| `completeTask()` | Đánh dấu hoàn thành |
| `updateProgress()` | Cập nhật % tiến độ |
| `getTaskById()` | Chi tiết 1 task |

---

#### `schedule_service.dart` — Lịch làm việc

| Method | Mô tả |
|--------|-------|
| `getSchedule(weekStart)` | Lấy lịch theo tuần |
| `createSchedule()` | Tạo lịch mới |
| `updateSchedule()` | Cập nhật lịch |

---

#### `user_service.dart` — Quản lý người dùng

| Method | Mô tả |
|--------|-------|
| `getUsers()` | Lấy danh sách user (lọc theo department, isOnline) |
| `updateUser()` | Cập nhật thông tin user |
| `updateRole()` | Đổi role (admin only) |
| `toggleActive()` | Khóa/mở tài khoản |

---

#### `notification_service.dart` — Thông báo

| Method | Mô tả |
|--------|-------|
| `getNotifications()` | Lấy danh sách thông báo |
| `markAsRead(id)` | Đánh dấu 1 thông báo đã đọc |
| `markAllAsRead()` | Đánh dấu tất cả đã đọc |

---

#### `socket_service.dart` — Kết nối realtime (Socket.IO)

Duy trì kết nối WebSocket liên tục với backend để nhận dữ liệu realtime.

```
Kết nối:
connect(token)
    │  socket = io('http://...', { auth: { token } })
    └  Tự động reconnect khi mất mạng

Gửi sự kiện:
emit('join_conversation', { conversationId })
emit('send_message', { content, conversationId })
emit('typing', { conversationId })

Lắng nghe sự kiện:
on('new_message', callback)      → tin nhắn mới
on('user_online', callback)      → ai đó vừa online
on('user_offline', callback)     → ai đó vừa offline
on('incoming_call', callback)    → có cuộc gọi đến
on('message_read', callback)     → tin nhắn đã được đọc
```

---

#### `call_manager.dart` — Điều phối cuộc gọi

```
Singleton pattern: CallManager() luôn trả về cùng 1 instance

init(context)
    │  Đăng ký lắng nghe socket events liên quan đến gọi điện:
    │  - 'incoming_call'  → hiển thị màn hình cuộc gọi đến
    │  - 'call_accepted'  → chuyển sang trạng thái connected
    │  - 'call_rejected'  → thông báo bị từ chối
    │  - 'call_ended'     → kết thúc cuộc gọi
    └  'ice_candidate'   → xử lý WebRTC ICE

makeCall(userId, userName)
    │  Gửi socket event 'make_call'
    └  Mở VoiceCallScreen
```

---

#### `webrtc_service.dart` — Gọi video/voice (WebRTC)

```
Xử lý kỹ thuật WebRTC peer-to-peer:

makeCall()      → tạo SDP offer → gửi qua socket
acceptCall()    → tạo SDP answer → gửi qua socket
rejectCall()    → gửi socket event từ chối
endCall()       → đóng kết nối peer
handleAnswer()  → nhận SDP answer từ người kia
handleIceCandidate() → xử lý ICE candidate (tìm đường kết nối)

callState: idle → calling → ringing → connected → ended
```

---

#### `navigation_service.dart` — Điều hướng toàn cục

```dart
// Dùng khi nhấn notification về bài đăng
// → navigate về tab Home → scroll đến bài đó

static String? pendingScrollToPostId;

// Luồng:
// 1. Nhấn notification → set pendingScrollToPostId = postId
// 2. Navigate về MainScreen tab Home
// 3. HomeScreen.didChangeDependencies() → đọc pendingScrollToPostId
// 4. scrollToPost(postId) → Scrollable.ensureVisible()
```

---

#### `unread_count_service.dart` — Badge tin nhắn chưa đọc

```dart
// ChangeNotifier: khi count thay đổi → tự rebuild widget đang lắng nghe

class UnreadCountService extends ChangeNotifier {
  int _count = 0;

  // Lắng nghe socket 'new_message' → tăng count
  // Khi mở conversation → giảm count
  // notifyListeners() → badge trên tab Tin nhắn tự cập nhật
}
```

---

## 3. Sơ đồ tổng thể

```
┌─────────────────────────────────────────────────────────┐
│                    Flutter App                          │
│                                                         │
│  Screens / Widgets                                      │
│  ├── home_screen.dart    → PostService.getPosts()       │
│  ├── chat_list_screen    → ChatService.getConversations │
│  ├── task_dashboard      → TaskService.getTasks()       │
│  └── schedule_screen     → ScheduleService.getSchedule │
│                                                         │
│  core/services/                                         │
│  ├── api_client.dart     ← HTTP client (JWT, baseURL)   │
│  ├── auth_service        ← login/logout/currentUser     │
│  ├── post_service        ← CRUD bài đăng                │
│  ├── upload_service      ← upload ảnh/video             │
│  ├── chat_service        ← tin nhắn                     │
│  ├── task_service        ← công việc                    │
│  ├── socket_service      ← WebSocket realtime           │
│  ├── call_manager        ← điều phối cuộc gọi           │
│  └── unread_count_service← badge tin nhắn               │
└────────────────────┬────────────────────────────────────┘
                     │ HTTP REST + WebSocket
┌────────────────────▼────────────────────────────────────┐
│                 Backend (Express)                        │
│                                                         │
│  routes/          controllers/        models/           │
│  ├── auth         ├── auth.ctrl       ├── User.js       │
│  ├── post         ├── post.ctrl       ├── Post.js       │
│  ├── chat         ├── chat.ctrl       ├── Message.js    │
│  ├── task         ├── task.ctrl       ├── Task.js       │
│  ├── schedule     ├── schedule.ctrl   ├── Schedule.js   │
│  └── user         └── user.ctrl       └── Notification  │
│                                                         │
│  middleware/                                            │
│  ├── auth.middleware  ← xác thực JWT                    │
│  └── upload.middleware← multer + Cloudinary             │
└────────────────────┬────────────────────────────────────┘
                     │ Mongoose ODM
┌────────────────────▼────────────────────────────────────┐
│              MongoDB Atlas (Cloud)                       │
│  Collections: users, posts, tasks, schedules,           │
│               notifications, conversations, messages    │
└─────────────────────────────────────────────────────────┘
                     │
┌────────────────────▼────────────────────────────────────┐
│              Cloudinary (Cloud)                          │
│  Lưu trữ ảnh và video từ bài đăng, avatar               │
└─────────────────────────────────────────────────────────┘
```
