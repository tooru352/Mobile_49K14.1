# Hướng dẫn cài đặt Chat Real-time với Socket.IO

## ✅ Các tính năng đã hoàn thành:

### 1. **Tin nhắn mới tự động lên đầu danh sách** ✅
- Khi có tin nhắn mới, cuộc trò chuyện tự động được đẩy lên đầu
- Không cần refresh thủ công

### 2. **Tin nhắn chưa đọc được in đậm** ✅
- Tên người gửi: `FontWeight.bold`
- Nội dung tin nhắn: `FontWeight.bold`
- Thời gian hiển thị màu đỏ
- Có chấm tròn đỏ bên cạnh

### 3. **Thời gian theo múi giờ Việt Nam với AM/PM** ✅
- Định dạng: "5:30 SA" (sáng), "2:45 CH" (chiều)
- Tự động chuyển sang múi giờ Việt Nam (UTC+7)

### 4. **Real-time updates với Socket.IO** ✅
- Backend emit event khi có tin nhắn mới
- Flutter app tự động nhận và cập nhật danh sách
- Không cần polling hoặc refresh thủ công

---

## 📦 Các file đã thay đổi:

### Backend:
1. `backend/src/server.js` - Thêm Socket.IO server
2. `backend/src/controllers/chat.controller.js` - Emit events khi có tin nhắn mới
3. `backend/src/database/seed.js` - Thêm users mới với avatar

### Flutter:
1. `pubspec.yaml` - Thêm dependency `socket_io_client`
2. `lib/core/services/socket_service.dart` - Service quản lý Socket.IO (MỚI)
3. `lib/core/services/auth_service.dart` - Kết nối socket khi login
4. `lib/features/chat/screens/chat_list_screen.dart` - Lắng nghe tin nhắn mới
5. `lib/features/chat/widgets/chat_bubble.dart` - Cập nhật định dạng thời gian

---

## 🚀 Cách cài đặt:

### Bước 1: Cài đặt dependencies cho Flutter
```bash
flutter pub get
```

### Bước 2: Chạy lại seed database (nếu cần)
```bash
cd backend
npm run seed
```

### Bước 3: Khởi động backend server
```bash
cd backend
npm run dev
```

Bạn sẽ thấy output:
```
🚀 FourPoint Hotel API running on port 3000
📖 Environment: development
🔌 Socket.IO enabled
✅ MongoDB connected: ...
```

### Bước 4: Chạy Flutter app
```bash
flutter run
```

---

## 🧪 Cách kiểm tra:

### Test 1: Tin nhắn real-time
1. Mở app trên 2 thiết bị/emulator khác nhau
2. Đăng nhập 2 tài khoản khác nhau
3. Gửi tin nhắn từ thiết bị A
4. Kiểm tra thiết bị B:
   - Cuộc trò chuyện tự động lên đầu danh sách
   - Tên và nội dung được in đậm
   - Có chấm đỏ báo chưa đọc

### Test 2: Thời gian hiển thị
1. Gửi tin nhắn mới
2. Kiểm tra thời gian hiển thị:
   - Dưới 1 phút: "Vừa xong"
   - Dưới 1 giờ: "X phút trước"
   - Trong ngày: "5:30 SA" hoặc "2:45 CH"
   - Hôm qua: "Hôm qua 5:30 SA"
   - Lâu hơn: "25/4 5:30 SA"

### Test 3: Tin nhắn chưa đọc
1. Nhận tin nhắn mới
2. Kiểm tra:
   - ✅ Tên người gửi in đậm
   - ✅ Nội dung tin nhắn in đậm
   - ✅ Thời gian màu đỏ
   - ✅ Chấm tròn đỏ bên cạnh
3. Mở cuộc trò chuyện
4. Quay lại danh sách
5. Kiểm tra: Không còn in đậm nữa

---

## 🔍 Debug Socket.IO:

### Kiểm tra kết nối Socket:
Mở terminal backend, bạn sẽ thấy:
```
👤 User connected: abc123
✅ User 67890xyz joined room
```

### Kiểm tra tin nhắn được emit:
Khi gửi tin nhắn, backend sẽ log:
```
📩 Emitting new_message to user:67890xyz
```

### Kiểm tra Flutter nhận tin nhắn:
Trong Flutter console, bạn sẽ thấy:
```
✅ Socket connected
📩 New message received: {conversationId: ..., message: ...}
📩 Received new message in chat list
```

---

## ⚠️ Lưu ý quan trọng:

### 1. Socket.IO chỉ hoạt động khi:
- Backend đang chạy
- User đã đăng nhập
- App đang ở foreground

### 2. Nếu Socket không kết nối:
- Kiểm tra backend có chạy không
- Kiểm tra `ApiClient.baseUrl` đúng chưa
- Kiểm tra firewall/network

### 3. Tin nhắn vẫn được lưu:
- Ngay cả khi Socket không kết nối
- Khi mở lại app, tin nhắn sẽ được load từ API

---

## 🐛 Troubleshooting:

### Lỗi: "Socket connection failed"
**Nguyên nhân:** Backend chưa chạy hoặc URL sai
**Giải pháp:**
1. Kiểm tra backend đang chạy: `npm run dev`
2. Kiểm tra `lib/core/services/api_client.dart`:
   ```dart
   static const String baseUrl = 'http://localhost:3000/api';
   ```
3. Nếu dùng emulator Android, đổi thành: `http://10.0.2.2:3000/api`

### Lỗi: "Tin nhắn không tự động cập nhật"
**Nguyên nhân:** Socket listener chưa được setup
**Giải pháp:**
1. Kiểm tra console có log "✅ Socket connected" không
2. Kiểm tra `chat_list_screen.dart` có gọi `_setupSocketListener()` không
3. Thử logout và login lại

### Lỗi: "Tin nhắn không in đậm"
**Nguyên nhân:** Backend chưa trả về `unreadCounts`
**Giải pháp:**
1. Kiểm tra API `/api/chats/conversations` có trả về `unreadCounts` không
2. Kiểm tra `conv.hasUnread` có giá trị `true` không

---

## 📚 Tài liệu tham khảo:

- Socket.IO Server: https://socket.io/docs/v4/server-api/
- Socket.IO Client (Dart): https://pub.dev/packages/socket_io_client
- Flutter Real-time: https://flutter.dev/docs/cookbook/networking/web-sockets

---

## 🎉 Kết quả mong đợi:

Sau khi hoàn thành setup:
1. ✅ Tin nhắn mới tự động lên đầu danh sách
2. ✅ Tin nhắn chưa đọc được in đậm (tên + nội dung)
3. ✅ Thời gian hiển thị theo múi giờ Việt Nam với SA/CH
4. ✅ Không cần refresh thủ công
5. ✅ Trải nghiệm chat mượt mà như Messenger/Zalo

---

## 💡 Cải tiến trong tương lai:

1. **Typing indicator**: Hiển thị "đang nhập..."
2. **Read receipts**: Hiển thị "Đã xem"
3. **Online status**: Cập nhật trạng thái online real-time
4. **Push notifications**: Thông báo khi app ở background
5. **Message reactions**: Thả tim, like tin nhắn
