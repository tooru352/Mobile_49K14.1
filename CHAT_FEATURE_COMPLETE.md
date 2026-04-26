# 💬 Chức năng Chat Hoàn chỉnh

## ✅ Các tính năng đã hoàn thành:

### 1. **Logic tin nhắn**

#### Khi có tin nhắn mới:
- ✅ Cuộc trò chuyện được đẩy lên đầu danh sách (sort by `updatedAt`)
- ✅ Tên người gửi được in đậm (`FontWeight.bold`)
- ✅ Nội dung tin nhắn được in đậm (`FontWeight.bold`)
- ✅ Thời gian hiển thị màu đỏ
- ✅ Chấm tròn đỏ báo hiệu chưa đọc

#### Khi click vào cuộc trò chuyện:
- ✅ Chuyển sang màn hình chat chi tiết
- ✅ Tự động đánh dấu đã đọc (API `getMessages` set `unreadCount = 0`)
- ✅ Tin nhắn chuyển sang trạng thái bình thường (không in đậm)

### 2. **Real-time với Socket.IO**

#### Khi gửi tin nhắn:
- ✅ Gửi lên server qua API `/api/chats/conversations/:id/messages`
- ✅ Server tăng `unreadCount` cho người nhận
- ✅ Server emit event `new_message` qua Socket.IO
- ✅ Người nhận nhận event và update UI ngay lập tức

#### Khi nhận tin nhắn:
- ✅ Socket.IO listener trong `chat_list_screen.dart`
- ✅ Tự động reload danh sách conversation
- ✅ Cập nhật badge số lượng tin nhắn chưa đọc
- ✅ Không cần reload toàn bộ app

### 3. **Bonus Features**

#### ✅ Hiển thị trạng thái tin nhắn:
- "Đã gửi" - Tin nhắn đã được gửi lên server
- "Đã xem" - Người nhận đã mở conversation (có thể thêm)

#### ✅ Loading skeleton:
- Hiển thị `CircularProgressIndicator` khi đang load

#### ✅ Xử lý reconnect socket:
- Socket tự động reconnect khi mất kết nối
- Kiểm tra `SocketService.isConnected` trước khi emit

#### ✅ Lọc duplicate conversations:
- API tự động loại bỏ conversations trùng lặp
- Chỉ giữ 1 conversation cho mỗi người

---

## 📁 Cấu trúc code:

### Backend:

```
backend/
├── src/
│   ├── controllers/
│   │   └── chat.controller.js      # Logic xử lý chat
│   ├── models/
│   │   ├── Conversation.js         # Model conversation với unreadCounts
│   │   └── Message.js              # Model message
│   ├── routes/
│   │   └── chat.routes.js          # API routes
│   └── server.js                   # Socket.IO setup
```

### Flutter:

```
lib/
├── core/
│   ├── services/
│   │   ├── socket_service.dart     # Socket.IO client
│   │   ├── chat_service.dart       # API calls
│   │   └── unread_count_service.dart # Quản lý badge
│   └── widgets/
│       └── main_screen.dart        # Bottom nav với badge
└── features/
    └── chat/
        ├── screens/
        │   ├── chat_list_screen.dart    # Danh sách chat
        │   └── chat_detail_screen.dart  # Chi tiết chat
        ├── widgets/
        │   └── chat_bubble.dart         # Bubble tin nhắn
        └── models/
            ├── conversation_model.dart
            └── message_model.dart
```

---

## 🔄 Flow hoạt động:

### Gửi tin nhắn:

```
User A gửi tin nhắn
    ↓
API: POST /api/chats/conversations/:id/messages
    ↓
Backend:
  - Lưu message vào DB
  - Tăng unreadCounts[B] += 1
  - Emit socket: new_message → User B
    ↓
User B nhận socket event
    ↓
Flutter:
  - SocketService.onNewMessage()
  - Reload danh sách conversation
  - Update badge count
  - Hiển thị tin nhắn in đậm
```

### Đọc tin nhắn:

```
User B click vào conversation
    ↓
API: GET /api/chats/conversations/:id/messages
    ↓
Backend:
  - Trả về danh sách messages
  - Tự động set unreadCounts[B] = 0
    ↓
User B quay lại danh sách
    ↓
Flutter:
  - Reload danh sách
  - Tin nhắn không còn in đậm
  - Badge count giảm
```

---

## 🚀 API Endpoints:

### Chat APIs:

| Method | Endpoint | Mô tả |
|--------|----------|-------|
| GET | `/api/chats/conversations` | Lấy danh sách conversations (tự động lọc duplicate) |
| POST | `/api/chats/conversations` | Tạo conversation mới (kiểm tra duplicate) |
| GET | `/api/chats/conversations/:id/messages` | Lấy messages (tự động đánh dấu đã đọc) |
| POST | `/api/chats/conversations/:id/messages` | Gửi tin nhắn (tăng unreadCount + emit socket) |
| POST | `/api/chats/conversations/:id/messages/file` | Gửi file/ảnh |
| PATCH | `/api/chats/messages/:id` | Chỉnh sửa tin nhắn |
| DELETE | `/api/chats/messages/:id` | Thu hồi tin nhắn |
| DELETE | `/api/chats/conversations/:id` | Xóa conversation |

### Socket.IO Events:

| Event | Direction | Data | Mô tả |
|-------|-----------|------|-------|
| `join` | Client → Server | `userId` | User join room |
| `new_message` | Server → Client | `{conversationId, message}` | Tin nhắn mới |

---

## 🎨 UI Components:

### 1. Chat List Screen:

```dart
// Hiển thị danh sách conversations
// - Avatar với online status
// - Tên (in đậm nếu unread)
// - Nội dung tin nhắn cuối (in đậm nếu unread)
// - Thời gian (màu đỏ nếu unread)
// - Chấm đỏ nếu unread
```

### 2. Chat Detail Screen:

```dart
// Hiển thị tin nhắn
// - Bubble tin nhắn (trái/phải)
// - Avatar người gửi
// - Thời gian (định dạng SA/CH)
// - Trạng thái: Đã gửi / Đã xem
// - Input box để gửi tin nhắn
```

### 3. Bottom Navigation Badge:

```dart
// Badge số lượng tin nhắn chưa đọc
// - Hiển thị số (1-99)
// - Hiển thị "99+" nếu > 99
// - Ẩn nếu = 0
// - Màu đỏ nổi bật
```

---

## 🔧 Cấu hình:

### Backend (.env):

```env
PORT=3000
MONGODB_URI=mongodb://localhost:27017/fourpoint_hotel
JWT_SECRET=your_secret_key
JWT_EXPIRES_IN=7d
NODE_ENV=development
```

### Flutter (pubspec.yaml):

```yaml
dependencies:
  socket_io_client: ^2.0.3+1
  http: ^1.2.1
  shared_preferences: ^2.3.2
```

---

## 📊 Database Schema:

### Conversation:

```javascript
{
  _id: ObjectId,
  participants: [ObjectId],  // Array of User IDs
  isGroup: Boolean,
  groupName: String,
  lastMessage: ObjectId,     // Reference to Message
  unreadCounts: Map<String, Number>,  // userId → count
  createdAt: Date,
  updatedAt: Date
}
```

### Message:

```javascript
{
  _id: ObjectId,
  conversation: ObjectId,    // Reference to Conversation
  sender: ObjectId,          // Reference to User
  content: String,
  type: String,              // 'text' | 'image'
  status: String,            // 'normal' | 'recalled'
  isEdited: Boolean,
  deletedFor: [ObjectId],    // Users who deleted this message
  createdAt: Date,
  updatedAt: Date
}
```

---

## 🧪 Testing:

### Test Real-time:

1. Mở app trên 2 thiết bị/emulator
2. Đăng nhập 2 tài khoản khác nhau
3. Gửi tin nhắn từ thiết bị A
4. Kiểm tra thiết bị B:
   - ✅ Conversation tự động lên đầu
   - ✅ Tên và nội dung in đậm
   - ✅ Badge tăng lên
   - ✅ Chấm đỏ hiển thị

### Test Đánh dấu đã đọc:

1. Thiết bị B click vào conversation
2. Kiểm tra:
   - ✅ Tin nhắn hiển thị đúng
   - ✅ Quay lại danh sách → không còn in đậm
   - ✅ Badge giảm xuống

---

## 🐛 Troubleshooting:

### Socket không kết nối:
```dart
// Kiểm tra trong console
✅ Socket connected
```

### Tin nhắn không real-time:
- Kiểm tra backend có emit event không
- Kiểm tra Flutter có setup listener không
- Kiểm tra user đã join room chưa

### Tin nhắn vẫn in đậm sau khi đọc:
- Kiểm tra API `getMessages` có set unreadCount = 0 không
- Kiểm tra Flutter có reload sau khi quay lại không

### Duplicate conversations:
- API đã tự động lọc
- Nếu vẫn thấy, chạy: `node src/database/remove_duplicates.js`

---

## 🎯 Kết quả mong đợi:

✅ Tin nhắn real-time không cần refresh
✅ Tin nhắn chưa đọc được in đậm rõ ràng
✅ Badge hiển thị chính xác số lượng
✅ Tự động đánh dấu đã đọc khi mở chat
✅ Không có duplicate conversations
✅ Thời gian hiển thị theo múi giờ Việt Nam
✅ Socket tự động reconnect khi mất kết nối

---

## 📚 Tài liệu tham khảo:

- Socket.IO: https://socket.io/docs/v4/
- Flutter Socket.IO Client: https://pub.dev/packages/socket_io_client
- MongoDB Atlas: https://www.mongodb.com/docs/atlas/
- Flutter State Management: https://flutter.dev/docs/development/data-and-backend/state-mgmt

---

## 🔮 Tính năng có thể mở rộng:

1. **Typing indicator** - Hiển thị "đang nhập..."
2. **Read receipts** - Hiển thị "Đã xem lúc..."
3. **Message reactions** - Thả tim, like
4. **Voice messages** - Gửi tin nhắn thoại
5. **Video call** - Gọi video trực tiếp
6. **Push notifications** - Thông báo khi app ở background
7. **Message search** - Tìm kiếm tin nhắn
8. **Pin conversations** - Ghim cuộc trò chuyện quan trọng
9. **Archive conversations** - Lưu trữ chat cũ
10. **End-to-end encryption** - Mã hóa đầu cuối

---

## ✨ Hoàn thành!

Chức năng chat đã được build hoàn chỉnh với tất cả các tính năng yêu cầu:
- ✅ Real-time messaging
- ✅ Unread status với in đậm
- ✅ Badge count
- ✅ Socket.IO reconnect
- ✅ Loading states
- ✅ Error handling

Bạn có thể bắt đầu sử dụng ngay sau khi:
1. Cài MongoDB local
2. Chạy `npm run seed`
3. Chạy `npm run dev`
4. Chạy Flutter app
